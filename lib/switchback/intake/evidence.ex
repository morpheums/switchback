defmodule Switchback.Intake.Evidence do
  @moduledoc """
  Turns skill signals into a level, years, last-used date, confidence and an evidence sentence,
  and derives the home stack from the repos' languages.

  Pure: no Repo and no HTTP. Levels run 1 to 4: level 5 is never inferred from code alone.
  """

  alias Switchback.Intake.Signals
  alias Switchback.Tiers

  @stack_names %{
    "TypeScript" => "TypeScript (Node.js)",
    "JavaScript" => "JavaScript (Node.js)",
    "C" => "C / C++",
    "C++" => "C / C++",
    "C#" => "C# (.NET)"
  }

  @typedoc "One inferred skill, ready to become a profile skill."
  @type row :: %{
          skill: String.t(),
          level: 1..4,
          years: pos_integer(),
          last_used: Date.t() | nil,
          confidence: 0..100,
          evidence: String.t()
        }

  @doc "One row per skill, strongest first. `today` is passed in so the result is deterministic."
  @spec build(%{String.t() => Signals.summary()}, Date.t()) :: [row()]
  def build(summaries, %Date{} = today) when is_map(summaries) do
    summaries
    |> Enum.map(fn {skill, s} -> row(skill, s, today) end)
    |> Enum.sort_by(&{-&1.level, -repo_count(summaries, &1.skill), &1.skill})
  end

  defp repo_count(summaries, skill), do: summaries[skill].repos

  defp row(skill, %{repos: repos, since: since, last_used: last} = summary, today) do
    years = years(since, last)
    stale = months_since(last, today)

    %{
      skill: skill,
      level: level(repos, years, stale),
      years: years,
      last_used: last,
      confidence: confidence(repos, years, stale),
      evidence: sentence(repos, since, last, today, Map.get(summary, :private?, false))
    }
  end

  defp years(%Date{} = since, %Date{} = last),
    do: max(1, round(Date.diff(last, since) / 365.25))

  defp years(_, _), do: 1

  defp months_since(%Date{} = last, today), do: div(max(Date.diff(today, last), 0), 30)
  defp months_since(_, _), do: nil

  defp level(repos, years, stale) do
    base =
      cond do
        repos >= 10 and years >= 4 -> 4
        repos >= 4 and years >= 2 -> 3
        repos >= 2 or years >= 2 -> 2
        true -> 1
      end

    max(1, base - decay(stale))
  end

  defp decay(months) when is_integer(months) and months > 36, do: 2
  defp decay(months) when is_integer(months) and months > 18, do: 1
  defp decay(_), do: 0

  defp confidence(repos, years, stale) do
    base = min(repos * 8, 70) + if(years >= 3, do: 20, else: 0)

    penalty =
      case stale do
        nil -> 10
        m when m > 36 -> 30
        m when m > 18 -> 15
        _ -> 0
      end

    base |> Kernel.-(penalty) |> max(0) |> min(100)
  end

  defp sentence(repos, since, last, today, private?) do
    count = "#{repos} #{if repos == 1, do: "repo", else: "repos"}"

    # Repo dates are a hint, never years of use: the coach or a CV settles the years.
    [
      if(since, do: "#{count} since #{since.year}", else: count),
      last && "last push #{ago(Date.diff(today, last))}",
      private? && "includes private repos"
    ]
    |> Enum.filter(& &1)
    |> Enum.join(", ")
  end

  defp ago(days) when days < 1, do: "today"
  defp ago(1), do: "1 day ago"
  defp ago(days) when days < 30, do: "#{days} days ago"
  defp ago(days) when days < 60, do: "1 month ago"
  defp ago(days) when days < 365, do: "#{div(days, 30)} months ago"
  defp ago(days) when days < 730, do: "1 year ago"
  defp ago(days), do: "#{div(days, 365)} years ago"

  @doc """
  The stack most of the person's own repos are written in, as a name from the tiers table,
  or nil when no repo's language maps to one. A tie goes to the most recently pushed.
  """
  @spec home_stack(term()) :: String.t() | nil
  def home_stack(repos) when is_list(repos) do
    stacks = MapSet.new(Tiers.stacks())

    repos
    |> Enum.filter(&(is_map(&1) and &1["fork"] != true and is_binary(&1["language"])))
    |> Enum.map(&{stack_name(&1["language"]), Signals.parse_date(&1["pushed_at"])})
    |> Enum.filter(fn {stack, _} -> MapSet.member?(stacks, stack) end)
    |> Enum.group_by(&elem(&1, 0), &elem(&1, 1))
    |> Enum.max_by(
      fn {stack, dates} -> {length(dates), latest(dates), stack} end,
      fn -> nil end
    )
    |> case do
      nil -> nil
      {stack, _} -> stack
    end
  end

  def home_stack(_), do: nil

  defp stack_name(language), do: Map.get(@stack_names, language, language)

  defp latest(dates) do
    case Enum.reject(dates, &is_nil/1) do
      [] -> ~D[0000-01-01]
      list -> Enum.max(list, Date)
    end
  end
end
