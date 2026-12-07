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
  alias Switchback.Learners.{Goal, Scope}
  alias Switchback.Skills
  alias Switchback.Skills.TemplateRank
  alias Switchback.Tiers
  alias SwitchbackWeb.DistanceBadge
  alias SwitchbackWeb.LevelLine
  alias SwitchbackWeb.SkillSearch

  @level_names Skills.level_names()

  attr :goal, Goal, default: nil
  attr :total, :integer, required: true
  attr :distance, :atom, default: nil, values: [nil, :close, :medium, :far]
  attr :marks, :map, required: true

  attr :picking, :boolean,
    default: false,
    doc: "a stack is picked, so its own button is the one action"

  attr :today_info, :any, default: nil
  attr :current_scope, Scope, required: true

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
        Pick the stack you are switching to, then a role for it. You can tune each skill's target after.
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

  attr :goal, Goal, default: nil
  attr :total, :integer, required: true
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
        <LevelLine.family_key id="family-key" />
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

      <SkillSearch.panel
        :if={@goal}
        add_form={@add_form}
        results?={@results?}
        searched?={@searched?}
        results={@results}
      />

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

  defp gap_path, do: ~p"/gap"

  attr :goal, Goal, default: nil
  attr :roles, :list, required: true
  attr :languages, :list, required: true
  attr :frameworks, :list, required: true
  attr :held, :map, required: true, doc: "skill name to the level the learner holds"
  attr :home_stack, :string, default: nil
  attr :manual_form, Phoenix.HTML.Form, required: true
  attr :pending, :map, default: nil
  attr :role, :map, default: nil
  attr :role_stacks, :list, default: [], doc: "the chosen role's stacks, recommended first"
  attr :stack, :map, default: nil, doc: "the stack picked in step 1"
  attr :stack_roles, :list, default: [], doc: "roles that fit the picked stack, best first"
  attr :stack_role, :map, default: nil, doc: "the role shown on the card, the best fit by default"
  attr :refs, :map, default: %{}, doc: "skill name to its skill, for icons"
  attr :ways_q, :string, default: "", doc: "the search text over Other ways"

  def change_goal(assigns) do
    {groups, other_stacks} = stack_groups(assigns.languages, assigns.held, assigns.home_stack)

    assigns =
      assign(assigns,
        groups: groups,
        other_tiles: matching(other_stacks, assigns.ways_q),
        framework_tiles:
          assigns.frameworks
          |> stack_tiles(assigns.held, assigns.home_stack)
          |> matching(assigns.ways_q),
        role_tiles: assigns.roles |> role_tiles(assigns.held) |> matching(assigns.ways_q),
        recommended: List.first(assigns.role_stacks),
        other_stacks: Enum.drop(assigns.role_stacks, 1),
        selected: selected_key(assigns.goal, assigns.pending, assigns.role)
      )

    ~H"""
    <section id="goal-chooser" aria-labelledby="chooser-title" class="flex flex-col gap-3.5">
      <div class="flex flex-wrap items-center gap-x-4 gap-y-2">
        <h2
          id="chooser-title"
          class={["text-title font-semibold tracking-title", !@goal && "sr-only"]}
        >
          {if @goal, do: "Switch to another goal", else: "Set your goal"}
        </h2>
        <.button
          :if={@goal}
          id="change-goal-toggle"
          type="button"
          class="ml-auto"
          aria-controls="change-goal-panel"
          aria-expanded="false"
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
        class="rounded-lg border border-line bg-page shadow-card"
      >
        <ol class="m-0 list-none p-0">
          <.stack_step_open :if={!@stack} groups={@groups} home_stack={@home_stack} />
          <.stack_step_done
            :if={@stack}
            stack={@stack}
            home_stack={@home_stack}
            held={@held}
            refs={@refs}
          />
          <.role_step
            stack={@stack}
            roles={@stack_roles}
            role={@stack_role}
            held={@held}
            refs={@refs}
          />
        </ol>
        <div
          :if={@pending}
          id="template-confirm"
          role="group"
          aria-labelledby="template-confirm-text"
          class="mx-5 mb-4 flex flex-wrap items-center gap-x-4 gap-y-2 rounded-md bg-sunken px-4 py-3"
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

        <p class="m-0 flex flex-wrap items-baseline gap-x-2.5 gap-y-0.5 border-t border-line px-5 pt-3 pb-3.5 text-small text-muted">
          <button
            id="more-templates-toggle"
            type="button"
            class="cursor-pointer rounded-xs font-semibold text-ink underline underline-offset-3 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ink"
            aria-controls="more-templates"
            aria-expanded="false"
            phx-click={
              JS.toggle_attribute({"hidden", "hidden"}, to: "#more-templates")
              |> JS.toggle_attribute({"aria-expanded", "true", "false"})
            }
          >
            Other ways to set a goal
          </button>
          <span>Keep your stack with a role, pick a framework, or describe it yourself.</span>
        </p>
        <div id="more-templates" hidden class="grid gap-5 px-5 pb-5">
          <.form
            id="ways-search"
            for={%{}}
            as={:ways}
            phx-change="ways_search"
            phx-submit="ways_search"
            class="relative max-w-[460px]"
          >
            <.icon
              name="hero-magnifying-glass"
              class="pointer-events-none absolute top-3 left-3 size-4 text-muted"
            />
            <label for="ways-q" class="sr-only">Search roles, stacks and frameworks</label>
            <input
              id="ways-q"
              type="search"
              name="ways[q]"
              value={@ways_q}
              phx-debounce="150"
              placeholder="Search roles, stacks and frameworks"
              class="h-10 w-full rounded-md border border-line-strong bg-page pr-3 pl-9 text-base placeholder:text-muted focus:border-ink focus:shadow-input-focus focus:outline-none"
            />
          </.form>
          <.chip_group
            id="role-templates"
            title={if @home_stack, do: "Keep #{@home_stack}, pick a role", else: "Pick a role"}
            hint="most of yours first"
            tiles={@role_tiles}
            selected={@selected}
          />
          <.stack_step
            :if={@role && @recommended}
            role={@role}
            recommended={@recommended}
            other_stacks={@other_stacks}
          />
          <.chip_group
            id="framework-templates"
            title="A framework"
            hint="on the language you already use"
            tiles={@framework_tiles}
            selected={@selected}
          />
          <.chip_group
            id="other-stack-templates"
            title="Other stacks"
            hint={"no distance from #{@home_stack} in the tiers table"}
            tiles={@other_tiles}
            selected={@selected}
            event="choose_stack"
            prefix="stack-tile-"
          />
          <div>
            <h3 id="manual-heading" class="text-base font-semibold">Describe it yourself</h3>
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
                placeholder="e.g. Backend developer, Elixir"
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
                placeholder="e.g. Elixir"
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
            <p id="job-ad-hint" class="mt-3 text-small text-muted">
              Or paste a job ad to the AI coach and it turns it into goal skills.
            </p>
          </div>
        </div>
      </div>
    </section>
    """
  end

  @rail_class "before:absolute before:top-8.5 before:-bottom-7.5 before:left-[calc(50%-2px)] before:w-1 before:rounded-xs before:bg-line-graph before:content-['']"
  defp rail, do: @rail_class

  @tier_words [
    close: {"Close", "most habits carry over"},
    medium: {"Medium", "a familiar way of writing programs"},
    far: {"Far", "a new way of thinking"}
  ]

  attr :groups, :list, required: true
  attr :home_stack, :string, default: nil

  defp stack_step_open(assigns) do
    ~H"""
    <li id="step-stack" class="grid grid-cols-[52px_minmax(0,1fr)]">
      <div class={["relative flex justify-center pt-4.5", rail()]}>
        <span
          aria-hidden="true"
          class="relative z-10 flex size-7 items-center justify-center rounded-full bg-signal text-caption font-bold text-white outline-[1.5px] outline-offset-2 outline-signal"
        >
          1
        </span>
        <span class="sr-only">Step 1 of 2, you are here</span>
      </div>
      <div class="min-w-0 pt-4 pr-5 pb-5 pl-1">
        <h3 id="step-stack-title" class="text-lg font-bold tracking-title">
          Where are you switching to?
        </h3>
        <p :if={@home_stack} id="home-stack-line" class="mt-0.5 text-small text-muted">
          From <b class="font-semibold text-ink-2">{@home_stack}</b>, your home stack on Skill profile.
          <.link
            navigate={~p"/profile"}
            class="text-ink underline underline-offset-3"
          >Change</.link>
        </p>
        <p :if={!@home_stack} id="stack-fallback" class="mt-0.5 text-small text-muted">
          No home stack yet, so these are not sorted by distance. Add your skills on
          <.link
            navigate={~p"/profile"}
            class="text-ink underline underline-offset-3"
          >Skill profile</.link>
          to see how far each is.
        </p>
        <div
          id="stack-tiles"
          class="mt-3.5 grid grid-cols-1 gap-3.5 min-[860px]:grid-cols-3 max-[760px]:gap-5"
        >
          <div
            :for={g <- @groups}
            id={"stack-group-#{g.key}"}
            class="min-w-0 min-[860px]:col-span-full min-[860px]:data-[tier]:col-span-1"
            data-tier={g.key != :all && g.key}
          >
            <h4 :if={g.title} class="mb-2 text-caption font-semibold text-muted">
              <b class="text-ink-2">{g.title}</b> · {g.hint}
            </h4>
            <ul class={[
              "m-0 grid list-none gap-2 p-0",
              g.key == :all && "min-[860px]:grid-cols-3"
            ]}>
              <li :for={tile <- g.tiles} class="flex">
                <.stack_tile tile={tile} />
              </li>
            </ul>
          </div>
        </div>
      </div>
    </li>
    """
  end

  attr :tile, :map, required: true

  defp stack_tile(assigns) do
    ~H"""
    <button
      id={"stack-tile-#{@tile.template.slug}"}
      type="button"
      phx-click="choose_stack"
      phx-value-slug={@tile.template.slug}
      data-match={@tile.match}
      data-of={@tile.of}
      class="grid w-full cursor-pointer gap-0.5 rounded-lg border border-line-strong bg-page px-3.5 py-2.5 text-left shadow-[0_1px_1px_oklch(0.2_0.006_256/0.04)] transition-[border-color,box-shadow,translate] duration-(--dur-fast) ease-out hover:border-line-graph hover:shadow-card focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ink motion-safe:hover:-translate-y-px motion-safe:active:translate-y-px"
    >
      <span class="flex w-full flex-wrap items-center justify-between gap-x-2 gap-y-1">
        <span class="text-title font-bold">{Tiers.target_name(@tile.template.name)}</span>
        <DistanceBadge.badge :if={@tile.distance} distance={@tile.distance} />
      </span>
      <span class="text-caption text-muted">
        {Enum.map_join(@tile.template.skills, ", ", & &1.skill)}
      </span>
      <span class="text-caption text-muted">
        <b class="font-semibold text-ink-2">{@tile.match} of {@tile.of}</b> yours already
      </span>
    </button>
    """
  end

  attr :stack, :map, required: true
  attr :home_stack, :string, default: nil
  attr :held, :map, required: true
  attr :refs, :map, required: true

  defp stack_step_done(assigns) do
    distance = Tiers.distance_to_stack(assigns.home_stack, assigns.stack.name)
    owned = TemplateRank.overlap(assigns.stack, assigns.held)

    assigns =
      assign(assigns,
        distance: distance,
        word: distance && elem(@tier_words[distance], 0),
        hint: distance && elem(@tier_words[distance], 1),
        owned: owned,
        of: length(assigns.stack.skills)
      )

    ~H"""
    <li id="stack-done" class="grid grid-cols-[52px_minmax(0,1fr)]">
      <div class={["relative flex justify-center pt-4.5", rail()]}>
        <span
          aria-hidden="true"
          class="relative z-10 flex size-6 items-center justify-center rounded-full bg-ink-2 text-white"
        >
          <.icon name="hero-check-micro" class="size-3.5" />
        </span>
        <span class="sr-only">Step 1 of 2, done</span>
      </div>
      <div class="min-w-0 pt-4 pr-5 pb-5 pl-1">
        <div class="flex flex-wrap items-center gap-x-3.5 gap-y-1.5">
          <h3 class="text-lg font-bold tracking-title">{Tiers.target_name(@stack.name)}</h3>
          <DistanceBadge.badge :if={@distance} distance={@distance} />
          <button
            id="change-stack"
            type="button"
            phx-click="change_stack"
            class="cursor-pointer rounded-xs text-small text-ink-2 underline underline-offset-3 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ink"
          >
            Change stack
          </button>
        </div>
        <p id="stack-done-line" class="mt-0.5 text-small text-muted">
          <span :if={@distance}>
            {@word} from {@home_stack}: {@hint}. </span>Its {@of} skills, {@owned} yours already:
        </p>
        <.skill_list id="stack-done-skills" names={Enum.map(@stack.skills, & &1.skill)} refs={@refs} />
      </div>
    </li>
    """
  end

  attr :id, :string, required: true
  attr :names, :list, required: true
  attr :refs, :map, required: true

  defp skill_list(assigns) do
    ~H"""
    <ul id={@id} class="mt-2 flex list-none flex-wrap gap-x-3 gap-y-1 p-0">
      <li :for={name <- @names} class="inline-flex items-center gap-1.5 text-small text-ink-2">
        <.skill_icon
          icon={skill_field(@refs, name, :icon)}
          kind={skill_field(@refs, name, :kind) || :practice}
        />{name}
      </li>
    </ul>
    """
  end

  defp skill_field(refs, name, field),
    do: refs |> Map.get(name) |> then(&(&1 && Map.get(&1, field)))

  attr :stack, :map, default: nil
  attr :roles, :list, required: true
  attr :role, :map, default: nil
  attr :held, :map, required: true
  attr :refs, :map, required: true

  defp role_step(assigns) do
    ~H"""
    <li id="step-role" class="grid grid-cols-[52px_minmax(0,1fr)]">
      <div class="flex justify-center pt-4.5">
        <span
          aria-hidden="true"
          class={[
            "relative z-10 flex items-center justify-center rounded-full text-caption font-bold",
            if(@stack,
              do: "size-7 bg-signal text-white outline-[1.5px] outline-offset-2 outline-signal",
              else: "size-6 border-2 border-line-graph bg-page text-muted"
            )
          ]}
        >
          2
        </span>
        <span class="sr-only">Step 2 of 2{if @stack, do: ", you are here"}</span>
      </div>
      <div class="min-w-0 border-t border-line pt-4 pr-5 pb-5 pl-1">
        <h3 class={["text-lg font-bold tracking-title", !@stack && "text-muted"]}>
          Pick a role for it
        </h3>
        <p :if={!@stack} id="step-role-later" class="mt-0.5 text-small text-muted">
          Shows once you pick a stack.
        </p>
        <.role_choices
          :if={@stack}
          stack={@stack}
          roles={@roles}
          role={@role}
          held={@held}
          refs={@refs}
        />
      </div>
    </li>
    """
  end

  attr :stack, :map, required: true
  attr :roles, :list, required: true
  attr :role, :map, default: nil
  attr :held, :map, required: true
  attr :refs, :map, required: true

  defp role_choices(assigns) do
    assigns =
      assign(assigns,
        name: Tiers.target_name(assigns.stack.name),
        others: Enum.reject(assigns.roles, &(&1 == assigns.role))
      )

    ~H"""
    <p class="mt-0.5 text-small text-muted">
      <%= case @roles do %>
        <% [] -> %>
          No role template has {@name} as a stack, so it goes on its own.
        <% [_] -> %>
          Its skills join the stack's, and the higher target wins. {@role.name} is the one role template with {@name} as a stack.
        <% _ -> %>
          Its skills join the stack's, and the higher target wins. {List.first(@roles).name} fits best, by the skills you already hold.
      <% end %>
    </p>
    <div
      :if={@role}
      id="role-card"
      role="group"
      aria-labelledby="role-card-name"
      data-role={@role.slug}
      class="mt-3 grid gap-2.5 rounded-lg bg-sunken px-4 py-3.5"
    >
      <div class="flex flex-wrap items-center gap-x-2.5 gap-y-1.5">
        <span id="role-card-name" class="text-title font-bold">{@role.name}</span>
        <span
          :if={@role == List.first(@roles)}
          class="inline-flex h-5.5 items-center rounded-xs bg-line-strong px-2 text-caption font-bold text-ink-2"
        >
          Recommended
        </span>
      </div>
      <.skill_list id="role-card-skills" names={Enum.map(@role.skills, & &1.skill)} refs={@refs} />
      <p class="text-base text-ink-2">{held_summary(@role, @held)}</p>
      <div>
        <.button
          id="set-stack-role"
          type="button"
          variant="go"
          phx-click="set_stack_role"
          phx-value-role={@role.slug}
        >
          Set my goal: {@role.name} · {@name} <.icon name="hero-arrow-right" class="size-3.5" />
        </.button>
      </div>
    </div>
    <p
      :if={@others != []}
      id="stack-other-roles"
      class="mt-3 flex flex-wrap items-center gap-2 text-small text-ink-2"
    >
      Other roles for {@name}:
      <.button
        :for={r <- @others}
        id={"stack-role-#{r.slug}"}
        type="button"
        variant="small"
        phx-click="pick_stack_role"
        phx-value-role={r.slug}
      >
        {r.name}
      </.button>
    </p>
    <.button
      :if={@roles == []}
      id="stack-own"
      type="button"
      variant="go"
      class="mt-3"
      phx-click="pick_template"
      phx-value-slug={@stack.slug}
    >
      Set my goal: {@name} <.icon name="hero-arrow-right" class="size-3.5" />
    </.button>
    <button
      :if={@roles != []}
      id="stack-own"
      type="button"
      phx-click="pick_template"
      phx-value-slug={@stack.slug}
      class="mt-2 flex w-full cursor-pointer items-center justify-between gap-3 rounded-lg border border-line-strong bg-page px-3.5 py-2.5 text-left transition-[border-color] duration-(--dur-fast) hover:border-line-graph focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ink"
    >
      <span>
        <span class="block text-base font-bold">{@name} on its own</span>
        <span class="block text-caption text-muted">
          Just the stack's {length(@stack.skills)} skills, with no role added.
        </span>
      </span>
      <.icon name="hero-arrow-right" class="size-4 shrink-0 text-muted" />
    </button>
    """
  end

  defp held_summary(%{skills: skills}, held) do
    {at, rest} = Enum.split_with(skills, &(Map.get(held, &1.skill, 0) >= &1.level))
    part = for %{skill: name} <- rest, Map.get(held, name, 0) > 0, do: name

    cond do
      at == [] and part == [] ->
        "You hold none of its #{length(skills)} yet."

      part == [] ->
        "You have #{length(at)} of its #{length(skills)} at the level."

      true ->
        "You have #{length(at)} of its #{length(skills)} at the level, and #{Enum.join(part, ", ")} part-way."
    end
  end

  attr :role, :map, required: true
  attr :recommended, :map, required: true
  attr :other_stacks, :list, required: true

  defp stack_step(assigns) do
    ~H"""
    <div
      id="stack-step"
      role="group"
      aria-labelledby="stack-step-text"
      class="mt-5 rounded-lg border border-line bg-sunken px-4 py-3.5"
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
          <span class="rounded-xs bg-line px-1.5 text-caption font-semibold text-ink-2">
            Recommended
          </span>
        </.button>
        <.button
          :if={@other_stacks != []}
          id="other-stacks-toggle"
          type="button"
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
            phx-click="pick_stack"
            phx-value-slug={s.slug}
          >
            {Tiers.target_name(s.name)}
          </.button>
        </li>
      </ul>
      <p class="mt-2.5 flex flex-wrap items-center gap-x-1 text-small text-ink-2">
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
    """
  end

  defp stack_groups(languages, held, home) do
    tiles =
      languages
      |> Enum.reject(&(Tiers.distance(home, Tiers.target_name(&1.name)) == :same))
      |> Enum.map(&tile(&1, held, Tiers.distance_to_stack(home, &1.name)))

    by_tier =
      for {tier, {word, hint}} <- @tier_words,
          group = Enum.filter(tiles, &(&1.distance == tier)),
          group != [],
          do: %{key: tier, title: word, hint: hint, tiles: Enum.sort_by(group, & &1.match, :desc)}

    other = Enum.filter(tiles, &is_nil(&1.distance))

    if by_tier == [],
      do: {[%{key: :all, title: nil, hint: nil, tiles: other}], []},
      else: {by_tier, other}
  end

  defp matching(tiles, ""), do: tiles

  defp matching(tiles, q) do
    q = q |> String.trim() |> String.downcase()
    Enum.filter(tiles, &String.contains?(String.downcase(&1.template.name), q))
  end

  defp stack_tiles(stacks, held, home),
    do: Enum.map(stacks, &tile(&1, held, Tiers.distance_to_stack(home, &1.name)))

  defp role_tiles(roles, held),
    do: roles |> TemplateRank.rank(held) |> Enum.map(&tile(&1, held, nil))

  defp tile(template, held, distance) do
    %{
      template: template,
      distance: distance,
      match: TemplateRank.overlap(template, held),
      of: length(template.skills)
    }
  end

  attr :id, :string, required: true
  attr :title, :string, required: true
  attr :hint, :string, required: true
  attr :tiles, :list, required: true
  attr :selected, :string, default: nil
  attr :event, :string, default: "pick_template"
  attr :prefix, :string, default: "template-"

  defp chip_group(assigns) do
    ~H"""
    <div :if={@tiles != []}>
      <h3 class="mb-2 text-base font-semibold">
        {@title} <span class="ml-1 text-small font-normal text-muted">· {@hint}</span>
      </h3>
      <ul id={@id} class="m-0 flex list-none flex-wrap gap-2 p-0">
        <li :for={tile <- @tiles}>
          <button
            id={"#{@prefix}#{tile.template.slug}"}
            type="button"
            phx-click={@event}
            phx-value-slug={tile.template.slug}
            aria-pressed={to_string(selected?(tile.template, @selected))}
            data-match={tile.match}
            data-of={tile.of}
            class="inline-flex h-8.5 cursor-pointer items-center gap-2 rounded-md border border-line-strong bg-page px-3 text-base font-semibold transition-[border-color,box-shadow] duration-(--dur-fast) hover:border-line-graph focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ink aria-pressed:border-ink aria-pressed:shadow-[inset_0_0_0_1px_var(--color-ink)]"
          >
            {Tiers.target_name(tile.template.name)}
            <span class="text-caption font-normal text-muted">
              {tile.match} of {tile.of} yours
            </span>
          </button>
        </li>
      </ul>
    </div>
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
  attr :item, :map, required: true
  attr :level_names, :list, required: true

  defp goal_item(%{item: %{header: _}} = assigns) do
    ~H"""
    <tr id={@id}>
      <th
        colspan="4"
        scope="rowgroup"
        class="border-t border-line px-3 pt-2.5 pb-1 text-left text-caption font-semibold text-muted first:border-t-0"
      >
        {@item.header}
      </th>
    </tr>
    """
  end

  defp goal_item(%{item: %{draft: _}} = assigns) do
    assigns = assign(assigns, row: assigns.item.draft, impact: assigns.item.impact)

    ~H"""
    <tr id={@id} class="bg-sunken">
      <td colspan="4" class="px-3 pb-3">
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

  defp have_text(%{have: nil}), do: "new to you"

  defp have_text(%{have: have, saved: saved}) when have >= saved,
    do: "you have #{have}, at target"

  defp have_text(%{have: have}), do: "you have #{have}, below target"

  attr :id, :string, required: true
  attr :row, :map, required: true
  attr :level_names, :list, required: true

  defp goal_row(assigns) do
    ~H"""
    <tr id={@id} class={@row.draft? && "bg-sunken"}>
      <th scope="row" class={[td(), "text-left font-normal"]}>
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
              · {have_text(@row)}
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
          phx-submit="apply_level"
          class="flex flex-col items-start gap-2"
        >
          <input type="hidden" name={@row.form[:skill_id].name} value={@row.skill_id} />
          <span id={"target-label-#{@row.skill_id}"} class="sr-only">{@row.name} target level</span>
          <div class="relative">
            <LevelLine.level_line level={@row.level} kind={@row.kind} aria-hidden="true" />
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

  defp td, do: "h-14 truncate border-b border-line px-3 align-middle whitespace-nowrap"
end
