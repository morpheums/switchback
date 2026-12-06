defmodule SwitchbackWeb.TelemetryTest do
  use ExUnit.Case, async: false

  @moduletag :capture_log

  alias Switchback.Coach.Anthropic
  alias Switchback.Fixtures.Anthropic, as: Fixture

  @key "test-key-not-real"
  @events [
    [:switchback, :coach, :request, :start],
    [:switchback, :coach, :request, :stop],
    [:switchback, :coach, :retry],
    [:switchback, :coach, :failure]
  ]

  defp capture_events do
    id = {__MODULE__, make_ref()}
    test = self()

    :telemetry.attach_many(
      id,
      @events,
      fn event, measure, meta, _ -> send(test, {:event, event, measure, meta}) end,
      nil
    )

    on_exit(fn -> :telemetry.detach(id) end)
  end

  defp stub_status(status, body) do
    Req.Test.stub(Anthropic, fn conn ->
      Req.Test.json(Plug.Conn.put_status(conn, status), body)
    end)
  end

  defp call(request \\ Fixture.request()),
    do: Anthropic.messages(request, api_key: @key, sleep: fn _ -> :ok end)

  defp drain(acc \\ []) do
    receive do
      {:event, event, measure, meta} -> drain([{event, measure, meta} | acc])
    after
      0 -> Enum.reverse(acc)
    end
  end

  defp metric(name, type) do
    Enum.find(SwitchbackWeb.Telemetry.metrics(), &(&1.name == name and is_struct(&1, type)))
  end

  test "metrics/0 counts coach calls, retries and failures, tagged by kind" do
    assert %{event_name: [:switchback, :coach, :request, :stop]} =
             metric([:switchback, :coach, :request, :count], Telemetry.Metrics.Counter)

    assert %{tags: [:outcome]} =
             metric([:switchback, :coach, :request, :duration], Telemetry.Metrics.Summary)

    assert %{event_name: [:switchback, :coach, :retry], tags: [:kind]} =
             metric([:switchback, :coach, :retry, :count], Telemetry.Metrics.Counter)

    assert %{event_name: [:switchback, :coach, :failure], tags: [:kind]} =
             metric([:switchback, :coach, :failure, :count], Telemetry.Metrics.Counter)
  end

  test "a failing call emits a failure event carrying its kind" do
    capture_events()
    stub_status(401, Fixture.error("authentication_error", "bad key"))

    assert {:error, %{kind: :auth}} = call()

    assert [{[:switchback, :coach, :failure], %{count: 1}, meta}] =
             Enum.filter(drain(), &match?({[:switchback, :coach, :failure], _, _}, &1))

    assert %{kind: :auth, attempt: 0, status: 401} = meta
  end

  test "a retry event fires once per retry" do
    capture_events()
    stub_status(500, Fixture.error("api_error", "x"))

    assert {:error, %{kind: :server}} = call()

    retries = Enum.filter(drain(), &match?({[:switchback, :coach, :retry], _, _}, &1))
    assert [{_, %{count: 1, delay_ms: _}, %{kind: :server, attempt: 1}} | _] = retries
    assert length(retries) == 2
  end

  test "no event metadata carries the key or request data" do
    capture_events()
    prompt = "PRIVATE-PROMPT-TEXT"
    request = %{Fixture.request() | "messages" => [%{"role" => "user", "content" => prompt}]}

    stub_status(200, Fixture.message())
    assert {:ok, _} = call(request)
    stub_status(500, Fixture.error("api_error", "x"))
    assert {:error, _} = call(request)

    events = drain()
    assert Enum.any?(events, fn {event, _, _} -> event == [:switchback, :coach, :failure] end)
    dumped = inspect(events, limit: :infinity)

    refute dumped =~ @key
    refute dumped =~ prompt
  end
end
