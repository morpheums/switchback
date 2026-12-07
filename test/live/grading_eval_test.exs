defmodule Switchback.Live.GradingEvalTest do
  use Switchback.LiveCase

  alias Mix.Tasks.Switchback.Live
  alias Switchback.Coach.Anthropic
  alias Switchback.{EvalScore, Learners}
  alias Switchback.Fixtures.GradingCases

  @needed 7

  for grading <- GradingCases.all() do
    id = grading.id

    test "grading: #{grading.id} is recorded with the expected verdict" do
      grading = Enum.find(GradingCases.all(), &(&1.id == unquote(id)))
      {scope, target} = GradingCases.setup(grading)
      history = GradingCases.history(scope, target, grading)
      coach!(scope, history, grading.answer)

      check = Enum.find(Learners.list_skip_checks(scope), &(&1.skill_id == target.id))
      recorded = check && check.verdict

      File.write!(
        case_path(grading.id),
        Jason.encode!(%{
          id: grading.id,
          expected: grading.expected,
          recorded: recorded,
          quote: check && check.answer
        })
      )
    end
  end

  test "grading: at least 7 of the 8 recorded verdicts agree with the expected ones", context do
    rows =
      for grading <- GradingCases.all() do
        case File.read(case_path(grading.id)) do
          {:ok, json} -> Jason.decode!(json)
          {:error, _} -> unavailable!("#{grading.id} did not run, so there is nothing to count")
        end
      end

    pairs = for row <- rows, do: {to_atom(row["expected"]), to_atom(row["recorded"])}
    %{agree: agree, total: total} = EvalScore.agreement(pairs)

    record(context, %{
      date: Date.to_iso8601(Date.utc_today()),
      model: Anthropic.model(),
      agree: agree,
      total: total,
      cases: Enum.map(rows, &Map.put(&1, "agrees", &1["expected"] == &1["recorded"]))
    })

    IO.puts(
      "Grading eval: #{agree} of #{total} verdicts agree " <>
        "(#{Anthropic.model()}, #{Date.utc_today()})"
    )

    assert agree >= @needed,
           "only #{agree} of #{total} verdicts agree, at least #{@needed} needed"
  end

  defp to_atom(nil), do: nil
  defp to_atom(name) when is_atom(name), do: name
  defp to_atom(name), do: String.to_existing_atom(name)

  defp case_path(id), do: Path.join(Live.artifacts_dir(), "grading-case-#{id}.json")
end
