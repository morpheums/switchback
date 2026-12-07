defmodule SwitchbackWeb.PathBudget do
  @moduledoc "The time-budget form on the Learning path: the form's seed and what each change asks the page to do."

  alias Switchback.Learners

  @presets [20, 30, 40]
  @minutes_error "Enter 10 to 240 minutes."
  @last_day_message "Keep at least one study day."

  @doc "The minute presets the drawer offers."
  def presets, do: @presets

  @doc "The form for the learner's saved minutes, or for `params` while the person is typing a custom value."
  def seed_form(scope, params) do
    minutes = scope.learner.minutes_per_day

    params =
      cond do
        params["minutes"] == "other" -> params
        minutes in @presets -> %{"minutes" => to_string(minutes), "other" => ""}
        true -> %{"minutes" => "other", "other" => to_string(minutes)}
      end

    scope |> changeset(params) |> form()
  end

  @doc "What a form change asks for: a preview of the form, a save of the minutes, or nothing."
  def change(scope, params) do
    changeset = changeset(scope, params)
    other? = params["minutes"] == "other"

    cond do
      other? and typed(params) == "" ->
        {:preview, form(changeset), nil}

      changeset.valid? ->
        {:save, %{minutes_per_day: Ecto.Changeset.get_field(changeset, :minutes_per_day)}}

      other? ->
        {:preview, form(changeset), @minutes_error}

      true ->
        :ignore
    end
  end

  @doc "What toggling a weekday asks for: a save of the new days, or the message for the last study day."
  def toggle_day(scope, day) do
    days = scope.learner.weekdays
    weekdays = if day in days, do: List.delete(days, day), else: [day | days]

    if Learners.change_time_budget(scope, %{weekdays: weekdays}).valid?,
      do: {:save, %{weekdays: weekdays}},
      else: {:message, @last_day_message}
  end

  @doc "The message shown when a save is refused."
  def minutes_error, do: @minutes_error

  defp typed(params), do: params |> Map.get("other", "") |> String.trim()

  defp changeset(scope, params) do
    minutes = if params["minutes"] == "other", do: typed(params), else: params["minutes"]

    Learners.change_time_budget(
      scope,
      Map.put(Map.take(params, ["minutes", "other"]), "minutes_per_day", minutes)
    )
  end

  defp form(changeset), do: Phoenix.Component.to_form(changeset, as: :budget, action: :validate)
end
