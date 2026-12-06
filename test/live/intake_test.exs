defmodule Switchback.Live.IntakeTest do
  use Switchback.LiveCase

  alias Switchback.{Intake, Learners}
  alias Switchback.Intake.CV
  alias Switchback.Learners.Scope
  alias Switchback.Skills.Seed

  @cv_skills ~w(Python PostgreSQL Docker)

  @synthetic_cv """
  Sam Example, backend developer (a made-up CV for a test)

  Experience
  2021 to now, Example Ltd: backend developer. Builds Python services backed by PostgreSQL,
  shipped in Docker containers.
  2019 to 2021, Sample Co: junior developer. Python scripts and PostgreSQL reports.
  """

  setup do
    Seed.run!()
    {:ok, learner} = Learners.create_learner()
    %{scope: Scope.for_learner(learner)}
  end

  if System.get_env("E2E_GITHUB_USER") in [nil, ""] do
    @tag skip: "E2E_GITHUB_USER is not set; add the GitHub account to import to .env"
  end

  test "L6: a GitHub import builds a profile with an inferred skill and states its evidence",
       %{scope: scope} = context do
    case Intake.import(scope, System.get_env("E2E_GITHUB_USER"), fn _event -> :ok end) do
      {:ok, summary} ->
        profile = for row <- Learners.list_profile(scope), row.source == :github, do: row
        record(context, %{added: summary.added, outside: summary.outside, profile: rows(profile)})

        assert profile != [], "the import inferred no skill"
        assert Enum.all?(profile, &(is_binary(&1.evidence) and String.trim(&1.evidence) != ""))

      {:error, :unreachable} ->
        unavailable!("GitHub did not answer")

      {:error, {:rate_limited, reset}} ->
        unavailable!("GitHub rate limited the import until #{inspect(reset)}")

      {:error, error} ->
        flunk("GitHub import failed: #{inspect(error)}")
    end
  end

  test "L6 CV: a synthetic CV import adds only skills the CV names, citing years or job dates",
       %{scope: scope} = context do
    {:ok, prepared} = CV.prepare("synthetic-cv.txt", @synthetic_cv)
    message = [prepared.document, %{"type" => "text", "text" => CV.instruction(Date.utc_today())}]

    result = coach!(scope, [], message, source: :cv)
    profile = for row <- Learners.list_profile(scope), row.source == :cv, do: row
    record(context, %{text: result.text, tools: result.tools, profile: rows(profile)})

    assert profile != [], "the coach added no CV skill"
    assert Enum.all?(profile, &(&1.skill.name in @cv_skills)), "a CV skill is not in the CV"

    assert Enum.all?(profile, &(is_binary(&1.evidence) and String.trim(&1.evidence) != "")),
           "a CV skill has no evidence"

    assert Enum.all?(profile, &cites_dates?(&1.evidence)),
           "a CV skill's evidence cites no years or job dates"
  end

  defp cites_dates?(evidence),
    do: is_binary(evidence) and evidence =~ ~r/\b(19|20)\d{2}\b|\byears?\b/

  defp rows(profile),
    do: Enum.map(profile, &%{skill: &1.skill.name, level: &1.level, evidence: &1.evidence})
end
