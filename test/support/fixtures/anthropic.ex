defmodule Switchback.Fixtures.Anthropic do
  @moduledoc "Hand-written, key-free Messages API bodies. Replace with the recorded ones after the live check."

  def request do
    %{
      "max_tokens" => 1024,
      "messages" => [%{"role" => "user", "content" => "Hello"}]
    }
  end

  def message do
    %{
      "id" => "msg_fixture",
      "type" => "message",
      "role" => "assistant",
      "model" => "claude-opus-5-5",
      "content" => [%{"type" => "text", "text" => "Hi there."}],
      "stop_reason" => "end_turn"
    }
  end

  def error(type, message),
    do: %{"type" => "error", "error" => %{"type" => type, "message" => message}}
end
