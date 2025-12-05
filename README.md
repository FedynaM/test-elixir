# Time Slot Availability

Elixir solution for calculating available booking time slots dynamically.

## Problem

Given a barber's schedule, calculate available time slots for booking without pre-generating database rows.

## Solution Approach

1. **Parse time ranges**: Convert string time ranges to `Time` tuples
2. **Merge overlapping ranges**: Combine blocked times and appointments that overlap
3. **Generate slots dynamically**: Stream through possible start times based on slot interval
4. **Filter valid slots**: Check each slot fits in working hours and doesn't overlap unavailable periods

## Key Features

- Dynamic slot generation (no database pre-generation)
- Handles overlapping blocks/appointments correctly
- Adapts to different slot intervals (15 min, 30 min, 1 hour, etc.)
- Efficient streaming approach for large time ranges

## API Endpoint

Start the server:

```bash
mix deps.get
iex -S mix
```

The server runs on `http://localhost:4000`

### POST /api/available-slots

Calculate available time slots.

**Request Body:**
```json
{
  "working_hours": "09:00 - 17:00",
  "blocked_times": ["12:00 - 13:00"],
  "appointments": ["10:00 - 10:45", "14:00 - 14:30"],
  "slot_interval": 30,
  "service_duration": 45
}
```

**Response (sample):**
```json
{
  "available_slots": ["09:00", "11:00", "13:00", "14:30", "15:00", "15:30", "16:00"]
}
```

**Example with curl:**
```bash
curl -X POST http://localhost:4000/api/available-slots \
  -H "Content-Type: application/json" \
  -d '{
    "working_hours": "09:00 - 17:00",
    "blocked_times": ["12:00 - 13:00"],
    "appointments": ["10:00 - 10:45", "14:00 - 14:30"],
    "slot_interval": 30,
    "service_duration": 45
  }'
```

## Direct Usage (Module)

```elixir
TimeSlotAvailability.available_slots(
  "09:00 - 17:00",
  ["12:00 - 13:00"],
  ["10:00 - 10:45", "14:00 - 14:30"],
  30,
  45
)
# => ["09:00", "11:00", "13:00", "14:30", "15:00", "15:30", "16:00"]
```

## Examples

Run examples:

```bash
mix run examples.exs
```

Run tests:

```bash
mix test
```

## Tradeoffs & Edge Cases

### Tradeoffs

1. **Streaming vs. List**: Uses `Stream` for memory efficiency with large time ranges, but converts to list at the end for simplicity
2. **Time representation**: Uses Elixir's `Time` struct for parsing, converts to minutes for calculations
3. **Overlap detection**: Simple interval overlap check - O(n) where n is number of unavailable ranges

### Edge Cases Handled

1. **Overlapping blocks/appointments**: Merged into single unavailable periods
2. **Slot interval boundaries**: Only generates slots at exact interval boundaries
3. **Service duration at day end**: Filters out slots where service wouldn't fit before closing
4. **Empty availability**: Returns empty list when fully booked
5. **Adjacent unavailable periods**: Correctly identifies available slots between them

### Notes on Requirements
- No pre-generated DB rows: slots are computed on the fly.
- Overlaps/adjacent blocks are merged before subtraction.
- Slot interval is parametric (15/30/60+ supported).
- Comments are brief and focused on non-obvious logic.

### Performance Considerations

- Time complexity: O(n + m) where n = number of unavailable ranges, m = number of possible slots
- Space complexity: O(n) for merged unavailable ranges
- For very large time ranges (e.g., 24-hour slots with 1-minute intervals), consider adding early termination or caching

