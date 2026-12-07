defmodule SwitchbackWeb.ProfileComponents do
  @moduledoc """
  The skill profile's markup: the GitHub import panel, the add-a-skill panel, the skills table and
  the level rubric.

  The host LiveView handles `"import_change"`, `"import_submit"`, `"edit_levels"`, `"search"`,
  `"add"`, `"add_result"`, `"update_row"`, `"confirm"`, `"toggle"` and `"remove"`.
  """
  use SwitchbackWeb, :html

  import SwitchbackWeb.SessionComponents, only: [today_link: 1]

  alias Switchback.Intake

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
          :if={@marks.ribbon != :progress and @check_levels?}
          id="check-levels-field"
          title="Next: check your levels"
          meta="The coach asks a few questions and sets a level only when you confirm it."
        >
          <.button
            id="check-levels"
            type="button"
            variant="go"
            phx-click="check_levels"
            data-coach-action="unfold"
            data-coach-drawer
          >
            Check my levels with the coach <.icon name="hero-sparkles" class="size-3.5" />
          </.button>
          <.link
            id="to-goal"
            navigate={~p"/goal"}
            class="text-small text-ink-2 underline decoration-line-graph underline-offset-3 hover:text-ink hover:decoration-ink"
          >
            Continue to Goal
          </.link>
        </.continue_field>
        <.continue_field
          :if={@marks.ribbon != :progress and not @check_levels?}
          title="Next: set your goal"
          meta="Your profile is enough to start. Estimates can be confirmed any time."
        >
          <.button id="to-goal" navigate={~p"/goal"} variant="go">
            Continue to Goal <.icon name="hero-arrow-right" class="size-3.5" />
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

  def add_panel(assigns) do
    ~H"""
    <div
      id="add-skill-panel"
      hidden={@total > 0 and not @add_open?}
      class="mx-5 mb-3.5 rounded-md bg-sunken px-4 py-3.5"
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
          autofocus={@add_open?}
          phx-debounce="150"
          wrapper_class="mb-0"
          class="block h-9 w-full max-w-md rounded-md border border-line-strong bg-page px-3 text-ink placeholder:text-muted hover:border-muted focus:border-ink-2 focus:shadow-input-focus focus:outline-none"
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
  attr :level_names, :list, required: true
  attr :coach?, :boolean, default: true

  def skills_table(assigns) do
    ~H"""
    <div class="relative overflow-x-auto px-5 pb-4.5">
      <.focus_listener />
      <table
        id="skills-table"
        hidden={@total == 0}
        data-no-years={@no_years?}
        data-no-last-used={@no_last_used?}
        class="group/skills w-full min-w-190 table-fixed border-collapse text-small"
      >
        <caption class="sr-only">
          Your skills by family: source, level, years and when last used.
        </caption>
        <colgroup>
          <col style="width: 24%" />
          <col style="width: 18%" />
          <col />
          <col class="w-18 group-data-no-years/skills:w-0" />
          <col class="w-26 group-data-no-last-used/skills:w-0" />
          <col style="width: 48px" />
        </colgroup>
        <thead>
          <tr class="text-caption font-label text-muted">
            <th scope="col" class={[th_class(), "text-left"]}>Skill</th>
            <th scope="col" class={[th_class(), "text-left"]}>Source</th>
            <th scope="col" class={[th_class(), "text-left"]}>Level</th>
            <th
              scope="col"
              class={[
                th_class(),
                "text-right",
                hide_years()
              ]}
            >
              Years
            </th>
            <th
              scope="col"
              class={[
                th_class(),
                "text-right",
                hide_last_used()
              ]}
            >
              Last used
            </th>
            <th scope="col" class={th_class()}><span class="sr-only">Details</span></th>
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
            level_names={@level_names}
            coach?={@coach?}
          />
        </tbody>
      </table>
    </div>
    """
  end

  attr :rubric, :list, required: true
  attr :rubric_note, :string, required: true

  def level_rubric(assigns) do
    ~H"""
    <div class="px-5 pb-4.5">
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
        What the levels mean
        <.icon
          name="hero-chevron-down-micro"
          class="size-3.5 transition-transform duration-200 group-aria-expanded:rotate-180"
        />
      </.button>
      <div id="level-rubric" hidden class="mt-2 overflow-x-auto rounded-md bg-sunken px-4 py-3.5">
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
            <tr
              :for={level <- @rubric}
              id={"rubric-#{level.level}"}
              class="scroll-mt-24 target:bg-page"
            >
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

  # The anchor jumps to the line, so the folded rubric opens first.
  defp open_rubric do
    JS.remove_attribute("hidden", to: "#level-rubric")
    |> JS.set_attribute({"aria-expanded", "true"}, to: "#level-rubric-toggle")
  end

  defp td_wrapping, do: "h-12 overflow-hidden border-b border-line px-3 align-middle"
  defp td, do: [td_wrapping(), "truncate whitespace-nowrap"]

  defp hide_years,
    do:
      "group-data-no-years/skills:invisible group-data-no-years/skills:border-0 group-data-no-years/skills:px-0"

  defp hide_last_used,
    do:
      "group-data-no-last-used/skills:invisible group-data-no-last-used/skills:border-0 group-data-no-last-used/skills:px-0"

  defp rubric_td, do: "border-b border-line px-3 py-2.5 text-left align-top text-ink-2"

  attr :id, :string, required: true
  attr :entry, :map, required: true
  attr :family_names, :map, required: true
  attr :level_names, :list, required: true
  attr :coach?, :boolean, default: true

  def entry(%{entry: %{type: :head}} = assigns) do
    ~H"""
    <tr id={@id}>
      <th
        colspan="6"
        scope="rowgroup"
        class="h-10 border-b border-line-strong px-3 pt-3 text-left align-bottom text-small font-semibold text-ink-2"
      >
        {@family_names[@entry.kind]}<span class="ml-1.5 font-normal text-muted">{@entry.count}</span>
      </th>
    </tr>
    """
  end

  def entry(%{entry: %{type: :row}} = assigns) do
    {source_label, source_icon} = Map.fetch!(@sources, assigns.entry.source)
    assigns = assign(assigns, source_label: source_label, source_icon: source_icon)

    ~H"""
    <tr id={@id} class={@entry.open? && "[&>*]:border-b-transparent [&>*]:bg-sunken"}>
      <th scope="row" class={[td(), "text-left font-normal"]}>
        <span class="flex items-center gap-2">
          <.skill_icon icon={@entry.icon} kind={@entry.kind} custom={@entry.custom?} />
          <span class="truncate text-base font-semibold text-ink" title={@entry.name}>
            {@entry.name}
          </span>
        </span>
      </th>
      <td class={td()}>
        <span
          id={"source-#{@entry.skill_id}"}
          class="inline-flex h-5.5 items-center gap-1 rounded-full bg-page px-2 text-caption font-label text-ink-2 shadow-[inset_0_0_0_1px_var(--color-line-strong)]"
        >
          <span :if={@source_icon} class="inline-flex text-muted">
            <.icon name={@source_icon} class="size-3" />
          </span>
          <span :if={!@source_icon} class="inline-flex text-muted">
            <.skill_icon icon="github" size={12} />
          </span>
          {@source_label}
        </span>
      </td>
      <td class={[td_wrapping(), "py-1.5"]}>
        <.form
          id={@entry.form.id}
          for={@entry.form}
          phx-change="update_row"
          class="flex flex-wrap items-center gap-x-2.5 gap-y-1"
        >
          <input type="hidden" name={@entry.form[:skill_id].name} value={@entry.skill_id} />
          <span id={"levels-label-#{@entry.skill_id}"} class="sr-only">{@entry.name} level</span>
          <div
            id={"levels-#{@entry.skill_id}"}
            role="radiogroup"
            tabindex="-1"
            aria-labelledby={"levels-label-#{@entry.skill_id}"}
            class="flex"
          >
            <%= for n <- 1..5 do %>
              <input
                type="radio"
                class="peer sr-only"
                id={"level-#{@entry.skill_id}-#{n}"}
                name={@entry.form[:level].name}
                value={n}
                checked={@entry.level == n}
              />
              <label
                for={"level-#{@entry.skill_id}-#{n}"}
                class="flex size-6 cursor-pointer items-center justify-center rounded-xs peer-focus-visible:outline-2 peer-focus-visible:outline-offset-1 peer-focus-visible:outline-ink"
              >
                <span class="sr-only">{n}, {Enum.at(@level_names, n - 1)}</span>
                <span
                  aria-hidden="true"
                  class={[
                    "w-5",
                    meter_cell(
                      n <= @entry.level,
                      n <= @entry.level and !@entry.confirmed,
                      @entry.level
                    )
                  ]}
                />
              </label>
            <% end %>
          </div>
          <a
            id={"level-link-#{@entry.skill_id}"}
            href={"#rubric-#{@entry.level}"}
            phx-click={open_rubric()}
            class="text-small text-ink-2 underline decoration-line-strong underline-offset-3 hover:text-ink"
          >
            {@entry.level} · {Enum.at(@level_names, @entry.level - 1)}<span class="sr-only">: what this level means</span>
          </a>
          <span
            :if={!@entry.confirmed}
            data-inferred
            class="inline-flex h-5 shrink-0 items-center rounded-full border border-dashed border-ink-2 px-1.75 text-tick font-semibold whitespace-nowrap text-ink-2"
          >
            Estimate
          </span>
          <.button
            :if={!@entry.confirmed and !@coach?}
            id={"confirm-row-#{@entry.skill_id}"}
            type="button"
            variant="small"
            phx-click="confirm"
            phx-value-id={@entry.skill_id}
            aria-label={"Confirm #{@entry.name}"}
          >
            Confirm
          </.button>
        </.form>
      </td>
      <td
        id={"years-cell-#{@entry.skill_id}"}
        class={[
          td(),
          "text-right font-semibold text-ink",
          hide_years()
        ]}
      >
        <.dash :if={is_nil(@entry.years)} label="no years given" />
        {@entry.years && format_years(@entry.years)}
      </td>
      <td
        id={"last-used-cell-#{@entry.skill_id}"}
        class={[
          td(),
          "text-right",
          hide_last_used()
        ]}
      >
        <.dash :if={is_nil(@entry.last_used_on)} label="not known" />
        {@entry.last_used_on && Calendar.strftime(@entry.last_used_on, "%b %Y")}
      </td>
      <td class={[td(), "pr-1 pl-2 text-right"]}>
        <button
          id={"toggle-#{@entry.skill_id}"}
          type="button"
          phx-click="toggle"
          phx-value-id={@entry.skill_id}
          aria-expanded={to_string(@entry.open?)}
          aria-controls={"skill-detail-#{@entry.skill_id}"}
          aria-label={"#{if @entry.open?, do: "Close", else: "Open"} #{@entry.name}"}
          class="group inline-grid size-8 place-items-center rounded-sm text-ink-2 hover:bg-ink/6"
        >
          <.icon
            name="hero-chevron-down-micro"
            class="size-4 transition-transform duration-200 group-aria-expanded:rotate-180"
          />
        </button>
      </td>
    </tr>
    """
  end

  def entry(%{entry: %{type: :detail}} = assigns) do
    ~H"""
    <tr id={@id} hidden={!@entry.open?}>
      <td colspan="6" class="p-0 pb-2.5">
        <div class="mx-2 flex flex-wrap items-start gap-x-4.5 gap-y-2 rounded-md bg-sunken px-3 py-2.5 text-small text-ink-2">
          <div class="basis-full">
            <.error_summary
              id={"row-errors-#{@entry.skill_id}"}
              problems={row_problems(@entry.skill_id, @entry.errors)}
            />
          </div>
          <p :if={@entry.evidence} id={"evidence-#{@entry.skill_id}"} class="py-1.5">
            <b class="font-semibold text-ink">Evidence:</b> {@entry.evidence}
          </p>
          <.input
            id={"years-#{@entry.skill_id}"}
            field={@entry.form[:years]}
            form={@entry.form.id}
            type="number"
            label="Years"
            min="0"
            max="80"
            step="0.5"
            phx-debounce="400"
            wrapper_class="flex flex-wrap items-center gap-x-1.5 [&>p]:basis-full"
            label_class="mr-1.5 text-caption text-muted"
            class="h-7.5 w-16 rounded-sm border border-line-strong bg-page px-2 focus:border-ink-2 focus:shadow-input-focus focus:outline-none"
          />
          <.field_error
            :for={msg <- level_errors(@entry.errors)}
            id={"level-error-#{@entry.skill_id}"}
            message={msg}
          />
          <span class="ml-auto flex gap-1.5">
            <.button
              :if={!@entry.confirmed}
              id={"confirm-#{@entry.skill_id}"}
              type="button"
              variant="small"
              phx-click="confirm"
              phx-value-id={@entry.skill_id}
            >
              Confirm
            </.button>
            <.button
              id={"remove-#{@entry.skill_id}"}
              type="button"
              variant="quiet"
              class="!h-6.5 !text-caption"
              phx-click="remove"
              phx-value-id={@entry.skill_id}
              aria-label={"Remove #{@entry.name}"}
            >
              Remove
            </.button>
          </span>
        </div>
      </td>
    </tr>
    """
  end

  defp level_errors(errors), do: translate_errors(errors, :level)

  attr :label, :string, required: true

  defp dash(assigns) do
    ~H|<span aria-hidden="true">—</span><span class="sr-only">{@label}</span>|
  end

  defp format_years(years) when years == trunc(years), do: trunc(years)
  defp format_years(years), do: years

  @doc "The first error for a row's years and level, each paired with the DOM id of its control."
  def row_problems(skill_id, errors) do
    for {field, dom} <- [years: "years-#{skill_id}", level: "levels-#{skill_id}"],
        message <- Enum.take(translate_errors(errors, field), 1),
        do: {dom, message}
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
