defmodule TimeSlotAvailability.RouterTest do
  use ExUnit.Case
  import Plug.Test
  import Plug.Conn

  alias TimeSlotAvailability.Router

  @opts Router.init([])

  test "POST /api/available-slots returns available slots" do
    body = Jason.encode!(%{
      "working_hours" => "09:00 - 17:00",
      "blocked_times" => ["12:00 - 13:00"],
      "appointments" => ["10:00 - 10:45", "14:00 - 14:30"],
      "slot_interval" => 30,
      "service_duration" => 45
    })

    conn =
      :post
      |> conn("/api/available-slots", body)
      |> put_req_header("content-type", "application/json")
      |> Router.call(@opts)

    assert conn.state == :sent
    assert conn.status == 200

    body = Jason.decode!(conn.resp_body)
    assert Map.has_key?(body, "available_slots")
    assert is_list(body["available_slots"])
    assert "09:00" in body["available_slots"]
    assert "13:00" in body["available_slots"]
  end

  test "POST /api/available-slots returns error when working_hours missing" do
    body = Jason.encode!(%{
      "slot_interval" => 30,
      "service_duration" => 45
    })

    conn =
      :post
      |> conn("/api/available-slots", body)
      |> put_req_header("content-type", "application/json")
      |> Router.call(@opts)

    assert conn.status == 400
    body = Jason.decode!(conn.resp_body)
    assert Map.has_key?(body, "error")
    assert body["error"] == "working_hours is required"
  end

  test "POST /api/available-slots returns error for invalid slot_interval" do
    body = Jason.encode!(%{
      "working_hours" => "09:00 - 17:00",
      "slot_interval" => -10,
      "service_duration" => 45
    })

    conn =
      :post
      |> conn("/api/available-slots", body)
      |> put_req_header("content-type", "application/json")
      |> Router.call(@opts)

    assert conn.status == 400
    body = Jason.decode!(conn.resp_body)
    assert body["error"] == "slot_interval must be a positive integer"
  end

  test "GET /unknown returns 404" do
    conn =
      :get
      |> conn("/unknown")
      |> Router.call(@opts)

    assert conn.status == 404
    body = Jason.decode!(conn.resp_body)
    assert body["error"] == "Not found"
  end
end
