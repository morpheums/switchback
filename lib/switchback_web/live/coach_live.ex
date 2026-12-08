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
  alias Switchback.Learners
  alias SwitchbackWeb.CoachComponents
  alias SwitchbackWeb.CoachPage
  alias SwitchbackWeb.LearnerAuth

  # A sticky child skips the live_session's on_mount but still runs its own module hooks.
  on_mount {LearnerAuth, :mount_scope}

  @impl true
  def mount(_params, session, socket) do
    if connected?(socket) do
      CoachPage.subscribe(transport_pid(socket))
      Walkthrough.subscribe(transport_pid(socket))
      SkipCheck.subscribe(transport_pid(socket))
    end

    socket =
      socket
      |> assign(
        status: Coach.status(),
        on: stored_on(socket.assigns.current_scope),
        switch_note: nil,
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

    {:ok, socket}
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

  def handle_event("starter", %{"text" => text}, socket) do
    page = starter_page(socket.assigns)

    if page != nil and can_send?(socket) and text in CoachPage.starters(page) do
      {:noreply, begin_turn(socket, text)}
    else
      {:noreply, socket}
    end
  end

  def handle_event("starter", _params, socket), do: {:noreply, socket}

  def handle_event("retry", _params, %{assigns: %{turn: %{error: error} = turn}} = socket)
      when error != nil do
    if socket.assigns.run_ref == nil and socket.assigns.on and
         socket.assigns.status in [:ready, :rejected] do
      {:noreply,
       run(socket, %{turn | error: nil, text: nil, replies: [], code: [], working: true})}
    else
      {:noreply, socket}
    end
  end

  def handle_event("retry", _params, socket), do: {:noreply, socket}

  def handle_event("stop", _params, %{assigns: %{run_ref: ref}} = socket) when ref != nil do
    {:noreply, socket |> stop_run() |> assign(focus: socket.assigns.focus + 1)}
  end

  def handle_event("stop", _params, socket), do: {:noreply, socket}

  # With no key the switch is locked Off and the stored choice waits for one.
  def handle_event("switch", _params, %{assigns: %{status: :off}} = socket),
    do: {:noreply, socket}

  def handle_event("switch", _params, socket),
    do: {:noreply, put_on(socket, !socket.assigns.on)}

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
     |> assign(history: result.history, run_ref: nil, status: :ready)
     |> put_turn(turn)
     |> run_ended()}
  end

  def handle_async(:run, {:ok, {:error, %Error{} = error, _done}}, socket),
    do: {:noreply, finish_failed(socket, error)}

  def handle_async(:run, {:exit, _reason}, socket),
    do: {:noreply, finish_failed(socket, Error.new(:crashed))}

  defp check_levels(socket) do
    none = "Every level is already confirmed."

    case check_flow(socket, "check your levels", none, &Walkthrough.starter/1) do
      {:begin, socket, text} -> begin_turn(socket, text, shown: Walkthrough.shown())
      {:note, socket} -> socket
    end
  end

  defp check_skips(socket) do
    none = "No step with a skip credit is left to check."

    case check_flow(socket, "check what you can skip", none, &SkipCheck.starter/1) do
      {:begin, socket, text} -> begin_turn(socket, text, shown: SkipCheck.shown())
      {:note, socket} -> socket
    end
  end

  defp check_flow(socket, doing, none, starter) do
    socket = wake(socket)

    if can_send?(socket) do
      case starter.(socket.assigns.current_scope) do
        {:ok, text} -> {:begin, socket, text}
        :none -> {:note, assign(socket, levels_note: none)}
      end
    else
      {:note, assign(socket, levels_note: cannot(socket.assigns, doing))}
    end
  end

  # A page's coach button is the learner asking for the coach, so it turns a switched-off coach on.
  defp wake(%{assigns: %{on: false, status: status}} = socket) when status != :off,
    do: put_on(socket, true)

  defp wake(socket), do: socket

  defp cannot(%{status: :off}, doing), do: "The coach is off, so it cannot #{doing}."

  defp cannot(%{status: :rejected}, doing),
    do: "The coach's API key was rejected, so it cannot #{doing}."

  defp cannot(%{on: false}, _doing), do: nil
  defp cannot(_assigns, _doing), do: "The coach is busy right now. Try again in a moment."

  defp run_ended(socket) do
    Walkthrough.run_ended(transport_pid(socket))
    socket
  end

  defp can_send?(socket) do
    socket.assigns.run_ref == nil and socket.assigns.status == :ready and socket.assigns.on and
      socket.assigns.current_scope != nil
  end

  defp stored_on(nil), do: true
  defp stored_on(scope), do: scope.learner.coach_on

  defp put_on(socket, on) do
    case store_on(socket.assigns.current_scope, on) do
      :ok when on -> assign(socket, on: true, switch_note: nil)
      :ok -> socket |> stop_run() |> assign(on: false, switch_note: nil)
      :error -> assign(socket, switch_note: "Not saved")
    end
  end

  defp store_on(nil, _on), do: :ok

  defp store_on(scope, on) do
    case Learners.set_coach_on(scope, on) do
      {:ok, _learner} -> :ok
      {:error, _reason} -> :error
    end
  end

  defp stop_run(%{assigns: %{run_ref: nil}} = socket), do: socket

  defp stop_run(socket) do
    socket
    |> cancel_async(:run, {:shutdown, :cancel})
    |> assign(run_ref: nil, status: :ready)
    |> put_turn(fail_turn(socket.assigns.turn, :stopped))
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
      words: text,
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

  # Starters are offered on the divider's page, or on the open page while the log is empty.
  defp starter_page(%{divider: nil, turn_count: 0, page: page}), do: page
  defp starter_page(%{divider: divider}), do: divider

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

    opts =
      [ref: ref, caller: caller, replied: turn.replied, reply: turn.words] ++ Coach.run_opts()

    socket
    |> assign(run_ref: ref, status: :busy)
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
      line = %{state: line_state(tick), tool: name}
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

  defp line_state(:ok), do: :done
  defp line_state(held) when held in [:refused, :pushback], do: held
  defp line_state(_error), do: :failed

  defp finish_failed(socket, %Error{} = error) do
    row = CoachComponents.row_for(error)
    turn = fail_turn(socket.assigns.turn, row, CoachComponents.detail_for(error))

    status =
      case error.kind do
        :auth -> :rejected
        :no_key -> :off
        _ -> :ready
      end

    socket
    |> assign(run_ref: nil, status: status)
    |> put_turn(turn)
    |> run_ended()
  end

  defp fail_turn(turn, row, detail \\ nil),
    do: %{turn | working: false, error: %{row: row, detail: detail}}

  @impl true
  def render(assigns) do
    assigns =
      assign(assigns,
        active: on?(assigns.on, assigns.status),
        reason: reason(assigns.status, assigns.switch_note)
      )

    ~H"""
    <aside
      id="coach-panel"
      aria-label="AI coach"
      data-switch={if(@active, do: "on", else: "off")}
      class="sticky top-(--shell-h) flex h-[calc(100vh-var(--shell-h))] min-h-120 flex-col max-[1179px]:static max-[1179px]:h-full"
    >
      <div class="flex h-[54px] flex-none items-center gap-2.5 border-b border-coach-line pr-3.5 pl-5 rail:h-auto rail:flex-col rail:gap-3 rail:border-b-0 rail:px-0 rail:py-3">
        <h2
          id="coach-title"
          class="mr-auto flex items-center gap-[9px] text-title font-bold rail:sr-only"
        >
          <.icon name="hero-chat-bubble-oval-left-ellipsis" class="size-4.5 text-ink-2" /> AI coach
        </h2>
        <CoachComponents.status
          :if={@status in [:busy, :retrying, :rejected]}
          id="coach-status"
          status={@status}
        />
        <p
          :if={@reason}
          id="coach-switch-reason"
          class="text-caption font-semibold text-ink-2 rail:rotate-180 rail:py-1.5 rail:[writing-mode:vertical-rl]"
        >
          <span class="hidden rail:inline" aria-hidden="true">AI coach · </span>{@reason}
        </p>
        <CoachComponents.switch
          id="coach-switch"
          on={@active}
          locked={@status == :off}
          labelledby="coach-title"
          describedby={@reason && "coach-switch-reason"}
          class="rail:-order-1"
        />
        <span
          :if={!@reason}
          aria-hidden="true"
          class="hidden rotate-180 py-1.5 text-caption font-semibold text-ink-2 [writing-mode:vertical-rl] rail:block"
        >
          AI coach · Off
        </span>
        <button
          type="button"
          data-coach-action="drawer-close"
          aria-label="Close the AI coach"
          class="hidden size-8 place-items-center rounded-sm text-ink-2 hover:bg-ink/6 max-[1179px]:grid"
        >
          <.icon name="hero-x-mark" class="size-4" />
        </button>
      </div>
      <%!-- Hidden, never removed: the log is a stream the server does not keep. --%>
      <div id="coach-chat" hidden={!@active} class="flex min-h-0 flex-1 flex-col">
        <div
          id="coach-log"
          role="log"
          aria-live="polite"
          phx-hook=".CoachLog"
          class="flex flex-1 flex-col gap-4 overflow-y-auto px-5 py-4"
        >
          <div id="coach-turns" phx-update="stream" class="flex flex-col gap-4">
            <div
              :if={@status != :off}
              id="coach-empty"
              data-page={@page}
              class="hidden only:flex flex-col gap-3"
            >
              <CoachComponents.message text={CoachPage.empty(@page)} />
              <CoachComponents.starter_list
                :if={@page && !@divider && @turn_count == 0 && @current_scope != nil}
                page={@page}
                disabled={@status != :ready}
              />
            </div>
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
        <%!-- Follows new content only while the learner is within 80 px of the bottom; a new turn is always theirs, so it re-pins. --%>
        <script :type={Phoenix.LiveView.ColocatedHook} name=".CoachLog">
          export default {
            mounted() {
              this.pinned = true
              this.top = this.el.scrollTop
              this.el.addEventListener("scroll", () => {
                const top = this.el.scrollTop
                const gap = this.el.scrollHeight - top - this.el.clientHeight
                if (gap <= 80) this.pinned = true
                else if (top < this.top) this.pinned = false
                this.top = top
              }, {passive: true})
              this.observer = new MutationObserver((records) => {
                if (records.some((r) => r.target.id === "coach-turns" && r.addedNodes.length)) this.pinned = true
                if (!this.pinned) return
                const still = window.matchMedia("(prefers-reduced-motion: reduce)").matches
                this.el.scrollTo({top: this.el.scrollHeight, behavior: still ? "auto" : "smooth"})
              })
              this.observer.observe(this.el, {childList: true, subtree: true, characterData: true})
            },
            destroyed() {
              this.observer.disconnect()
            }
          }
        </script>
        <CoachComponents.compose
          form={@form}
          busy={@status in [:busy, :retrying]}
          disabled={@status in [:off, :rejected] or @current_scope == nil}
          note={@current_scope == nil && "Start a profile to use the AI coach."}
          describedby={describedby(@status)}
          focus={@focus}
        />
      </div>
      <div :if={!@active} class="flex-1 px-5 py-4 min-[1180px]:hidden">
        <CoachComponents.notice :if={@status == :off} id="coach-off" row={:no_key} />
        <CoachComponents.notice :if={@status != :off} id="coach-switched-off" row={:switched_off} />
      </div>
    </aside>
    """
  end

  defp on?(on, status), do: on and status != :off

  defp reason(_status, note) when is_binary(note), do: note
  defp reason(:off, nil), do: "No API key"
  defp reason(_status, nil), do: nil

  defp describedby(status) when status in [:busy, :retrying], do: "coach-hint"
  defp describedby(:off), do: "coach-off"
  defp describedby(:rejected), do: "coach-notice"
  defp describedby(_ready), do: nil
end
