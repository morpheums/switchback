defmodule Switchback.CoachScript do
  @moduledoc "Scripts the stubbed Anthropic API for coach tests, one reply per request."

  import ExUnit.Callbacks, only: [start_supervised!: 2]

  @doc """
  Answers requests with `steps` in order; a nil step, or any request past the end, gets a 529.
  A `{:transport_error, reason}` step fails the request as the network would, e.g. `:timeout`.
  Each request body is sent to the calling test as `{:request, body}`.
  """
  def script(steps) do
    test = self()
    counter = start_supervised!({Agent, fn -> 0 end}, id: make_ref())

    Req.Test.stub(Switchback.Coach.Anthropic, fn conn ->
      {:ok, raw, conn} = Plug.Conn.read_body(conn)
      send(test, {:request, Jason.decode!(raw)})
      n = Agent.get_and_update(counter, &{&1, &1 + 1})

      case Enum.at(steps, n) do
        nil -> Plug.Conn.send_resp(conn, 529, "{}")
        {:transport_error, reason} -> Req.Test.transport_error(conn, reason)
        body -> Req.Test.json(conn, body)
      end
    end)
  end

  @doc "Drains the received requests and returns the last body, or nil."
  def last_request(acc \\ nil) do
    receive do
      {:request, body} -> last_request(body)
    after
      0 -> acc
    end
  end
end
