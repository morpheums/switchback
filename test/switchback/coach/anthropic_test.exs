defmodule Switchback.Coach.AnthropicTest do
  use ExUnit.Case, async: false

  @moduletag :capture_log

  import ExUnit.CaptureLog

  alias Switchback.Coach.Anthropic
  alias Switchback.Coach.Error
  alias Switchback.Fixtures.Anthropic, as: Fixture

  @key "test-key-not-real"

  defp call(opts \\ []) do
    test = self()

    opts =
      Keyword.merge(
        [
          api_key: @key,
          sleep: fn ms -> send(test, {:slept, ms}) end,
          notify: fn event -> send(test, {:notified, event}) end
        ],
        opts
      )

    Anthropic.messages(Fixture.request(), opts)
  end

  defp reply(status, body, headers \\ []) do
    test = self()

    Req.Test.stub(Anthropic, fn conn ->
      send(test, {:request, conn})
      conn = Enum.reduce(headers, conn, fn {k, v}, c -> Plug.Conn.put_resp_header(c, k, v) end)
      Req.Test.json(Plug.Conn.put_status(conn, status), body)
    end)
  end

  defp count_requests(n \\ 0) do
    receive do
      {:request, _} -> count_requests(n + 1)
    after
      0 -> n
    end
  end

  test "sends the documented headers and body, with the refusal fallback" do
    reply(200, Fixture.message())

    assert {:ok, %{"id" => "msg_fixture"}} = call()

    assert_received {:request, conn}
    assert conn.method == "POST"
    assert conn.request_path == "/v1/messages"
    assert Plug.Conn.get_req_header(conn, "x-api-key") == [@key]
    assert Plug.Conn.get_req_header(conn, "anthropic-version") == ["2026-10-21"]
    assert Plug.Conn.get_req_header(conn, "anthropic-beta") == ["server-side-fallback-2026-07-01"]
    {:ok, raw, _} = Plug.Conn.read_body(conn)
    body = Jason.decode!(raw)
    assert body["fallbacks"] == "default"
    assert body["model"] == "claude-opus-5-5"
    refute Map.has_key?(body, "temperature")
  end

  test "an empty COACH_MODEL falls back to the default model, a set one is sent" do
    reply(200, Fixture.message())
    previous = Application.get_env(:switchback, :coach_model)
    on_exit(fn -> Application.put_env(:switchback, :coach_model, previous) end)

    for {configured, sent} <- [{"", "claude-opus-5-5"}, {"  ", "claude-opus-5-5"}, {"m-x", "m-x"}] do
      Application.put_env(:switchback, :coach_model, configured)
      assert {:ok, _} = call()
      assert_received {:request, conn}
      {:ok, raw, _} = Plug.Conn.read_body(conn)
      assert Jason.decode!(raw)["model"] == sent
    end
  end

  defp sent_body do
    assert_received {:request, conn}
    {:ok, raw, _} = Plug.Conn.read_body(conn)
    Jason.decode!(raw)
  end

  def forward_usage(_event, measure, meta, test), do: send(test, {:usage, measure, meta})
  def forward_stop(_event, _measure, meta, test), do: send(test, {:telemetry, meta})

  defp capture_usage do
    id = {__MODULE__, make_ref()}
    test = self()

    :telemetry.attach(
      id,
      [:switchback, :coach, :usage],
      &__MODULE__.forward_usage/4,
      test
    )

    on_exit(fn -> :telemetry.detach(id) end)
  end

  test "the request asks for automatic caching at the top level" do
    reply(200, Fixture.message())
    assert {:ok, _} = call()
    assert sent_body()["cache_control"] == %{"type" => "ephemeral"}
  end

  test "a reply with usage emits one usage event with the four counts and the model that ran" do
    capture_usage()
    reply(200, %{Fixture.message() | "model" => "claude-fallback-x"})

    assert {:ok, _} = call()

    assert_received {:usage, measure, meta}

    assert measure == %{
             input_tokens: 120,
             output_tokens: 45,
             cache_read_input_tokens: 1800,
             cache_creation_input_tokens: 300
           }

    assert meta == %{model: "claude-fallback-x"}
    refute_received {:usage, _, _}
  end

  test "a missing or non-integer count is zero, and no model in the reply uses the request's" do
    capture_usage()
    message = Map.delete(Fixture.message(), "model")
    reply(200, %{message | "usage" => %{"input_tokens" => "7", "output_tokens" => 3}})

    assert {:ok, _} = call()

    assert_received {:usage, measure, %{model: "claude-opus-5-5"}}

    assert measure == %{
             input_tokens: 0,
             output_tokens: 3,
             cache_read_input_tokens: 0,
             cache_creation_input_tokens: 0
           }
  end

  test "a reply without usage still succeeds and emits no usage event" do
    capture_usage()
    reply(200, Map.delete(Fixture.message(), "usage"))

    assert {:ok, %{"id" => "msg_fixture"}} = call()
    refute_received {:usage, _, _}
  end

  test "a failed attempt emits no usage event" do
    capture_usage()
    reply(401, Fixture.error("authentication_error", "bad key"))

    assert {:error, _} = call()
    refute_received {:usage, _, _}
  end

  test "speed is sent only when COACH_SPEED is exactly fast" do
    reply(200, Fixture.message())
    previous = Application.get_env(:switchback, :coach_speed)
    on_exit(fn -> Application.put_env(:switchback, :coach_speed, previous) end)

    for {configured, sent} <-
          [{"fast", "fast"}, {" FAST ", "fast"}, {nil, nil}, {"", nil}, {"faster", nil}] do
      Application.put_env(:switchback, :coach_speed, configured)
      assert {:ok, _} = call()
      assert Map.get(sent_body(), "speed") == sent
    end
  end

  test "failure row 1: no key attempts no request" do
    reply(200, Fixture.message())

    assert {:error, %Error{kind: :no_key}} = call(api_key: nil)
    assert {:error, %Error{kind: :no_key}} = call(api_key: "")
    refute_received {:request, _}
  end

  for status <- [401, 403] do
    test "failure row 2: #{status} is an auth error and is not retried" do
      status = unquote(status)
      reply(status, Fixture.error("authentication_error", "invalid x-api-key"))

      assert {:error, %Error{kind: :auth, status: ^status}} = call()
      assert count_requests() == 1
      refute_received {:slept, _}
    end
  end

  for {status, kind} <- [{400, :bad_request}, {404, :not_found}, {413, :too_large}] do
    test "failure row 3: #{status} is not retried" do
      {status, kind} = {unquote(status), unquote(kind)}
      reply(status, Fixture.error("invalid_request_error", "nope"))

      assert {:error, %Error{kind: ^kind, status: ^status}} = call()
      assert count_requests() == 1
      refute_received {:slept, _}
    end
  end

  test "failure row 4: 429 honours a capped retry-after and notifies, then gives up" do
    reply(429, Fixture.error("rate_limit_error", "slow down"), [{"retry-after", "120"}])

    assert {:error, %Error{kind: :rate_limited, status: 429, retry_after: 120}} = call()
    assert count_requests() == 4
    assert_received {:slept, 30_000}
    assert_received {:notified, {:retrying, %Error{kind: :rate_limited}, 1, 30_000}}
    assert_received {:notified, {:retrying, _, 3, _}}
    refute_received {:notified, {:retrying, _, 4, _}}
  end

  test "failure row 4: a spend limit is not retried" do
    reply(429, Fixture.error("billing_error", "spend limit reached"))

    assert {:error, %Error{kind: :spend_limit}} = call()
    assert count_requests() == 1
  end

  for status <- [500, 503, 504, 529] do
    test "failure row 5: #{status} retries twice with backoff, then stops" do
      status = unquote(status)
      reply(status, Fixture.error("api_error", "down"))

      assert {:error, %Error{kind: :server, status: ^status}} = call()
      assert count_requests() == 3
      assert_received {:slept, 1_000}
      assert_received {:slept, 2_000}
      assert_received {:notified, {:retrying, _, 2, 2_000}}
    end
  end

  test "failure row 5: a retry that succeeds returns the message" do
    agent = start_supervised!({Agent, fn -> 0 end})

    Req.Test.stub(Anthropic, fn conn ->
      n = Agent.get_and_update(agent, &{&1, &1 + 1})

      if n == 0,
        do: Req.Test.json(Plug.Conn.put_status(conn, 500), Fixture.error("api_error", "x")),
        else: Req.Test.json(conn, Fixture.message())
    end)

    assert {:ok, %{"id" => "msg_fixture"}} = call()
    assert_received {:notified, {:retrying, _, 1, 1_000}}
  end

  for {reason, kind} <- [{:timeout, :timeout}, {:econnrefused, :connection}] do
    test "failure row 6: a #{reason} error retries once, then stops" do
      {reason, kind} = {unquote(reason), unquote(kind)}

      Req.Test.stub(Anthropic, fn conn ->
        send(self(), {:request, conn})
        Req.Test.transport_error(conn, reason)
      end)

      assert {:error, %Error{kind: ^kind}} = call()
      assert count_requests() == 2
      assert_received {:slept, 1_000}
    end
  end

  test "failure row 7: malformed and non-JSON 200 replies are failures" do
    Req.Test.stub(Anthropic, fn conn ->
      conn
      |> Plug.Conn.put_resp_content_type("application/json")
      |> Plug.Conn.send_resp(200, "{not json")
    end)

    assert {:error, %Error{kind: :malformed}} = call()

    Req.Test.stub(Anthropic, fn conn ->
      conn
      |> Plug.Conn.put_resp_content_type("text/html")
      |> Plug.Conn.send_resp(200, "<html>proxy</html>")
    end)

    assert {:error, %Error{kind: :malformed}} = call()

    reply(200, [1, 2, 3])
    assert {:error, %Error{kind: :malformed}} = call()
  end

  test "each attempt emits a telemetry span" do
    id = {__MODULE__, make_ref()}
    test = self()

    :telemetry.attach_many(
      id,
      [[:switchback, :coach, :request, :stop]],
      &__MODULE__.forward_stop/4,
      test
    )

    on_exit(fn -> :telemetry.detach(id) end)
    reply(500, Fixture.error("api_error", "x"))
    call()

    assert_received {:telemetry, %{attempt: 0, outcome: :server}}
    assert_received {:telemetry, %{attempt: 2, outcome: :server}}
  end

  test "the key never appears in logs or returned errors" do
    failures = [
      fn -> reply(401, Fixture.error("authentication_error", "bad key")) end,
      fn -> reply(429, Fixture.error("rate_limit_error", "slow"), [{"retry-after", "1"}]) end,
      fn -> reply(500, Fixture.error("api_error", "down")) end,
      fn -> Req.Test.stub(Anthropic, &Req.Test.transport_error(&1, :timeout)) end,
      fn -> reply(200, [1]) end
    ]

    previous = Logger.level()
    Logger.configure(level: :debug)
    on_exit(fn -> Logger.configure(level: previous) end)

    {results, log} =
      with_log([level: :debug], fn ->
        for setup <- failures do
          setup.()
          call()
        end
      end)

    refute log =~ @key
    assert log =~ "coach"
    refute inspect(results) =~ @key
    assert Enum.all?(results, &match?({:error, %Error{}}, &1))
  end
end
