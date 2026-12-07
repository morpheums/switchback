defmodule SwitchbackWeb.GoalComponents do
  @moduledoc """
  The Goal page's markup: the heading and its next-step field, the template chooser with the manual
  form, and the goal-skills card with its table.

  The host LiveView handles `"pick_template"`, `"pick_stack"`, `"confirm_template"`,
  `"cancel_template"`, `"set_manual"`, `"search"`, `"add_result"`, `"set_level"`, `"remove"`,
  `"undo"` and `"close_toast"`.
  """
  use SwitchbackWeb, :html

  import SwitchbackWeb.SessionComponents, only: [today_link: 1]

  alias Switchback.Clock
  alias Switchback.Skills
  alias Switchback.Tiers
  alias SwitchbackWeb.DistanceBadge

  @level_names Skills.level_names()
  @suggested_count 5

  attr :goal, :any, required: true
  attr :total, :integer, required: true
  attr :distance, :any, default: nil
  attr :marks, :map, required: true
  attr :today_info, :any, default: nil
  attr :current_scope, :map, required: true

  def goal_chapter(assigns) do
    ~H"""
    <.chapter>
      <h1
        id="goal-heading"
        class="scroll-mt-20 text-(length:--text-page) leading-[1.1] font-heavy tracking-page"
      >
        Goal
      </h1>
      <p :if={@goal} id="goal-title" class="mt-2.5 max-w-[54ch] text-lead text-ink-2">
        <b class="font-semibold text-ink">{@goal.title}</b>, {if @goal.template_key,
          do: "from a template",
          else: "described by hand"}. It needs <b class="font-semibold text-ink">{@total} skills</b>.
      </p>
      <p :if={!@goal} class="mt-2.5 max-w-[54ch] text-lead text-ink-2">
        Choose what you are aiming at, then say how well you need each skill.
      </p>
      <div id="distance-slot" class="mt-2.5">
        <DistanceBadge.badge :if={@distance} distance={@distance} />
      </div>
      <:field>
        <.today_link
          :if={@goal && @marks.ribbon == :progress}
          today={@today_info}
          date={Clock.today()}
          minutes={@current_scope.learner.minutes_per_day}
        />
        <.continue_field
          :if={@goal && @marks.ribbon != :progress}
          title="Next: see what you can skip"
          meta={"Gap analysis compares these #{@total} skills with your profile."}
        >
          <.button id="to-gap" navigate={gap_path()} variant="go">
            See the gap <.icon name="hero-arrow-right" class="size-3.5" />
          </.button>
        </.continue_field>
        <.continue_field
          :if={!@goal}
          title="First: choose a goal"
          meta="Picking a template sets it straight away. Or describe it yourself."
        />
      </:field>
    </.chapter>
    """
  end

  attr :goal, :any, required: true
  attr :total, :integer, required: true
  attr :action_error, :any, default: nil
  attr :add_form, :any, required: true
  attr :results?, :boolean, required: true
  attr :searched?, :boolean, required: true
  attr :results, :any, required: true
  attr :goal_skills, :any, required: true

  def skills_card(assigns) do
    assigns = assign(assigns, level_names: @level_names)

    ~H"""
    <.card :if={@total > 0 or @goal} aria-labelledby="skills-title">
      <.action_error id="goal-action-error" message={@action_error} />
      <.card_head id="skills-title" title="Goal skills" count={@total}>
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

      <div
        :if={@goal}
        id="add-goal-skill-panel"
        hidden
        class="mx-5 mb-3.5 rounded-md bg-sunken px-4 py-3.5"
      >
        <.form
          id="add-goal-skill-form"
          for={@add_form}
          phx-change="search"
          phx-submit="search"
          autocomplete="off"
        >
          <.input
            id="add-goal-skill-q"
            field={@add_form[:q]}
            type="search"
            label="Add a skill to the goal"
            placeholder="Search skills, for example Docker"
            phx-debounce="150"
            wrapper_class="mb-0"
            class="block h-9 w-full max-w-md rounded-md border border-line-strong bg-page px-3 text-ink placeholder:text-muted hover:border-muted focus:border-ink-2 focus:shadow-input-focus focus:outline-none"
          />
        </.form>
        <p
          :if={@searched? and not @results?}
          id="search-empty"
          class="mt-1.5 text-small text-muted"
        >
          No skill matches that name, or it is already in your goal.
        </p>
        <ul
          id="search-results"
          phx-update="stream"
          aria-label="Matching skills"
          class={["mt-2 flex flex-wrap gap-2", !@results? && "hidden"]}
        >
          <li :for={{dom_id, skill} <- @results} id={dom_id}>
            <.button
              id={"result-button-#{skill.id}"}
              type="button"
              variant="small"
              phx-click="add_result"
              phx-value-id={skill.id}
            >
              <.icon name="hero-plus-micro" class="size-3" /> {skill.name}
            </.button>
          </li>
        </ul>
      </div>

      <div class="relative overflow-x-auto px-5 pb-4.5">
        <table id="goal-table" class="w-full min-w-160 table-fixed border-collapse text-small">
          <caption class="sr-only">
            Goal skills: the level you have and the target level, which you can change.
          </caption>
          <colgroup>
            <col style="width: 30%" />
            <col style="width: 22%" />
            <col />
            <col style="width: 48px" />
          </colgroup>
          <thead>
            <tr class="text-caption font-label text-muted">
              <th scope="col" class={[th_class(), "text-left"]}>Skill</th>
              <th scope="col" class={[th_class(), "text-left"]}>You have</th>
              <th scope="col" class={[th_class(), "text-left"]}>Target</th>
              <th scope="col" class={th_class()}><span class="sr-only">Remove</span></th>
            </tr>
          </thead>
          <tbody id="goal-skills" phx-update="stream">
            <.goal_row
              :for={{dom_id, row} <- @goal_skills}
              id={dom_id}
              row={row}
              level_names={@level_names}
            />
          </tbody>
        </table>
      </div>
    </.card>
    """
  end

  defp gap_path, do: ~p"/gap"

  attr :goal, :any, required: true
  attr :roles, :list, required: true
  attr :stacks, :list, required: true
  attr :manual_form, :any, required: true
  attr :pending, :any, default: nil
  attr :role, :any, default: nil
  attr :role_stacks, :list, default: [], doc: "the chosen role's stacks, recommended first"

  def change_goal(assigns) do
    {suggested, more_roles} = Enum.split(assigns.roles, @suggested_count)
    {recommended, other_stacks} = Enum.split(assigns.role_stacks, 1)

    assigns =
      assign(assigns,
        suggested: suggested,
        more_roles: more_roles,
        more_stacks: assigns.stacks,
        recommended: List.first(recommended),
        other_stacks: other_stacks,
        selected: selected_key(assigns.goal, assigns.pending, assigns.role)
      )

    ~H"""
    <section id="goal-chooser" aria-labelledby="change-goal-lead" class="flex flex-col gap-3.5">
      <div class="flex flex-wrap items-center gap-x-4 gap-y-2 text-small text-ink-2">
        <span id="change-goal-lead">
          <b class="font-semibold text-ink">{if @goal, do: "Change goal.", else: "Choose a goal."}</b>
          Pick a role and its stack, or a new stack, describe a project, or paste a job ad to the coach.
        </span>
        <.button
          id="change-goal-toggle"
          type="button"
          class="ml-auto"
          aria-controls="change-goal-panel"
          aria-expanded={to_string(is_nil(@goal))}
          phx-click={
            JS.toggle_attribute({"hidden", "hidden"}, to: "#change-goal-panel")
            |> JS.toggle_attribute({"aria-expanded", "true", "false"})
          }
        >
          Change goal <.icon name="hero-chevron-down-micro" class="size-3.5" />
        </.button>
      </div>

      <div
        id="change-goal-panel"
        hidden={!is_nil(@goal)}
        class="rounded-lg border border-line bg-page px-5 py-4.5 shadow-card"
      >
        <h2 id="templates-title" class="text-title font-semibold tracking-title">
          Start from a template
        </h2>
        <div class="mt-4">
          <.template_list
            id="suggested-templates"
            templates={@suggested}
            selected={@selected}
          />
        </div>
        <.button
          id="more-templates-toggle"
          type="button"
          class="mt-3"
          aria-controls="more-templates"
          aria-expanded="false"
          phx-click={
            JS.toggle_attribute({"hidden", "hidden"}, to: "#more-templates")
            |> JS.toggle_attribute({"aria-expanded", "true", "false"})
          }
        >
          More templates <.icon name="hero-chevron-down-micro" class="size-3.5" />
        </.button>
        <div id="more-templates" hidden>
          <.template_group
            id="role-templates"
            title="Roles"
            templates={@more_roles}
            selected={@selected}
          />
          <.template_group
            id="stack-templates"
            title="New stacks"
            templates={@more_stacks}
            selected={@selected}
          />
        </div>
        <div
          :if={@role}
          id="stack-step"
          role="group"
          aria-labelledby="stack-step-text"
          class="mt-4 rounded-md bg-sunken px-4 py-3"
        >
          <p id="stack-step-text" class="text-small">
            <b class="font-semibold">{@role.name}</b>
            in which stack? Its skills join the role's, and the higher target level wins.
          </p>
          <div class="mt-2.5 flex flex-wrap items-center gap-2">
            <.button
              id={"stack-choice-#{@recommended.slug}"}
              type="button"
              phx-click="pick_stack"
              phx-value-slug={@recommended.slug}
            >
              {Tiers.target_name(@recommended.name)}
              <span class="font-normal text-muted">Recommended</span>
            </.button>
            <.button
              :if={@other_stacks != []}
              id="other-stacks-toggle"
              type="button"
              variant="small"
              aria-controls="other-stacks"
              aria-expanded="false"
              phx-click={
                JS.toggle_attribute({"hidden", "hidden"}, to: "#other-stacks")
                |> JS.toggle_attribute({"aria-expanded", "true", "false"})
              }
            >
              Other stacks <.icon name="hero-chevron-down-micro" class="size-3.5" />
            </.button>
          </div>
          <ul :if={@other_stacks != []} id="other-stacks" hidden class="mt-2 flex flex-wrap gap-2">
            <li :for={s <- @other_stacks}>
              <.button
                id={"stack-choice-#{s.slug}"}
                type="button"
                variant="small"
                phx-click="pick_stack"
                phx-value-slug={s.slug}
              >
                {Tiers.target_name(s.name)}
              </.button>
            </li>
          </ul>
          <p class="mt-2 flex flex-wrap items-center gap-x-1 text-small text-ink-2">
            <.button
              id="stack-choice-any"
              type="button"
              variant="quiet"
              class="-ml-1.5"
              aria-describedby="stack-any-note"
              phx-click="pick_stack"
              phx-value-slug="any"
            >
              Any stack
            </.button>
            <span id="stack-any-note">keeps the role's skills only, with no language or framework added.</span>
          </p>
        </div>
        <div
          :if={@pending}
          id="template-confirm"
          role="group"
          aria-labelledby="template-confirm-text"
          class="mt-4 flex flex-wrap items-center gap-x-4 gap-y-2 rounded-md bg-sunken px-4 py-3"
        >
          <p id="template-confirm-text" class="text-small">
            Replace your goal with <b class="font-semibold">{@pending.name}</b>? Its skills and levels take the place of the current ones.
          </p>
          <.button
            id="template-confirm-yes"
            type="button"
            variant="default"
            phx-click="confirm_template"
          >
            Replace goal
          </.button>
          <.button
            id="template-confirm-cancel"
            type="button"
            variant="small"
            phx-click="cancel_template"
          >
            Keep my goal
          </.button>
        </div>
        <p id="job-ad-hint" class="mt-4 text-small text-muted">
          Have a job ad? Paste it to the AI coach and it will turn it into goal skills.
        </p>

        <h2 id="manual-heading" class="mt-6 text-title font-semibold tracking-title">
          Or describe it yourself
        </h2>
        <.form
          id="manual-goal-form"
          for={@manual_form}
          phx-submit="set_manual"
          class="mt-3 grid max-w-[520px] gap-1"
        >
          <.input
            id="manual-title"
            field={@manual_form[:title]}
            type="text"
            label="Goal title"
            placeholder="Backend developer, Elixir"
            maxlength="160"
          />
          <.input
            id="manual-kind"
            field={@manual_form[:kind]}
            type="select"
            label="Kind"
            value={@manual_form[:kind].value || "role"}
            options={[{"Role", "role"}, {"Project", "project"}, {"New stack", "stack"}]}
          />
          <.input
            id="manual-stack"
            field={@manual_form[:target_stack]}
            type="text"
            label="Target stack (optional)"
            placeholder="Elixir"
            maxlength="80"
          />
          <div>
            <.button
              id="manual-submit"
              type="submit"
              variant="default"
              phx-disable-with="Saving…"
            >
              {if @goal, do: "Replace my goal", else: "Set this goal"}
            </.button>
          </div>
        </.form>
      </div>
    </section>
    """
  end

  attr :id, :string, required: true
  attr :title, :string, required: true
  attr :templates, :list, required: true
  attr :selected, :string, default: nil

  defp template_group(assigns) do
    ~H"""
    <div :if={@templates != []} class="mt-4">
      <h3 class="mb-2 text-caption font-semibold text-muted">{@title}</h3>
      <.template_list id={@id} templates={@templates} selected={@selected} />
    </div>
    """
  end

  attr :id, :string, required: true
  attr :templates, :list, required: true
  attr :selected, :string, default: nil

  defp template_list(assigns) do
    ~H"""
    <ul id={@id} class="flex flex-wrap gap-2">
      <li :for={t <- @templates}>
        <.button
          id={"template-#{t.slug}"}
          type="button"
          variant="small"
          phx-click="pick_template"
          phx-value-slug={t.slug}
          aria-pressed={to_string(selected?(t, @selected))}
        >
          {t.name}
        </.button>
      </li>
    </ul>
    """
  end

  defp selected_key(_goal, _pending, %{slug: slug}), do: slug
  defp selected_key(_goal, %{slug: slug}, nil), do: slug
  defp selected_key(%{template_key: key}, nil, nil), do: key
  defp selected_key(_goal, _pending, _role), do: nil

  # A role-in-a-stack key is "role+stack", so its role button reads as chosen too.
  defp selected?(_template, nil), do: false

  defp selected?(template, key),
    do: key == template.slug or String.starts_with?(key, template.slug <> "+")

  attr :id, :string, required: true
  attr :row, :map, required: true
  attr :level_names, :list, required: true

  defp goal_row(assigns) do
    ~H"""
    <tr id={@id}>
      <th scope="row" class={[td(), "text-left font-normal"]}>
        <span class="flex items-center gap-2">
          <.skill_icon icon={@row.icon} kind={@row.kind} custom={@row.custom?} />
          <span class="truncate text-base font-semibold text-ink" title={@row.name}>{@row.name}</span>
          <span
            :if={@row.custom?}
            id={"source-#{@row.skill_id}"}
            class="inline-flex h-5.5 shrink-0 items-center gap-1 rounded-full bg-page px-2 text-caption font-label text-ink-2 shadow-[inset_0_0_0_1px_var(--color-line-strong)]"
          >
            <.icon name="hero-sparkles" class="size-3 text-muted" /> New custom skill
          </span>
        </span>
      </th>
      <td id={"have-#{@row.skill_id}"} class={[td(), "text-ink-2"]}>
        <%= if @row.have do %>
          {@row.have} · {Enum.at(@level_names, @row.have - 1)}
        <% else %>
          <span aria-hidden="true" class="text-muted">—</span><span class="sr-only">New to you</span>
        <% end %>
      </td>
      <td class={[td(), "whitespace-normal"]}>
        <.form
          id={@row.form.id}
          for={@row.form}
          phx-change="set_level"
          class="inline-flex items-center gap-2.5"
        >
          <input type="hidden" name={@row.form[:skill_id].name} value={@row.skill_id} />
          <span id={"target-label-#{@row.skill_id}"} class="sr-only">{@row.name} target level</span>
          <div
            id={"targets-#{@row.skill_id}"}
            role="radiogroup"
            aria-labelledby={"target-label-#{@row.skill_id}"}
            aria-describedby={@row.errors != [] && "target-#{@row.skill_id}-error"}
            class="flex"
          >
            <%= for n <- 1..5 do %>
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
                class="flex size-6 cursor-pointer items-center justify-center rounded-xs peer-focus-visible:outline-2 peer-focus-visible:outline-offset-1 peer-focus-visible:outline-ink"
              >
                <span class="sr-only">{n}, {Enum.at(@level_names, n - 1)}</span>
                <span
                  aria-hidden="true"
                  class={["w-5", meter_cell(n <= @row.level, false, @row.level)]}
                />
              </label>
            <% end %>
          </div>
          <span class="text-small text-ink-2" aria-hidden="true">
            {@row.level} · {Enum.at(@level_names, @row.level - 1)}
          </span>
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
      <td class={[td(), "pr-1 pl-2 text-right"]}>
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

  defp td, do: "h-12 truncate border-b border-line px-3 align-middle whitespace-nowrap"
end
