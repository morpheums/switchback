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
      "stop_reason" => "end_turn",
      "usage" => %{
        "input_tokens" => 120,
        "output_tokens" => 45,
        "cache_read_input_tokens" => 1800,
        "cache_creation_input_tokens" => 300,
        "cache_creation" => %{
          "ephemeral_5m_input_tokens" => 300,
          "ephemeral_1h_input_tokens" => 0
        },
        "speed" => "standard"
      }
    }
  end

  def text(text, stop_reason \\ "end_turn"),
    do: %{
      message()
      | "content" => [%{"type" => "text", "text" => text}],
        "stop_reason" => stop_reason
    }

  def tool_use(calls, extra \\ []) do
    blocks =
      for {{name, input}, n} <- Enum.with_index(calls, 1) do
        %{"type" => "tool_use", "id" => "toolu_#{n}", "name" => name, "input" => input}
      end

    %{message() | "content" => extra ++ blocks, "stop_reason" => "tool_use"}
  end

  def thinking, do: %{"type" => "thinking", "thinking" => "Plan.", "signature" => "sig-fixture"}

  def refusal(calls), do: %{tool_use(calls) | "stop_reason" => "refusal"}

  def max_tokens(calls), do: %{tool_use(calls) | "stop_reason" => "max_tokens"}

  def error(type, message),
    do: %{"type" => "error", "error" => %{"type" => type, "message" => message}}

  @doc "The monthly spend cap's 429 as the API errors page documents it: no `retry-after`."
  def spend_limit do
    %{
      "type" => "error",
      "error" => %{
        "type" => "rate_limit_error",
        "message" => "You have reached your API usage limits: ...",
        "details" => %{"error_code" => "enforced_spend_limit_reached"}
      },
      "request_id" => "req_fixture"
    }
  end
end
