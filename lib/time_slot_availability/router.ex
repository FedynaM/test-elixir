defmodule TimeSlotAvailability.Router do
  use Plug.Router

  plug Plug.Parsers, parsers: [:json], json_decoder: Jason
  plug :match
  plug :dispatch

  post "/api/available-slots" do
    case validate_request(conn.body_params) do
      {:ok, params} ->
        slots = TimeSlotAvailability.available_slots(
          params[:working_hours],
          params[:blocked_times] || [],
          params[:appointments] || [],
          params[:slot_interval],
          params[:service_duration]
        )

        send_json_response(conn, 200, %{available_slots: slots})

      {:error, message} ->
        send_json_response(conn, 400, %{error: message})
    end
  end

  match _ do
    send_json_response(conn, 404, %{error: "Not found"})
  end

  defp validate_request(params) do
    cond do
      is_nil(params["working_hours"]) ->
        {:error, "working_hours is required"}

      is_nil(params["slot_interval"]) ->
        {:error, "slot_interval is required"}

      is_nil(params["service_duration"]) ->
        {:error, "service_duration is required"}

      not is_integer(params["slot_interval"]) or params["slot_interval"] <= 0 ->
        {:error, "slot_interval must be a positive integer"}

      not is_integer(params["service_duration"]) or params["service_duration"] <= 0 ->
        {:error, "service_duration must be a positive integer"}

      true ->
        {:ok, %{
          working_hours: Map.get(params, "working_hours"),
          blocked_times: Map.get(params, "blocked_times", []),
          appointments: Map.get(params, "appointments", []),
          slot_interval: Map.get(params, "slot_interval"),
          service_duration: Map.get(params, "service_duration")
        }}
    end
  end

  defp send_json_response(conn, status, data) do
    conn
    |> put_resp_content_type("application/json")
    |> send_resp(status, Jason.encode!(data))
  end
end
