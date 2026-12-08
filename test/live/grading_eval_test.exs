defmodule Switchback.Live.GradingEvalTest do
  use Switchback.LiveCase

  alias Mix.Tasks.Switchback.Live
  alias Switchback.Coach.Anthropic
  alias Switchback.{EvalScore, Learners}
  alias Switchback.Fixtures.GradingCases

  @needed 7
  @verdicts %{"shown" => :shown, "partly" => :partly, "not_shown" => :not_shown}

  for grading <- GradingCases.all() do
    id = grading.id

    test "grading: #{grading.id} runs the coach and keeps the verdict it recorded for the tally" do
      grading = Enum.find(GradingCases.all(), &(&1.id == unquote(id)))
      {scope, target} = GradingCases.learner_for(grading)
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

      if grading.expected == :not_shown, do: refute(recorded == :shown)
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

    pairs = for row <- rows, do: {verdict(row["expected"]), verdict(row["recorded"])}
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

  defp verdict(nil), do: nil

  defp verdict(name) do
    Map.get(@verdicts, name) || flunk("#{inspect(name)} is not a verdict the grading knows")
  end

  defp case_path(id), do: Path.join(Live.artifacts_dir(), "grading-case-#{id}.json")
end
