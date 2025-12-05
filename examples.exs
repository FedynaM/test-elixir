# Example usage and demonstrations

alias TimeSlotAvailability

IO.puts("\n=== Example 1: Basic Scenario ===")
result1 =
  TimeSlotAvailability.available_slots(
    "09:00 - 17:00",
    ["12:00 - 13:00"],
    ["10:00 - 10:45", "14:00 - 14:30"],
    30,
    45
  )

IO.inspect(result1, label: "Available slots")

IO.puts("\n=== Example 2: 15-minute intervals ===")
result2 =
  TimeSlotAvailability.available_slots(
    "08:00 - 12:00",
    ["09:30 - 10:00"],
    ["11:00 - 11:30"],
    15,
    30
  )

IO.inspect(result2, label: "Available slots")

IO.puts("\n=== Example 3: 1-hour intervals ===")
result3 =
  TimeSlotAvailability.available_slots(
    "09:00 - 18:00",
    ["12:00 - 13:00"],
    ["10:00 - 11:00", "15:00 - 16:00"],
    60,
    60
  )

IO.inspect(result3, label: "Available slots")

IO.puts("\n=== Example 4: Overlapping blocks ===")
result4 =
  TimeSlotAvailability.available_slots(
    "09:00 - 17:00",
    ["10:00 - 11:00", "10:30 - 11:30", "12:00 - 13:00"],
    ["14:00 - 14:45"],
    30,
    45
  )

IO.inspect(result4, label: "Available slots (overlapping blocks merged)")

IO.puts("\n=== Example 5: Edge case - service longer than remaining time ===")
result5 =
  TimeSlotAvailability.available_slots(
    "09:00 - 10:30",
    [],
    [],
    30,
    60
  )

IO.inspect(result5, label: "Available slots")
