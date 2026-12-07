defmodule SwitchbackWeb.SessionComponents do
  @moduledoc "Today's session as the continue field: the full field on Progress check and Learning path, a link to it elsewhere."
  use SwitchbackWeb, :html

  @doc "A date as `Sat 5 Dec`."
  @spec short_date(Date.t()) :: String.t()
  def short_date(date), do: Calendar.strftime(date, "%a %-d %b")

  @doc "Today's session for a stage page whose continue field points at Progress check (marks ribbon), else nil. Queries."
  @spec today_for(Switchback.Learners.Scope.t(), map()) :: map() | nil
  def today_for(scope, %{ribbon: :progress}),
    do: Switchback.Paths.today(scope, Switchback.Clock.today())

  def today_for(_scope, _marks), do: nil

  attr :click, :string, required: true
  attr :id, :string, required: true
  slot :inner_block, required: true

  def link_button(assigns) do
    ~H"""
    <button
      id={@id}
      type="button"
      phx-click={@click}
      class="cursor-pointer text-small text-ink-2 underline decoration-line-graph underline-offset-3 hover:text-ink hover:decoration-ink focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ink"
    >
      {render_slot(@inner_block)}
    </button>
    """
  end

  attr :today, :map, required: true, doc: "`Paths.today/3`, with a session"
  attr :date, Date, required: true
  attr :minutes, :integer, required: true
  attr :error?, :boolean, default: false
  attr :confirm, :string, default: nil, doc: "the early-completion question, when it is open"
  attr :completed, :string, default: nil

  attr :early?, :boolean,
    default: true,
    doc: "offer Done early; the handlers live on Progress check"

  def session_field(assigns) do
    session = assigns.today.session
    day_off? = assigns.today.day_off? and not session.logged_today?

    title =
      if day_off?,
        do: "Day off today. Next session #{short_date(assigns.today.next_session)}",
        else: "Today: #{session.step.skill_name}, session #{session.number} of #{session.planned}"

    meta =
      if day_off?,
        do:
          "Up next: #{session.step.skill_name}, session #{session.number} of #{session.planned}",
        else: short_date(assigns.date)

    assigns = assign(assigns, session: session, day_off?: day_off?, title: title, meta: meta)

    ~H"""
    <.continue_field title={@title}>
      <p id="session-meta" class="basis-full text-small text-muted">
        {@meta} · {@minutes} minutes{if @today.step_number,
          do: " · step #{@today.step_number} of #{@today.steps}"}
      </p>
      <%= cond do %>
        <% @error? -> %>
          <p
            id="session-error"
            role="alert"
            class="flex items-center gap-2 text-base font-medium text-danger"
          >
            <.icon name="hero-exclamation-circle" class="size-4 shrink-0" />
            <span>Could not save. Nothing changed.</span>
          </p>
          <.button
            id="retry-session"
            type="button"
            variant="go"
            phx-click="log_session"
            phx-disable-with="Saving…"
          >
            Try again
          </.button>
        <% @confirm -> %>
          <p id="confirm-early" class="basis-full text-small text-ink-2">{@confirm}</p>
          <.button id="confirm-done" type="button" variant="go" phx-click="complete_step">
            Mark {@session.step.skill_name} done
          </.button>
          <.link_button id="cancel-early" click="cancel_early">Cancel</.link_button>
        <% @session.logged_today? -> %>
          <span id="session-logged" class="flex flex-wrap items-center gap-x-3 gap-y-1 text-small">
            <span class="inline-flex items-center gap-2 font-semibold">
              <.icon name="hero-check-circle" class="size-4" />
              Logged: {@session.step.skill_name}, session {@session.number} of {@session.planned}
            </span>
            <span id="session-source" class="text-muted">
              {logged_by(@session.log.source)}
            </span>
            <span
              :if={@session.log.evidence}
              id="session-evidence"
              class="basis-full text-muted"
            >
              {@session.log.evidence}
            </span>
            <span class="text-muted">
              Next session {short_date(@today.next_session)}.
            </span>
            <.link_button id="undo-session" click="undo_session">Undo</.link_button>
          </span>
        <% @day_off? -> %>
          <.link_button id="study-anyway" click="log_session">Study anyway</.link_button>
        <% true -> %>
          <p
            :if={@completed}
            id="step-completed"
            class="flex items-center gap-2 text-small text-ink-2"
          >
            <.icon name="hero-check-circle" class="size-4 shrink-0" />
            {@completed}
          </p>
          <.button
            id="done-today"
            type="button"
            variant="go"
            phx-click="log_session"
            phx-disable-with="Saving…"
          >
            <.icon name="hero-check-circle" class="size-4" /> Done for today
          </.button>
          <.link_button :if={@early?} id="done-early" click="ask_early">
            Done early with {@session.step.skill_name}
          </.link_button>
      <% end %>
    </.continue_field>
    """
  end

  defp logged_by(:you), do: "by you"
  defp logged_by(:coach), do: "by the coach"
  defp logged_by(:editor), do: "by your coding agent"

  attr :today, :map, default: nil, doc: "`Paths.today/2`, or nil"
  attr :date, Date, required: true
  attr :minutes, :integer, required: true

  def today_link(assigns) do
    assigns = assign(assigns, :view, link_view(assigns.today, assigns.date, assigns.minutes))

    ~H"""
    <.continue_field title={@view.title} meta={@view.meta}>
      <.button id="to-progress" navigate={~p"/progress"} variant="go">
        Open Progress check <.icon name="hero-arrow-right" class="size-3.5" />
      </.button>
    </.continue_field>
    """
  end

  defp link_view(%{session: %{prompt?: true} = session}, _date, _minutes),
    do: %{
      title: "Done, or need more?",
      meta:
        "You have done the #{session.planned} sessions planned for #{session.step.skill_name}."
    }

  defp link_view(%{session: %{logged_today?: false}, day_off?: true} = today, _date, _minutes),
    do: %{
      title: "Day off today. Next session #{short_date(today.next_session)}",
      meta:
        "Up next: #{today.session.step.skill_name}, session #{today.session.number} of #{today.session.planned}."
    }

  defp link_view(%{session: %{} = session}, date, minutes),
    do: %{
      title: "Today: #{session.step.skill_name}, session #{session.number} of #{session.planned}",
      meta: "#{short_date(date)} · #{minutes} minutes"
    }

  defp link_view(_today, _date, _minutes),
    do: %{
      title: "Next: your progress check",
      meta: "Your sessions and your finish date are there."
    }
end
