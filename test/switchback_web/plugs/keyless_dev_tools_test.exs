defmodule SwitchbackWeb.Plugs.KeylessDevToolsTest do
  use ExUnit.Case, async: false

  import Plug.Test

  alias SwitchbackWeb.Plugs.KeylessDevTools

  setup do
    previous = Application.get_env(:switchback, :anthropic_api_key)
    on_exit(fn -> Application.put_env(:switchback, :anthropic_api_key, previous) end)
  end

  defp call(path), do: KeylessDevTools.call(conn(:post, path), KeylessDevTools.init([]))

  test "refuses Tidewave requests when an API key is configured" do
    Application.put_env(:switchback, :anthropic_api_key, "configured")

    conn = call("/tidewave/mcp")

    assert conn.halted
    assert conn.status == 403
    assert conn.resp_body =~ "ANTHROPIC_API_KEY"
  end

  test "lets Tidewave requests through when no API key is configured" do
    for absent <- [nil, ""] do
      Application.put_env(:switchback, :anthropic_api_key, absent)

      refute call("/tidewave/mcp").halted
    end
  end

  test "never touches other paths on a keyed server" do
    Application.put_env(:switchback, :anthropic_api_key, "configured")

    refute call("/").halted
  end
end
