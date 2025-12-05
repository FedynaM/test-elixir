defmodule SlotAvailability do
  @moduledoc """
  Compute bookable start times for a single day without pre-generating slots.

  Time values are minutes since 00:00 to keep arithmetic simple.
  """

  @type minute :: non_neg_integer()
  @type interval :: {minute(), minute()} # end-exclusive

  @doc """
  Main entry: returns list of start times (in minutes) that can fit `service_duration`.

  Inputs:
    * working_hours: `{start_min, end_min}`
    * blocked: list of intervals to exclude (manual blocks)
    * appointments: list of intervals already booked
    * slot_interval: granularity in minutes (e.g., 15, 30, 60)
    * service_duration: duration of the requested service in minutes
  """
  @spec available_slots(interval(), [interval()], [interval()], pos_integer(), pos_integer()) :: [minute()]
  def available_slots(working_hours, blocked, appointments, slot_interval, service_duration) do
    merged_blocks =
      blocked
      |> Kernel.++(appointments)
      |> merge_overlaps()
      |> clamp_to_working(working_hours)

    free_intervals = subtract_intervals([working_hours], merged_blocks)

    free_intervals
    |> Enum.flat_map(&candidates_for_interval(&1, slot_interval, service_duration))
    |> Enum.sort()
  end

  @doc """
  Helper to convert "HH:MM" to minutes since midnight.
  """
  @spec to_minutes(String.t()) :: minute()
  def to_minutes(<<h1::utf8, h2::utf8, ?:, m1::utf8, m2::utf8>>) do
    hours = String.to_integer(<<h1, h2>>)
    mins = String.to_integer(<<m1, m2>>)
    hours * 60 + mins
  end

  @doc """
  Convert minutes back to "HH:MM".
  """
  @spec to_hhmm(minute()) :: String.t()
  def to_hhmm(mins) do
    h = div(mins, 60) |> Integer.to_string() |> String.pad_leading(2, "0")
    m = rem(mins, 60) |> Integer.to_string() |> String.pad_leading(2, "0")
    h <> ":" <> m
  end

  # Merge overlapping or touching intervals.
  @spec merge_overlaps([interval()]) :: [interval()]
  defp merge_overlaps(intervals) do
    intervals
    |> Enum.sort_by(fn {s, _} -> s end)
    |> Enum.reduce([], fn {s, e}, acc ->
      case acc do
        [] -> [{s, e}]
        [{cs, ce} | rest] ->
          if s <= ce do
            [{cs, max(ce, e)} | rest]
          else
            [{s, e} | acc]
          end
      end
    end)
    |> Enum.reverse()
  end

  # Keep only the part of blocks that intersects working hours.
  @spec clamp_to_working([interval()], interval()) :: [interval()]
  defp clamp_to_working(blocks, {ws, we}) do
    blocks
    |> Enum.map(fn {s, e} -> {max(s, ws), min(e, we)} end)
    |> Enum.filter(fn {s, e} -> s < e end)
  end

  # Subtract a list of blocked intervals from current free intervals.
  @spec subtract_intervals([interval()], [interval()]) :: [interval()]
  defp subtract_intervals(free, []), do: free

  defp subtract_intervals(free, [{bs, be} | rest]) do
    updated =
      Enum.flat_map(free, fn {fs, fe} ->
        cond do
          be <= fs or bs >= fe -> [{fs, fe}] # no overlap
          bs <= fs and be >= fe -> []        # fully covered
          bs > fs and be < fe -> [{fs, bs}, {be, fe}] # splits in two
          bs <= fs -> [{be, fe}]             # chop left
          true -> [{fs, bs}]                 # chop right
        end
      end)

    subtract_intervals(updated, rest)
  end

  # Generate candidate start times inside a free interval.
  @spec candidates_for_interval(interval(), pos_integer(), pos_integer()) :: [minute()]
  defp candidates_for_interval({start_min, end_min}, slot_interval, duration) do
    first_aligned =
      case rem(start_min, slot_interval) do
        0 -> start_min
        r -> start_min + (slot_interval - r)
      end

    Stream.iterate(first_aligned, &(&1 + slot_interval))
    |> Stream.take_while(fn s -> s + duration <= end_min end)
    |> Enum.to_list()
  end

  @doc """
  Example demo returning human-readable available slots for the sample in the prompt.
  """
  def sample_demo do
    working = {to_minutes("09:00"), to_minutes("17:00")}
    blocked = [{to_minutes("12:00"), to_minutes("13:00")}]
    appts = [
      {to_minutes("10:00"), to_minutes("10:45")},
      {to_minutes("14:00"), to_minutes("14:30")}
    ]

    slots =
      available_slots(working, blocked, appts, 30, 45)
      |> Enum.map(&to_hhmm/1)

    %{
      available: slots,
      count: length(slots)
    }
  end
end

