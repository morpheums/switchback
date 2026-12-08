defmodule Switchback.Coach.Anthropic do
  @moduledoc """
  Req client for `POST /v1/messages` (design 6.3). Retries through `Coach.Retry`, never Req's own.

  Options: `:api_key` (default from app env), `:sleep` (1-arity, ms), `:notify` (1-arity, gets
  `{:retrying, error, retry_number, delay_ms}`), `:receive_timeout` (ms), `:remaining` (0-arity,
  ms left in the run, which caps each retry sleep and each attempt's timeout; a retry with no time
  left ends the call as `:deadline`).
  """

  alias Switchback.Coach.Error
  alias Switchback.Coach.Retry

  require Logger

  @url "https://api.anthropic.com/v1/messages"
  @version "2026-10-21"
  @fallback_beta "server-side-fallback-2026-07-01"
  @default_model "claude-opus-5-5"
  @default_timeout 120_000
  @min_timeout 1_000
  @max_detail 200

  @type result :: {:ok, map()} | {:error, Error.t()}

  @doc "Sends one Messages request with the configured model, retrying as `Coach.Retry` decides."
  @spec messages(map(), keyword()) :: result()
  def messages(body, opts \\ []) when is_map(body) do
    case api_key(opts) do
      nil -> {:error, Error.new(:no_key, message: "ANTHROPIC_API_KEY is not set.")}
      key -> attempt(prepare(body), key, opts, 0)
    end
  end

  defp api_key(opts) do
    case Keyword.get_lazy(opts, :api_key, fn ->
           Application.get_env(:switchback, :anthropic_api_key)
         end) do
      key when key in [nil, ""] -> if demo_active?(), do: "demo-stand-in"
      key -> key
    end
  end

  @doc "True when dev config says a demo switch will answer, so no real key is needed."
  @spec demo_active?() :: boolean()
  def demo_active? do
    case Application.get_env(:switchback, :coach_demo_active) do
      {module, function} -> apply(module, function, [])
      nil -> false
    end
  end

  defp prepare(body) do
    body
    |> Map.put_new("model", model())
    |> Map.put("fallbacks", "default")
    |> Map.put("cache_control", %{"type" => "ephemeral"})
    |> put_speed()
  end

  defp put_speed(body) do
    case Application.get_env(:switchback, :coach_speed) do
      speed when is_binary(speed) ->
        if speed |> String.trim() |> String.downcase() == "fast",
          do: Map.put(body, "speed", "fast"),
          else: body

      _ ->
        body
    end
  end

  @doc "The configured model name; an empty or blank COACH_MODEL counts as unset."
  @spec model() :: String.t()
  def model do
    case Application.get_env(:switchback, :coach_model) do
      name when is_binary(name) -> if String.trim(name) == "", do: @default_model, else: name
      _ -> @default_model
    end
  end

  defp attempt(body, key, opts, n) do
    result = traced(body, key, opts, n)

    with {:error, error} <- result,
         {:retry, delay} <- Retry.decide(error, n),
         true <- time_left?(opts) do
      :telemetry.execute(
        [:switchback, :coach, :retry],
        %{count: 1, delay_ms: delay},
        %{kind: error.kind, attempt: n + 1}
      )

      notify(opts, {:retrying, error, n + 1, delay})
      sleep(opts, bounded(delay, opts))
      if time_left?(opts), do: attempt(body, key, opts, n + 1), else: out_of_time()
    else
      false -> out_of_time()
      _ -> result
    end
  end

  defp out_of_time, do: {:error, Error.new(:deadline, message: "The coach ran out of time.")}

  defp time_left?(opts) do
    case Keyword.get(opts, :remaining) do
      fun when is_function(fun, 0) -> fun.() > 0
      _ -> true
    end
  end

  defp bounded(delay, opts) do
    case Keyword.get(opts, :remaining) do
      fun when is_function(fun, 0) -> delay |> min(fun.()) |> max(0)
      _ -> delay
    end
  end

  defp receive_timeout(opts) do
    configured = Keyword.get(opts, :receive_timeout, @default_timeout)

    case Keyword.get(opts, :remaining) do
      fun when is_function(fun, 0) -> min(configured, max(fun.(), @min_timeout))
      _ -> configured
    end
  end

  defp traced(body, key, opts, n) do
    :telemetry.span([:switchback, :coach, :request], %{attempt: n}, fn ->
      result = request(body, key, opts, n)
      {result, %{attempt: n, outcome: outcome(result)}}
    end)
  end

  defp outcome({:ok, _}), do: :ok
  defp outcome({:error, %Error{kind: kind}}), do: kind

  defp request(body, key, opts, n) do
    result =
      [
        url: @url,
        json: body,
        retry: false,
        receive_timeout: receive_timeout(opts),
        headers: [
          {"x-api-key", key},
          {"anthropic-version", @version},
          {"anthropic-beta", @fallback_beta}
        ]
      ]
      |> Keyword.merge(Application.get_env(:switchback, __MODULE__, [])[:req_options] || [])
      |> Req.new()
      |> Req.post()
      |> handle()

    emit_usage(result, body)

    with {:error, error} <- result do
      Logger.warning("coach request failed: kind=#{error.kind} status=#{inspect(error.status)}")

      :telemetry.execute([:switchback, :coach, :failure], %{count: 1}, %{
        kind: error.kind,
        attempt: n,
        status: error.status
      })
    end

    result
  end

  defp emit_usage({:ok, %{"usage" => usage} = reply}, body) when is_map(usage) do
    count = fn field -> if is_integer(usage[field]), do: usage[field], else: 0 end

    :telemetry.execute(
      [:switchback, :coach, :usage],
      %{
        input_tokens: count.("input_tokens"),
        output_tokens: count.("output_tokens"),
        cache_read_input_tokens: count.("cache_read_input_tokens"),
        cache_creation_input_tokens: count.("cache_creation_input_tokens")
      },
      %{model: reply["model"] || body["model"]}
    )
  end

  defp emit_usage(_result, _body), do: :ok

  defp handle({:ok, %Req.Response{status: 200, body: body}}) when is_map(body), do: {:ok, body}

  defp handle({:ok, %Req.Response{status: 200}}),
    do: {:error, Error.new(:malformed, status: 200, message: "The reply was not a JSON object.")}

  defp handle({:ok, %Req.Response{status: status} = response}),
    do: {:error, http_error(status, response)}

  defp handle({:error, %Req.TransportError{reason: :timeout}}),
    do: {:error, Error.new(:timeout, message: "The request timed out.")}

  defp handle({:error, %Jason.DecodeError{}}),
    do: {:error, Error.new(:malformed, status: 200, message: "The reply was not valid JSON.")}

  defp handle({:error, _other}),
    do: {:error, Error.new(:connection, message: "The connection failed.")}

  defp http_error(status, response) do
    {kind, message} =
      case status do
        s when s in [401, 403] -> {:auth, "The API key was rejected."}
        404 -> {:not_found, "The model or endpoint was not found."}
        413 -> {:too_large, "The request was too large."}
        429 -> rate_limit(response)
        s when s >= 500 -> {:server, "The API had a server error."}
        _ -> {:bad_request, "The request was rejected as invalid."}
      end

    Error.new(kind,
      status: status,
      retry_after: retry_after(response),
      message: message,
      detail: if(kind == :bad_request, do: api_reason(response))
    )
  end

  defp api_reason(%Req.Response{body: %{"error" => %{"message" => text}}}) when is_binary(text) do
    case text |> String.trim() |> String.slice(0, @max_detail) |> String.trim_trailing() do
      "" -> nil
      reason -> reason
    end
  end

  defp api_reason(_response), do: nil

  # The monthly spend cap is a 429 rate_limit_error told apart only by this code (API errors page).
  defp rate_limit(%Req.Response{
         body: %{"error" => %{"details" => %{"error_code" => "enforced_spend_limit_reached"}}}
       }),
       do: {:spend_limit, "The spend limit was reached."}

  defp rate_limit(_response), do: {:rate_limited, "The API rate limit was hit."}

  defp retry_after(response) do
    with [value | _] <- Req.Response.get_header(response, "retry-after"),
         {seconds, ""} when seconds >= 0 <- Integer.parse(value) do
      seconds
    else
      _ -> nil
    end
  end

  defp notify(opts, event), do: if(fun = opts[:notify], do: fun.(event))

  defp sleep(opts, ms), do: Keyword.get(opts, :sleep, &Process.sleep/1).(ms)
end
