defmodule SwitchbackWeb.CoachLive do
  @moduledoc """
  The coach panel. Rendered sticky from `Layouts.app`, so it keeps its process
  and any running task while the person moves between pages. A page change shows a divider
  with that page's starters, and every message sent goes with a line naming the page and today.
  """
  use SwitchbackWeb, :live_view

  alias Switchback.Clock
  alias Switchback.Coach
  alias Switchback.Coach.Error
  alias Switchback.Coach.Retry
  alias Switchback.Coach.SkipCheck
  alias Switchback.Coach.Walkthrough
  alias SwitchbackWeb.CoachComponents
  alias SwitchbackWeb.CoachPage
  alias SwitchbackWeb.LearnerAuth

  @impl true
  def mount(_params, session, socket) do
    # The sticky child mounts outside the page's on_mount, so it reads the scope itself.
    {:cont, socket} = LearnerAuth.on_mount(:mount_scope, %{}, session, socket)

    if connected?(socket) do
      CoachPage.subscribe(transport_pid(socket))
      Walkthrough.subscribe(transport_pid(socket))
      SkipCheck.subscribe(transport_pid(socket))
    end

    socket =
      socket
      |> assign(
        status: Coach.status(),
        failed: nil,
        history: [],
        run_ref: nil,
        turn: nil,
        turn_count: 0,
        focus: 0,
        page: CoachPage.from_session(session),
        divider: nil,
        levels_note: nil,
        form: to_form(%{"message" => ""})
      )
      |> stream(:log, [])

    # A sticky LiveView must not render the layout that renders it.
    {:ok, socket, layout: false}
  end

  @impl true
  def handle_event("send", %{"message" => text}, socket) do
    text = String.trim(text)

    if text != "" and can_send?(socket) do
      {:noreply, begin_turn(socket, text, replied: true)}
    else
      {:noreply, socket}
    end
  end

  def handle_event("reply", %{"text" => text, "turn" => id}, socket) do
    if can_send?(socket) and match?(%{id: ^id}, socket.assigns.turn) do
      turn = %{socket.assigns.turn | chosen: text}
      {:noreply, socket |> assign(turn: turn) |> begin_turn(text, replied: true)}
    else
      {:noreply, socket}
    end
  end

  # A reply button without a text or turn id (a hand-built event) is ignored.
  def handle_event("reply", _params, socket), do: {:noreply, socket}

  def handle_event("starter", %{"text" => text}, %{assigns: %{divider: page}} = socket)
      when page != nil do
    if can_send?(socket) and text in CoachPage.starters(page) do
      {:noreply, begin_turn(socket, text)}
    else
      {:noreply, socket}
    end
  end

  def handle_event("starter", _params, socket), do: {:noreply, socket}

  def handle_event("retry", _params, %{assigns: %{turn: %{error: error} = turn}} = socket)
      when error != nil do
    if socket.assigns.run_ref == nil and socket.assigns.status in [:ready, :rejected] do
      {:noreply,
       run(socket, %{turn | error: nil, text: nil, replies: [], code: [], working: true})}
    else
      {:noreply, socket}
    end
  end

  def handle_event("retry", _params, socket), do: {:noreply, socket}

  def handle_event("stop", _params, %{assigns: %{run_ref: ref}} = socket) when ref != nil do
    turn = fail_turn(socket.assigns.turn, :stopped)

    socket =
      socket
      |> cancel_async(:run, {:shutdown, :cancel})
      |> assign(run_ref: nil, status: :ready, failed: nil, focus: socket.assigns.focus + 1)
      |> put_turn(turn)

    {:noreply, socket}
  end

  def handle_event("stop", _params, socket), do: {:noreply, socket}

  @impl true
  def handle_info({:coach_progress, ref, event}, %{assigns: %{run_ref: ref}} = socket) do
    {:noreply, progress(socket, event)}
  end

  def handle_info({:coach_progress, _stale, _event}, socket), do: {:noreply, socket}

  def handle_info(:check_levels, socket) do
    {:noreply, check_levels(socket)}
  end

  def handle_info(:check_skips, socket), do: {:noreply, check_skips(socket)}

  def handle_info(:coach_run_ended, socket), do: {:noreply, socket}

  def handle_info({:coach_page, page}, socket) do
    if page != socket.assigns.page and CoachPage.known?(page) do
      {:noreply, assign(socket, page: page, divider: page)}
    else
      {:noreply, socket}
    end
  end

  @impl true
  def handle_async(:run, _result, %{assigns: %{run_ref: nil}} = socket), do: {:noreply, socket}

  def handle_async(:run, {:ok, {:ok, result}}, socket) do
    turn = %{
      socket.assigns.turn
      | working: false,
        error: nil,
        text: result.text,
        replies: result.replies,
        code: result.code
    }

    {:noreply,
     socket
     |> assign(history: result.history, run_ref: nil, status: :ready, failed: nil)
     |> put_turn(turn)
     |> run_ended()}
  end

  def handle_async(:run, {:ok, {:error, %Error{} = error, _done}}, socket),
    do: {:noreply, finish_failed(socket, error)}

  def handle_async(:run, {:exit, _reason}, socket),
    do: {:noreply, finish_failed(socket, Error.new(:crashed))}

  defp check_levels(socket) do
    result =
      check_flow(socket, "check your levels", "Every level is already confirmed.", fn scope ->
        Walkthrough.starter(scope)
      end)

    case result do
      {:begin, text} -> begin_turn(socket, text, shown: Walkthrough.shown())
      {:note, socket} -> socket
    end
  end

  defp check_skips(socket) do
    none = "No step with a skip credit is left to check."

    case check_flow(socket, "check what you can skip", none, &SkipCheck.starter/1) do
      {:begin, text} -> begin_turn(socket, text, shown: SkipCheck.shown())
      {:note, socket} -> socket
    end
  end

  defp check_flow(socket, doing, none, starter) do
    cond do
      can_send?(socket) ->
        case starter.(socket.assigns.current_scope) do
          {:ok, text} -> {:begin, text}
          :none -> {:note, assign(socket, levels_note: none)}
        end

      socket.assigns.status == :off ->
        {:note, assign(socket, levels_note: "The coach is off, so it cannot #{doing}.")}

      socket.assigns.status == :rejected ->
        {:note,
         assign(socket,
           levels_note: "The coach's API key was rejected, so it cannot #{doing}."
         )}

      true ->
        {:note,
         assign(socket, levels_note: "The coach is busy right now. Try again in a moment.")}
    end
  end

  defp run_ended(socket) do
    Walkthrough.run_ended(transport_pid(socket))
    socket
  end

  defp can_send?(socket) do
    socket.assigns.run_ref == nil and socket.assigns.status == :ready and
      socket.assigns.current_scope != nil
  end

  defp begin_turn(socket, text, opts \\ []) do
    count = socket.assigns.turn_count + 1

    socket =
      case socket.assigns.turn do
        nil -> socket
        previous -> settle(socket, previous)
      end

    socket = socket |> settle_divider(count) |> assign(levels_note: nil)

    turn = %{
      id: "t#{count}",
      kind: :turn,
      current: true,
      user: opts[:shown] || text,
      replied: opts[:replied] == true,
      sent: CoachPage.line(socket.assigns.page, Clock.today()) <> text,
      lines: [],
      working: true,
      error: nil,
      text: nil,
      replies: [],
      code: [],
      chosen: nil
    }

    socket |> assign(turn_count: count) |> run(turn)
  end

  # An older turn keeps its words but gives up the plain ids to the newest one.
  defp settle(socket, turn) do
    stream_insert(socket, :log, %{turn | current: false})
  end

  # The live divider becomes a plain marker in the log once a message follows it.
  defp settle_divider(%{assigns: %{divider: nil}} = socket, _count), do: socket

  defp settle_divider(socket, count) do
    socket
    |> stream_insert(:log, %{id: "p#{count}", kind: :marker, page: socket.assigns.divider})
    |> assign(divider: nil)
  end

  defp run(socket, turn) do
    ref = make_ref()
    scope = socket.assigns.current_scope
    history = socket.assigns.history
    caller = self()
    opts = [ref: ref, caller: caller, replied: turn.replied] ++ Coach.run_opts()

    socket
    |> assign(run_ref: ref, status: :busy, failed: nil)
    |> put_turn(turn)
    |> start_async(:run, fn -> Coach.run(scope, history, turn.sent, opts) end,
      supervisor: Switchback.TaskSupervisor
    )
  end

  defp put_turn(socket, turn) do
    socket |> assign(turn: turn) |> stream_insert(:log, turn)
  end

  defp progress(socket, {:tool, name, tick}) do
    turn = socket.assigns.turn

    if CoachComponents.listed_tool?(name) do
      state = if tick == :ok, do: :done, else: :failed
      line = %{state: state, tool: name}
      turn = %{turn | error: nil, lines: turn.lines ++ [line]}
      socket |> assign(status: :busy) |> put_turn(turn)
    else
      socket
    end
  end

  defp progress(socket, {:retrying, %Error{} = error, n, _delay}) do
    detail = Retry.label(error, n)
    turn = fail_turn(socket.assigns.turn, :retrying, detail)

    socket
    |> assign(status: :retrying)
    |> put_turn(%{turn | working: true})
  end

  defp progress(socket, _unknown), do: socket

  defp finish_failed(socket, %Error{} = error) do
    row = CoachComponents.row_for(error)
    turn = fail_turn(socket.assigns.turn, row, CoachComponents.detail_for(error))

    {status, failed} =
      case error.kind do
        :auth -> {:rejected, :rejected}
        :no_key -> {:off, nil}
        _ -> {:ready, :unfinished}
      end

    socket
    |> assign(run_ref: nil, status: status, failed: failed)
    |> put_turn(turn)
    |> run_ended()
  end

  defp fail_turn(turn, row, detail \\ nil),
    do: %{turn | working: false, error: %{row: row, detail: detail}}

  @impl true
  def render(assigns) do
    ~H"""
    <aside
      id="coach-panel"
      aria-label="AI coach"
      class="sticky top-(--shell-h) h-[calc(100vh-var(--shell-h))] min-h-120 max-[1179px]:static max-[1179px]:h-full"
    >
      <div class="flex h-full flex-col in-data-[coach=folded]:min-[1180px]:hidden">
        <div class="flex items-center gap-2.5 border-b border-coach-line py-3.5 pr-3.5 pl-5">
          <h2 class="flex items-center gap-2 text-[15px] font-semibold">
            <CoachComponents.mark /> AI coach
          </h2>
          <CoachComponents.status id="coach-status" status={@status} class="ml-auto" />
          <button
            type="button"
            data-coach-action="fold"
            aria-label="Fold the AI coach to the side"
            class="grid size-8 place-items-center rounded-sm text-ink-2 hover:bg-ink/6 max-[1179px]:hidden"
          >
            <.icon name="hero-chevron-double-right" class="size-4" />
          </button>
          <button
            type="button"
            data-coach-action="drawer-close"
            aria-label="Close the AI coach"
            class="hidden size-8 place-items-center rounded-sm text-ink-2 hover:bg-ink/6 max-[1179px]:grid"
          >
            <.icon name="hero-x-mark" class="size-4" />
          </button>
        </div>
        <div
          id="coach-log"
          role="log"
          aria-live="polite"
          class="flex flex-1 flex-col gap-4 overflow-y-auto px-5 py-4"
        >
          <CoachComponents.notice :if={@status == :off} id="coach-off" row={:no_key} />
          <div id="coach-turns" phx-update="stream" class="flex flex-col gap-4">
            <p
              :if={@status != :off}
              id="coach-empty"
              class="hidden max-w-[40ch] text-[13.5px] leading-normal only:block"
            >
              <span class="mb-0.5 block text-caption font-semibold text-ink-2">AI coach</span>
              Paste a CV or a job ad here and I will turn it into skills you can check.
            </p>
            <div :for={{id, item} <- @streams.log} id={id}>
              <CoachComponents.page_divider :if={item.kind == :marker} page={item.page} />
              <CoachComponents.turn :if={item.kind == :turn} turn={item} />
            </div>
          </div>
          <CoachComponents.page_divider
            :if={@divider && @status != :off}
            id="coach-page-divider"
            page={@divider}
            starters={@current_scope != nil}
            disabled={@status != :ready}
          />
          <p :if={@levels_note} id="coach-levels-note" class="text-small text-ink-2">
            {@levels_note}
          </p>
        </div>
        <CoachComponents.compose
          form={@form}
          busy={@status in [:busy, :retrying]}
          disabled={@status in [:off, :rejected] or @current_scope == nil}
          note={@current_scope == nil && "Start a profile to use the AI coach."}
          describedby={describedby(@status)}
          focus={@focus}
        />
      </div>

      <CoachComponents.rail status={@status} failed={@failed} />
    </aside>
    """
  end

  defp describedby(status) when status in [:busy, :retrying], do: "coach-hint"
  defp describedby(:off), do: "coach-off"
  defp describedby(:rejected), do: "coach-notice"
  defp describedby(_ready), do: nil
end
