#!/bin/bash

echo "Testing API endpoint..."
echo ""

curl -X POST http://localhost:4000/api/available-slots \
  -H "Content-Type: application/json" \
  -d '{
    "working_hours": "09:00 - 17:00",
    "blocked_times": ["12:00 - 13:00"],
    "appointments": ["10:00 - 10:45", "14:00 - 14:30"],
    "slot_interval": 30,
    "service_duration": 45
  }' | jq '.'

echo ""
echo "---"
echo ""

curl -X POST http://localhost:4000/api/available-slots \
  -H "Content-Type: application/json" \
  -d '{
    "working_hours": "08:00 - 12:00",
    "blocked_times": ["09:30 - 10:00"],
    "appointments": ["11:00 - 11:30"],
    "slot_interval": 15,
    "service_duration": 30
  }' | jq '.'

