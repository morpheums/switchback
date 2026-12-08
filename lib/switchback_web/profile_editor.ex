defmodule SwitchbackWeb.ProfileEditor do
  @moduledoc """
  Skill profile's drafts: the open row's level, years and last used before Apply, the add line's
  level before Add, and the years-versus-level suggestion. Nothing here touches the database.
  """
  import Phoenix.Component, only: [to_form: 2]

  alias Switchback.Clock
  alias Switchback.Learners.ProfileSkill
  alias Switchback.Skills.Rubric

  defstruct [:before, :level, years: "", last_used: "", errors: [], guard?: false]

  @type t :: %__MODULE__{
          before: ProfileSkill.t(),
          level: 1..5,
          years: String.t(),
          last_used: String.t(),
          errors: keyword(),
          guard?: boolean()
        }

  @level_names Rubric.names()

  @doc "A draft that starts as the saved row."
  @spec open(ProfileSkill.t()) :: t()
  def open(%ProfileSkill{} = row) do
    %__MODULE__{
      before: row,
      level: row.level,
      years: format_years(row.years) || "",
      last_used: month(row.last_used_on)
    }
  end

  @doc "The draft after a change event; a change clears the last Apply's errors and the guard line."
  @spec change(t(), map()) :: t()
  def change(%__MODULE__{} = draft, params) do
    %{
      draft
      | level: parse_level(params["level"]) || draft.level,
        years: String.trim(params["years"] || draft.years),
        last_used: pick_last_used(draft.last_used, params),
        errors: [],
        guard?: false
    }
  end

  @doc "Whether the draft differs from the saved row."
  @spec dirty?(t() | nil) :: boolean()
  def dirty?(%__MODULE__{before: before} = draft) do
    draft.level != before.level or years_changed?(draft) or
      last_used_on(draft.last_used) != before.last_used_on
  end

  def dirty?(nil), do: false

  @doc "Whether the draft's years differ from the saved years."
  @spec years_changed?(t()) :: boolean()
  def years_changed?(%__MODULE__{before: before, years: years}),
    do: parse_years(years) != before.years

  @doc "The attrs Apply writes."
  @spec attrs(t()) :: map()
  def attrs(%__MODULE__{before: before} = draft) do
    %{
      skill_id: before.skill_id,
      level: draft.level,
      years: draft.years,
      last_used_on: last_used_on(draft.last_used) || draft.last_used
    }
  end

  @doc "The selector of the first field the last Apply refused."
  @spec first_invalid(t()) :: String.t()
  def first_invalid(%__MODULE__{before: %{skill_id: id}, errors: [{field, _} | _]}) do
    case field do
      :level -> "#levels-#{id}"
      :last_used_on -> "#last-used-#{id}"
      _years -> "#years-#{id}"
    end
  end

  @doc "The editor's form, with the last Apply's errors."
  @spec form(t()) :: Phoenix.HTML.Form.t()
  def form(%__MODULE__{before: before} = draft) do
    {year, month} = split_month(draft.last_used)

    to_form(
      %{
        "level" => draft.level,
        "years" => draft.years,
        "last_month" => month,
        "last_year" => year
      },
      as: :draft,
      id: "editor-form-#{before.skill_id}",
      errors: draft.errors
    )
  end

  @doc "The draft's suggestion as `{years, level}`, or nil."
  @spec suggestion(t()) :: {String.t(), 1..5} | nil
  def suggestion(%__MODULE__{} = draft) do
    case suggest(draft.level, parse_years(draft.years)) do
      nil -> nil
      level -> {format_years(parse_years(draft.years)), level}
    end
  end

  @doc "The level `years` reads as when it is two or more levels from `level` (or 0 years above level 1), else nil."
  @spec suggest(integer(), number() | nil) :: 1..5 | nil
  def suggest(level, years) when is_number(years) and years >= 0 and years <= 80 do
    read = Rubric.level_for_years(years)
    if abs(read - level) >= 2 or (years == 0 and level > 1), do: read
  end

  def suggest(_level, _years), do: nil

  @doc ~s(Years written one way: "6", never "6.0"; halves as "1.5".)
  @spec format_years(number() | nil) :: String.t() | nil
  def format_years(nil), do: nil
  def format_years(years) when years == trunc(years), do: Integer.to_string(trunc(years))
  def format_years(years), do: to_string(years)

  @doc ~s(A level as "4 · Strong".)
  @spec level_label(1..5) :: String.t()
  def level_label(level), do: "#{level} · #{Enum.at(@level_names, level - 1)}"

  @doc "The Saved toast's line for a written row."
  @spec saved_text(String.t(), ProfileSkill.t()) :: String.t()
  def saved_text(name, %ProfileSkill{level: level, years: years}) do
    base = "Saved: #{name} · #{level} #{Enum.at(@level_names, level - 1)}"

    case format_years(years) do
      nil -> base
      "1" -> base <> ", 1 year"
      text -> base <> ", #{text} years"
    end
  end

  @doc "The add line's form: the picked skill's level, nil until chosen, and optional years."
  @spec add_form(map()) :: Phoenix.HTML.Form.t()
  def add_form(%{level: level, years: years}),
    do: to_form(%{"level" => level, "years" => years}, as: :add_line, id: "add-line-form")

  @doc "The add line after a change event."
  @spec change_add(map(), map()) :: map()
  def change_add(adding, params) do
    %{
      adding
      | level: parse_level(params["level"]) || adding.level,
        years: String.trim(params["years"] || adding.years)
    }
  end

  defp parse_level(value) when is_binary(value) do
    case Integer.parse(value) do
      {n, ""} when n in 1..5 -> n
      _ -> nil
    end
  end

  defp parse_level(_value), do: nil

  defp parse_years(""), do: nil

  defp parse_years(text) do
    case Float.parse(text) do
      {years, ""} -> years
      _ -> :invalid
    end
  end

  # Both blank clears the date; one chosen fills the other so the date is whole.
  defp pick_last_used(_current, %{"last_month" => m, "last_year" => y}) do
    case {String.trim(m), String.trim(y)} do
      {"", ""} -> ""
      {m, ""} -> "#{Clock.today().year}-#{String.pad_leading(m, 2, "0")}"
      {"", y} -> "#{y}-01"
      {m, y} -> "#{y}-#{String.pad_leading(m, 2, "0")}"
    end
  end

  defp pick_last_used(current, _params), do: current

  defp split_month(text) do
    case String.split(text, "-") do
      [y, m] -> {y, m |> Integer.parse() |> elem(0) |> Integer.to_string()}
      _ -> {"", ""}
    end
  end

  defp month(nil), do: ""
  defp month(date), do: Calendar.strftime(date, "%Y-%m")

  defp last_used_on(""), do: nil

  defp last_used_on(text) do
    with [y, m] <- String.split(text, "-"),
         {year, ""} <- Integer.parse(y),
         {month, ""} <- Integer.parse(m),
         {:ok, date} <- Date.new(year, month, 1) do
      date
    else
      _ -> nil
    end
  end
end
