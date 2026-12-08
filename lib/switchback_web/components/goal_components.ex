defmodule SwitchbackWeb.GoalComponents do
  @moduledoc """
  The Goal page's markup: the heading and its next-step field, and the goal-skills card with its table.

  The host LiveView handles `"pick_template"`, `"pick_stack"`, `"confirm_template"`,
  `"cancel_template"`, `"set_manual"`, `"search"`, `"add_result"`, `"set_level"`, `"remove"`,
  `"undo"` and `"close_toast"`.
  """
  use SwitchbackWeb, :html

  alias Switchback.Learners.{Goal, Scope}
  alias Switchback.Skills
  alias SwitchbackWeb.DistanceBadge
  alias SwitchbackWeb.Format
  alias SwitchbackWeb.LevelLine
  alias SwitchbackWeb.SkillSearch

  @level_names Skills.level_names()

  attr :goal, Goal, default: nil
  attr :total, :integer, required: true
  attr :counts, :map, default: %{at: 0, part: [], new: 0, kinds: []}
  attr :distance, :atom, default: nil, values: [nil, :close, :medium, :far]

  attr :picking, :boolean,
    default: false,
    doc: "a stack is picked, so its own button is the one action"

  attr :current_scope, Scope, required: true

  def goal_chapter(assigns) do
    ~H"""
    <.chapter>
      <.goal_gap_switch current={:goal} />
      <h1
        id="goal-heading"
        class="scroll-mt-20 text-(length:--text-page) leading-[1.1] font-heavy tracking-page"
      >
        Goal
      </h1>
      <p
        :if={@goal}
        id="goal-title"
        data-at={@counts.at}
        data-part={length(@counts.part)}
        data-new={@counts.new}
        class="mt-2.5 max-w-[66ch] text-lead text-ink-2"
      >
        <b class="font-semibold text-ink">{@goal.title}</b>
        <span :if={@distance} id="distance-slot" class="ml-1.5">
          <DistanceBadge.badge distance={@distance} />
        </span>
        <span
          :if={@current_scope.learner.home_stack}
          id="goal-home"
          data-home={@current_scope.learner.home_stack}
        >
          from {@current_scope.learner.home_stack}</span>. It needs
        <b class="font-semibold text-ink">{Format.plural(@total, "skill")}</b><.lede_counts counts={
          @counts
        } />
      </p>
      <p :if={!@goal} class="mt-2.5 max-w-[66ch] text-lead text-ink-2">
        Pick the stack you are switching to, then a role for it. You can tune each skill's target after.
      </p>
      <:field>
        <.continue_field
          :if={@goal}
          title="Next: see what you can skip"
          meta={"Gap analysis compares these #{@total} skills with your profile."}
        >
          <.button id="to-gap" navigate={gap_path()} variant="go">
            See the gap <.icon name="hero-arrow-right" class="size-3.5" />
          </.button>
        </.continue_field>
        <.continue_field
          :if={!@goal && !@picking}
          title="First: choose a goal"
          meta="Pick a stack and a role to set it. Or describe it yourself."
        >
          <.button
            id="choose-goal"
            type="button"
            variant="go"
            phx-click={JS.focus_first(to: "#stack-tiles")}
          >
            Choose a goal <.icon name="hero-arrow-down" class="size-3.5" />
          </.button>
        </.continue_field>
      </:field>
    </.chapter>
    """
  end

  attr :counts, :map, required: true

  defp lede_counts(assigns) do
    %{at: at, part: part, new: new} = assigns.counts

    clauses =
      Enum.reject(
        [
          {:at, at > 0 && "you have #{at} at the level"},
          {:part, part_clause(part)},
          {:new, new > 0 && "#{new} #{if new == 1, do: "is", else: "are"} new"}
        ],
        fn {_key, text} -> text == false end
      )

    assigns = assign(assigns, clauses: Enum.with_index(clauses), last: length(clauses) - 1)

    ~H"""
    <span :if={@clauses != []}>:
    <%= for {{key, text}, i} <- @clauses do %>
      <span data-clause={key}>{text}</span>{cond do
        i == @last -> "."
        i == @last - 1 -> " and "
        true -> ", "
      end}
    <% end %></span>
    <span :if={@clauses == []}>.</span>
    """
  end

  defp part_clause([]), do: false
  defp part_clause([name]), do: "#{name} is part-way"
  defp part_clause(names), do: "#{length(names)} are part-way"

  attr :goal, Goal, default: nil
  attr :total, :integer, required: true
  attr :kinds, :list, default: [], doc: "the families the goal's skills use"
  attr :action_error, :string, default: nil
  attr :add_form, Phoenix.HTML.Form, required: true
  attr :results?, :boolean, required: true
  attr :searched?, :boolean, required: true
  attr :results, Phoenix.LiveView.LiveStream, required: true
  attr :goal_skills, Phoenix.LiveView.LiveStream, required: true

  def skills_card(assigns) do
    assigns = assign(assigns, level_names: @level_names)

    ~H"""
    <.card :if={@total > 0 or @goal} aria-labelledby="skills-title">
      <.action_error id="goal-action-error" message={@action_error} />
      <.card_head id="skills-title" title="Goal skills" count={@total}>
        <LevelLine.family_key id="family-key" kinds={@kinds} learn />
        <:tools>
          <.button
            :if={@goal}
            id="add-goal-skill-toggle"
            type="button"
            aria-controls="add-goal-skill-panel"
            aria-expanded="false"
            phx-click={
              JS.toggle_attribute({"hidden", "hidden"}, to: "#add-goal-skill-panel")
              |> JS.toggle_attribute({"aria-expanded", "true", "false"})
              |> JS.focus(to: "#add-goal-skill-q")
            }
          >
            <.icon name="hero-plus-micro" class="size-3" /> Add a skill
          </.button>
        </:tools>
      </.card_head>

      <p :if={@goal && @total == 0} id="goal-empty" class="px-5 pb-3 text-ink-2">
        This goal has no skills yet. Use Add a skill above.
      </p>

      <SkillSearch.panel
        :if={@goal}
        add_form={@add_form}
        results?={@results?}
        searched?={@searched?}
        results={@results}
      />

      <div class="relative overflow-x-auto px-5 pb-4.5">
        <.row_motion />
        <table
          id="goal-table"
          class="w-full table-fixed border-collapse text-small min-[760px]:min-w-160 max-[759px]:block"
        >
          <caption class="sr-only">
            Goal skills: the level you have, then the level you need, which you can change.
          </caption>
          <colgroup>
            <col style="width: 36%" />
            <col />
            <col style="width: 48px" />
          </colgroup>
          <thead class="max-[759px]:sr-only">
            <tr class="text-caption font-label text-muted">
              <th scope="col" class={[th_class(), "text-left"]}>Skill</th>
              <th scope="col" class={[th_class(), "text-left"]}>Have → need</th>
              <th scope="col" class={th_class()}><span class="sr-only">Remove</span></th>
            </tr>
          </thead>
          <tbody id="goal-skills" phx-update="stream" class="max-[759px]:block">
            <.goal_item
              :for={{dom_id, item} <- @goal_skills}
              id={dom_id}
              item={item}
              level_names={@level_names}
            />
          </tbody>
        </table>
      </div>
    </.card>
    """
  end

  @doc false
  def placement(parts, name) do
    case Enum.find_index(parts, &(name in &1.names)) do
      nil ->
        own = if parts == [], do: nil, else: "Added by you"
        %{group: %{key: :own, index: length(parts), title: own}, position: 0}

      index ->
        part = Enum.at(parts, index)

        %{
          group: %{key: part.key, index: index, title: part.title},
          position: Enum.find_index(part.names, &(&1 == name))
        }
    end
  end

  defp gap_path, do: ~p"/gap"

  attr :id, :string, required: true
  attr :item, :map, required: true
  attr :level_names, :list, required: true

  defp goal_item(%{item: %{header: _}} = assigns) do
    ~H"""
    <tr id={@id} class="max-[759px]:block">
      <th
        colspan="3"
        scope="rowgroup"
        class="border-t border-line px-3 pt-2.5 pb-1 text-left text-caption font-semibold text-muted first:border-t-0 max-[759px]:block"
      >
        {@item.header}
      </th>
    </tr>
    """
  end

  defp goal_item(%{item: %{draft: _}} = assigns) do
    assigns = assign(assigns, row: assigns.item.draft, impact: assigns.item.impact)

    ~H"""
    <tr id={@id} class="bg-sunken max-[759px]:block">
      <td colspan="3" class="px-3 pb-3 max-[759px]:block">
        <div
          id={"target-bar-#{@row.skill_id}"}
          class="sticky left-3 flex max-w-[calc(100vw-5.5rem)] flex-wrap items-center gap-x-4 gap-y-2 text-small text-ink-2 min-[900px]:static min-[900px]:max-w-none"
        >
          <p
            :if={@impact}
            id={"target-impact-#{@row.skill_id}"}
            data-hours-from={elem(@impact.hours, 0)}
            data-hours-to={elem(@impact.hours, 1)}
            class="min-w-0 flex-1 basis-80"
          >
            <b class="font-semibold text-ink">{@row.name} target {@impact.from} → {@impact.to}.</b>
            Your path: {elem(@impact.hours, 0)} h → <b class="font-semibold text-ink">{elem(@impact.hours, 1)} h</b>{finish_text(
              @impact.finish
            )}.
          </p>
          <span class="inline-flex items-center gap-1.75 whitespace-nowrap">
            <span aria-hidden="true" class="size-2 rounded-full bg-partial-edge"></span>
            Unsaved changes
          </span>
          <.button
            id={"cancel-target-#{@row.skill_id}"}
            type="button"
            variant="small"
            phx-click="cancel_level"
            phx-value-id={@row.skill_id}
          >
            Cancel
          </.button>
          <.button
            id={"apply-target-#{@row.skill_id}"}
            type="submit"
            form={@row.form.id}
            variant="small"
            class="!border-shell !bg-shell !text-white hover:!border-shell-hover hover:!bg-shell-hover"
          >
            Apply
          </.button>
        </div>
      </td>
    </tr>
    """
  end

  defp goal_item(assigns), do: goal_row(assign(assigns, row: assigns.item))

  defp finish_text({from, to}) when not is_nil(from) and not is_nil(to),
    do: ", arrive #{date(from)} → #{date(to)}"

  defp finish_text(_), do: ""

  defp date(date), do: Calendar.strftime(date, "%a %-d %b %Y")

  defp have_state(%{have: nil}), do: {:new, "new to you"}

  defp have_state(%{have: have, level: level}) when have >= level,
    do: {:at, "you have #{have}, at target"}

  defp have_state(%{have: have}), do: {:part, "you have #{have}, part-way"}

  attr :id, :string, required: true
  attr :row, :map, required: true
  attr :level_names, :list, required: true

  defp goal_row(assigns) do
    {state, sub} = have_state(assigns.row)
    assigns = assign(assigns, state: state, sub: sub)

    ~H"""
    <tr
      id={@id}
      phx-mounted={row_enter()}
      phx-remove={row_exit()}
      class={[
        @row.draft? && "bg-sunken",
        "max-[759px]:grid max-[759px]:grid-cols-[1fr_auto] max-[759px]:border-b max-[759px]:border-line"
      ]}
    >
      <th scope="row" class={[td(), "text-left font-normal max-[759px]:min-w-0 max-[759px]:pt-3"]}>
        <span class="flex items-center gap-2">
          <.skill_icon icon={@row.icon} kind={@row.kind} custom={@row.custom?} />
          <span class="min-w-0">
            <span class="block truncate text-base font-semibold text-ink" title={@row.name}>
              {@row.name}
            </span>
            <span class="block truncate text-caption text-muted">
              <span class={["font-semibold", LevelLine.family_text(@row.kind)]}>
                {LevelLine.family_name(@row.kind)}
              </span>
              · <span data-sub={@state}>{@sub}</span>
            </span>
          </span>
          <span
            :if={@row.custom?}
            id={"source-#{@row.skill_id}"}
            class="inline-flex h-5.5 shrink-0 items-center gap-1 rounded-full bg-page px-2 text-caption font-label text-ink-2 shadow-[inset_0_0_0_1px_var(--color-line-strong)]"
          >
            <.icon name="hero-sparkles" class="size-3 text-muted" /> New custom skill
          </span>
        </span>
      </th>
      <td class={[
        td(),
        "whitespace-normal max-[759px]:col-span-2 max-[759px]:row-start-2 max-[759px]:pb-3"
      ]}>
        <.form
          id={@row.form.id}
          for={@row.form}
          phx-change="set_level"
          phx-submit="apply_level"
          class="flex flex-col items-start gap-2"
        >
          <input type="hidden" name={@row.form[:skill_id].name} value={@row.skill_id} />
          <span id={"target-label-#{@row.skill_id}"} class="sr-only">{@row.name} target level</span>
          <div class="flex items-center gap-2.5">
            <div class="relative shrink-0">
              <LevelLine.level_meter held={@row.have || 0} target={@row.level} kind={@row.kind} />
              <div
                id={"targets-#{@row.skill_id}"}
                role="radiogroup"
                aria-labelledby={"target-label-#{@row.skill_id}"}
                aria-describedby={@row.errors != [] && "target-#{@row.skill_id}-error"}
                class="absolute top-1/2 left-0 h-6 w-24 -translate-y-1/2"
              >
                <%= for {x, n} <- Enum.with_index(LevelLine.stops(), 1) do %>
                  <input
                    type="radio"
                    class="peer sr-only"
                    id={"target-#{@row.skill_id}-#{n}"}
                    name={@row.form[:level].name}
                    value={n}
                    checked={@row.level == n}
                  />
                  <label
                    for={"target-#{@row.skill_id}-#{n}"}
                    style={"left: #{x - 12}px"}
                    class="absolute top-0 flex size-6 cursor-pointer items-center justify-center rounded-full peer-focus-visible:outline-2 peer-focus-visible:outline-offset-1 peer-focus-visible:outline-ink"
                  >
                    <span class="sr-only">{n}, {Enum.at(@level_names, n - 1)}</span>
                  </label>
                <% end %>
              </div>
            </div>
            <span class="text-base text-ink tabular-nums">
              {@row.level} · {Enum.at(@level_names, @row.level - 1)}<span
                :if={@row.draft?}
                id={"target-was-#{@row.skill_id}"}
                data-was={@row.saved}
                class="font-normal text-muted"
              > (was {@row.saved})</span>
            </span>
          </div>
        </.form>
        <p
          :if={@row.errors != []}
          id={"target-#{@row.skill_id}-error"}
          class="flex items-center gap-1.5 text-small text-danger"
        >
          <.icon name="hero-exclamation-circle" class="size-4 shrink-0" />
          {Enum.join(@row.errors, ", ")}
        </p>
      </td>
      <td class={[
        td(),
        "pr-1 pl-2 text-right max-[759px]:col-start-2 max-[759px]:row-start-1 max-[759px]:pt-2"
      ]}>
        <.button
          id={"remove-#{@row.skill_id}"}
          type="button"
          variant="icon"
          phx-click="remove"
          phx-value-id={@row.skill_id}
          aria-label={"Remove #{@row.name}"}
        >
          <.icon name="hero-x-mark-micro" class="size-4" />
        </.button>
      </td>
    </tr>
    """
  end

  defp td,
    do:
      "px-3 align-middle min-[760px]:h-14 min-[760px]:truncate min-[760px]:border-b min-[760px]:border-line min-[760px]:whitespace-nowrap"
end
