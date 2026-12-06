defmodule Switchback.Coach.DemoTest do
  use ExUnit.Case, async: false

  @moduletag :capture_log

  alias Switchback.Coach.Anthropic
  alias Switchback.Coach.Demo
  alias Switchback.Coach.Error
  alias Switchback.Fixtures.Anthropic, as: Fixture

  @key "test-key-not-real"

  setup do
    original = Application.get_env(:switchback, Anthropic)
    options = Keyword.put(original[:req_options], :plugins, [Demo])
    Application.put_env(:switchback, Anthropic, Keyword.put(original, :req_options, options))

    on_exit(fn ->
      Demo.reset()
      Application.put_env(:switchback, Anthropic, original)
    end)
  end

  defp call do
    Anthropic.messages(Fixture.request(), api_key: @key, sleep: fn _ -> :ok end)
  end

  defp stub_real_api(test) do
    Req.Test.stub(Anthropic, fn conn ->
      send(test, :reached_stub)
      Req.Test.json(conn, Fixture.message())
    end)
  end

  for {fault, kind, status} <- [
        {:timeout, :timeout, nil},
        {:server_error, :server, 500},
        {:rate_limited, :rate_limited, 429},
        {:garbage, :malformed, 200},
        {:bad_key, :auth, 401}
      ] do
    test "fault #{fault} makes the client return #{kind}" do
      stub_real_api(self())
      Demo.set_fault(unquote(fault))

      assert {:error, %Error{kind: unquote(kind), status: unquote(status)}} = call()
      refute_received :reached_stub
    end
  end

  test "with no fault the request goes through untouched" do
    stub_real_api(self())

    assert {:ok, %{"id" => "msg_fixture"}} = call()
    assert_received :reached_stub
  end

  test "the scripted stand-in answers without reaching the API and says it is scripted" do
    stub_real_api(self())
    Demo.set_scripted(true)

    assert {:ok, %{"content" => [%{"text" => text}], "stop_reason" => "end_turn"}} = call()
    assert text =~ Demo.scripted_label()
    refute_received :reached_stub
  end

  test "a fault wins over the scripted stand-in, so failures can be shown" do
    Demo.set_scripted(true)
    Demo.set_fault(:server_error)

    assert {:error, %Error{kind: :server}} = call()
  end

  test "clearing the fault returns :ok whether or not one was set, and requests go through" do
    assert :ok = Demo.set_fault(nil)
    Demo.set_fault(:garbage)
    assert :ok = Demo.set_fault(nil)
    assert Demo.fault() == nil

    stub_real_api(self())
    assert {:ok, _} = call()
    assert_received :reached_stub
  end

  test "the demo page is not routed, and test and prod config do not attach the fault plugin" do
    assert Phoenix.Router.route_info(SwitchbackWeb.Router, "GET", "/dev/demo", "") == :error

    for env <- [:test, :prod] do
      config = Config.Reader.read!("config/config.exs", env: env)
      options = get_in(config, [:switchback, Anthropic, :req_options]) || []
      refute Keyword.has_key?(options, :plugins)
    end
  end
end
