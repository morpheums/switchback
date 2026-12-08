defmodule Switchback.Live.ExtractionEvalTest do
  use Switchback.LiveCase

  alias Mix.Tasks.Switchback.Live
  alias Switchback.Coach.Anthropic
  alias Switchback.{EvalScore, Learners}
  alias Switchback.Fixtures.Evals
  alias Switchback.Intake.CV
  alias Switchback.Learners.Scope
  alias Switchback.Skills.Seed

  @threshold 0.8

  setup do
    Seed.run!()
    {:ok, learner} = Learners.create_learner()
    %{scope: Scope.for_learner(learner)}
  end

  for doc <- Evals.all() do
    id = doc.id

    test "extraction: #{doc.id} yields skills the document supports", %{scope: scope} do
      doc = Enum.find(Evals.all(), &(&1.id == unquote(id)))
      found = extract(doc, scope)
      scores = EvalScore.precision_recall(found, doc.expected)

      File.write!(
        doc_path(doc.id),
        Jason.encode!(Map.merge(scores, %{found: found, expected: doc.expected}))
      )

      assert found != [], "no skill was found in #{doc.id}"
    end
  end

  test "extraction: pooled precision and recall over the six documents are at least 0.8",
       context do
    docs =
      for doc <- Evals.all() do
        case File.read(doc_path(doc.id)) do
          {:ok, json} -> {doc, Jason.decode!(json)}
          {:error, _} -> unavailable!("#{doc.id} did not run, so there is nothing to pool")
        end
      end

    pooled = EvalScore.pooled(for {_doc, row} <- docs, do: {row["found"], row["expected"]})
    per_doc = for {doc, row} <- docs, do: Map.put(row, "id", doc.id)

    record(context, %{
      date: Date.to_iso8601(Date.utc_today()),
      model: Anthropic.model(),
      pooled: pooled,
      documents: per_doc
    })

    IO.puts(
      "Extraction eval: pooled precision #{fmt(pooled.precision)}, recall #{fmt(pooled.recall)} " <>
        "over #{length(docs)} documents (#{Anthropic.model()}, #{Date.utc_today()})"
    )

    assert pooled.precision >= @threshold,
           "pooled precision #{fmt(pooled.precision)} is below 0.8"

    assert pooled.recall >= @threshold, "pooled recall #{fmt(pooled.recall)} is below 0.8"
  end

  defp extract(%{kind: :cv} = doc, scope) do
    {:ok, prepared} = CV.prepare("#{doc.id}.txt", doc.text)
    message = [prepared.document, %{"type" => "text", "text" => CV.instruction(Date.utc_today())}]

    coach!(scope, [], message, source: :cv)
    for row <- Learners.list_profile(scope), row.source == :cv, do: row.skill.name
  end

  defp extract(%{kind: :ad} = doc, scope) do
    coach!(scope, [], "Set my goal from this job ad.\n\n" <> doc.text)
    for row <- Learners.list_goal_skills(scope), do: row.skill.name
  end

  defp doc_path(id), do: Path.join(Live.artifacts_dir(), "extraction-doc-#{id}.json")

  defp fmt(number), do: :erlang.float_to_binary(number * 1.0, decimals: 2)
end
