defmodule SwitchbackWeb.CoachComponents do
  @moduledoc "Pieces of the AI coach panel: the switch, status, notices, action list, turns, page dividers and compose."
  use SwitchbackWeb, :html

  alias Switchback.Coach.Error
  alias Switchback.Coach.Retry
  alias Switchback.Coach.SkipCheck
  alias Switchback.Skills.Rubric
  alias SwitchbackWeb.CoachPage
  alias SwitchbackWeb.CodeCard

  @rows ~w(no_key switched_off auth refused retrying unreachable spend_limit timeout malformed
           unfinished too_long crashed stopped)a

  @tools %{
    "read_overview" => {"Read your profile and path", "read your profile and path"},
    "search_skills" => {"Searched the skill catalogue", "search the skill catalogue"},
    "import_from_github" => {"Imported your GitHub account", "import your GitHub account"},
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

  @doc "What the notice adds after the row: the refusal reason, or the number of tries."
  @spec detail_for(Error.t()) :: String.t() | nil
  def detail_for(%Error{kind: :not_found}), do: "unknown model in COACH_MODEL"
  def detail_for(%Error{kind: :too_large}), do: "the request was too large"

  def detail_for(%Error{kind: :bad_request, detail: reason}) when is_binary(reason),
    do: String.trim_trailing(reason, ".")

  def detail_for(%Error{kind: :bad_request}), do: "the API did not accept it"

  def detail_for(%Error{kind: kind}) when kind in [:server, :rate_limited, :connection],
    do: "#{Retry.max_retries(kind) + 1} tries"

  def detail_for(%Error{}), do: nil

  @doc "The status word beside the title, for the states the switch does not show."
  def status_word(:busy), do: "Working"
  def status_word(:retrying), do: "Retrying"
  def status_word(:rejected), do: "Key rejected"

  attr :id, :string, required: true
  attr :status, :atom, values: [:busy, :retrying, :rejected], required: true

  @doc "The status word with its dot. The word is always present, in text."
  def status(assigns) do
    ~H"""
    <span
      id={@id}
      class={["inline-flex items-center gap-1.75 text-caption font-label", status_ink(@status)]}
    >
      <span aria-hidden="true" class={["size-1.75 rounded-full", status_dot(@status)]} />
      {status_word(@status)}
    </span>
    """
  end

  defp status_ink(:rejected), do: "text-muted"
  defp status_ink(_working), do: "text-ink-2"

  defp status_dot(:rejected), do: "shadow-[inset_0_0_0_1.5px_var(--color-muted)]"

  defp status_dot(_working),
    do: "bg-ink-2 shadow-[0_0_0_3px_oklch(0.212_0.006_256/0.14)] motion-safe:animate-pulse"

  attr :id, :string, required: true
  attr :on, :boolean, required: true
  attr :locked, :boolean, default: false, doc: "Off and not switchable, for a missing key"
  attr :labelledby, :string, required: true
  attr :describedby, :string, default: nil
  attr :class, :any, default: nil

  @doc "The coach's On and Off switch. Its name never changes; `aria-checked` carries the state."
  def switch(assigns) do
    ~H"""
    <button
      id={@id}
      type="button"
      role="switch"
      aria-checked={to_string(@on)}
      aria-labelledby={@labelledby}
      aria-describedby={@describedby}
      aria-disabled={@locked && "true"}
      phx-click={!@locked && "switch"}
      class={[
        "group/switch inline-flex flex-none items-center gap-2 rounded-sm px-1 py-1 text-small font-semibold text-ink-2 transition-colors duration-(--dur-fast) hover:bg-ink/6 aria-disabled:cursor-not-allowed aria-disabled:text-muted aria-disabled:hover:bg-transparent max-[1179px]:min-h-11 rail:flex-col rail:gap-1",
        @class
      ]}
    >
      <span
        aria-hidden="true"
        class="relative h-4.5 w-8 flex-none rounded-[9px] bg-muted transition-colors duration-(--dur-fast) group-aria-checked/switch:bg-shell group-aria-disabled/switch:bg-line-graph"
      >
        <span class="absolute top-0.5 left-0.5 size-3.5 rounded-full bg-white shadow-[0_1px_2px_oklch(0.2_0.006_256/0.3)] ease-out group-aria-checked/switch:translate-x-3.5 motion-safe:transition-transform motion-safe:duration-160" />
      </span>
      <span aria-hidden="true">{if @on, do: "On", else: "Off"}</span>
    </button>
    """
  end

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

  defp copy(:switched_off, _detail, _done) do
    %{
      icon: "hero-information-circle",
      danger: false,
      bold: "The coach is off.",
      plain: "Turn it on to ask about this page. Everything works by hand.",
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
      bold: "The API did not answer after #{detail || detail_for(%Error{kind: :server})}.",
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

  attr :lines, :list,
    required: true,
    doc: "%{state: :done | :failed | :refused | :pushback, tool: name}"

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
          line.state != :done && "text-muted"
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

  defp tool_text(%{state: :refused}),
    do: "Did not move the step: that would break a hard prerequisite"

  defp tool_text(%{state: :pushback}),
    do: "Did not move the step yet: that would break the recommended order"

  defp tool_words(tool), do: Map.get(@tools, tool, {"Ran #{tool}", "run #{tool}"})

  @doc "The tools whose line is worth showing."
  def listed_tool?(tool), do: Map.has_key?(@tools, tool)

  attr :turn, :map, required: true

  @doc "One turn of the log: what you said, what the coach did, its reply and any failure."
  def turn(assigns) do
    ~H"""
    <div id={dom(@turn, "turn")} class="flex flex-col gap-4">
      <div data-role="you" class="flex max-w-[88%] flex-col items-end self-end">
        <span class="mb-1 text-caption font-semibold text-muted">You</span>
        <p
          class="rounded-[12px_4px_12px_12px] bg-coach-you px-3.5 py-2.5 text-base leading-normal whitespace-pre-line"
          phx-no-format
        >{@turn.user}</p>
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
      <div :if={@turn.text not in [nil, ""]} data-role="coach">
        <.message id={dom(@turn, "text")} text={@turn.text} />
        <p
          :if={@turn.chosen}
          id={dom(@turn, "answered")}
          class="mt-2.5 inline-flex items-center gap-1.5 text-caption text-muted"
        >
          <.icon name="hero-check-circle" class="size-4 text-target" /> You chose
          <b class="font-semibold text-ink">{@turn.chosen}</b>
        </p>
        <div
          :if={@turn.current and offered(@turn) != [] and is_nil(@turn.chosen)}
          id={dom(@turn, "replies")}
          role="group"
          aria-label={plain(@turn.text)}
          class="mt-3 grid gap-[7px]"
        >
          <.reply_button
            :for={{reply, n} <- Enum.with_index(offered(@turn))}
            id={dom(@turn, "reply-#{n}")}
            text={reply}
            phx-click="reply"
            phx-value-text={reply}
            phx-value-turn={@turn.id}
          />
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

  # A run that showed code offers "I don't know" beside the model's replies; a years question keeps the rubric's five.
  defp offered(%{code: []} = turn), do: turn.replies

  defp offered(%{replies: replies}) do
    cond do
      replies == Rubric.year_replies() -> replies
      Enum.any?(replies, &SkipCheck.dont_know?/1) -> replies
      true -> replies ++ [SkipCheck.dont_know()]
    end
  end

  attr :id, :string, default: nil
  attr :text, :string, required: true

  @doc "A coach message: its label, then a white bubble where the model's **bold** shows as bold. Every part is escaped."
  def message(assigns) do
    assigns = assign(assigns, :parts, parts(assigns.text))

    ~H"""
    <span class="mb-1 block text-caption font-semibold text-ink-2">AI coach</span>
    <p
      id={@id}
      class="rounded-[4px_12px_12px_12px] bg-page px-[15px] py-[13px] text-base leading-normal text-ink whitespace-pre-line shadow-msg"
      phx-no-format
    ><%= for {bold, part} <- @parts do %><strong :if={bold} class="font-semibold">{part}</strong>{if !bold, do: part}<% end %></p>
    """
  end

  defp plain(text), do: Enum.map_join(parts(text), fn {_bold, part} -> part end)

  # Display only: the history sent to the API keeps the model's own text.
  defp parts(text) do
    text = Regex.replace(~r/^[ \t]{0,3}[#]{1,6}(?:[ \t]+|$)/m, text, "")

    ~r/\*\*(.+?)\*\*/
    |> Regex.split(text, include_captures: true)
    |> Enum.map(&part/1)
    |> Enum.map(fn {bold, part} -> {bold, line_breaks(part)} end)
    |> Enum.reject(fn {_bold, part} -> part == "" end)
  end

  # After the bold split, whose pattern stops at a newline; the p's pre-line shows "\n" as a break.
  defp line_breaks(part), do: Regex.replace(~r/<br\s*\/?>[ \t]*\r?\n?/i, part, "\n")

  defp part("**" <> rest = whole) do
    if String.ends_with?(rest, "**") and byte_size(rest) > 2,
      do: {true, binary_part(rest, 0, byte_size(rest) - 2)},
      else: {false, String.replace(whole, "**", "")}
  end

  defp part(text), do: {false, String.replace(text, "**", "")}

  attr :id, :string, required: true
  attr :text, :string, required: true
  attr :rest, :global, include: ~w(disabled)

  defp reply_button(assigns) do
    assigns = assign(assigns, :level, Enum.find(Rubric.levels(), &(&1.reply == assigns.text)))

    ~H"""
    <button
      id={@id}
      type="button"
      aria-label={@level && "#{@text}, level #{@level.level}, #{@level.name}"}
      class="flex min-h-10 w-full items-center justify-between gap-2.5 rounded-md border border-line-control bg-page px-[13px] py-2 text-left text-[14.5px] leading-snug text-ink transition-[border-color,box-shadow,translate] duration-(--dur-fast) ease-out enabled:hover:border-ink enabled:hover:shadow-[0_3px_8px_-4px_oklch(0.2_0.006_256/0.3)] enabled:active:translate-y-px disabled:bg-sunken disabled:text-muted"
      {@rest}
    >
      <span>{@text}</span>
      <span :if={@level} class="flex-none text-[13.5px] text-muted">
        <span class="tabular-nums">{@level.level}</span> · {@level.name}
      </span>
    </button>
    """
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
      <.starter_list :if={@starters} page={@page} disabled={@disabled} />
    </div>
    """
  end

  attr :page, :atom, required: true
  attr :disabled, :boolean, default: false

  @doc "The page's starter questions as reply buttons that fire the `starter` event."
  def starter_list(assigns) do
    assigns = assign(assigns, :name, CoachPage.name(assigns.page))

    ~H"""
    <div role="group" aria-label={"Ask about #{@name}"} class="grid gap-[7px]">
      <.reply_button
        :for={{starter, n} <- Enum.with_index(CoachPage.starters(@page))}
        id={"coach-starter-#{n}"}
        text={starter}
        phx-click="starter"
        phx-value-text={starter}
        disabled={@disabled}
      />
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
    assigns =
      assign(
        assigns,
        :square,
        "absolute right-1.5 bottom-1.5 grid size-[34px] place-items-center rounded-md text-white transition-colors duration-(--dur-fast) disabled:cursor-not-allowed"
      )

    ~H"""
    <.form
      for={@form}
      id="coach-form"
      phx-submit="send"
      class="border-t border-coach-line px-5 pt-3.5 pb-[18px]"
    >
      <div class="relative">
        <label for="coach-input" class="sr-only">Message the AI coach</label>
        <textarea
          id="coach-input"
          name={@form[:message].name}
          rows="1"
          phx-hook=".CoachCompose"
          data-focus={@focus}
          disabled={@disabled or @busy}
          aria-describedby={@describedby}
          placeholder={(@disabled && @note) || placeholder(@disabled, @busy)}
          class="block h-[46px] max-h-40 w-full resize-none rounded-[10px] border border-line-control bg-page py-[11px] pr-[52px] pl-3.5 text-base leading-[22px] text-ink shadow-[inset_0_1px_2px_oklch(0.2_0.006_256/0.05)] transition-[border-color,box-shadow] duration-(--dur-fast) ease-out placeholder:text-muted focus:border-ink focus:shadow-input-focus focus:outline-none disabled:cursor-not-allowed disabled:border-line disabled:bg-sunken disabled:shadow-none"
        >{@form[:message].value}</textarea>
        <button
          :if={@busy}
          id="coach-stop"
          type="button"
          phx-click="stop"
          class={[@square, "bg-shell hover:bg-shell-hover"]}
        >
          <.icon name="hero-stop-solid" class="size-3.5" /><span class="sr-only">Stop</span>
        </button>
        <button
          :if={!@busy}
          id="coach-send"
          type="submit"
          aria-label="Send"
          disabled={@disabled}
          class={[@square, "bg-shell enabled:hover:bg-shell-hover disabled:bg-line-strong"]}
        >
          <.icon name="hero-paper-airplane" class="size-4.5" />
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
          this.fit = () => {
            this.el.style.height = ""
            if (this.el.scrollHeight > this.el.clientHeight) {
              this.el.style.height = `${this.el.scrollHeight + 2}px`
            }
          }
          this.el.addEventListener("input", this.fit)
          this.el.addEventListener("keydown", (e) => {
            if (e.key === "Enter" && !e.shiftKey && !e.isComposing) {
              e.preventDefault()
              this.el.form.requestSubmit()
            }
          })
          this.el.form.addEventListener("submit", () => {
            setTimeout(() => { this.el.value = ""; this.fit() }, 0)
          })
        },
        updated() {
          this.fit()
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
    do: "Ask the coach or paste a job ad"
end
