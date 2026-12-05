defmodule Mix.Tasks.Switchback.SmokeTest do
  use ExUnit.Case, async: false

  alias Mix.Tasks.Switchback.Smoke
  alias Switchback.Fixtures.Anthropic, as: Fixture

  @fake_key "sk-fake-smoke-test-value"

  setup do
    dir = Path.join(System.tmp_dir!(), "smoke-#{System.unique_integer([:positive])}")
    previous = Application.get_env(:switchback, :anthropic_api_key)
    Application.put_env(:switchback, :anthropic_api_key, @fake_key)
    Mix.shell(Mix.Shell.Process)

    on_exit(fn ->
      Mix.shell(Mix.Shell.IO)
      Application.put_env(:switchback, :anthropic_api_key, previous)
      File.rm_rf!(dir)
    end)

    {:ok, dir: dir}
  end

  defp stub_api do
    test = self()

    Req.Test.stub(Switchback.Coach.Anthropic, fn conn ->
      {:ok, raw, conn} = Plug.Conn.read_body(conn)
      body = Jason.decode!(raw)
      [key] = Plug.Conn.get_req_header(conn, "x-api-key")
      send(test, {:called, key, body})

      cond do
        key != @fake_key ->
          conn
          |> Plug.Conn.put_status(401)
          |> Req.Test.json(Fixture.error("authentication_error", "invalid x-api-key"))

        Enum.any?(body["messages"], &(&1["role"] == "user" and is_list(&1["content"]))) ->
          Req.Test.json(conn, Fixture.text("Done."))

        true ->
          Req.Test.json(conn, Fixture.tool_use([{"smoke_echo", %{"text" => "ping"}}]))
      end
    end)
  end

  test "writes key-free fixtures for tool use, success and 401", %{dir: dir} do
    stub_api()
    Smoke.run(["--dir", dir])

    files = dir |> File.ls!() |> Enum.sort()

    assert files == [
             "401.request.json",
             "401.response.json",
             "success.request.json",
             "success.response.json",
             "tool_use.request.json",
             "tool_use.response.json"
           ]

    for file <- files, do: refute(File.read!(Path.join(dir, file)) =~ @fake_key)
    assert dir |> Path.join("401.response.json") |> File.read!() =~ "auth"
  end

  test "request fixtures hold no headers", %{dir: dir} do
    stub_api()
    Smoke.run(["--dir", dir])

    for file <- Path.wildcard(Path.join(dir, "*.request.json")) do
      decoded = file |> File.read!() |> Jason.decode!()
      refute Map.has_key?(decoded, "headers")
      assert Map.has_key?(decoded, "messages")
    end
  end

  test "the 401 call uses a key the task builds, not the configured one", %{dir: dir} do
    stub_api()
    Smoke.run(["--dir", dir])

    assert_received {:called, "sk-invalid-for-smoke-test", _}
    assert_received {:called, @fake_key, _}
  end

  test "prints the latency and never the key", %{dir: dir} do
    stub_api()
    Smoke.run(["--dir", dir])

    assert_received {:mix_shell, :info, [line]}
    assert line =~ ~r/latency: \d+ ms/

    {:messages, messages} = Process.info(self(), :messages)
    printed = for {:mix_shell, _, _} = message <- messages, do: message
    refute inspect(printed) =~ @fake_key
  end

  test "refuses without a key and says how to set one", %{dir: dir} do
    Application.put_env(:switchback, :anthropic_api_key, nil)

    error = assert_raise Mix.Error, fn -> Smoke.run(["--dir", dir]) end
    assert error.message =~ "ANTHROPIC_API_KEY"
    refute File.exists?(dir)
  end

  test "refuses to write a fixture that contains the key", %{dir: dir} do
    Req.Test.stub(Switchback.Coach.Anthropic, fn conn ->
      Req.Test.json(conn, Fixture.text("echo #{@fake_key}"))
    end)

    error = assert_raise Mix.Error, fn -> Smoke.run(["--dir", dir]) end
    refute error.message =~ @fake_key
    refute File.exists?(Path.join(dir, "success.response.json"))
  end
end
