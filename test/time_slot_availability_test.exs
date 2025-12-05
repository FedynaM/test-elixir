defmodule TimeSlotAvailabilityTest do
  use ExUnit.Case
  doctest TimeSlotAvailability

  test "basic example from requirements" do
    result =
      TimeSlotAvailability.available_slots(
        "09:00 - 17:00",
        ["12:00 - 13:00"],
        ["10:00 - 10:45", "14:00 - 14:30"],
        30,
        45
      )

    expected = [
      # Slots that fully fit without overlapping appointments and within working hours
      "09:00",
      "11:00",
      "13:00",
      "14:30",
      "15:00",
      "15:30",
      "16:00"
    ]

    assert result == expected
  end

  test "15 minute slot interval" do
    result =
      TimeSlotAvailability.available_slots(
        "09:00 - 12:00",
        [],
        ["10:00 - 10:30"],
        15,
        30
      )

    assert "09:00" in result
    assert "09:15" in result
    assert "10:30" in result
    assert "10:45" in result
    assert "11:00" in result
    assert "11:15" in result
    assert "11:30" in result
    refute "10:00" in result
    refute "10:15" in result
  end

  test "overlapping blocked times are merged" do
    result =
      TimeSlotAvailability.available_slots(
        "09:00 - 17:00",
        ["10:00 - 11:00", "10:30 - 11:30"],
        [],
        30,
        30
      )

    refute "10:00" in result
    refute "10:30" in result
    refute "11:00" in result
    assert "11:30" in result
  end

  test "service duration that doesn't fit at end of day" do
    result =
      TimeSlotAvailability.available_slots(
        "09:00 - 17:00",
        [],
        [],
        30,
        60
      )

    last_slot = List.last(result)
    assert last_slot == "16:00"
    refute "16:30" in result
  end

  test "no available slots when fully booked" do
    result =
      TimeSlotAvailability.available_slots(
        "09:00 - 10:00",
        [],
        ["09:00 - 10:00"],
        30,
        30
      )

    assert result == []
  end
end
