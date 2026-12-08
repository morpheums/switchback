defmodule SwitchbackWeb.GapComponents do
  @moduledoc "Gap analysis pieces: where a skip credit comes from, the check action and detail, and the add-a-skill panel."
  use SwitchbackWeb, :html

  alias SwitchbackWeb.{Format, SkillSearch}

  @doc "The label saying where a skip credit comes from: words and an icon, never colour alone, never a tooltip."
  attr :helper, :map, required: true

  def credit_source(assigns) do
    assigns = assign(assigns, :source, source(assigns.helper))

    ~H"""
    <span
      data-part="credit-source"
      data-basis={@source.basis}
      class="inline-flex items-center gap-1 text-caption font-label text-ink-2"
    >
      <.icon :if={@source.basis == "checked"} name="hero-check-badge-micro" class="size-3.5 shrink-0" />
      {@source.text}
    </span>
    """
  end

  defp source(%{basis: "checked", check_source: "editor"}),
    do: %{basis: "checked", text: "reported by your coding agent"}

  defp source(%{basis: "checked"}), do: %{basis: "checked", text: "checked"}
  defp source(_helper), do: %{basis: "generic", text: "generic estimate"}

  @doc "The secondary action that asks the coach to check the skip credits; disabled with its reason when the coach is off."
  attr :coach?, :boolean, required: true

  def check_skips(assigns) do
    ~H"""
    <.button
      id="check-skips"
      type="button"
      phx-click="check_skips"
      disabled={!@coach?}
      aria-describedby={!@coach? && "check-skips-reason"}
      data-coach-action="unfold"
      data-coach-drawer
    >
      <.icon name="hero-sparkles-micro" class="size-3" /> Check what I can skip
    </.button>
    <span
      :if={!@coach?}
      id="check-skips-reason"
      class="w-0 min-w-full text-right text-caption text-muted"
    >
      The AI coach is off: ANTHROPIC_API_KEY is not set.
    </span>
    """
  end

  @doc "The question, quoted answer, reason and date of one check, with the Clear check button."
  attr :check, :map, required: true
  attr :today, Date, required: true

  def check_detail(assigns) do
    ~H"""
    <div id={"check-detail-#{@check.skill_id}"} class="grid gap-1.5 py-1 pl-11 text-small">
      <p class="text-ink-2">
        <span class="text-caption font-label text-muted">Question</span> {@check.question}
      </p>
      <p class="text-ink-2">
        <span class="text-caption font-label text-muted">You said</span> “{@check.answer}”
      </p>
      <p class="text-ink-2">
        <span class="text-caption font-label text-muted">Why</span> {@check.reason}
      </p>
      <div class="flex flex-wrap items-center gap-3">
        <span class="text-caption text-muted">
          {verdict(@check.verdict)} · {Format.date(DateTime.to_date(@check.updated_at), @today)}
        </span>
        <.button
          id={"clear-check-#{@check.skill_id}"}
          type="button"
          variant="small"
          phx-click="clear_check"
          phx-value-id={@check.skill_id}
        >
          Clear check
        </.button>
      </div>
    </div>
    """
  end

  defp verdict(:shown), do: "Shown"
  defp verdict(:partly), do: "Partly shown"
  defp verdict(:not_shown), do: "Not shown"

  attr :add_form, Phoenix.HTML.Form, required: true
  attr :query, :string, required: true
  attr :searched?, :boolean, required: true
  attr :results?, :boolean, required: true
  attr :results, :any, required: true
  attr :custom_open?, :boolean, required: true
  attr :custom_form, Phoenix.HTML.Form, required: true
  attr :custom_errors, :list, required: true
  attr :kind_options, :list, required: true

  def add_panel(assigns) do
    ~H"""
    <SkillSearch.panel
      add_form={@add_form}
      results?={@results?}
      searched?={@searched?}
      results={@results}
      empty_message="Nothing in the graph matches. The last option adds it as a custom skill, which only you see."
    >
      <:after_results>
        <.button
          :if={@searched? and !@custom_open?}
          id="add-custom-option"
          type="button"
          variant="small"
          class="mt-2"
          phx-click="open_custom"
        >
          <.icon name="hero-plus-micro" class="size-3" /> Add “{@query}” as a custom skill
        </.button>

        <.custom_skill_form
          :if={@custom_open?}
          form={@custom_form}
          errors={@custom_errors}
          kind_options={@kind_options}
        />
      </:after_results>
    </SkillSearch.panel>
    """
  end

  attr :form, :any, required: true
  attr :errors, :list, required: true
  attr :kind_options, :list, required: true

  defp custom_skill_form(assigns) do
    assigns = assign(assigns, failed: Keyword.keys(assigns.errors))

    ~H"""
    <.form
      id="custom-skill-form"
      for={@form}
      phx-change="change_custom"
      phx-submit="add_custom"
      class="mt-3 grid gap-3"
    >
      <.error_summary id="custom-errors" problems={problems(@errors)} />

      <h3 class="text-base font-semibold">New custom skill</h3>
      <div class="grid grid-cols-3 gap-3 max-[760px]:grid-cols-1">
        <.custom_field id="custom-name" label="Name" field={:name} errors={@errors}>
          <input
            id="custom-name"
            type="text"
            name={@form[:name].name}
            value={@form[:name].value}
            maxlength="120"
            aria-invalid={:name in @failed && "true"}
            aria-describedby={:name in @failed && "custom-name-error"}
            class={input_class()}
          />
        </.custom_field>
        <.custom_field id="custom-kind" label="Kind" field={:kind} errors={@errors}>
          <select
            id="custom-kind"
            name={@form[:kind].name}
            aria-invalid={:kind in @failed && "true"}
            aria-describedby={:kind in @failed && "custom-kind-error"}
            class={input_class()}
          >
            <option value="" selected={@form[:kind].value in [nil, ""]}>Choose…</option>
            <option
              :for={{label, value} <- @kind_options}
              value={value}
              selected={@form[:kind].value == value}
            >
              {label}
            </option>
          </select>
        </.custom_field>
        <.custom_field
          id="custom-base-hours"
          label="Hours to learn it"
          field={:base_hours}
          errors={@errors}
          help="From zero to a working level."
        >
          <input
            id="custom-base-hours"
            type="text"
            inputmode="decimal"
            name={@form[:base_hours].name}
            value={@form[:base_hours].value}
            aria-invalid={:base_hours in @failed && "true"}
            aria-describedby={
              if(:base_hours in @failed,
                do: "custom-base-hours-error custom-base-hours-help",
                else: "custom-base-hours-help"
              )
            }
            class={[input_class(), "text-right tabular-nums"]}
          />
        </.custom_field>
      </div>
      <div class="flex flex-wrap items-center gap-2">
        <.button id="custom-submit" type="submit" variant="default" phx-disable-with="Adding…">
          Add {@form[:name].value |> to_string() |> String.trim() |> name_or("skill")}
        </.button>
        <.button id="custom-cancel" type="button" variant="quiet" phx-click="cancel_custom">
          Cancel
        </.button>
      </div>
    </.form>
    """
  end

  attr :id, :string, required: true
  attr :label, :string, required: true
  attr :field, :atom, required: true
  attr :errors, :list, required: true
  attr :help, :string, default: nil
  slot :inner_block, required: true

  defp custom_field(assigns) do
    assigns = assign(assigns, message: assigns.errors[assigns.field])

    ~H"""
    <div class="flex flex-col gap-1">
      <label for={@id} class="text-caption font-label text-muted">{@label}</label>
      {render_slot(@inner_block)}
      <.field_error id={"#{@id}-error"} message={@message && @message <> "."} />
      <p :if={@help} id={"#{@id}-help"} class="text-caption text-muted">{@help}</p>
    </div>
    """
  end

  defp field_id(:base_hours), do: "custom-base-hours"
  defp field_id(field), do: "custom-#{field}"

  defp problems(errors), do: for({field, message} <- errors, do: {field_id(field), message})

  @doc "The selector to focus after a failed add: the one invalid field, or the error list when several are."
  def first_invalid([{field, _message}]), do: "#" <> field_id(field)
  def first_invalid(_several), do: "#custom-errors"

  defp name_or("", fallback), do: fallback
  defp name_or(name, _fallback), do: name

  defp input_class do
    "block h-9 w-full rounded-md border border-line-control bg-page px-3 text-ink placeholder:text-muted hover:border-muted focus:border-ink-2 focus:shadow-input-focus focus:outline-none aria-[invalid=true]:border-2 aria-[invalid=true]:border-danger"
  end

  attr :title, :string, required: true
  attr :counts, :map, required: true
  attr :saved, :integer, required: true
  attr :estimates, :list, required: true, doc: "`Layout.estimates/1`"

  def page_head(assigns) do
    assigns = assign(assigns, :estimate_count, length(assigns.estimates))

    ~H"""
    <.goal_gap_switch current={:gap} />
    <h1
      id="gap-heading"
      class="scroll-mt-20 text-(length:--text-page) leading-[1.1] font-heavy tracking-page"
    >
      Gap analysis
    </h1>
    <p id="gap-lede" class="mt-2.5 max-w-[66ch] text-lead text-ink-2">
      <b class="font-semibold text-ink">{@title}</b>
      needs <b class="font-semibold text-ink">{Format.plural(@counts.total, "skill")}</b>.
      <.standing counts={@counts} />
      <span :if={@saved > 0}>
        What you know trims
        <b class="font-semibold text-transfer"><.tween id="gap-saved-hours" value={@saved} unit=" h" /></b>
        from the path.
      </span>
    </p>
    <p
      :if={@estimates != []}
      id="gap-estimates-note"
      data-count={@estimate_count}
      data-named={min(@estimate_count, 3)}
      data-more={max(@estimate_count - 3, 0)}
      data-source={estimate_source(@estimates)}
      class="mt-1.5 max-w-[66ch] text-lead text-ink-2"
    >
      {estimate_lead(@estimates)}, {estimate_names(@estimates)}: <.link
        navigate={~p"/profile"}
        class="underline underline-offset-3 hover:text-ink"
      >{confirm_label(@estimate_count)}</.link>.
    </p>
    """
  end

  defp confirm_label(1), do: "confirm it on Skill profile"
  defp confirm_label(_many), do: "confirm them on Skill profile"

  defp estimate_lead(estimates) do
    n = length(estimates)
    github = if estimate_source(estimates) == "github", do: "GitHub ", else: ""
    {verb, noun} = if n == 1, do: {"is a", "estimate"}, else: {"are", "estimates"}
    "#{Format.plural(n, "level")} behind these numbers #{verb} #{github}#{noun}"
  end

  defp estimate_source(estimates),
    do: if(Enum.all?(estimates, &(&1.source == :github)), do: "github", else: "other")

  defp estimate_names(estimates) do
    {named, rest} = Enum.split(estimates, 3)
    labels = Enum.map(named, &"#{&1.name} #{&1.level}")
    labels = if rest == [], do: labels, else: labels ++ ["#{length(rest)} more"]

    case Enum.split(labels, -1) do
      {[], [one]} -> one
      {init, [last]} -> Enum.join(init, ", ") <> " and " <> last
    end
  end

  attr :counts, :map, required: true

  def standing(%{counts: %{total: total, new: total}} = assigns) when total > 0 do
    ~H"""
    {if @counts.total == 1, do: "It is", else: "All #{@counts.total} are"} new to you.
    """
  end

  def standing(%{counts: %{total: total, partial: total}} = assigns) when total > 0 do
    ~H"""
    {if @counts.total == 1, do: "It is", else: "All #{@counts.total} are"} part-way.
    """
  end

  def standing(%{counts: %{total: total, held: total}} = assigns) when total > 0 do
    ~H"""
    You already have all of them.
    """
  end

  def standing(assigns) do
    c = assigns.counts

    clauses =
      [{"You already have", c.held, nil}, {nil, c.partial, "part-way"}, {nil, c.new, "new"}]
      |> Enum.reject(fn {_, n, _} -> n == 0 end)

    last = length(clauses) - 1

    clauses =
      for {{lead, n, state}, i} <- Enum.with_index(clauses) do
        %{
          lead: if(i > 0 and i == last, do: "and #{lead}", else: lead),
          n: n,
          state: state && " #{if n == 1, do: "is", else: "are"} #{state}",
          stop: if(i == last, do: ".", else: ",")
        }
      end

    assigns = assign(assigns, clauses: clauses)

    ~H"""
    <%= for c <- @clauses do %>
      {c.lead} <b class="font-semibold text-ink">{c.n}</b>{c.state}{c.stop}
    <% end %>
    """
  end

  attr :split, :map, required: true, doc: "`Layout.known_split/1`"
  attr :hours, :integer, required: true
  attr :sessions, :integer, required: true
  attr :finish, Date, default: nil
  attr :today, Date, required: true
  attr :was, :map, default: nil, doc: "`%{hours, finish, known}` from before the last change"

  def summary(assigns) do
    known = assigns.split.at + assigns.split.part + assigns.split.carry

    assigns =
      assign(assigns,
        known: known,
        moved?: assigns.was != nil and assigns.was.hours != assigns.hours,
        sources: sources(assigns.split)
      )

    ~H"""
    <section
      id="gap-summary"
      aria-labelledby="gap-summary-title"
      data-zero={@split.zero}
      data-known={@known}
      data-hours={@hours}
      data-moved={@moved? && ""}
      class="rounded-lg border border-line-strong bg-page px-5 pt-4 pb-4.5 shadow-card"
    >
      <h2 id="gap-summary-title" class="text-title leading-snug font-semibold text-ink-2">
        <b id="summary-zero" data-value={@split.zero} class="font-bold text-ink">{@split.zero}&nbsp;h</b>
        from zero
        <span class="sr-only">minus</span><span
          aria-hidden="true"
          class="px-1.5 font-normal text-muted"
        >−</span>
        <b id="summary-known" data-value={@known} class="font-bold text-transfer">{@known}&nbsp;h</b>
        you already know
        <span class="sr-only">equals</span><span
          aria-hidden="true"
          class="px-1.5 font-normal text-muted"
        >=</span>
        <b id="summary-hours" data-value={@hours} class="font-bold text-ink">{@hours}&nbsp;h</b>
        to learn
        <span
          :if={@moved?}
          id="summary-was-hours"
          data-value={@was.hours}
          class="text-small font-normal text-muted"
        >
          (was {@was.hours} h)
        </span>
      </h2>
      <div class="relative mt-10">
        <div
          id="summary-bar"
          role="img"
          aria-label={bar_label(@split, @hours, @finish, @today)}
          class="relative flex h-8.5 gap-0.5"
        >
          <span
            :if={@split.at > 0}
            data-part="known-at"
            style={"width: #{percent(@split.at, @split.zero)}"}
            class="h-full min-w-1 rounded-l-md bg-transfer"
          />
          <span
            :if={@split.part > 0}
            data-part="known-part"
            style={"width: #{percent(@split.part, @split.zero)}"}
            class="h-full min-w-1 bg-transfer-2 first:rounded-l-md"
          />
          <span
            :if={@split.carry > 0}
            data-part="known-carry"
            data-grew={@moved? && @was.known < @known && ""}
            style={"width: #{percent(@split.carry, @split.zero)}"}
            class="h-full min-w-1 bg-transfer-3 first:rounded-l-md data-[grew]:shadow-[inset_0_0_0_2px_var(--color-transfer)]"
          />
          <span class="flex h-full min-w-0 flex-1 items-center gap-1.5 overflow-hidden rounded-r-md border-2 border-l-0 border-dashed border-ink-2 bg-page px-3 text-small font-semibold whitespace-nowrap text-ink">
            {@hours}&nbsp;h to learn
            <span class="font-normal text-muted max-[760px]:hidden">{@sessions} sessions of 20&nbsp;min</span>
          </span>
          <span
            :if={@moved?}
            id="summary-ghost"
            aria-hidden="true"
            style={"left: calc(#{percent(@was.known, @split.zero)} - 1px)"}
            class="absolute -top-1.5 -bottom-1.5 w-0.5 bg-ink"
          />
        </div>
        <span
          :if={@moved?}
          aria-hidden="true"
          style={"left: #{percent(@was.known, @split.zero)}"}
          class="absolute bottom-[calc(100%+8px)] -translate-x-1/2 text-caption whitespace-nowrap text-ink-2"
        >
          was {@was.hours} h
        </span>
        <span
          :if={@finish}
          id="summary-finish"
          data-date={Date.to_iso8601(@finish)}
          class="absolute right-0 bottom-[calc(100%+6px)] flex h-6.5 items-center gap-1.5 rounded-t-[5px] rounded-bl-[5px] bg-shell px-2.5 text-small font-semibold whitespace-nowrap text-on-shell"
        >
          <.icon name="hero-calendar-days-micro" class="size-3.5" />
          Finish {Format.weekday_date(@finish, @today)}
          <span
            :if={@was && @was.finish && @was.finish != @finish}
            id="summary-was-finish"
            data-date={Date.to_iso8601(@was.finish)}
            class="font-normal text-on-shell-muted"
          >
            was {Format.weekday_date(@was.finish, @today)}
          </span>
          <span aria-hidden="true" class="absolute top-full right-0 h-11.5 w-0.5 bg-shell" />
        </span>
      </div>
      <ul
        id="summary-sources"
        class="mt-3 grid grid-cols-[repeat(3,minmax(0,auto))_1fr] gap-x-5.5 gap-y-1.5 text-small text-ink-2 max-[900px]:grid-cols-1"
      >
        <li
          :for={{part, hours, text, source, fill} <- @sources}
          data-part={part}
          class="flex min-w-0 gap-2"
        >
          <span aria-hidden="true" class={["mt-1 size-3.5 shrink-0 rounded-xs", fill]} />
          <span>
            <b class="font-bold text-ink">{hours}&nbsp;h</b> {text}
            <span class="block text-caption text-muted">{source}</span>
          </span>
        </li>
      </ul>
    </section>
    """
  end

  defp sources(split) do
    part_names =
      Enum.map_join(split.part_rows, ", ", &"#{&1.skill.name}, at #{&1.held} of #{&1.target}")

    carry_names = Enum.map_join(split.carry_rows, ", ", &"#{&1.skill.name} #{&1.carry}")

    checked =
      for %{helper: %{basis: "checked"}, skill: %{name: name}} <- split.carry_rows, do: name

    basis =
      case {checked, split.carry_rows} do
        {_, []} -> nil
        {[], _} -> "all generic estimate"
        {names, rows} when length(names) == length(rows) -> "all checked"
        {names, _} -> "#{Enum.join(names, ", ")} checked · the rest generic estimate"
      end

    [
      {"at", split.at, "you have the level", Enum.map_join(split.at_skills, ", ", & &1.name),
       "bg-transfer"},
      {"part", split.part, "part-way", part_names, "bg-transfer-2"},
      {"carry", split.carry, "carries over",
       Enum.join(Enum.reject([carry_names, basis], &is_nil/1), " · "), "bg-transfer-3"}
    ]
    |> Enum.reject(fn {_, hours, _, _, _} -> hours == 0 end)
  end

  defp bar_label(split, hours, finish, today) do
    base =
      "Of #{split.zero} hours from zero, you skip #{split.at} because you have the level, #{split.part} because a step is part-way and #{split.carry} that carry over from skills you know. #{hours} hours are left to learn"

    if finish, do: "#{base}, finishing #{Format.weekday_date(finish, today)}.", else: base <> "."
  end

  defp percent(part, whole) when whole > 0, do: "#{Float.round(part / whole * 100, 3)}%"
  defp percent(_part, _whole), do: "0%"
end
