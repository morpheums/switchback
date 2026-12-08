defmodule Switchback.Intake do
  @moduledoc """
  The GitHub import: reads an account (`Switchback.GitHub`), turns its repos into skill
  signals and evidence (`Switchback.Intake.Signals`, `Switchback.Intake.Evidence`) and saves the
  skills as unconfirmed rows with source `:github` through `Switchback.Learners`.

  Works with the AI coach off. Skills the learner already confirmed or typed are left alone.
  """

  alias Switchback.{Clock, GitHub, Learners, Skills}
  alias Switchback.Intake.{Evidence, Signals}
  alias Switchback.Learners.{Learner, Scope}

  @thin_repos 5

  @type event ::
          {:total, non_neg_integer()}
          | {:repo, %{name: String.t(), status: :ok | {:skipped, GitHub.skip_reason()}}}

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
          cached?: boolean(),
          thin?: boolean()
        }

  @doc """
  Imports `username` for the scope's learner.

  `notify` is called with `{:total, n}` once, before any repo is read (the repos about to be
  scanned), then with `{:repo, %{name:, status:}}` in the calling process as each one is
  scanned. Returns the summary, or the `Switchback.GitHub` error untouched.
  """
  @spec import(Scope.t(), term(), (event() -> any())) ::
          {:ok, summary()} | {:error, GitHub.error()}
  def import(%Scope{learner: %Learner{}} = scope, username, notify) when is_function(notify, 1) do
    opts = [on_repo: &notify.({:repo, &1}), on_total: &notify.({:total, &1})]

    with {:ok, result} <- GitHub.fetch(username, opts) do
      if result.cached?, do: replay(result.repos, notify)
      {:ok, save(scope, username, result)}
    end
  end

  @doc "The running bar's percentage: repos finished over the total, capped at 99, or nil until the total is known."
  @spec percent(non_neg_integer(), non_neg_integer() | nil) :: 0..99 | nil
  def percent(_finished, total) when total in [nil, 0], do: nil
  def percent(finished, total), do: min(99, div(finished * 100, total))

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
      skills_failed(failed),
      home? && "Your home stack could not be saved."
    ]

    case Enum.filter(parts, & &1) do
      [] -> nil
      found -> Enum.join(found, " ")
    end
  end

  defp skills_failed(0), do: nil
  defp skills_failed(1), do: "1 skill could not be saved."
  defp skills_failed(failed), do: "#{failed} skills could not be saved."

  @doc "True when the failure is about the username, so the field is marked invalid."
  @spec username_error?(GitHub.error()) :: boolean()
  def username_error?(error), do: error in [:invalid_username, :not_found]

  defp replay(repos, notify) do
    scanned = Enum.filter(repos, &GitHub.scanned?/1)
    notify.({:total, length(scanned)})
    for %{"name" => name} <- scanned, do: notify.({:repo, %{name: name, status: :ok}})
  end

  defp save(scope, username, result) do
    rows = result.repos |> Signals.collect() |> Evidence.build(Clock.today())
    known = rows |> Enum.map(& &1.skill) |> Skills.by_names()
    {inside, outside} = Enum.split_with(rows, &Map.has_key?(known, &1.skill))
    saved = Learners.import_profile_skills(scope, Enum.map(inside, &attrs(&1, known)))
    {learner, home_stack_failed?} = set_home_stack(scope, Evidence.home_stack(result.repos))

    %{
      account: String.downcase(username),
      repos: reports(result),
      added: saved.saved,
      kept: saved.kept,
      outside: length(outside),
      failed: saved.failed,
      home_stack_failed?: home_stack_failed?,
      home_stack: learner.home_stack,
      learner: learner,
      cached?: result.cached?,
      thin?: thin?(result.repos, inside)
    }
  end

  defp thin?(_repos, []), do: false

  defp thin?(repos, rows),
    do: Enum.count(repos, &GitHub.scanned?/1) < @thin_repos or Enum.all?(rows, &(&1.level == 1))

  defp attrs(row, known) do
    %{
      skill_id: known[row.skill].id,
      level: row.level,
      # Repo span only informs the level: the coach or a CV settles years of use.
      years: nil,
      last_used_on: row.last_used,
      source: :github,
      confidence: row.confidence,
      evidence: row.evidence
    }
  end

  defp reports(result) do
    read =
      for %{"name" => name} = repo <- result.repos,
          GitHub.scanned?(repo),
          do: %{name: name, status: :ok}

    skipped =
      for %{name: name, reason: reason} <- result.skipped,
          do: %{name: name, status: {:skipped, reason}}

    read ++ skipped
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
