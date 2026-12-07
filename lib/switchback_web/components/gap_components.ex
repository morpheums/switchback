defmodule SwitchbackWeb.GapComponents do
  @moduledoc "Gap analysis pieces: where a skip credit comes from, the check action and detail, and the add-a-skill panel."
  use SwitchbackWeb, :html

  @doc """
  The label saying where a skip credit comes from; text and an icon, never colour alone.

  `compact` is the route rows' form: a checked credit is an icon named and titled by its text,
  and the generic estimate is visually hidden text.
  """
  attr :helper, :map, required: true
  attr :compact, :boolean, default: false

  def credit_source(%{compact: true} = assigns) do
    assigns = assign(assigns, :source, source(assigns.helper))

    ~H"""
    <span
      :if={@source.basis == "checked"}
      data-part="credit-source"
      data-basis="checked"
      title={@source.text}
      class="inline-flex shrink-0 text-ink-2"
    >
      <.icon name="hero-check-badge-micro" class="size-3.5" />
      <span class="sr-only">, {@source.text}</span>
    </span>
    <span
      :if={@source.basis != "checked"}
      data-part="credit-source"
      data-basis={@source.basis}
      class="sr-only"
    >
      , {@source.text}
    </span>
    """
  end

  def credit_source(assigns) do
    assigns = assign(assigns, :source, source(assigns.helper))

    ~H"""
    <span
      data-part="credit-source"
      data-basis={@source.basis}
      title={@source.text}
      class="inline-flex min-w-0 items-center gap-1 text-caption font-label text-ink-2"
    >
      <.icon :if={@source.basis == "checked"} name="hero-check-badge-micro" class="size-3.5 shrink-0" />
      <span class="truncate">{@source.text}</span>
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
    <span :if={!@coach?} id="check-skips-reason" class="w-full text-caption text-muted">
      The AI coach is off: ANTHROPIC_API_KEY is not set.
    </span>
    """
  end

  @doc "The question, quoted answer, reason and date of one check, with the Clear check button."
  attr :check, :map, required: true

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
          {verdict(@check.verdict)} · {Calendar.strftime(@check.updated_at, "%-d %b %Y")}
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

  attr :add_form, :any, required: true
  attr :query, :string, required: true
  attr :searched?, :boolean, required: true
  attr :results?, :boolean, required: true
  attr :results, :any, required: true
  attr :custom_open?, :boolean, required: true
  attr :custom_form, :any, required: true
  attr :custom_errors, :list, required: true
  attr :kind_options, :list, required: true

  def add_panel(assigns) do
    ~H"""
    <div id="add-goal-skill-panel" hidden class="mx-5 mb-3.5 rounded-md bg-sunken px-4 py-3.5">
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
          class={input_class()}
        />
      </.form>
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
      <p :if={@searched? and not @results?} id="search-empty" class="mt-1.5 text-small text-muted">
        Nothing in the graph matches. The last option adds it as a custom skill, which only you see.
      </p>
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
    </div>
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
    "block h-9 w-full rounded-md border border-line-strong bg-page px-3 text-ink placeholder:text-muted hover:border-muted focus:border-ink-2 focus:shadow-input-focus focus:outline-none aria-[invalid=true]:border-2 aria-[invalid=true]:border-danger"
  end
end
