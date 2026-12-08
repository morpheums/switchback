defmodule Mix.Tasks.Switchback.Smoke do
  @shortdoc "One live tool round trip; writes key-free fixtures and prints latency"

  @moduledoc """
  Makes one tool round trip against the real Messages API and saves the request and response
  bodies, with no headers and no key, as test fixtures.

      ANTHROPIC_API_KEY=... mix switchback.smoke [--dir PATH]

  The key comes from the environment through `config/runtime.exs`, like the app. A second call
  with a deliberately invalid key records the 401. Review the files before committing them.
  """

  use Mix.Task

  alias Switchback.Coach.Anthropic
  alias Switchback.Coach.Error

  @default_dir "test/support/fixtures/anthropic/live"
  @invalid_key "sk-invalid-for-smoke-test"
  @default_model "claude-opus-5-5"

  @impl Mix.Task
  def run(args) do
    Mix.Task.run("app.start")
    {opts, _, _} = OptionParser.parse(args, strict: [dir: :string])
    dir = Keyword.get(opts, :dir, @default_dir)
    key = fetch_key!()

    first = request([user("Call the smoke_echo tool with the text ping, then say done.")])
    tool_use = record!(dir, "tool_use", first, call(first, key))

    assistant = %{"role" => "assistant", "content" => tool_use["content"]}
    second = request([hd(first["messages"]), assistant, tool_result(tool_use)])
    record!(dir, "success", second, call(second, key))

    record_rejection(dir, first)
    Mix.shell().info("Fixtures written to #{dir}. Check them for anything private.")
  end

  defp fetch_key! do
    case Application.get_env(:switchback, :anthropic_api_key) do
      key when key in [nil, ""] ->
        Mix.raise("ANTHROPIC_API_KEY is not set. Export it in your own terminal, then rerun.")

      key ->
        key
    end
  end

  defp request(messages) do
    %{
      "model" => Application.get_env(:switchback, :coach_model) || @default_model,
      "max_tokens" => 4_000,
      "output_config" => %{"effort" => "low"},
      "tools" => [echo_tool()],
      "tool_choice" => %{"type" => "auto"},
      "messages" => messages
    }
  end

  defp echo_tool do
    %{
      "name" => "smoke_echo",
      "description" => "Echo the given text back.",
      "strict" => true,
      "input_schema" => %{
        "type" => "object",
        "properties" => %{"text" => %{"type" => "string"}},
        "required" => ["text"],
        "additionalProperties" => false
      }
    }
  end

  defp user(text), do: %{"role" => "user", "content" => text}

  defp tool_result(%{"content" => content}) do
    results =
      for %{"type" => "tool_use", "id" => id, "input" => input} <- content do
        %{"type" => "tool_result", "tool_use_id" => id, "content" => inspect(input["text"])}
      end

    %{"role" => "user", "content" => results}
  end

  defp call(body, key) do
    started = System.monotonic_time(:millisecond)
    result = Anthropic.messages(body, api_key: key, sleep: fn _ -> :ok end)
    {result, System.monotonic_time(:millisecond) - started}
  end

  defp record!(dir, name, request, {{:ok, response}, ms}) do
    Mix.shell().info("#{name} latency: #{ms} ms")
    write!(dir, name, request, response)
    response
  end

  defp record!(dir, name, request, {{:error, %Error{} = error}, ms}) do
    Mix.shell().info("#{name} latency: #{ms} ms")
    write!(dir, "#{name}_error", request, error_body(error))
    Mix.raise("The #{name} call failed with #{error.kind}. The error body was saved.")
  end

  defp record_rejection(dir, request) do
    {result, ms} = call(request, @invalid_key)
    Mix.shell().info("401 latency: #{ms} ms")

    case result do
      {:error, %Error{} = error} -> write!(dir, "401", request, error_body(error))
      {:ok, _} -> Mix.shell().info("The invalid key was accepted, so no 401 was saved.")
    end
  end

  defp error_body(%Error{kind: kind, status: status, message: message}),
    do: %{"status" => status, "kind" => Atom.to_string(kind), "message" => message}

  defp write!(dir, name, request, response) do
    key = Application.get_env(:switchback, :anthropic_api_key)
    files = [{"#{name}.request.json", request}, {"#{name}.response.json", response}]
    encoded = for {file, body} <- files, do: {file, Jason.encode!(body, pretty: true)}

    if Enum.any?(encoded, fn {_, json} -> String.contains?(json, key) end),
      do: Mix.raise("A #{name} body contained the API key, so nothing was written for it.")

    File.mkdir_p!(dir)
    for {file, json} <- encoded, do: File.write!(Path.join(dir, file), json <> "\n")
  end
end
