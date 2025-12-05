defmodule TimeSlotAvailability do
  @moduledoc """
  Calculates available time slots for booking dynamically without pre-generating database rows.

  Approach:
  1. Parse all time ranges (working hours, blocked times, appointments) into Time tuples
  2. Merge overlapping unavailable periods to simplify overlap checking
  3. Generate candidate slots using Stream (memory-efficient) at slot_interval boundaries
  4. Filter slots that fit within working hours and don't overlap unavailable periods
  """

  @type time_string :: String.t()
  @type time_range :: {Time.t(), Time.t()}
  @type minute :: non_neg_integer()

  @doc """
  Returns list of available slot start times as strings (e.g., "09:00", "09:30").

  All parameters are required:
  - working_hours: "HH:MM - HH:MM" format
  - blocked_times: list of "HH:MM - HH:MM" strings
  - appointments: list of "HH:MM - HH:MM" strings
  - slot_interval: minutes between possible slot starts (e.g., 15, 30, 60)
  - service_duration: minutes required for the service
  """
  def available_slots(working_hours, blocked_times, appointments, slot_interval, service_duration) do
    # Parse all time strings into Time structs for easier comparison
    working_range = parse_time_range(working_hours)
    blocked_ranges = Enum.map(blocked_times, &parse_time_range/1)
    appointment_ranges = Enum.map(appointments, &parse_time_range/1)

    # Merge overlapping unavailable periods to avoid checking multiple ranges
    # Example: [10:00-11:00, 10:30-11:30] becomes [10:00-11:30]
    all_unavailable = merge_overlapping_ranges(blocked_ranges ++ appointment_ranges)

    generate_available_slots(working_range, all_unavailable, slot_interval, service_duration)
  end

  defp parse_time_range(range_string) do
    [start_str, end_str] = String.split(range_string, " - ", trim: true)
    {parse_time(start_str), parse_time(end_str)}
  end

  defp parse_time(time_string) do
    [hours, minutes] = String.split(time_string, ":", trim: true) |> Enum.map(&String.to_integer/1)
    Time.new!(hours, minutes, 0)
  end

  # Merges overlapping time ranges into non-overlapping intervals
  # Sorts by start time, then merges adjacent/overlapping ranges
  defp merge_overlapping_ranges(ranges) do
    sorted = Enum.sort_by(ranges, fn {start, _end} -> start end)

    Enum.reduce(sorted, [], fn {new_start, new_end}, acc ->
      case acc do
        [] ->
          [{new_start, new_end}]

        [{prev_start, prev_end} | rest] ->
          # If new range starts before previous ends, they overlap - merge them
          if Time.compare(new_start, prev_end) != :gt do
            merged_end = if Time.compare(new_end, prev_end) == :gt, do: new_end, else: prev_end
            [{prev_start, merged_end} | rest]
          else
            # No overlap, add as separate range
            [{new_start, new_end}, {prev_start, prev_end} | rest]
          end
      end
    end)
    |> Enum.reverse()
  end

  # Generates available slots dynamically using Stream (lazy evaluation)
  # This avoids creating all possible slots in memory upfront
  defp generate_available_slots(working_range, unavailable_ranges, slot_interval, service_duration) do
    {work_start, work_end} = working_range
    work_start_minutes = time_to_minutes(work_start)
    work_end_minutes = time_to_minutes(work_end)

    # Convert unavailable ranges to minutes for faster comparison
    unavailable_minutes =
      Enum.map(unavailable_ranges, fn {start, ending} ->
        {time_to_minutes(start), time_to_minutes(ending)}
      end)

    # Generate candidate slots at slot_interval boundaries using Stream
    # Stream.iterate creates infinite sequence, take_while limits to working hours
    Stream.iterate(work_start_minutes, &(&1 + slot_interval))
    |> Stream.take_while(&(&1 + service_duration <= work_end_minutes))
    |> Enum.filter(fn slot_start ->
      slot_end = slot_start + service_duration
      # Check slot fits entirely within working hours and doesn't overlap unavailable periods
      fits_in_working_hours?(slot_start, slot_end, work_start_minutes, work_end_minutes) and
        not overlaps_unavailable?(slot_start, slot_end, unavailable_minutes)
    end)
    |> Enum.map(&minutes_to_time_string/1)
  end

  defp time_to_minutes(time) do
    time.hour * 60 + time.minute
  end

  defp minutes_to_time_string(minutes) do
    hours = div(minutes, 60)
    mins = rem(minutes, 60)
    :io_lib.format("~2..0B:~2..0B", [hours, mins]) |> List.to_string()
  end

  defp fits_in_working_hours?(slot_start, slot_end, work_start, work_end) do
    slot_start >= work_start and slot_end <= work_end
  end

  # Checks if slot overlaps any unavailable period using interval overlap logic:
  # Two intervals [a,b] and [c,d] overlap if a < d and b > c
  defp overlaps_unavailable?(slot_start, slot_end, unavailable_ranges) do
    Enum.any?(unavailable_ranges, fn {unavail_start, unavail_end} ->
      slot_start < unavail_end and slot_end > unavail_start
    end)
  end
end
