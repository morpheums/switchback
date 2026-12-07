defmodule SwitchbackWeb.Format do
  @moduledoc "Dates and plurals as the pages show them. The date is always passed in, never read from the clock."

  @doc ~s(A date as "13 Jan", with the year when it is not `today`'s year.)
  @spec date(Date.t(), Date.t()) :: String.t()
  def date(%Date{} = date, %Date{} = today),
    do: Calendar.strftime(date, "%-d %b" <> year(date, today))

  @doc ~s(A date as "Thu 13 Jan", with the year when it is not `today`'s year.)
  @spec weekday_date(Date.t(), Date.t()) :: String.t()
  def weekday_date(%Date{} = date, %Date{} = today),
    do: Calendar.strftime(date, "%a %-d %b" <> year(date, today))

  @doc ~s(A count and its noun: "1 skill", "2 skills".)
  @spec plural(integer(), String.t(), String.t() | nil) :: String.t()
  def plural(1, one, _many), do: "1 #{one}"
  def plural(n, one, many), do: "#{n} #{many || one <> "s"}"
  def plural(n, one), do: plural(n, one, nil)

  defp year(%Date{year: y}, %Date{year: y}), do: ""
  defp year(_date, _today), do: " %Y"
end
