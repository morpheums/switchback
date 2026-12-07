defmodule SwitchbackWeb.SkillEditor do
  @moduledoc """
  The open row's editor on Skill profile, and the add line's level control.

  The host LiveView handles `"draft"`, `"apply"`, `"cancel"`, `"use_level"`, `"remove"`,
  `"add_change"`, `"add_save"` and `"add_cancel"`. Nothing is saved before Apply or Add.
  """
  use SwitchbackWeb, :html

  alias Switchback.Skills.Rubric
  alias SwitchbackWeb.ProfileEditor

  @doc "The editor: the level control with its rubric line, years, last used, the suggestion and Apply."
  attr :entry, :map, required: true, doc: "the open row"
  attr :draft, ProfileEditor, required: true

  def skill_editor(assigns) do
    %{draft: draft, entry: entry} = assigns
    form = ProfileEditor.form(draft)

    assigns =
      assign(assigns,
        id: entry.skill_id,
        form: form,
        dirty?: ProfileEditor.dirty?(draft),
        was:
          ProfileEditor.years_changed?(draft) &&
            (ProfileEditor.format_years(draft.before.years) || "blank"),
        suggestion: ProfileEditor.suggestion(draft),
        years_error: first_error(form, :years),
        last_used_error: first_error(form, :last_used_on),
        level_error: first_error(form, :level)
      )

    ~H"""
    <div id={"editor-#{@id}"} data-editor class="border-t border-line pt-2.5">
      <.form
        for={@form}
        id={@form.id}
        phx-change="draft"
        phx-submit="apply"
        class="sb-editor grid gap-y-3"
      >
        <p
          :if={@draft.guard?}
          id={"editor-guard-#{@id}"}
          role="alert"
          class="flex items-center gap-2 text-base font-medium text-ink"
        >
          <.icon name="hero-exclamation-circle" class="size-4 shrink-0 text-partial-edge" />
          Apply or cancel your changes to {@entry.name} first.
        </p>
        <div class="grid grid-cols-[minmax(0,480px)_minmax(0,1fr)] items-center gap-x-7 gap-y-3 max-[760px]:grid-cols-1">
          <.level_choice
            id={@id}
            name={@form[:level].name}
            label={@entry.name}
            level={@draft.level}
            kind={@entry.kind}
            describedby={"rubric-line-#{@id}"}
          />
          <div class="text-base text-ink-2">
            <.rubric_line
              :for={level <- Rubric.levels()}
              id={if(level.level == @draft.level, do: "rubric-line-#{@id}")}
              level={level}
              chosen?={level.level == @draft.level}
            />
            <.field_error id={"levels-#{@id}-error"} message={@level_error} />
          </div>
        </div>
        <div class="flex flex-wrap items-end gap-3.5">
          <div class="flex flex-col gap-1">
            <label for={"years-#{@id}"} class="text-caption font-semibold text-muted">
              Years<span :if={@was} id={"years-was-#{@id}"} class="ml-1 font-medium text-muted">was
              <span class="tabular-nums">{@was}</span></span>
            </label>
            <input
              id={"years-#{@id}"}
              type="number"
              name={@form[:years].name}
              value={@form[:years].value}
              min="0"
              max="80"
              step="0.5"
              inputmode="decimal"
              phx-debounce="200"
              aria-invalid={@years_error && "true"}
              aria-describedby={@years_error && "years-#{@id}-error"}
              class={[
                field(),
                "w-20 text-right",
                @was && "border-ink",
                @years_error && "!border-2 !border-danger"
              ]}
            />
          </div>
          <div class="flex flex-col gap-1">
            <label for={"last-used-#{@id}"} class="text-caption font-semibold text-muted">
              Last used
            </label>
            <input
              id={"last-used-#{@id}"}
              type="month"
              name={@form[:last_used].name}
              value={@form[:last_used].value}
              placeholder="2026-04"
              aria-invalid={@last_used_error && "true"}
              aria-describedby={@last_used_error && "last-used-#{@id}-error"}
              class={[field(), "w-44", @last_used_error && "!border-2 !border-danger"]}
            />
          </div>
          <div id={"suggest-#{@id}"} role="status" class="contents">
            <div
              :if={@suggestion}
              class="flex min-h-9.5 flex-wrap items-center gap-2.5 rounded-md border border-line-strong bg-sunken py-1 pr-1 pl-3 text-small text-ink-2"
            >
              <.icon name="hero-light-bulb" class="size-4 shrink-0 text-ink-2" />
              <span>
                {elem(@suggestion, 0)} years usually reads as {ProfileEditor.level_label(
                  elem(@suggestion, 1)
                )}.
              </span>
              <.button
                id={"use-level-#{@id}"}
                type="button"
                variant="small"
                phx-click="use_level"
                phx-value-level={elem(@suggestion, 1)}
              >
                Use {ProfileEditor.level_label(elem(@suggestion, 1))}
              </.button>
            </div>
          </div>
          <div class="ml-auto flex flex-wrap items-center gap-2.5 max-[760px]:ml-0 max-[760px]:w-full">
            <.button
              id={"remove-#{@id}"}
              type="button"
              variant="quiet"
              phx-click="remove"
              phx-value-id={@id}
              aria-label={"Remove #{@entry.name}"}
              class="mr-2 max-[760px]:order-last max-[760px]:mr-0"
            >
              Remove
            </.button>
            <span
              :if={@dirty?}
              id={"unsaved-#{@id}"}
              class="mr-1.5 inline-flex items-center gap-1.75 text-small whitespace-nowrap text-ink-2 max-[760px]:w-full"
            >
              <span aria-hidden="true" class="size-2 rounded-full bg-partial-edge"></span>
              Unsaved changes
            </span>
            <button
              id={"cancel-#{@id}"}
              type="button"
              phx-click="cancel"
              class={[action(), "border-line-strong bg-page text-ink hover:border-line-graph"]}
            >
              Cancel
            </button>
            <button
              id={"apply-#{@id}"}
              type="submit"
              class={[
                action(),
                "border-shell bg-shell text-white hover:border-shell-hover hover:bg-shell-hover"
              ]}
            >
              Apply
            </button>
          </div>
        </div>
        <.field_error id={"last-used-#{@id}-error"} message={@last_used_error} />
        <.field_error id={"years-#{@id}-error"} message={@years_error} />
      </.form>
    </div>
    """
  end

  @doc "Five real radios drawn as five stops on the family line, each labelled with its number and name."
  attr :id, :any, required: true, doc: "the prefix of each radio's id"
  attr :name, :string, required: true
  attr :label, :string, required: true, doc: "the skill the level is for"
  attr :level, :integer, default: nil, doc: "the checked level, or nil before one is chosen"
  attr :kind, :atom, required: true
  attr :describedby, :string, default: nil

  def level_choice(assigns) do
    assigns = assign(assigns, names: Enum.with_index(Rubric.names(), 1))

    ~H"""
    <fieldset
      id={"levels-#{@id}"}
      role="radiogroup"
      tabindex="-1"
      aria-describedby={@describedby}
      class="level-choice min-w-0 focus:outline-none"
      style={"--line: var(--color-family-#{@kind}); --sel: #{@level || 1}"}
      data-chosen={@level && "true"}
    >
      <legend class="mb-0.5 text-caption font-semibold text-muted">
        Level<span class="sr-only"> of {@label}</span>
      </legend>
      <div class="relative">
        <div class="level-track" aria-hidden="true"><span></span></div>
        <div class="level-opts">
          <label
            :for={{name, n} <- @names}
            for={"level-#{@id}-#{n}"}
            class="level-opt"
            data-n={n}
            data-state={stop_state(n, @level)}
          >
            <input
              type="radio"
              id={"level-#{@id}-#{n}"}
              name={@name}
              value={n}
              checked={n == @level}
              class="peer sr-only"
            />
            <span class="level-stop" aria-hidden="true"></span>
            <span class="level-pill"><span class="font-bold text-ink tabular-nums">{n}</span> {name}</span>
          </label>
        </div>
      </div>
    </fieldset>
    """
  end

  attr :id, :string, default: nil
  attr :level, :map, required: true
  attr :chosen?, :boolean, required: true

  defp rubric_line(assigns) do
    ~H"""
    <p
      id={@id}
      data-rubric={@level.level}
      data-chosen={@chosen? && "true"}
      class="max-w-[62ch] text-pretty"
    >
      <b class="font-bold text-ink">{@level.name}</b>
      · {@level.years} · {@level.depth} · {@level.recency}
    </p>
    """
  end

  defp stop_state(n, level) when is_integer(level) and n < level, do: "passed"
  defp stop_state(n, n), do: "chosen"
  defp stop_state(_n, _level), do: "ahead"

  defp first_error(form, field),
    do: form[field].errors |> Enum.map(&translate_error/1) |> List.first()

  defp field do
    "h-9.5 rounded-md border border-line-strong bg-page px-2.5 text-base text-ink tabular-nums transition-[border-color,box-shadow] duration-(--dur-fast) hover:border-line-graph focus:border-ink focus:shadow-input-focus focus:outline-none"
  end

  defp action do
    "inline-flex h-10 cursor-pointer items-center justify-center rounded-md border px-4 text-base font-semibold whitespace-nowrap transition-[background-color,border-color,translate] duration-(--dur-fast) ease-out active:translate-y-px focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ink"
  end
end
