if Mix.env() == :dev do
  defmodule SwitchbackWeb.DemoLive do
    @moduledoc "Dev-only demo controls (design 5.7, 8): the fault switch and the scripted stand-in."
    use SwitchbackWeb, :live_view

    alias Switchback.Clock
    alias Switchback.Coach.Anthropic
    alias Switchback.Coach.Demo

    @labels [
      timeout: "Timeout",
      server_error: "500 server error",
      rate_limited: "429 rate limit",
      garbage: "Garbage reply",
      bad_key: "Bad key (401)"
    ]
    @fake_key "scripted-stand-in-not-a-key"

    @impl true
    def mount(_params, _session, socket) do
      {:ok,
       socket
       |> assign(
         page_title: "Demo controls",
         labels: @labels,
         outcome: nil,
         sending?: false,
         clock_off?: not Clock.enabled?()
       )
       |> sync(), layout: false}
    end

    @impl true
    def handle_event("fault", %{"fault" => ""}, socket), do: {:noreply, set_fault(socket, nil)}

    def handle_event("fault", %{"fault" => fault}, socket) do
      case Enum.find(Demo.faults(), &(Atom.to_string(&1) == fault)) do
        nil -> {:noreply, socket}
        fault -> {:noreply, set_fault(socket, fault)}
      end
    end

    def handle_event("scripted", _params, socket) do
      Demo.set_scripted(not Demo.scripted?())
      {:noreply, sync(socket)}
    end

    def handle_event("clock", %{"days" => days}, socket) do
      result =
        case Integer.parse(days) do
          {days, ""} when days >= 0 -> Clock.set_offset(days)
          _ -> :ok
        end

      {:noreply, socket |> sync() |> assign(clock_off?: result == {:error, :disabled})}
    end

    def handle_event("send", _params, socket) do
      scripted? = Demo.scripted?()

      {:noreply,
       socket
       |> assign(sending?: true, outcome: nil)
       |> start_async(:send, fn -> send_test(scripted?) end,
         supervisor: Switchback.TaskSupervisor
       )}
    end

    @impl true
    def handle_async(:send, {:ok, outcome}, socket),
      do: {:noreply, assign(socket, sending?: false, outcome: outcome)}

    def handle_async(:send, {:exit, _reason}, socket),
      do: {:noreply, assign(socket, sending?: false, outcome: {:error, :crashed})}

    defp set_fault(socket, fault) do
      Demo.set_fault(fault)
      sync(socket)
    end

    defp sync(socket),
      do: assign(socket, fault: Demo.fault(), scripted?: Demo.scripted?(), offset: Clock.offset())

    # The fake key only lets a scripted request past the no-key check; the stand-in never calls out.
    defp send_test(scripted?) do
      opts = if scripted?, do: [api_key: @fake_key], else: []
      body = %{"max_tokens" => 64, "messages" => [%{"role" => "user", "content" => "Hello"}]}

      case Anthropic.messages(body, opts) do
        {:ok, %{"content" => [%{"text" => text} | _]}} -> {:ok, text}
        {:ok, _other} -> {:ok, "(no text)"}
        {:error, error} -> {:error, error.kind}
      end
    end

    @impl true
    def render(assigns) do
      ~H"""
      <Layouts.app flash={@flash} coach={false} head={false} hero="demo controls">
        <main id="main" class="mx-auto flex max-w-2xl flex-col gap-6 py-10">
          <h1 class="text-title font-heavy">Demo controls</h1>
          <p class="text-sm">
            Development only. A fault is injected inside the HTTP client, so the real error handling runs.
          </p>

          <section aria-labelledby="fault-heading" class="flex flex-col gap-2">
            <h2 id="fault-heading" class="font-semibold">Fault switch</h2>
            <div id="fault-switch" class="grid grid-cols-[1fr_auto] gap-y-1">
              <button
                id="fault-none"
                type="button"
                phx-click="fault"
                phx-value-fault=""
                aria-pressed={to_string(@fault == nil)}
                class="contents"
              >
                <span class="py-1">No fault</span>
                <span class="py-1 text-right tabular-nums">{if @fault == nil, do: "on", else: ""}</span>
              </button>
              <button
                :for={{fault, label} <- @labels}
                id={"fault-#{fault}"}
                type="button"
                phx-click="fault"
                phx-value-fault={fault}
                aria-pressed={to_string(@fault == fault)}
                class="contents"
              >
                <span class="py-1">{label}</span>
                <span class="py-1 text-right tabular-nums">{if @fault == fault, do: "on", else: ""}</span>
              </button>
            </div>
          </section>

          <section aria-labelledby="scripted-heading" class="flex flex-col gap-2">
            <h2 id="scripted-heading" class="font-semibold">Scripted stand-in</h2>
            <button
              id="scripted-toggle"
              type="button"
              phx-click="scripted"
              aria-pressed={to_string(@scripted?)}
              class="w-fit rounded border px-3 py-1"
            >
              {if @scripted?, do: "Scripted reply: on", else: "Scripted reply: off"}
            </button>
          </section>

          <section aria-labelledby="clock-heading" class="flex flex-col gap-2">
            <h2 id="clock-heading" class="font-semibold">Demo clock</h2>
            <p id="clock-today" class="text-sm tabular-nums">
              Today is {Clock.today()}, {@offset} days ahead.
            </p>
            <p :if={@clock_off?} id="clock-off" role="alert" class="text-sm">
              The demo clock is switched off in this environment, so the date cannot move.
            </p>
            <div class="flex flex-wrap gap-2">
              <button
                :for={days <- [@offset + 1, @offset + 2, 0]}
                id={"clock-#{days}"}
                type="button"
                phx-click="clock"
                phx-value-days={days}
                class="rounded border px-3 py-1"
              >
                {if days == 0, do: "Reset", else: "#{days} ahead"}
              </button>
            </div>
          </section>

          <section aria-labelledby="send-heading" class="flex flex-col gap-2">
            <h2 id="send-heading" class="font-semibold">Try it</h2>
            <button
              id="send-test"
              type="button"
              phx-click="send"
              disabled={@sending?}
              class="w-fit rounded bg-shell px-3 py-1 text-on-shell"
            >
              Send a test message
            </button>
            <p :if={not @scripted?} id="real-key-note" class="text-sm">
              Scripted reply is off: this sends a real request with the configured key.
            </p>
            <p id="outcome" role="status">
              <%= case @outcome do %>
                <% {:ok, text} -> %>
                  {text}
                <% {:error, kind} -> %>
                  Error kind: {kind}
                <% nil -> %>
              <% end %>
            </p>
          </section>
        </main>
      </Layouts.app>
      """
    end
  end
end
