defmodule SwitchbackWeb.ProfileComponents do
  @moduledoc """
  The skill profile's markup: the GitHub import panel, the add-a-skill panel, the skills table and
  the level rubric.

  The host LiveView handles `"import_change"`, `"import_submit"`, `"edit_levels"`, `"search"`,
  `"add"`, `"add_result"`, `"confirm"` and `"toggle"`, plus the editor's events (`SkillEditor`).
  """
  use SwitchbackWeb, :html

  import SwitchbackWeb.SessionComponents, only: [today_link: 1]

  import SwitchbackWeb.LevelLine, only: [level_line: 1, family_fill: 1]
  import SwitchbackWeb.SkillEditor, only: [skill_editor: 1, level_choice: 1]

  alias Switchback.Intake
  alias SwitchbackWeb.ProfileEditor

  @sources %{
    manual: {"By hand", "hero-hand-raised"},
    github: {"GitHub", nil},
    cv: {"CV", "hero-document-text"},
    answer: {"Your answer", "hero-chat-bubble-left"},
    coach: {"AI coach", "hero-sparkles"}
  }

  attr :total, :integer, required: true
  attr :unconfirmed, :integer, required: true
  attr :marks, :map, required: true
  attr :today_info, :any, default: nil
  attr :check_levels?, :boolean, required: true
  attr :current_scope, :map, required: true

  def profile_chapter(assigns) do
    ~H"""
    <.chapter>
      <h1
        id="profile-heading"
        class="scroll-mt-20 text-(length:--text-page) leading-[1.1] font-heavy tracking-page"
      >
        Skill profile
      </h1>
      <p :if={@total > 0} class="mt-2.5 max-w-[54ch] text-lead text-ink-2">
        <b class="font-semibold text-ink">{@total} skills</b>{home_clause(@current_scope)}.
        <b :if={@unconfirmed > 0} class="font-semibold text-ink">{@unconfirmed} {if @unconfirmed ==
                                                                                      1,
                                                                                    do: "estimate",
                                                                                    else: "estimates"}</b><span :if={
          @unconfirmed > 0
        }>: confirm them or change the level.</span>
      </p>
      <p :if={@total == 0} class="mt-2.5 max-w-[54ch] text-lead text-ink-2">
        Add the skills you know. A level read from GitHub, a CV or the coach is marked Estimate until you confirm it.
      </p>
      <:field>
        <.today_link
          :if={@marks.ribbon == :progress}
          today={@today_info}
          date={Switchback.Clock.today()}
          minutes={@current_scope.learner.minutes_per_day}
        />
        <.continue_field
          :if={@marks.ribbon != :progress and @total == 0}
          title="First: add a skill"
          meta="Search for one below, then pick its level."
        >
          <.button id="to-goal" navigate={~p"/goal"} class="!h-10 !px-4 !text-base">
            Skip to Goal &amp; gap
          </.button>
        </.continue_field>
        <.continue_field
          :if={@marks.ribbon != :progress and @total > 0}
          title="Next: set your goal"
          meta={
            if(@check_levels?,
              do:
                "The coach can check your estimates first, and sets a level only when you confirm it.",
              else: "Estimates can be confirmed any time."
            )
          }
        >
          <.button
            :if={@check_levels?}
            id="check-levels"
            type="button"
            class="!h-10 !px-4 !text-base"
            phx-click="check_levels"
            data-coach-action="unfold"
            data-coach-drawer
          >
            <.icon name="hero-sparkles" class="size-4 text-muted" /> Check my levels with the coach
          </.button>
          <.button id="to-goal" navigate={~p"/goal"} variant="go">
            Continue to Goal &amp; gap <.icon name="hero-arrow-right" class="size-4" />
          </.button>
        </.continue_field>
      </:field>
    </.chapter>
    """
  end

  attr :total, :integer, required: true
  attr :unconfirmed, :integer, required: true
  attr :add_open?, :boolean, required: true
  attr :github_open?, :boolean, required: true

  def skills_tools(assigns) do
    ~H"""
    <.card_head id="skills-title" title="Your skills" count={@total}>
      <:tools>
        <.button
          id="add-skill-toggle"
          type="button"
          aria-controls="add-skill-panel"
          aria-expanded={to_string(@total == 0 or @add_open?)}
          phx-click={
            JS.toggle_attribute({"hidden", "hidden"}, to: "#add-skill-panel")
            |> JS.toggle_attribute({"aria-expanded", "true", "false"})
            |> JS.focus(to: "#add-skill-q")
          }
        >
          <.icon name="hero-plus-micro" class="size-3" /> Add a skill
        </.button>
        <.button
          :if={@total > 0}
          id="github-import-toggle"
          type="button"
          aria-controls="github-import"
          aria-expanded={to_string(@github_open?)}
          phx-click={
            JS.toggle_attribute({"hidden", "hidden"}, to: "#github-import")
            |> JS.toggle_attribute({"aria-expanded", "true", "false"})
            |> JS.focus(to: "#github-import-input")
          }
        >
          <.skill_icon icon="github" size={12} /> Read GitHub
        </.button>
        <.button
          :if={@unconfirmed > 0}
          id="confirm-all"
          type="button"
          phx-click="confirm_all"
        >
          {if @unconfirmed == 1,
            do: "Confirm this estimate",
            else: "Confirm all #{@unconfirmed} estimates"}
        </.button>
      </:tools>
    </.card_head>
    """
  end

  defp home_clause(%{learner: %{home_stack: stack}}) when is_binary(stack),
    do: ", with #{stack} as your home stack"

  defp home_clause(_scope), do: ""

  attr :total, :integer, required: true
  attr :github_open?, :boolean, required: true
  attr :blank_form, :any, required: true
  attr :import, :map, default: nil, doc: "the import under way"
  attr :import_name, :string, required: true
  attr :import_error, :map, default: nil
  attr :import_done, :map, default: nil, doc: "the finished import's summary"
  attr :import_problem, :string, default: nil
  attr :first_inferred, :any, default: nil
  attr :repos, :any, required: true, doc: "the :import_repos stream"

  def github_import(assigns) do
    ~H"""
    <div
      id="github-import"
      hidden={not @github_open?}
      class={[
        "mx-5 mb-3.5 rounded-md px-4 py-3.5",
        if(@total == 0, do: "border border-line", else: "bg-sunken")
      ]}
    >
      <.form
        id="github-import-form"
        for={@blank_form}
        phx-change="import_change"
        phx-submit="import_submit"
        autocomplete="off"
        class="flex flex-wrap items-end gap-x-3 gap-y-2"
      >
        <.input
          id="github-import-input"
          name="username"
          label="GitHub username"
          value={@import_name}
          autocomplete="username"
          spellcheck="false"
          readonly={@import != nil}
          aria-invalid={@import_error && @import_error.field? && "true"}
          aria-describedby={
            if(@import_error,
              do: "import-error import-limits",
              else: "import-limits"
            )
          }
          wrapper_class="mb-0 min-w-56 flex-1"
          class={[
            "block h-9 w-full max-w-md rounded-md border border-line-strong bg-page px-3 text-ink placeholder:text-muted hover:border-muted focus:border-ink-2 focus:shadow-input-focus focus:outline-none",
            @import_error && @import_error.field? && "!border-2 !border-danger"
          ]}
        />
        <.button
          id="github-import-submit"
          type="submit"
          busy={@import != nil}
          aria-describedby="import-limits"
        >
          <.skill_icon icon="github" size={12} />
          {if @import, do: "Reading…", else: "Read GitHub"}
        </.button>
      </.form>
      <div :if={@import_error} id="import-error" role="alert">
        <.field_error id="import-error-text" message={@import_error.message} />
      </div>
      <div id="import-line" class="mt-2.5 text-small text-ink-2">
        <progress
          :if={@import || @import_done}
          id="import-bar"
          aria-hidden="true"
          max="100"
          value={import_bar(assigns)}
          class="mb-2 block h-0.5 w-full overflow-hidden rounded-full bg-sunken accent-target-ink"
        ></progress>
        <span
          :if={@import}
          id="import-progress"
          class="inline-flex items-center gap-2.5"
        >
          <.skill_icon icon="github" size={16} />
          <.import_line run={@import} />
        </span>
        <p id="import-summary" role="status">
          <span :if={@import_done} class="inline-flex items-center gap-2.5">
            <.skill_icon icon="github" size={16} />
            <.import_line done={@import_done} />
          </span>
          <span
            :if={@import_done && @import_problem}
            id="import-problem"
            class="block text-danger"
          >
            {@import_problem}
          </span>
        </p>
        <p
          :if={@import_done && @import_done.thin?}
          id="thin-import-notice"
          role="status"
          class="mt-1 flex flex-wrap items-center gap-x-1.5 text-small text-ink-2"
        >
          These levels come from little GitHub code and may read low.
          <.button
            :if={@first_inferred}
            id="thin-import-edit"
            type="button"
            variant="quiet"
            phx-click="edit_levels"
          >
            Edit levels
          </.button>
        </p>
      </div>
      <ul
        id="import-repos"
        phx-update="stream"
        aria-label="Repos read"
        class="mt-2 flex flex-wrap gap-1.5 text-caption text-ink-2 empty:hidden"
      >
        <li
          :for={{dom_id, repo} <- @repos}
          id={dom_id}
          class="inline-flex h-5.5 items-center gap-1 rounded-full bg-sunken px-2"
        >
          <.icon
            :if={repo.status == :ok}
            name="hero-check-micro"
            class="size-3 text-target-ink"
          />
          <.icon
            :if={repo.status != :ok}
            name="hero-exclamation-circle-micro"
            class="size-3 text-muted"
          />
          {repo.name}<span :if={repo.status != :ok}>: {repo_note(repo.status)}</span>
        </li>
      </ul>
      <p id="import-limits" class="mt-2.5 text-caption text-muted">
        Reads public repos. An import uses about 12 GitHub requests (60 an hour without a token); public imports are cached for an hour. Imported skills stay marked Estimate until you confirm them.
      </p>
    </div>
    """
  end

  attr :total, :integer, required: true
  attr :add_open?, :boolean, required: true
  attr :add_form, :any, required: true
  attr :searched?, :boolean, required: true
  attr :results?, :boolean, required: true
  attr :results, :any, required: true, doc: "the :results stream"
  attr :adding, :map, default: nil, doc: "the picked skill waiting for its level"

  def add_panel(assigns) do
    assigns = assign(assigns, line: assigns.adding && ProfileEditor.add_form(assigns.adding))

    ~H"""
    <div
      id="add-skill-panel"
      hidden={@total > 0 and not @add_open?}
      class="mx-5 mb-3.5 rounded-md border border-line-strong bg-sunken px-4 py-3.5"
    >
      <.form
        id="add-skill-form"
        for={@add_form}
        phx-change="search"
        phx-submit="add"
        autocomplete="off"
      >
        <.input
          id="add-skill-q"
          field={@add_form[:q]}
          type="search"
          label="Add a skill"
          placeholder="Search skills, for example Elixir"
          autofocus={@add_open? or @total == 0}
          phx-debounce="150"
          wrapper_class="mb-0"
          label_class="mb-1 block text-caption font-semibold text-muted"
          class="block h-9.5 w-full max-w-md rounded-md border border-line-strong bg-page px-3 text-ink placeholder:text-muted hover:border-line-graph focus:border-ink focus:shadow-input-focus focus:outline-none"
        />
      </.form>
      <p :if={@searched? and not @results?} id="search-empty" class="mt-1.5 text-small text-muted">
        No skill matches that name, or you already have it.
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
      <.form
        :if={@adding}
        for={@line}
        id={@line.id}
        phx-change="add_change"
        phx-submit="add_save"
        class="mt-3 grid gap-3 rounded-md border border-line-strong bg-page px-4 py-3.5 shadow-card"
      >
        <p class="flex items-center gap-2.5 text-base font-semibold text-ink">
          <.skill_icon icon={@adding.skill.icon} kind={@adding.skill.kind} size={20} />
          {@adding.skill.name}
        </p>
        <.level_choice
          id="add"
          name={@line[:level].name}
          label={@adding.skill.name}
          level={@adding.level}
          kind={@adding.skill.kind}
        />
        <div class="flex flex-wrap items-end gap-3">
          <label for="add-years" class="flex flex-col gap-1 text-caption font-semibold text-muted">
            <span>Years <span class="font-medium">(optional)</span></span>
            <input
              id="add-years"
              type="number"
              name={@line[:years].name}
              value={@line[:years].value}
              min="0"
              max="80"
              step="0.5"
              inputmode="decimal"
              class="h-9.5 w-20 rounded-md border border-line-strong bg-page px-2.5 text-right text-base text-ink tabular-nums hover:border-line-graph focus:border-ink focus:shadow-input-focus focus:outline-none"
            />
          </label>
          <span class="ml-auto flex flex-wrap items-center gap-2.5">
            <span :if={!@adding.level} id="add-reason" class="text-small text-ink-2">
              Pick a level first
            </span>
            <.button
              id="add-cancel"
              type="button"
              phx-click="add_cancel"
              class="!h-10 !px-4 !text-base"
            >
              Cancel
            </.button>
            <button
              id="add-save"
              type="submit"
              disabled={!@adding.level}
              aria-describedby={!@adding.level && "add-reason"}
              class="inline-flex h-10 cursor-pointer items-center justify-center rounded-md border border-shell bg-shell px-4 text-base font-semibold whitespace-nowrap text-white transition-colors duration-(--dur-fast) hover:bg-shell-hover focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ink disabled:cursor-not-allowed disabled:border-line-strong disabled:bg-sunken disabled:text-muted"
            >
              Add {@adding.skill.name}
            </button>
          </span>
        </div>
      </.form>
    </div>
    """
  end

  attr :total, :integer, required: true
  attr :no_years?, :boolean, required: true
  attr :no_last_used?, :boolean, required: true
  attr :kinds, :list, required: true
  attr :counts, :map, required: true
  attr :streams, :any, required: true
  attr :family_names, :map, required: true

  def skills_table(assigns) do
    ~H"""
    <div id="skill-rows" phx-hook=".SkillRows" class="relative overflow-x-auto px-3 pb-1">
      <.focus_listener />
      <table
        id="skills-table"
        hidden={@total == 0}
        data-no-years={@no_years?}
        data-no-last-used={@no_last_used?}
        class="group/skills w-full min-w-190 table-fixed border-separate border-spacing-0 text-small max-[760px]:min-w-0"
      >
        <caption class="sr-only">
          Your skills by family: source, level, years and when last used.
        </caption>
        <colgroup>
          <col style="width: 52px" />
          <col style="width: 24%" />
          <col style="width: 17%" />
          <col />
          <col class="w-19 group-data-no-years/skills:w-0" />
          <col class="w-32 group-data-no-last-used/skills:w-0" />
        </colgroup>
        <thead>
          <tr class="text-caption font-label text-muted">
            <th scope="col" class={th_class()}><span class="sr-only">Edit</span></th>
            <th scope="col" class={[th_class(), "text-left"]}>Skill</th>
            <th scope="col" class={[th_class(), "text-left"]}>Source</th>
            <th scope="col" class={[th_class(), "text-left"]}>Level</th>
            <th scope="col" class={[th_class(), "text-right", hide_years()]}>Years</th>
            <th scope="col" class={[th_class(), "pl-9 text-left", hide_last_used()]}>Last used</th>
          </tr>
        </thead>
        <tbody
          :for={kind <- @kinds}
          id={"family-#{kind}"}
          phx-update="stream"
          hidden={@counts[kind] == 0}
        >
          <.entry
            :for={{dom_id, entry} <- @streams[kind]}
            id={dom_id}
            entry={entry}
            family_names={@family_names}
          />
        </tbody>
      </table>
    </div>
    <script :type={Phoenix.LiveView.ColocatedHook} name=".SkillRows">
      export default {
        buttons() { return Array.from(this.el.querySelectorAll("[data-row-button]")) },
        stop(button) {
          this.current = button.id
          this.buttons().forEach(b => b.setAttribute("tabindex", b === button ? "0" : "-1"))
        },
        rove() {
          const keep = (this.current && document.getElementById(this.current)) || this.buttons()[0]
          if (keep) this.stop(keep)
        },
        mounted() {
          this.rove()
          this.el.addEventListener("focusin", e => {
            if (e.target.matches("[data-row-button]")) this.stop(e.target)
          })
          this.el.addEventListener("keydown", e => {
            if (e.key === "Escape" && e.target.closest("[data-editor]")) {
              e.preventDefault()
              return this.pushEvent("cancel", {})
            }
            const buttons = this.buttons()
            const at = buttons.indexOf(e.target)
            const next = {ArrowDown: at + 1, ArrowUp: at - 1, Home: 0, End: buttons.length - 1}[e.key]
            if (at < 0 || next === undefined) return
            e.preventDefault()
            const target = buttons[Math.max(0, Math.min(next, buttons.length - 1))]
            this.stop(target)
            target.focus()
          })
        },
        updated() { this.rove() }
      }
    </script>
    """
  end

  attr :rubric, :list, required: true
  attr :rubric_note, :string, required: true

  def level_rubric(assigns) do
    ~H"""
    <div class="border-t border-line-strong px-4.5 py-2">
      <.button
        id="level-rubric-toggle"
        type="button"
        variant="quiet"
        class="group"
        aria-controls="level-rubric"
        aria-expanded="false"
        phx-click={
          JS.toggle_attribute({"hidden", "hidden"}, to: "#level-rubric")
          |> JS.toggle_attribute({"aria-expanded", "true", "false"})
        }
      >
        <.icon name="hero-book-open-micro" class="size-3.5 text-muted" /> What the levels mean
        <.icon
          name="hero-chevron-down-micro"
          class="size-3.5 transition-transform duration-200 group-aria-expanded:rotate-180"
        />
      </.button>
      <div
        id="level-rubric"
        hidden
        class="mt-2 mb-2.5 overflow-x-auto rounded-md border border-line-strong bg-page px-4 py-3"
      >
        <table class="w-full min-w-160 table-fixed border-collapse text-small">
          <caption class="sr-only">
            What each level means: years, what was built, how recent.
          </caption>
          <colgroup>
            <col style="width: 18%" />
            <col style="width: 20%" />
            <col />
            <col style="width: 22%" />
          </colgroup>
          <thead>
            <tr class="text-caption font-label text-muted">
              <th scope="col" class={[th_class(), "text-left"]}>Level</th>
              <th scope="col" class={[th_class(), "text-left"]}>Years</th>
              <th scope="col" class={[th_class(), "text-left"]}>What was built</th>
              <th scope="col" class={[th_class(), "text-left"]}>How recent</th>
            </tr>
          </thead>
          <tbody>
            <tr :for={level <- @rubric} id={"rubric-#{level.level}"}>
              <th scope="row" class={[rubric_td(), "font-semibold text-ink"]}>
                {level.level} · {level.name}
              </th>
              <td class={rubric_td()}>{level.years}</td>
              <td class={rubric_td()}>{level.depth}</td>
              <td class={rubric_td()}>{level.recency}</td>
            </tr>
          </tbody>
        </table>
        <p id="level-rubric-note" class="mt-2.5 text-caption text-muted">{@rubric_note}</p>
      </div>
    </div>
    """
  end

  defp td, do: "h-12 truncate border-t border-line px-3 align-middle whitespace-nowrap"

  defp hide_years,
    do:
      "group-data-no-years/skills:invisible group-data-no-years/skills:border-0 group-data-no-years/skills:px-0"

  defp hide_last_used,
    do:
      "group-data-no-last-used/skills:invisible group-data-no-last-used/skills:border-0 group-data-no-last-used/skills:px-0"

  defp rubric_td, do: "border-b border-line px-3 py-2.5 text-left align-top text-ink-2"

  @doc "The entry a profile row renders as, open or not."
  @spec row_entry(Switchback.Learners.ProfileSkill.t(), integer() | nil) :: map()
  def row_entry(%{skill: skill} = profile_skill, open_id) do
    %{
      type: :row,
      dom: "skill-#{skill.id}",
      skill_id: skill.id,
      kind: skill.kind,
      icon: skill.icon,
      custom?: not is_nil(skill.learner_id),
      name: skill.name,
      level: profile_skill.level,
      years: profile_skill.years,
      last_used_on: profile_skill.last_used_on,
      source: profile_skill.source,
      evidence: profile_skill.evidence,
      confirmed: profile_skill.confirmed,
      open?: open_id == skill.id,
      draft: nil
    }
  end

  attr :id, :string, required: true
  attr :entry, :map, required: true
  attr :family_names, :map, required: true

  def entry(%{entry: %{type: :head}} = assigns) do
    ~H"""
    <tr id={@id} data-family>
      <th
        colspan="6"
        scope="rowgroup"
        class="h-11 px-3 pt-2 text-left align-middle text-small font-medium text-muted"
      >
        <span class={[
          "inline-flex h-6 items-center rounded-[5px] px-2.25 text-small font-bold text-white",
          family_fill(@entry.kind)
        ]}>
          {@family_names[@entry.kind]}
        </span>
        <span class="ml-2.5 tabular-nums">{@entry.count}</span>
        {if @entry.count == 1, do: "skill", else: "skills"}
      </th>
    </tr>
    """
  end

  def entry(%{entry: %{type: :row}} = assigns) do
    {source_label, source_icon} = Map.fetch!(@sources, assigns.entry.source)
    years = assigns.entry.years
    hint = ProfileEditor.suggest(assigns.entry.level, years)

    assigns =
      assign(assigns,
        source_label: source_label,
        source_icon: source_icon,
        years_text: ProfileEditor.format_years(years),
        hint:
          hint &&
            "#{ProfileEditor.format_years(years)} years usually reads as #{ProfileEditor.level_label(hint)}"
      )

    ~H"""
    <tr id={@id} data-row data-open={@entry.open?} class="group/row">
      <td data-cell="toggle" class={[td(), "pr-0 pl-2.5"]}>
        <button
          id={"toggle-#{@entry.skill_id}"}
          type="button"
          data-row-button
          phx-click="toggle"
          phx-value-id={@entry.skill_id}
          aria-expanded={to_string(@entry.open?)}
          aria-controls={"skill-detail-#{@entry.skill_id}"}
          aria-label={"#{if @entry.open?, do: "Close", else: "Edit"} #{@entry.name}"}
          class="group inline-grid size-8.5 cursor-pointer place-items-center rounded-md text-muted transition-colors duration-(--dur-fast) hover:bg-sunken hover:text-ink aria-expanded:bg-sunken aria-expanded:text-ink"
        >
          <.icon
            name="hero-chevron-down-micro"
            class="size-4.5 transition-transform duration-200 group-aria-expanded:rotate-180"
          />
        </button>
      </td>
      <th scope="row" data-cell="skill" class={[td(), "text-left font-normal"]}>
        <span class="flex items-center gap-2.75">
          <.skill_icon icon={@entry.icon} kind={@entry.kind} custom={@entry.custom?} size={20} />
          <span
            class="truncate text-[15.5px] font-semibold text-ink group-data-open/row:font-bold"
            title={@entry.name}
          >
            {@entry.name}
          </span>
        </span>
      </th>
      <td data-cell="source" class={[td(), "text-ink-2"]}>
        <span id={"source-#{@entry.skill_id}"} class="inline-flex items-center gap-2">
          <.icon :if={@source_icon} name={@source_icon} class="size-4 text-muted" />
          <span :if={!@source_icon} class="inline-flex text-muted">
            <.skill_icon icon="github" size={16} />
          </span>
          {@source_label}
        </span>
      </td>
      <td data-cell="level" class={[td(), "overflow-visible"]}>
        <span class="flex items-center gap-x-2.5 gap-y-1.5 max-[760px]:flex-wrap">
          <.level_line
            id={"level-line-#{@entry.skill_id}"}
            level={@entry.level}
            kind={@entry.kind}
            estimate={!@entry.confirmed}
          />
          <.button
            :if={!@entry.confirmed}
            id={"confirm-row-#{@entry.skill_id}"}
            type="button"
            variant="small"
            tabindex="-1"
            phx-click="confirm"
            phx-value-id={@entry.skill_id}
            aria-label={"Confirm #{@entry.name}"}
          >
            Confirm
          </.button>
        </span>
      </td>
      <td
        id={"years-cell-#{@entry.skill_id}"}
        data-cell="years"
        class={[td(), "text-right text-[15.5px] text-ink tabular-nums", hide_years()]}
      >
        <span
          :if={@hint}
          id={"years-mark-#{@entry.skill_id}"}
          class="mr-1.5 inline-block size-2 rounded-full bg-partial-edge align-middle"
          title={@hint}
        ><span class="sr-only">{@hint}</span></span>
        <.dash :if={is_nil(@years_text)} label="no years given" />
        {@years_text}<span :if={@years_text} class="hidden max-[760px]:inline"> yrs</span>
      </td>
      <td
        id={"last-used-cell-#{@entry.skill_id}"}
        data-cell="last"
        class={[td(), "pl-9 text-[15.5px] text-ink-2 tabular-nums", hide_last_used()]}
      >
        <.dash :if={is_nil(@entry.last_used_on)} label="not known" />
        {@entry.last_used_on && Calendar.strftime(@entry.last_used_on, "%b %Y")}
      </td>
    </tr>
    """
  end

  def entry(%{entry: %{type: :detail}} = assigns) do
    ~H"""
    <tr id={@id} data-detail hidden={!@entry.open?}>
      <td colspan="6" class="px-5 pb-3.5 pl-15.5 max-[760px]:px-3.5">
        <p :if={@entry.evidence} id={"evidence-#{@entry.skill_id}"} class="pb-2 text-small text-ink-2">
          <b class="font-semibold text-ink">Evidence:</b> {@entry.evidence}
        </p>
        <.skill_editor :if={@entry.open? and @entry.draft} entry={@entry} draft={@entry.draft} />
      </td>
    </tr>
    """
  end

  attr :label, :string, required: true

  defp dash(assigns) do
    ~H|<span aria-hidden="true">—</span><span class="sr-only">{@label}</span>|
  end

  attr :run, :map, default: nil, doc: "the import under way"
  attr :done, :map, default: nil, doc: "the finished import's summary"

  defp import_line(%{run: %{read: read, skipped: skipped, total: total}} = assigns) do
    assigns = assign(assigns, line: "#{read + skipped}#{if total, do: " of #{total}"}")

    ~H"""
    Reading repos… {@line} done
    """
  end

  defp import_line(%{done: %{repos: repos} = done} = assigns) do
    read = Enum.count(repos, &(&1.status == :ok))
    skipped = length(repos) - read

    line =
      [
        "Read #{read} of #{length(repos)} repos",
        if(skipped > 0,
          do: "#{skipped} skipped: #{Enum.map_join(done.skipped_reasons, ", ", &skip_text/1)}"
        ),
        added_text(done)
      ]
      |> Enum.reject(&is_nil/1)
      |> Enum.join(" · ")

    assigns = assign(assigns, :line, line)

    ~H"""
    {@line}
    """
  end

  defp import_line(assigns), do: ~H""

  @skip_text %{
    timeout: "timed out",
    crashed: "could not be read",
    not_found: "not found",
    rate_limited: "rate limited",
    too_large: "too large",
    unreachable: "unreachable"
  }

  defp skip_text(reason), do: Map.fetch!(@skip_text, reason)

  defp repo_note({:skipped, reason}), do: skip_text(reason)

  defp import_bar(%{import: %{read: read, skipped: skipped, total: total}}),
    do: Intake.percent(read + skipped, total)

  defp import_bar(%{import_done: %{}}), do: 100

  defp added_text(%{added: 0, kept: 0, failed: failed}) when failed > 0, do: "no skills saved"
  defp added_text(%{added: 0, kept: 0}), do: "no skills found"
  defp added_text(%{added: 0}), do: "nothing new to add"
  defp added_text(%{added: 1}), do: "1 skill added"
  defp added_text(%{added: added}), do: "#{added} skills added"
end
