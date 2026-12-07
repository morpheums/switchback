defmodule SwitchbackWeb.PathBudget do
  @moduledoc "The time-budget form on the Learning path: the form's seed and what each change asks the page to do."

  @presets [20, 30, 40]
  @minutes_error "Enter 10 to 240 minutes."
  @last_day_message "Keep at least one study day."

  @doc "The minute presets the drawer offers."
  def presets, do: @presets

  @doc "The form for the learner's saved minutes, or for `params` while the person is typing a custom value."
  def seed_form(minutes, params) do
    params =
      cond do
        params["minutes"] == "other" -> params
        minutes in @presets -> %{"minutes" => to_string(minutes), "other" => ""}
        true -> %{"minutes" => "other", "other" => to_string(minutes)}
      end

    form(params)
  end

  @doc "What a form change asks for: a preview of the form, a save of the minutes, or nothing."
  def change(params) do
    other = params |> Map.get("other", "") |> String.trim()

    case {Map.get(params, "minutes"), parse_minutes(other)} do
      {"other", _} when other == "" -> {:preview, form(params), nil}
      {"other", {:ok, minutes}} -> {:save, %{minutes_per_day: minutes}}
      {"other", :error} -> {:preview, form(params), @minutes_error}
      {preset, _} -> preset_change(preset)
    end
  end

  @doc "What toggling a weekday asks for: a save of the new days, or the message for the last study day."
  def toggle_day(day, [day]), do: {:message, @last_day_message}

  def toggle_day(day, days) do
    weekdays = if day in days, do: List.delete(days, day), else: [day | days]
    {:save, %{weekdays: weekdays}}
  end

  @doc "The message shown when a save is refused."
  def minutes_error, do: @minutes_error

  defp preset_change(preset) do
    case parse_minutes(preset) do
      {:ok, minutes} -> {:save, %{minutes_per_day: minutes}}
      :error -> :ignore
    end
  end

  defp parse_minutes(text) when is_binary(text) do
    case Integer.parse(text) do
      {minutes, ""} when minutes in 10..240 -> {:ok, minutes}
      _ -> :error
    end
  end

  defp parse_minutes(_text), do: :error

  defp form(params), do: Phoenix.Component.to_form(params, as: :budget)
end
