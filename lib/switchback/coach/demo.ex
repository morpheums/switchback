if Mix.env() in [:dev, :test] do
  defmodule Switchback.Coach.Demo do
    @moduledoc """
    Dev-only demo controls (design 5.7, 8): a fault switch and a scripted stand-in for the LLM.

    A Req plugin, attached only by `config/dev.exs`, short-circuits the request inside Req, so
    `Coach.Anthropic` runs its real error handling. The scripted reply never touches the network.
    """

    @fault_key {__MODULE__, :fault}
    @scripted_key {__MODULE__, :scripted}
    @label "Scripted stand-in, not the real coach."

    @type fault :: :timeout | :server_error | :rate_limited | :garbage | :bad_key

    @doc "The faults the switch can inject."
    @spec faults() :: [fault()]
    def faults, do: [:timeout, :server_error, :rate_limited, :garbage, :bad_key]

    @doc "The fault switched on, or nil."
    @spec fault() :: fault() | nil
    def fault, do: :persistent_term.get(@fault_key, nil)

    @doc "Switches a fault on, or off with nil."
    @spec set_fault(fault() | nil) :: :ok
    def set_fault(nil) do
      _ = :persistent_term.erase(@fault_key)
      :ok
    end

    def set_fault(fault)
        when fault in [:timeout, :server_error, :rate_limited, :garbage, :bad_key],
        do: :persistent_term.put(@fault_key, fault)

    @doc "True when the scripted stand-in answers instead of the API."
    @spec scripted?() :: boolean()
    def scripted?, do: :persistent_term.get(@scripted_key, false)

    @doc "Turns the scripted stand-in on or off."
    @spec set_scripted(boolean()) :: :ok
    def set_scripted(on?) when is_boolean(on?), do: :persistent_term.put(@scripted_key, on?)

    @doc "Prefix every scripted reply carries, so it is never mistaken for the real coach."
    @spec scripted_label() :: String.t()
    def scripted_label, do: @label

    @doc "Clears the fault and turns the stand-in off."
    @spec reset() :: :ok
    def reset do
      set_fault(nil)
      set_scripted(false)
    end

    @doc "True when a fault is set or the stand-in is on, so a request needs no real key."
    @spec active?() :: boolean()
    def active?, do: fault() != nil or scripted?()

    @doc "Req plugin entry point."
    @spec attach(Req.Request.t()) :: Req.Request.t()
    def attach(request), do: Req.Request.prepend_request_steps(request, switchback_demo: &step/1)

    defp step(request) do
      case {fault(), scripted?()} do
        {nil, false} -> request
        {nil, true} -> {request, scripted_response()}
        {fault, _} -> {request, fault_result(fault)}
      end
    end

    defp fault_result(:timeout), do: %Req.TransportError{reason: :timeout}
    defp fault_result(:server_error), do: json(500, error("api_error", "Injected 500."))

    defp fault_result(:rate_limited),
      do: 429 |> json(error("rate_limit_error", "Injected 429.")) |> retry_after("1")

    defp fault_result(:garbage), do: %Req.Response{status: 200, body: "<<not json>>"}
    defp fault_result(:bad_key), do: json(401, error("authentication_error", "Injected 401."))

    defp retry_after(response, seconds),
      do: Req.Response.put_header(response, "retry-after", seconds)

    defp error(type, message),
      do: %{"type" => "error", "error" => %{"type" => type, "message" => message}}

    defp json(status, body), do: %Req.Response{status: status, body: body}

    defp scripted_response do
      text = "#{@label} Start with the Elixir process model, then OTP supervision."

      json(200, %{
        "id" => "msg_scripted",
        "type" => "message",
        "role" => "assistant",
        "model" => "scripted",
        "content" => [%{"type" => "text", "text" => text}],
        "stop_reason" => "end_turn"
      })
    end
  end
end
