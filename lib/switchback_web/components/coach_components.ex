defmodule SwitchbackWeb.CoachComponents do
  @moduledoc "Pieces of the AI coach panel: status, notices, action list, turns, page dividers, compose and rail."
  use SwitchbackWeb, :html

  alias Switchback.Coach.Error
  alias Switchback.Coach.SkipCheck
  alias SwitchbackWeb.CoachPage
  alias SwitchbackWeb.CodeCard

  @rows ~w(no_key auth refused retrying unreachable spend_limit timeout malformed unfinished too_long
           crashed stopped)a

  @tools %{
    "read_overview" => {"Read your profile and path", "read your profile and path"},
    "search_skills" => {"Searched the skill catalogue", "search the skill catalogue"},
    "update_profile" => {"Updated your profile", "update your profile"},
    "set_goal" => {"Set your goal", "set your goal"},
    "adjust_goal" => {"Changed your goal", "change your goal"},
    "add_custom_skill" => {"Added a skill of your own", "add a skill of your own"},
    "reorder" => {"Moved a step in your path", "move a step in your path"},
    "set_time_budget" => {"Set your minutes and study days", "set your minutes and study days"},
    "record_progress" => {"Recorded your progress", "record your progress"},
    "show_code" => {"Showed you a piece of code", "show you a piece of code"},
    "record_skip_check" => {"Recorded a skip check", "record a skip check"}
  }

  @doc "The notice row for a coach error."
  @spec row_for(Error.t()) :: atom()
  def row_for(%Error{kind: :no_key}), do: :no_key
  def row_for(%Error{kind: :auth}), do: :auth

  def row_for(%Error{kind: kind}) when kind in [:bad_request, :not_found, :too_large],
    do: :refused

  def row_for(%Error{kind: kind})
      when kind in [:rate_limited, :server, :connection], do: :unreachable

  def row_for(%Error{kind: :spend_limit}), do: :spend_limit

  def row_for(%Error{kind: :timeout}), do: :timeout
  def row_for(%Error{kind: :malformed}), do: :malformed
  def row_for(%Error{kind: kind}) when kind in [:refusal, :truncated], do: :unfinished
  def row_for(%Error{kind: kind}) when kind in [:loop_cap, :deadline], do: :too_long
  def row_for(%Error{kind: :crashed}), do: :crashed
  def row_for(%Error{kind: :cancelled}), do: :stopped

  @doc "What the notice adds after the row: the refusal reason, or the number of tries."
  @spec detail_for(Error.t()) :: String.t() | nil
  def detail_for(%Error{kind: :not_found}), do: "unknown model in COACH_MODEL"
  def detail_for(%Error{kind: :too_large}), do: "the request was too large"
  def detail_for(%Error{kind: :bad_request}), do: "the API did not accept it"
  def detail_for(%Error{kind: :server}), do: "3 tries"
  def detail_for(%Error{kind: :rate_limited}), do: "4 tries"
  def detail_for(%Error{kind: :connection}), do: "2 tries"
  def detail_for(%Error{}), do: nil

  @doc "The status word beside the title."
  def status_word(:ready), do: "AI on"
  def status_word(:busy), do: "Working"
  def status_word(:retrying), do: "Retrying"
  def status_word(:rejected), do: "Key rejected"
  def status_word(:off), do: "AI off"

  @doc "The 24 px plum mark."
  def mark(assigns) do
    ~H"""
    <span
      aria-hidden="true"
      class="grid size-6 flex-none place-items-center rounded-[7px] bg-primary text-white"
    >
      <svg width="14" height="14" viewBox="0 0 14 14" fill="none">
        <path
          d="M2 11h6a2.5 2.5 0 0 0 0-5H5a2.5 2.5 0 0 1 0-5h7"
          stroke="currentColor"
          stroke-width="1.6"
          stroke-linecap="round"
        />
      </svg>
    </span>
    """
  end

  attr :id, :string, required: true
  attr :status, :atom, required: true
  attr :class, :any, default: nil
  attr :dot_only, :boolean, default: false

  @doc "The status word with its dot. The word is always present, in text."
  def status(assigns) do
    ~H"""
    <span
      id={@id}
      class={[
        "inline-flex items-center gap-1.75 text-caption font-label",
        status_ink(@status),
        @class
      ]}
    >
      <span aria-hidden="true" class={["size-1.75 rounded-full", status_dot(@status)]} />
      <span class={@dot_only && "sr-only"}>{status_word(@status)}</span>
    </span>
    """
  end

  defp status_ink(:ready), do: "text-target-ink"
  defp status_ink(status) when status in [:busy, :retrying], do: "text-ink-2"
  defp status_ink(_muted), do: "text-muted"

  defp status_dot(:ready), do: "bg-target shadow-[0_0_0_3px_oklch(0.47_0.11_165/0.16)]"

  defp status_dot(status) when status in [:busy, :retrying],
    do: "bg-primary shadow-[0_0_0_3px_oklch(0.36_0.147_340/0.16)] motion-safe:animate-pulse"

  defp status_dot(_ring), do: "shadow-[inset_0_0_0_1.5px_var(--color-muted)]"

  attr :id, :string, required: true
  attr :row, :atom, values: @rows, required: true
  attr :detail, :string, default: nil, doc: "the reason, the retry label, the time or the file"
  attr :done, :boolean, default: false, doc: "true when tools already ran before the failure"
  attr :live, :boolean, default: true, doc: "false for a settled turn, which has nothing to retry"

  @doc "One notice per failure: an icon, a bold line, a plain line and at most one action."
  def notice(assigns) do
    assigns = assign(assigns, :copy, copy(assigns.row, assigns.detail, assigns.done))

    ~H"""
    <div
      id={@id}
      class="grid grid-cols-[auto_minmax(0,1fr)] gap-x-2.5 gap-y-1 rounded-[10px] border border-coach-line bg-page px-3.5 py-3 text-small"
    >
      <.icon
        name={@copy.icon}
        class={["mt-0.5 size-4", if(@copy.danger, do: "text-danger", else: "text-ink-2")]}
      />
      <div>
        <p><b class="font-semibold">{@copy.bold}</b></p>
        <p :if={@copy.plain} class="mt-1 text-ink-2">{@copy.plain}</p>
        <.button
          :if={@live and @copy.action}
          id={"#{@id}-action"}
          type="button"
          variant="small"
          phx-click={action_event(@copy.action)}
          class="mt-2"
        >
          {action_label(@copy.action)}
        </.button>
      </div>
    </div>
    """
  end

  defp action_event({event, _label}), do: event
  defp action_label({_event, label}), do: label

  defp copy(:no_key, _detail, _done) do
    %{
      icon: "hero-information-circle",
      danger: false,
      bold: "AI coach is off: ANTHROPIC_API_KEY is not set.",
      plain: "Everything on this page still works by hand.",
      action: nil
    }
  end

  defp copy(:auth, _detail, _done) do
    %{
      icon: "hero-exclamation-circle",
      danger: true,
      bold: "The API key was rejected.",
      plain: "Nothing was changed. The coach stays off until you try again.",
      action: {"retry", "Try again"}
    }
  end

  defp copy(:refused, detail, done) do
    %{
      icon: "hero-information-circle",
      danger: false,
      bold: "The request was refused: #{detail || "the API did not accept it"}.",
      plain: unchanged(done),
      action: nil
    }
  end

  defp copy(:retrying, detail, _done) do
    %{
      icon: "hero-arrow-path",
      danger: false,
      bold: detail || "Retrying",
      plain: "The API is busy. Nothing has changed yet.",
      action: {"stop", "Stop"}
    }
  end

  defp copy(:unreachable, detail, done) do
    %{
      icon: "hero-arrow-path",
      danger: false,
      bold: "The API did not answer after #{detail || "3 tries"}.",
      plain: unchanged(done),
      action: {"retry", "Try again"}
    }
  end

  defp copy(:spend_limit, _detail, done) do
    %{
      icon: "hero-information-circle",
      danger: false,
      bold: "The spend limit was reached.",
      plain: unchanged(done),
      action: nil
    }
  end

  defp copy(:timeout, _detail, done) do
    %{
      icon: "hero-arrow-path",
      danger: false,
      bold: "Timed out after one retry.",
      plain: unchanged(done),
      action: {"retry", "Try again"}
    }
  end

  defp copy(:malformed, _detail, done) do
    %{
      icon: "hero-information-circle",
      danger: false,
      bold:
        "The coach's reply could not be read, so " <>
          if(done, do: "the rest was not run.", else: "nothing was run."),
      plain: nil,
      action: {"retry", "Try again"}
    }
  end

  defp copy(:unfinished, _detail, true) do
    %{
      icon: "hero-information-circle",
      danger: false,
      bold: "The coach could not finish that request.",
      plain: "What was done is listed above; the rest was not done.",
      action: nil
    }
  end

  defp copy(:unfinished, _detail, false) do
    %{
      icon: "hero-information-circle",
      danger: false,
      bold: "The coach could not finish that request. Nothing was run from it.",
      plain: nil,
      action: nil
    }
  end

  defp copy(:too_long, _detail, done) do
    %{
      icon: "hero-information-circle",
      danger: false,
      bold: "Stopped: this took too long.",
      plain:
        if(done,
          do: "What was done is listed above; the rest was not done.",
          else: unchanged(done)
        ),
      action: nil
    }
  end

  defp copy(:crashed, _detail, _done) do
    %{
      icon: "hero-exclamation-circle",
      danger: true,
      bold: "Coach stopped unexpectedly. Your data is safe.",
      plain: nil,
      action: {"retry", "Try again"}
    }
  end

  defp copy(:stopped, _detail, done) do
    %{
      icon: "hero-information-circle",
      danger: false,
      bold: "Stopped.",
      plain: unchanged(done),
      action: nil
    }
  end

  defp unchanged(true), do: "What was done before it is listed above."
  defp unchanged(false), do: "Nothing was changed."

  attr :id, :string, required: true
  attr :lines, :list, required: true, doc: "%{state: :done | :failed, tool: name}"
  attr :working, :boolean, default: false
  attr :failed, :boolean, default: false, doc: "adds a not-done line for the rest of the request"

  @doc "The action list: what the coach did, line by line, and what it did not."
  def did_list(assigns) do
    ~H"""
    <ul
      id={@id}
      aria-label={
        if(@failed, do: "What the AI coach did before it stopped", else: "What the AI coach did")
      }
      class="overflow-hidden rounded-[10px] border border-coach-line bg-page"
    >
      <li
        :for={line <- @lines}
        data-line={line.state}
        class={[
          "flex items-center gap-2.5 border-line px-3 py-2 text-small not-first:border-t",
          line.state == :failed && "text-muted"
        ]}
      >
        <.icon
          name={if(line.state == :done, do: "hero-check-circle", else: "hero-minus-circle")}
          class={["size-4 flex-none", if(line.state == :done, do: "text-target", else: "text-muted")]}
        />
        {tool_text(line)}
      </li>
      <li
        :if={@working}
        data-line="running"
        class="flex items-center gap-2.5 border-line px-3 py-2 text-small not-first:border-t"
      >
        <.icon name="hero-arrow-path" class="size-4 flex-none text-muted motion-safe:animate-spin" />
        Working…
      </li>
      <li
        :if={@failed}
        data-line="not-done"
        class="flex items-center gap-2.5 border-line px-3 py-2 text-small text-muted not-first:border-t"
      >
        <.icon name="hero-minus-circle" class="size-4 flex-none text-muted" />
        Not done: the rest of your request
      </li>
    </ul>
    """
  end

  defp tool_text(%{state: :done, tool: tool}) do
    {done, _failed} = tool_words(tool)
    done
  end

  defp tool_text(%{state: :failed, tool: tool}) do
    {_done, failed} = tool_words(tool)
    "Not done: " <> failed
  end

  defp tool_words(tool), do: Map.get(@tools, tool, {"Ran #{tool}", "run #{tool}"})

  @doc "The tools whose line is worth showing."
  def listed_tool?(tool), do: Map.has_key?(@tools, tool)

  attr :turn, :map, required: true

  @doc "One turn of the log: what you said, what the coach did, its reply and any failure."
  def turn(assigns) do
    ~H"""
    <div id={dom(@turn, "turn")} class="flex flex-col gap-4">
      <div
        data-role="you"
        class="max-w-[88%] self-end rounded-[12px_12px_3px_12px] border border-coach-line bg-page px-3 py-2 text-[13.5px] leading-normal"
      >
        <span class="mb-0.5 block text-right text-caption font-semibold text-muted">You</span>
        {@turn.user}
      </div>
      <.did_list
        :if={@turn.lines != [] or @turn.working}
        id={dom(@turn, "did")}
        lines={@turn.lines}
        working={@turn.working}
        failed={@turn.error != nil and @turn.error.row != :retrying}
      />
      <CodeCard.card
        :for={{shown, n} <- Enum.with_index(@turn.code)}
        id={dom(@turn, "code-#{n}")}
        label={shown.label}
        code={shown.code}
        caption={shown.caption}
      />
      <div :if={@turn.text not in [nil, ""]} data-role="coach" class="text-[13.5px] leading-normal">
        <span class="mb-0.5 block text-caption font-semibold text-ink-2">AI coach</span>
        <p class="max-w-[40ch] whitespace-pre-line">{@turn.text}</p>
        <p
          :if={@turn.chosen}
          id={dom(@turn, "answered")}
          class="mt-2 inline-flex items-center gap-1.5 text-[12.5px] text-muted"
        >
          <.icon name="hero-check-circle" class="size-4 text-target" /> You chose
          <b class="font-semibold text-ink">{@turn.chosen}</b>
        </p>
        <div
          :if={@turn.current and offered(@turn) != [] and is_nil(@turn.chosen)}
          id={dom(@turn, "replies")}
          role="group"
          aria-label={@turn.text}
          class="mt-2.5 flex flex-wrap gap-1.5"
        >
          <.button
            :for={{reply, n} <- Enum.with_index(offered(@turn))}
            id={dom(@turn, "reply-#{n}")}
            type="button"
            phx-click="reply"
            phx-value-text={reply}
            phx-value-turn={@turn.id}
          >
            {reply}
          </.button>
        </div>
      </div>
      <.notice
        :if={@turn.error}
        id={dom(@turn, "notice")}
        row={@turn.error.row}
        detail={@turn.error.detail}
        done={@turn.lines != []}
        live={@turn.current}
      />
    </div>
    """
  end

  # A run that showed code always offers "I don't know" beside the model's own replies.
  defp offered(%{code: []} = turn), do: turn.replies

  defp offered(turn) do
    if Enum.any?(turn.replies, &SkipCheck.dont_know?/1),
      do: turn.replies,
      else: turn.replies ++ [SkipCheck.dont_know()]
  end

  attr :page, :atom, required: true
  attr :id, :string, default: nil

  attr :starters, :boolean,
    default: false,
    doc: "shows the page's starter questions as reply buttons"

  attr :disabled, :boolean, default: false

  @doc "A quiet marker naming the page the person moved to. Never part of the conversation."
  def page_divider(assigns) do
    assigns = assign(assigns, :name, CoachPage.name(assigns.page))

    ~H"""
    <div id={@id} data-role="page" class="flex flex-col gap-2">
      <p class="text-caption text-muted">
        Now on <b class="font-semibold text-ink-2">{@name}</b>
      </p>
      <div
        :if={@starters}
        role="group"
        aria-label={"Ask about #{@name}"}
        class="flex flex-wrap gap-1.5"
      >
        <.button
          :for={{starter, n} <- Enum.with_index(CoachPage.starters(@page))}
          id={"coach-starter-#{n}"}
          type="button"
          phx-click="starter"
          phx-value-text={starter}
          disabled={@disabled}
        >
          {starter}
        </.button>
      </div>
    </div>
    """
  end

  # The newest turn owns the plain ids the tests and the label ties point at.
  defp dom(%{current: true}, name), do: "coach-#{name}"
  defp dom(%{id: id}, name), do: "coach-#{name}-#{id}"

  attr :form, :map, required: true
  attr :busy, :boolean, default: false
  attr :disabled, :boolean, default: false
  attr :describedby, :string, default: nil
  attr :focus, :integer, default: 0
  attr :note, :string, default: nil, doc: "replaces the placeholder when the box is disabled"

  @doc "The message box, pinned at the bottom. While a run goes it waits and Send becomes Stop."
  def compose(assigns) do
    ~H"""
    <.form
      for={@form}
      id="coach-form"
      phx-submit="send"
      class="border-t border-coach-line px-5 pt-3 pb-4"
    >
      <div class="flex items-end gap-2 rounded-lg border border-line-strong bg-page py-2 pr-2 pl-3 transition-[border-color,box-shadow] duration-150 focus-within:border-ink-2 focus-within:shadow-input-focus has-disabled:border-line has-disabled:bg-sunken">
        <label for="coach-input" class="sr-only">Message the AI coach</label>
        <textarea
          id="coach-input"
          name={@form[:message].name}
          rows="2"
          phx-hook=".CoachCompose"
          data-focus={@focus}
          disabled={@disabled or @busy}
          aria-describedby={@describedby}
          placeholder={(@disabled && @note) || placeholder(@disabled, @busy)}
          class="min-h-10 flex-1 resize-none bg-transparent text-[13.5px] leading-snug outline-0 placeholder:text-muted disabled:cursor-not-allowed"
        >{@form[:message].value}</textarea>
        <.button
          :if={@busy}
          id="coach-stop"
          type="button"
          phx-click="stop"
          class="h-[34px] flex-none"
        >
          <.icon name="hero-stop" class="size-3.5" /> Stop
        </.button>
        <button
          :if={!@busy}
          id="coach-send"
          type="submit"
          aria-label="Send"
          disabled={@disabled}
          class="grid size-[34px] flex-none cursor-pointer place-items-center rounded-md bg-ink text-white transition-colors duration-150 hover:bg-ink-2 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ink disabled:cursor-not-allowed disabled:bg-line-strong"
        >
          <.icon name="hero-arrow-up" class="size-4" />
        </button>
      </div>
      <p :if={@busy} id="coach-hint" class="mt-1.5 text-caption text-muted">
        One run at a time. Stop cancels it and keeps nothing half-done.
      </p>
    </.form>
    <script :type={Phoenix.LiveView.ColocatedHook} name=".CoachCompose">
      export default {
        mounted() {
          this.focusToken = this.el.dataset.focus
          this.el.addEventListener("keydown", (e) => {
            if (e.key === "Enter" && !e.shiftKey && !e.isComposing) {
              e.preventDefault()
              this.el.form.requestSubmit()
            }
          })
          this.el.form.addEventListener("submit", () => {
            setTimeout(() => { this.el.value = "" }, 0)
          })
        },
        updated() {
          if (this.el.dataset.focus !== this.focusToken) {
            this.focusToken = this.el.dataset.focus
            this.el.focus()
          }
        }
      }
    </script>
    """
  end

  defp placeholder(_disabled, true), do: "Wait for the AI coach, or stop it"
  defp placeholder(true, _busy), do: "The AI coach is off."

  defp placeholder(_disabled, _busy),
    do: "Ask for a change, paste a job ad, or argue with the order"

  attr :status, :atom, required: true
  attr :failed, :atom, default: nil, doc: "nil, :rejected or :unfinished"

  @doc "The folded rail. A failure turns the dot to danger and writes the problem in text."
  def rail(assigns) do
    ~H"""
    <div
      id="coach-rail"
      class="hidden h-full flex-col items-center gap-3 py-3 in-data-[coach=folded]:min-[1180px]:flex"
    >
      <button
        id="coach-rail-open"
        type="button"
        data-coach-action="unfold"
        aria-label={rail_label(@status, @failed)}
        class="relative grid size-9 cursor-pointer place-items-center rounded-md hover:bg-ink/6"
      >
        <.mark />
        <span
          :if={@failed}
          id="coach-rail-dot"
          data-failed
          aria-hidden="true"
          class="absolute top-1 right-1 size-2.25 rounded-full bg-danger shadow-[0_0_0_2px_var(--color-coach)]"
        />
      </button>
      <.status id="coach-rail-status" status={@status} dot_only />
      <span
        id="coach-rail-label"
        aria-hidden="true"
        class={[
          "rotate-180 py-1.5 text-caption font-semibold tracking-[0.01em] [writing-mode:vertical-rl]",
          if(@failed, do: "text-danger", else: "text-ink-2")
        ]}
      >
        {rail_text(@failed)}
      </span>
    </div>
    """
  end

  defp rail_label(_status, :rejected),
    do: "Open the AI coach. Key rejected: the last request failed."

  defp rail_label(_status, :unfinished), do: "Open the AI coach. The last request did not finish."
  defp rail_label(status, nil), do: "Open the AI coach. #{status_word(status)}."

  defp rail_text(:rejected), do: "AI coach · Key rejected"
  defp rail_text(:unfinished), do: "AI coach · Did not finish"
  defp rail_text(nil), do: "AI coach"
end
