defmodule Switchback.EvalScore do
  @moduledoc "Precision and recall of the skills a run found against the skills a reader expected."

  @type scores :: %{precision: float(), recall: float(), hits: non_neg_integer()}

  @doc """
  Scores `found` against `expected`, both lists of skill names, compared without regard to case
  and ignoring repeats. Precision is the share of found names that were expected, recall the
  share of expected names that were found.

  The empty cases are fixed: nothing found and nothing expected scores 1.0 and 1.0; something
  found with nothing expected has precision 0.0; nothing found with something expected has
  recall 0.0. So whenever exactly one side is empty, both scores are 0.0.
  """
  @spec precision_recall([String.t()], [String.t()]) :: scores()
  def precision_recall(found, expected) do
    found = normalise(found)
    expected = normalise(expected)
    hits = MapSet.size(MapSet.intersection(found, expected))

    %{
      precision: ratio(hits, MapSet.size(found), MapSet.size(expected)),
      recall: ratio(hits, MapSet.size(expected), MapSet.size(found)),
      hits: hits
    }
  end

  @doc "Pools per-document `{found, expected}` pairs into one score, each document's names kept apart."
  @spec pooled([{[String.t()], [String.t()]}]) :: scores()
  def pooled(pairs) do
    {found, expected} =
      pairs
      |> Enum.with_index()
      |> Enum.reduce({[], []}, fn {{f, e}, i}, {fs, es} ->
        {Enum.map(f, &{i, &1}) ++ fs, Enum.map(e, &{i, &1}) ++ es}
      end)

    precision_recall(Enum.map(found, &key/1), Enum.map(expected, &key/1))
  end

  defp key({i, name}), do: "#{i}:#{name}"

  defp normalise(names), do: MapSet.new(names, &(&1 |> String.trim() |> String.downcase()))

  defp ratio(_hits, 0, 0), do: 1.0
  defp ratio(_hits, 0, _other), do: 0.0
  defp ratio(hits, total, _other), do: hits / total

  @doc """
  Counts verdicts that match. `pairs` holds `{expected, recorded}`; a nil `recorded` (no check
  was written) never agrees.
  """
  @spec agreement([{atom(), atom() | nil}]) :: %{
          agree: non_neg_integer(),
          total: non_neg_integer()
        }
  def agreement(pairs) do
    %{
      agree: Enum.count(pairs, fn {expected, recorded} -> expected == recorded end),
      total: length(pairs)
    }
  end
end
