defmodule SwitchbackWeb.SessionComponents do
  @moduledoc "Today's session as the continue field: the full field on Progress check, a link to it on Learning path."
  use SwitchbackWeb, :html

  alias SwitchbackWeb.{Format, LevelLine, McpController}

  @doc "A date as `Sat 5 Dec`."
  @spec short_date(Date.t()) :: String.t()
  def short_date(date), do: Calendar.strftime(date, "%a %-d %b")

  attr :click, :any, required: true, doc: "an event name or a `JS` command"
  attr :id, :string, required: true
  attr :class, :any, default: nil
  slot :inner_block, required: true

  def link_button(assigns) do
    ~H"""
    <button
      id={@id}
      type="button"
      phx-click={@click}
      class={[
        @class,
        "cursor-pointer text-small text-ink-2 underline decoration-line-graph underline-offset-3 hover:text-ink hover:decoration-ink focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ink"
      ]}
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
  attr :finish, :any, default: nil, doc: "`{from, to}` finish dates behind the early question"
  attr :completed, :string, default: nil
  attr :undo_complete?, :boolean, default: false, doc: "offer Undo on the completed line"
  attr :note, :string, default: nil, doc: "what the logged session leaves unchanged"

  attr :early?, :boolean,
    default: true,
    doc: "offer Done early; the handlers live on Progress check"

  def session_field(assigns) do
    session = assigns.today.session
    day_off? = assigns.today.day_off? and not session.logged_today?

    title =
      if day_off?,
        do:
          "Day off today. Next session #{Format.weekday_date(assigns.today.next_session, assigns.date)}",
        else: "Today: #{session.step.skill_name}, session #{session.number} of #{session.planned}"

    meta =
      if day_off?,
        do:
          "Up next: #{session.step.skill_name}, session #{session.number} of #{session.planned}",
        else: Format.weekday_date(assigns.date, assigns.date)

    assigns = assign(assigns, session: session, day_off?: day_off?, title: title, meta: meta)

    ~H"""
    <.continue_field title={@title}>
      <p id="session-meta" class="basis-full text-small text-muted">
        {@meta} · {@minutes}&nbsp;minutes{if @today.step_number,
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
          <p
            id="confirm-early"
            data-from={@finish && elem(@finish, 0)}
            data-to={@finish && elem(@finish, 1)}
            class="basis-full text-small text-ink-2"
          >
            {@confirm}
          </p>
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
              Next session {Format.weekday_date(@today.next_session, @date)}.
            </span>
            <.link_button id="undo-session" click="undo_session">Undo</.link_button>
          </span>
          <p :if={@note} id="session-note" class="basis-full text-small text-muted">{@note}</p>
        <% @day_off? -> %>
          <.link_button id="study-anyway" click="log_session">Study anyway</.link_button>
        <% true -> %>
          <p
            :if={@completed}
            id="step-completed"
            class="flex basis-full flex-wrap items-center justify-end gap-x-3 gap-y-1 text-small text-ink-2 max-[900px]:justify-start"
          >
            <span class="inline-flex items-center gap-2">
              <.icon name="hero-check-circle" class="size-4 shrink-0" />
              {@completed}
            </span>
            <.link_button :if={@undo_complete?} id="undo-complete" click="undo_complete">
              Undo
            </.link_button>
          </p>
          <.button
            id="done-today"
            type="button"
            variant="go"
            class="min-[901px]:order-2"
            aria-keyshortcuts="Control+Enter"
            phx-click="log_session"
            phx-disable-with="Saving…"
          >
            <.icon name="hero-check-circle" class="size-4" /> Done for today
          </.button>
          <.link_button
            :if={@early?}
            id="done-early"
            click="ask_early"
            class="min-[901px]:order-1"
          >
            I've finished {@session.step.skill_name}
          </.link_button>
          <p
            id="done-hint"
            class="order-3 basis-full text-right text-caption text-muted max-[900px]:hidden"
          >
            or press
            <.kbd>Ctrl</.kbd>

            <.kbd>Enter</.kbd>
          </p>
          <.button
            id="open-in-vscode"
            href={vscode_href()}
            class="min-[901px]:order-4 min-[901px]:mt-2"
          >
            Open in VS Code <.icon name="hero-arrow-top-right-on-square" class="size-3.5" />
          </.button>
          <p
            id="vscode-help"
            class="order-5 basis-full text-small text-muted max-[760px]:!h-auto"
          >
            Claude Code opens with today's prompt typed in. Press Enter to start.
            <span class="block">
              Needs the Claude Code extension and Switchback connected.
              <.link_button
                id="vscode-connect"
                click={JS.dispatch("click", to: "#agent-connect-open")}
              >
                Connect your coding agent
              </.link_button>
            </span>
          </p>
          <span id="done-key" hidden phx-hook=".DoneKey"></span>
      <% end %>
    </.continue_field>
    <script :type={Phoenix.LiveView.ColocatedHook} name=".DoneKey">
      export default {
        mounted() {
          this.onKey = (e) => {
            if (!e.ctrlKey || e.key !== "Enter" || e.repeat) return
            if (e.target.closest("input, textarea, select, [contenteditable]")) return
            e.preventDefault()
            this.pushEvent("log_session", {})
          }
          window.addEventListener("keydown", this.onKey)
        },
        destroyed() {
          window.removeEventListener("keydown", this.onKey)
        }
      }
    </script>
    """
  end

  slot :inner_block, required: true

  defp kbd(assigns) do
    ~H"""
    <kbd class="rounded-[3px] border border-line-strong bg-page px-1.5 font-sans text-tick font-semibold text-ink-2">
      {render_slot(@inner_block)}
    </kbd>
    """
  end

  # `<.link>` raises on a scheme outside its allow-list unless it is given as `{scheme, rest}`.
  defp vscode_href do
    query = URI.encode_query(%{prompt: McpController.today_command()}, :rfc3986)
    {:vscode, "//anthropic.claude-code/open?" <> query}
  end

  defp logged_by(:you), do: "by you"
  defp logged_by(:coach), do: "by the coach"
  defp logged_by(:editor), do: "by your coding agent"

  attr :today, :map, default: nil, doc: "`Paths.today/2`, or nil"
  attr :date, Date, required: true
  attr :minutes, :integer, required: true

  def session_link(assigns) do
    assigns = assign(assigns, :view, link_view(assigns.today, assigns.date, assigns.minutes))

    ~H"""
    <.continue_field title={@view.title} meta={@view.meta}>
      <.button id="to-progress" navigate={~p"/progress"} variant="go">
        Go to today's session <.icon name="hero-arrow-right" class="size-3.5" />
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
      meta: "#{short_date(date)} · #{minutes}\u00A0minutes"
    }

  defp link_view(_today, _date, _minutes),
    do: %{
      title: "Next: your progress check",
      meta: "Your sessions and your finish date are there."
    }

  attr :strip, :list, required: true, doc: "`StudyDays.strip/4` days"
  attr :label, :string, required: true
  attr :sum, :any, required: true, doc: "`{done, planned}`"
  attr :sum_label, :string, required: true
  attr :milestone, :string, default: nil
  attr :key, :list, required: true, doc: "the day states the strip shows"

  def week_strip(assigns) do
    ~H"""
    <div class="mt-4 flex flex-wrap items-center gap-x-6 gap-y-3">
      <ol id="week-strip" aria-label={@label} class="flex gap-1">
        <li
          :for={day <- @strip}
          data-state={day.state}
          class="grid w-7.5 justify-items-center gap-0.5 text-tick text-muted"
        >
          <.day_dot state={day.state} class="size-6.5 text-tick">
            <.icon :if={day.state == :done} name="hero-check-micro" class="size-3" />
            <span :if={day.state == :off} aria-hidden="true">–</span>
            <%= if day.state not in [:done, :off] do %>
              {day.date.day}
            <% end %>
          </.day_dot>
          <span aria-hidden="true" class={day.state == :today && "font-bold text-ink"}>
            {day.letter}
          </span>
          <span class="sr-only">
            {Calendar.strftime(day.date, "%-d %b")}: {day_word(day.state)}
          </span>
        </li>
      </ol>
      <div class="text-small leading-snug text-muted">
        <p :if={elem(@sum, 1) > 0} id="last-week">
          <b class="font-semibold text-ink">{elem(@sum, 0)} of {elem(@sum, 1)} sessions {@sum_label}</b>
        </p>
        <p :if={@milestone} id="milestone">{@milestone}</p>
      </div>
      <ul
        id="week-key"
        class="flex basis-full flex-wrap items-center gap-x-4 gap-y-1 text-caption text-muted"
      >
        <li :for={state <- @key} data-state={state} class="flex items-center gap-1.5">
          <span :if={state == :off} aria-hidden="true" class="w-2.5 text-center">–</span>
          <.day_dot :if={state != :off} state={state} class="size-2.5" />{key_word(state)}
        </li>
      </ul>
    </div>
    """
  end

  attr :state, :atom, required: true
  attr :class, :string, default: nil
  slot :inner_block

  defp day_dot(assigns) do
    ~H"""
    <i
      aria-hidden="true"
      class={[
        "grid place-items-center rounded-full font-semibold not-italic",
        @class,
        @state == :done && "bg-target text-white",
        @state == :today && "bg-page text-ink shadow-[inset_0_0_0_2px_var(--color-ink)]",
        @state == :planned &&
          "border-[1.5px] border-dashed border-line-graph bg-page text-ink-2",
        @state == :missed &&
          [hatch(), "bg-page text-ink-2 shadow-[inset_0_0_0_1.5px_var(--color-line-graph)]"],
        @state == :off && "font-medium text-muted"
      ]}
    >
      {render_slot(@inner_block)}
    </i>
    """
  end

  defp hatch,
    do:
      "bg-[repeating-linear-gradient(135deg,transparent_0_3px,color-mix(in_oklch,var(--color-primary)_35%,transparent)_3px_4px)]"

  defp day_word(:done), do: "session done"
  defp day_word(:today), do: "today"
  defp day_word(:planned), do: "planned"
  defp day_word(:missed), do: "missed"
  defp day_word(:off), do: "day off"

  defp key_word(:done), do: "Session done"
  defp key_word(:today), do: "Today"
  defp key_word(:planned), do: "Planned"
  defp key_word(:missed), do: "Missed"
  defp key_word(:off), do: "Day off"

  attr :card, :map, required: true, doc: "`ProgressView` card"
  attr :next, :any, default: nil, doc: "`ProgressView.next_line/3`: where the line ends"

  def session_card(assigns) do
    ~H"""
    <.card id="session-card" aria-labelledby="session-card-title">
      <.card_head id="session-card-title" title="Today's session" />
      <div
        class="grid grid-cols-[1.75rem_minmax(0,1fr)] gap-x-4 px-5"
        style={"--fam: var(--color-family-#{@card.skill.kind})"}
      >
        <div class="relative">
          <LevelLine.station number={@card.number} kind={@card.skill.kind} here />
          <span
            :if={@next}
            aria-hidden="true"
            class="absolute top-8 bottom-0 left-[calc(50%-3px)] w-1.5 bg-(--fam)"
          ></span>
        </div>
        <div class="min-w-0 pb-5">
          <div class="flex flex-wrap items-center gap-x-4 gap-y-1.5">
            <span class="inline-flex items-center gap-2 text-title font-bold tracking-title">
              <.skill_icon
                icon={@card.skill.icon}
                kind={@card.skill.kind}
                custom={@card.skill.custom?}
                size={20}
              />
              <span id="session-card-name">{@card.name}</span>
            </span>
            <span class="inline-flex items-center gap-2 text-small text-ink-2 tabular-nums">
              <LevelLine.level_meter held={@card.held} target={@card.target} kind={@card.skill.kind} />
              <span aria-hidden="true">{@card.held} → {@card.target}</span>
              <span class="sr-only">level {@card.held} of target {@card.target}</span>
            </span>
            <span id="session-card-meta" class="text-small text-muted">
              <span class={["font-label", LevelLine.family_text(@card.skill.kind)]}>{@card.family}</span>
              · {@card.meta}
            </span>
            <span
              :if={@card.logged_today?}
              id="session-card-done"
              class="inline-flex items-center gap-1.5 rounded-md bg-primary px-2.5 py-1 text-caption font-semibold text-white"
            >
              <.icon name="hero-check-micro" class="size-3.5" /> Done for today
            </span>
          </div>
          <dl class="mt-3 grid grid-cols-[auto_1fr] gap-x-6 gap-y-1.5 text-small max-[560px]:grid-cols-1 max-[560px]:gap-y-0 max-[560px]:[&>dd]:mb-2">
            <dt class="text-caption font-label text-muted">What it covers</dt>
            <dd
              id="session-covers"
              data-from={@card.covers_from}
              data-to={@card.covers_to}
              class="text-ink-2"
            >
              {@card.covers}
            </dd>
            <dt class="text-caption font-label text-muted">Why first</dt>
            <dd id="session-why" class="max-w-[62ch] text-ink-2">{@card.why}</dd>
            <dt class="text-caption font-label text-muted">Time</dt>
            <dd id="session-time" class="text-ink-2">
              {@card.time} <LevelLine.estimate_chip :if={@card.estimate?} />
            </dd>
          </dl>
        </div>
        <%= case @next do %>
          <% {:stop, stop} -> %>
            <div class="relative flex justify-center pt-2.5">
              <span
                aria-hidden="true"
                class="absolute top-0 left-[calc(50%-3px)] h-3 w-1.5 bg-(--fam)"
              ></span>
              <LevelLine.station number={stop.number} kind={stop.skill.kind} small />
            </div>
            <p id="next-step" class={next_row()}>
              <span class="text-caption font-semibold text-muted">Next stop</span>
              <span class="inline-flex items-center gap-1.5 font-bold text-ink">
                <.skill_icon
                  icon={stop.skill.icon}
                  kind={stop.skill.kind}
                  custom={stop.skill.custom?}
                  size={18}
                />
                {stop.name}
              </span>
              <span class="text-muted">
                <span class={["font-label", LevelLine.family_text(stop.skill.kind)]}>{stop.family}</span>
                · {stop.meta}
              </span>
              <.see_path />
            </p>
          <% {:finish, finish} -> %>
            <div class="relative flex justify-center pt-4">
              <span
                aria-hidden="true"
                class="absolute top-0 left-[calc(50%-3px)] h-5 w-1.5 bg-(--fam)"
              ></span>
              <span aria-hidden="true" class="relative block h-2 w-6 rounded-full bg-(--fam)"></span>
            </div>
            <p id="session-finish" class={next_row()}>
              <span>
                Then you're done{if(finish, do: ":", else: ".")}
                <b :if={finish} class="font-semibold text-ink">{finish}</b>
              </span>
              <.see_path />
            </p>
          <% nil -> %>
        <% end %>
      </div>
    </.card>
    """
  end

  defp next_row,
    do:
      "flex min-w-0 flex-wrap items-center gap-x-3 gap-y-1.5 border-t border-line pt-2 pb-4 text-small text-ink-2"

  defp see_path(assigns) do
    ~H"""
    <.link
      id="see-path"
      navigate={~p"/path"}
      class="ml-auto text-ink-2 underline decoration-line-strong underline-offset-3 hover:decoration-muted max-[560px]:ml-0"
    >
      See the whole path
    </.link>
    """
  end
end
