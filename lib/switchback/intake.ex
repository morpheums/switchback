defmodule Switchback.Intake do
  @moduledoc """
  The GitHub import: reads a public account (`Switchback.GitHub`), turns its repos into skill
  signals and evidence (`Switchback.Intake.Signals`, `Switchback.Intake.Evidence`) and saves the
  skills as unconfirmed rows with source `:github` through `Switchback.Learners`.

  Works with the AI coach off. Skills the learner already confirmed or typed are left alone.
  """

  alias Switchback.{Clock, GitHub, Learners, Skills}
  alias Switchback.Intake.{Evidence, Signals}
  alias Switchback.Learners.{Learner, Scope}

  @type event :: {:repo, %{name: String.t(), status: :ok | {:skipped, GitHub.skip_reason()}}}

  @type summary :: %{
          account: String.t(),
          repos: [%{name: String.t(), status: :ok | {:skipped, GitHub.skip_reason()}}],
          added: non_neg_integer(),
          kept: non_neg_integer(),
          outside: non_neg_integer(),
          failed: non_neg_integer(),
          home_stack_failed?: boolean(),
          home_stack: String.t() | nil,
          learner: Learner.t(),
          cached?: boolean()
        }

  @doc """
  Imports `username` for the scope's learner.

  `notify` is called with `{:repo, %{name:, status:}}` in the calling process as each repo is
  scanned. Returns the summary, or the `Switchback.GitHub` error untouched.
  """
  @spec import(Scope.t(), term(), (event() -> any())) ::
          {:ok, summary()} | {:error, GitHub.error()}
  def import(%Scope{learner: %Learner{}} = scope, username, notify) when is_function(notify, 1) do
    with {:ok, result} <- GitHub.fetch(username, on_repo: &notify.({:repo, &1})) do
      if result.cached?, do: replay(result.repos, notify)
      {:ok, save(scope, username, result)}
    end
  end

  @doc "True when `name` is shaped like a GitHub username, so an import is worth starting."
  @spec valid_username?(term()) :: boolean()
  defdelegate valid_username?(name), to: GitHub

  @doc "The sentence that tells the person why an import failed and what to do next."
  @spec failure_message(GitHub.error(), String.t()) :: String.t()
  def failure_message(:invalid_username, name),
    do: "\"#{name}\" is not a GitHub username. Check the spelling and try again."

  def failure_message(:not_found, name),
    do: "No GitHub user \"#{name}\". Check the spelling and try again."

  def failure_message({:rate_limited, %DateTime{} = reset}, _name) do
    time = Calendar.strftime(reset, "%H:%M UTC")

    "GitHub did not answer (rate limited until #{time}). Try again after #{time}, or pick skills by hand."
  end

  def failure_message({:rate_limited, nil}, _name),
    do: "GitHub did not answer (rate limited). Try again in a while, or pick skills by hand."

  def failure_message(:unreachable, _name),
    do: "GitHub did not answer. Check your connection and try again, or pick skills by hand."

  @doc "The sentence for writes that failed during an import, or nil when every write worked."
  @spec problem_text(summary()) :: String.t() | nil
  def problem_text(%{failed: failed, home_stack_failed?: home?}) do
    parts = [
      failed > 0 && "#{failed} #{if failed == 1, do: "skill", else: "skills"} could not be saved.",
      home? && "Your home stack could not be saved."
    ]

    case Enum.filter(parts, & &1) do
      [] -> nil
      found -> Enum.join(found, " ")
    end
  end

  @doc "True when the failure is about the username, so the field is marked invalid."
  @spec username_error?(GitHub.error()) :: boolean()
  def username_error?(error), do: error in [:invalid_username, :not_found]

  defp replay(repos, notify) do
    for %{"name" => name, "files" => _} <- repos, do: notify.({:repo, %{name: name, status: :ok}})
  end

  defp save(scope, username, result) do
    rows = result.repos |> Signals.collect() |> Evidence.build(Clock.today())
    held = scope |> Learners.list_profile() |> Map.new(&{&1.skill_id, &1})
    outcomes = Enum.map(rows, &save_row(scope, held, &1))
    {learner, home_stack_failed?} = set_home_stack(scope, Evidence.home_stack(result.repos))

    %{
      account: String.downcase(username),
      repos: reports(result),
      added: Enum.count(outcomes, &(&1 == :added)),
      kept: Enum.count(outcomes, &(&1 == :kept)),
      outside: Enum.count(outcomes, &(&1 == :outside)),
      failed: Enum.count(outcomes, &(&1 == :failed)),
      home_stack_failed?: home_stack_failed?,
      home_stack: learner.home_stack,
      learner: learner,
      cached?: result.cached?
    }
  end

  defp reports(result) do
    read = for %{"name" => name, "files" => _} <- result.repos, do: %{name: name, status: :ok}

    skipped =
      for %{name: name, reason: reason} <- result.skipped,
          do: %{name: name, status: {:skipped, reason}}

    read ++ skipped
  end

  defp save_row(scope, held, row) do
    case Skills.get_by_name(row.skill) do
      nil -> :outside
      skill -> record(scope, Map.get(held, skill.id), skill, row)
    end
  end

  defp record(_scope, %{source: source, confirmed: confirmed}, _skill, _row)
       when source != :github or confirmed,
       do: :kept

  defp record(scope, _held, skill, row) do
    attrs = %{
      skill_id: skill.id,
      level: row.level,
      years: row.years,
      last_used_on: row.last_used,
      source: :github,
      confidence: row.confidence,
      evidence: row.evidence
    }

    case Learners.record_profile_skill(scope, attrs) do
      {:ok, _row} -> :added
      {:error, _reason} -> :failed
    end
  end

  defp set_home_stack(%Scope{learner: %Learner{home_stack: nil} = learner} = scope, stack)
       when is_binary(stack) do
    case Learners.set_home_stack(scope, stack) do
      {:ok, updated} -> {updated, false}
      {:error, _changeset} -> {learner, true}
    end
  end

  defp set_home_stack(%Scope{learner: learner}, _stack), do: {learner, false}
end
