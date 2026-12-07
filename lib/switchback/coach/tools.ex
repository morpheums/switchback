defmodule Switchback.Coach.Tools do
  @moduledoc """
  The coach's tools: strict JSON-schema specs and a dispatch that calls the same contexts
  as the buttons. The learner always comes from the scope, never from the model's input.
  """

  alias Switchback.{Clock, Intake, Learners, Paths, Skills}
  alias Switchback.Coach.{SessionBrief, ToolSpecs}
  alias Switchback.Coach.SkipCheck, as: CoachSkipCheck
  alias Switchback.Learners.{Learner, Scope}
  alias Switchback.Planning.Step

  require Logger

  @names ~w(read_overview search_skills update_profile set_goal adjust_goal add_custom_skill
            reorder set_time_budget record_progress offer_replies import_from_github show_code record_skip_check)

  # After the commit a changed plan is stored and broadcast; Paths.reorder itself stores no version.
  @plan_inputs ~w(update_profile set_goal adjust_goal add_custom_skill reorder set_time_budget
                  record_skip_check)

  @endpoint_names ~w(todays_session)

  @max_title 160
  @max_goal_skills 40
  @max_path_rows 40
  @max_replies 4
  @max_reply 60
  @coach_confidence 80
  @sources [:coach, :cv, :answer]

  @doc "Tool names the coach may call."
  def names, do: @names

  @doc """
  Runs one tool call for the scope's learner in one transaction. After it commits, a tool that
  can change the plan stores and broadcasts a new plan version if the plan differs; that write
  is separate, and its failure is logged without undoing the tool.

  Returns `{:ok, result}` with a small JSON-friendly map, or `{:error, message}` for the model.
  """
  @spec dispatch(Scope.t(), String.t(), term(), keyword()) ::
          {:ok, map()} | {:error, String.t()}
  def dispatch(scope, name, input, opts \\ [])

  def dispatch(%Scope{learner: %Learner{}} = scope, name, input, opts) when is_binary(name) do
    cond do
      name in @endpoint_names and opts[:source] == :editor ->
        {:ok, %{brief: SessionBrief.build(scope)}}

      name not in @names ->
        {:error, "unknown tool: #{String.slice(name, 0, 40)}"}

      not is_map(input) ->
        {:error, "input must be an object"}

      name == "import_from_github" ->
        import_github(scope, input)

      true ->
        transact(scope, name, input, opts)
    end
  end

  def dispatch(_scope, _name, _input, _opts), do: {:error, "no learner in this session"}

  defp transact(scope, name, input, opts) do
    case Learners.transaction(scope, fn -> run(name, scope, input, opts) end) do
      {:ok, value} ->
        if name in @plan_inputs, do: store_plan_version(scope, name, opts[:source])
        {:ok, value}

      {:error, reason} ->
        {:error, message(reason)}
    end
  end

  defp store_plan_version(scope, name, source) do
    Paths.current_with_version(scope, author: if(source == :editor, do: :editor, else: :coach))
  rescue
    error ->
      # The class only: a message can quote the learner's words.
      Logger.warning("coach #{name}: plan version not stored: #{inspect(error.__struct__)}")
  end

  defp run("read_overview", scope, _input, _opts) do
    learner = Learners.refresh_learner(scope)
    goal = Learners.get_goal(scope)
    path = path_view(scope)

    {:ok,
     %{
       profile: Enum.map(Learners.list_profile(scope), &profile_row/1),
       goal: goal && goal_view(scope, goal),
       budget: %{minutes_per_day: learner.minutes_per_day, weekdays: learner.weekdays},
       path: path.steps,
       schedule: path.schedule
     }}
  end

  defp run("search_skills", scope, input, _opts) do
    with {:ok, query} <- text(input, "query", ToolSpecs.limit(:query)) do
      skills =
        for s <- Skills.search(scope, query, 10),
            do: %{skill_id: s.id, name: s.name, kind: s.kind}

      {:ok, %{skills: skills}}
    end
  end

  # A CV read's `:source` :cv wins; basis answer confirms only on the server's `:replied`, never the model's.
  defp run("update_profile", scope, input, opts) do
    case input["action"] do
      "set" ->
        set_profile(scope, input, source(opts[:source], input["basis"], opts[:replied] == true))

      "remove" ->
        with_skill(scope, input, &remove_profile(scope, &1))

      _ ->
        {:error, "action must be set or remove"}
    end
  end

  defp run("set_goal", scope, input, _opts) do
    with {:ok, attrs} <- goal_attrs(input),
         {:ok, goal} <- Learners.set_goal(scope, attrs) do
      {:ok, %{status: "saved", title: goal.title}}
    end
  end

  defp run("adjust_goal", scope, input, _opts) do
    case input["action"] do
      "add" -> with_skill(scope, input, &add_goal_skill(scope, &1, input["target_level"]))
      "remove" -> with_skill(scope, input, &remove_goal_skill(scope, &1))
      _ -> {:error, "action must be add or remove"}
    end
  end

  defp run("add_custom_skill", scope, input, _opts) do
    with {:ok, name} <- text(input, "name", 120),
         {:ok, category} <- optional_text(input, "category", 80),
         attrs = %{
           name: name,
           kind: input["kind"],
           base_hours: input["base_hours"],
           category: category
         },
         {:ok, skill} <- Skills.create_custom_skill(scope, attrs) do
      {:ok, %{status: "created", skill_id: skill.id, name: skill.name}}
    end
  end

  defp run("reorder", scope, input, _opts) do
    with {:ok, id} <- parse_id(input["skill_id"]),
         {:ok, skill} <- Skills.fetch_skill(scope, id),
         {:ok, position} <- position(input["position"]) do
      scope
      |> Paths.reorder(skill.id, position, input["insist"] == true)
      |> reorder_result(skill, position)
    end
  end

  defp run("set_time_budget", scope, input, _opts) do
    with :ok <- check_list(input["weekdays"], 7, "weekdays"),
         attrs = %{minutes_per_day: input["minutes_per_day"], weekdays: input["weekdays"]},
         {:ok, learner} <- Learners.set_time_budget(scope, attrs) do
      {:ok,
       %{status: "saved", minutes_per_day: learner.minutes_per_day, weekdays: learner.weekdays}}
    end
  end

  defp run("record_progress", scope, input, opts) do
    with {:ok, id} <- parse_id(input["skill_id"]),
         {:ok, minutes} <- minutes(input["minutes"]),
         {:ok, evidence} <- note(input["evidence"]),
         {:ok, _row} <-
           Paths.record_minutes(scope, id, minutes, Clock.today(),
             source: if(opts[:source] == :editor, do: :editor, else: :coach),
             evidence: evidence
           ) do
      {:ok, %{status: "recorded", skill_id: id, minutes: minutes}}
    end
  end

  defp run("offer_replies", _scope, input, _opts) do
    replies = input["replies"]

    with :ok <- check_list(replies, @max_replies, "replies"),
         true <- replies != [] || {:error, "replies must not be empty"},
         true <-
           Enum.all?(replies, &reply?/1) || {:error, "each reply must be 1 to 60 characters"} do
      {:ok, %{replies: Enum.map(replies, &String.trim/1)}}
    end
  end

  defp run("show_code", scope, input, _opts) do
    with {:ok, id} <- parse_id(input["skill_id"]),
         {:ok, name} <- skippable(scope, id),
         {:ok, language} <- text(input, "language", 30),
         {:ok, code} <- text(input, "code", ToolSpecs.limit(:code)),
         {:ok, caption} <- text(input, "caption", 160),
         {:ok, label} <- code_label(language, code) do
      {:ok,
       %{
         status: "shown",
         skill_id: id,
         skill: name,
         language: language,
         code: code,
         caption: caption,
         label: label
       }}
    end
  end

  defp run("record_skip_check", scope, input, opts) do
    if opts[:source] == :editor,
      do: editor_check(scope, input),
      else: coach_check(scope, input, opts)
  end

  # The editor's agent: the server never sees the conversation, so it cannot check the quote against a reply.
  defp editor_check(scope, input) do
    with {:ok, id} <- parse_id(input["skill_id"]),
         {:ok, _name} <- skippable(scope, id),
         {:ok, verdict} <- verdict(input["verdict"], nil),
         {:ok, question} <- text(input, "question", ToolSpecs.limit(:note)),
         {:ok, answer} <- text(input, "answer_quote", ToolSpecs.limit(:note)),
         {:ok, reason} <- text(input, "reason", ToolSpecs.limit(:reason)),
         {:ok, _check} <-
           Learners.record_skip_check(scope, %{
             skill_id: id,
             source: :editor,
             verdict: verdict,
             question: question,
             answer: answer,
             reason: reason
           }) do
      {:ok, %{status: "recorded", skill_id: id, verdict: Atom.to_string(verdict)}}
    end
  end

  defp coach_check(scope, input, opts) do
    message = opts[:message]

    with {:ok, id} <- parse_id(input["skill_id"]),
         :ok <- check_shown(opts, id),
         {:ok, verdict} <- verdict(input["verdict"], message),
         {:ok, question} <- text(input, "question", ToolSpecs.limit(:note)),
         {:ok, words} <- text(input, "answer_quote", ToolSpecs.limit(:note)),
         {:ok, reason} <- text(input, "reason", ToolSpecs.limit(:reason)),
         :ok <- check_quote(words, message),
         {:ok, _check} <-
           Learners.record_skip_check(scope, %{
             skill_id: id,
             source: :coach,
             verdict: verdict,
             question: question,
             answer: words,
             reason: reason
           }) do
      {:ok, %{status: "recorded", skill_id: id, verdict: Atom.to_string(verdict)}}
    end
  end

  defp skippable(scope, id) do
    with {:ok, plan} <- Paths.current(scope),
         %{skill_name: name} = step <- Enum.find(plan.steps, &(&1.skill_id == id)),
         true <- Step.open?(step),
         %{skip_credit: %{}} <- Enum.find(plan.gap_items, &(&1.skill_id == id)) do
      {:ok, name}
    else
      {:error, :no_goal} -> {:error, :no_goal}
      _ -> {:error, "that skill is not an open step with a skip credit"}
    end
  end

  defp code_label(language, code) do
    if String.downcase(language) in ["elixir", "ex", "exs"] do
      case CoachSkipCheck.parse_elixir(code) do
        :ok ->
          {:ok, "Elixir · parsed"}

        {:error, reason} ->
          {:error, "the Elixir code does not parse (#{reason}); fix it and call show_code again"}
      end
    else
      {:ok, "#{language} · not checked"}
    end
  end

  defp check_shown(opts, id) do
    cond do
      opts[:replied] != true ->
        {:error, "the learner has not replied yet; show code, then wait for their reply"}

      opts[:last_shown] != id ->
        {:error, "record_skip_check is only for the skill whose code you last showed"}

      true ->
        :ok
    end
  end

  @verdicts %{"shown" => :shown, "partly" => :partly, "not_shown" => :not_shown}

  defp verdict(sent, message) do
    if CoachSkipCheck.dont_know?(message) do
      {:ok, :not_shown}
    else
      case Map.fetch(@verdicts, sent) do
        {:ok, verdict} -> {:ok, verdict}
        :error -> {:error, "verdict must be shown, partly or not_shown"}
      end
    end
  end

  defp check_quote(words, message) do
    if CoachSkipCheck.quote_in_reply?(words, message),
      do: :ok,
      else: {:error, "answer_quote must be words from the learner's reply"}
  end

  defp reply?(reply) when is_binary(reply) do
    String.length(String.trim(reply)) in 1..@max_reply
  end

  defp reply?(_reply), do: false

  defp set_profile(scope, input, source) do
    with_skill(scope, input, fn skill ->
      with {:ok, level} <- level(input["level"]),
           {:ok, years} <- years(input["years"]),
           {:ok, evidence} <- optional_text(input, "evidence", ToolSpecs.limit(:evidence)),
           attrs = %{
             skill_id: skill.id,
             level: level,
             years: years,
             source: source,
             confidence: @coach_confidence,
             evidence: evidence || "Told to the coach"
           },
           {:ok, row} <- Learners.record_profile_skill(scope, attrs, confirm: source == :answer) do
        {:ok, %{status: "saved", skill: skill.name, level: row.level}}
      end
    end)
  end

  defp source(forced, _basis, _replied?) when forced in @sources, do: forced
  defp source(_forced, "answer", true), do: :answer
  defp source(_forced, _basis, _replied?), do: :coach

  defp level(n) when is_integer(n) and n in 1..5, do: {:ok, n}
  defp level(_n), do: {:error, "level must be an integer from 1 to 5"}

  defp years(nil), do: {:ok, nil}
  defp years(n) when is_number(n) and n >= 0 and n <= 80, do: {:ok, n / 1}
  defp years(_n), do: {:error, "years must be a number from 0 to 80"}

  # Runs outside the transaction: the HTTP reads must not hold the database write lock.
  defp import_github(scope, input) do
    with {:ok, username} <- text(input, "username", ToolSpecs.limit(:username)) do
      scope
      |> Intake.import(username, fn _event -> :ok end)
      |> import_result(username)
    end
  end

  defp import_result({:ok, summary}, _username) do
    {:ok,
     %{
       status: "imported",
       account: summary.account,
       added: summary.added,
       kept: summary.kept,
       outside_graph: summary.outside,
       home_stack: summary.home_stack
     }}
  end

  defp import_result({:error, reason}, username),
    do: {:error, Intake.failure_message(reason, username)}

  defp remove_profile(scope, skill) do
    with {:ok, _} <- Learners.remove_profile_skill(scope, skill.id),
         do: {:ok, %{status: "removed", skill: skill.name}}
  end

  defp add_goal_skill(scope, skill, level) do
    with {:ok, _} <- Learners.add_goal_skill(scope, %{skill_id: skill.id, target_level: level}),
         do: {:ok, %{status: "added", skill: skill.name}}
  end

  defp remove_goal_skill(scope, skill) do
    with {:ok, _} <- Learners.remove_goal_skill(scope, skill.id),
         do: {:ok, %{status: "removed", skill: skill.name}}
  end

  defp with_skill(scope, input, fun) do
    with {:ok, id} <- parse_id(input["skill_id"]),
         {:ok, skill} <- Skills.fetch_skill(scope, id) do
      fun.(skill)
    end
  end

  defp goal_attrs(%{"template" => slug} = input) when is_binary(slug) and slug != "" do
    cond do
      String.length(slug) > 80 ->
        {:error, "template too long"}

      input["stack"] in [nil, ""] ->
        {:ok, %{template: slug}}

      stack_slug?(input["stack"]) ->
        {:ok, %{template: slug, stack: input["stack"]}}

      true ->
        {:error, "unknown stack template; stacks are: " <> template_slugs(:stack)}
    end
  end

  defp goal_attrs(input) do
    with {:ok, title} <- text(input, "title", @max_title),
         {:ok, stack} <- optional_text(input, "target_stack", 80),
         {:ok, skills} <- goal_rows(input["skills"]) do
      {:ok, %{kind: input["kind"], title: title, target_stack: stack, skills: skills}}
    end
  end

  defp stack_slug?(slug) when is_binary(slug),
    do: match?(%{kind: :stack}, Skills.get_template(slug))

  defp stack_slug?(_slug), do: false

  defp template_slugs(kind),
    do: for(%{kind: ^kind, slug: slug} <- Skills.list_templates(), do: slug) |> Enum.join(", ")

  defp goal_rows(nil), do: {:ok, []}

  defp goal_rows(rows) when is_list(rows) and length(rows) <= @max_goal_skills do
    rows
    |> Enum.reduce_while({:ok, []}, fn row, {:ok, acc} ->
      case goal_row(row) do
        {:ok, parsed} -> {:cont, {:ok, [parsed | acc]}}
        error -> {:halt, error}
      end
    end)
    |> case do
      {:ok, acc} -> {:ok, Enum.reverse(acc)}
      error -> error
    end
  end

  defp goal_rows(_rows), do: {:error, "skills must be a list of at most #{@max_goal_skills}"}

  defp goal_row(%{"skill_id" => id} = row) do
    with {:ok, skill_id} <- parse_id(id),
         do: {:ok, %{skill_id: skill_id, target_level: row["target_level"]}}
  end

  defp goal_row(_row), do: {:error, "each goal skill needs skill_id and target_level"}

  defp reorder_result({:ok, plan}, skill, position),
    do: {:ok, %{status: "moved", skill: skill.name, position: min(position, length(plan.steps))}}

  defp reorder_result({:refused, chain, routes}, skill, _position) do
    {:ok,
     %{
       status: "refused",
       skill: skill.name,
       explanation: Paths.refusal_text(chain, skill.id),
       chain: chain,
       routes:
         Enum.map(routes, fn route ->
           %{route | action: Atom.to_string(route.action)}
           |> Map.put(:label, Paths.route_label(route))
         end)
     }}
  end

  defp reorder_result({:pushback, reason, alternative}, skill, _position),
    do: {:ok, %{status: "pushback", skill: skill.name, reason: reason, alternative: alternative}}

  defp reorder_result({:error, :not_in_path}, _skill, _position),
    do: {:error, "that skill is not in the learning path"}

  defp reorder_result({:error, :no_goal}, _skill, _position),
    do: {:error, "the learner has no goal yet"}

  defp reorder_result({:error, _}, _skill, _position),
    do: {:error, "could not save that order"}

  defp profile_row(row) do
    %{
      skill_id: row.skill_id,
      name: row.skill.name,
      level: row.level,
      years: row.years,
      source: row.source,
      confirmed: row.confirmed
    }
  end

  defp goal_view(scope, goal) do
    skills =
      for g <- Learners.list_goal_skills(scope),
          do: %{skill_id: g.skill_id, name: g.skill.name, target_level: g.target_level}

    %{kind: goal.kind, title: goal.title, target_stack: goal.target_stack, skills: skills}
  end

  defp path_view(scope) do
    case Paths.current(scope) do
      {:ok, plan} -> plan_view(scope, plan)
      {:error, :no_goal} -> %{steps: [], schedule: nil}
    end
  end

  defp plan_view(scope, plan) do
    progress = Paths.progress(scope, Clock.today(), plan)
    rows = Map.new(progress.rows, &{&1.id, &1})

    steps =
      for step <- Enum.take(plan.steps, @max_path_rows) do
        row = Map.get(rows, step.skill_id)

        %{
          position: step.position,
          skill_id: step.skill_id,
          name: step.skill_name,
          held_level: step.held_level,
          target_level: step.target_level,
          hours_left: row && row.slot.hours,
          sessions_done: row && row.done,
          sessions_planned: row && row.planned
        }
      end

    done = Enum.sum_by(progress.rows, & &1.done)
    planned = Enum.sum_by(progress.rows, & &1.planned)

    schedule = %{
      finish_date: iso(plan.finish_date),
      hours_left: plan.total_hours,
      open_sessions_done: done,
      open_sessions_planned: planned,
      days_with_a_session: length(progress.days),
      study_days_behind: progress.behind,
      next_session: iso(progress.next_session)
    }

    %{steps: steps, schedule: schedule}
  end

  defp iso(nil), do: nil
  defp iso(date), do: Date.to_iso8601(date)

  defp parse_id(id) when is_integer(id) and id > 0, do: {:ok, id}

  defp parse_id(id) when is_binary(id) and byte_size(id) <= 12 do
    case Integer.parse(id) do
      {n, ""} when n > 0 -> {:ok, n}
      _ -> {:error, "skill_id must be a positive integer"}
    end
  end

  defp parse_id(_id), do: {:error, "skill_id must be a positive integer"}

  defp position(n) when is_integer(n) and n in 1..1000, do: {:ok, n}
  defp position(_n), do: {:error, "position must be an integer from 1 to 1000"}

  defp note(nil), do: {:ok, nil}

  defp note(value) when is_binary(value) do
    case String.trim(value) do
      "" -> {:ok, nil}
      trimmed -> {:ok, trimmed}
    end
  end

  defp note(_value), do: {:error, "evidence must be a string or null"}

  defp minutes(n) when is_integer(n) and n in 1..1440, do: {:ok, n}
  defp minutes(_n), do: {:error, "minutes must be an integer from 1 to 1440"}

  defp text(input, key, max) do
    case input[key] do
      value when is_binary(value) ->
        trimmed = String.trim(value)

        if String.length(trimmed) in 1..max//1,
          do: {:ok, trimmed},
          else: {:error, "#{key} must be 1 to #{max} characters"}

      _ ->
        {:error, "#{key} must be a string"}
    end
  end

  defp optional_text(input, key, max) do
    if is_nil(input[key]), do: {:ok, nil}, else: text(input, key, max)
  end

  defp check_list(list, max, _key) when is_list(list) and length(list) <= max, do: :ok

  defp check_list(_list, max, key), do: {:error, "#{key} must be a list of at most #{max}"}

  defp message(reason) when is_binary(reason), do: reason
  defp message(:unknown_skill), do: "unknown skill: it is not in the catalogue or not yours"
  defp message(:not_found), do: "not found"
  defp message(:no_goal), do: "the learner has no goal yet; set one first"
  defp message(:unknown_template), do: "unknown goal template"
  defp message(%Ecto.Changeset{} = changeset), do: changeset_message(changeset)
  defp message(reason) when is_atom(reason), do: "failed: #{reason}"
  defp message(_reason), do: "the request failed"

  defp changeset_message(changeset) do
    changeset
    |> Ecto.Changeset.traverse_errors(fn {msg, opts} ->
      Regex.replace(~r/%{(\w+)}/, msg, fn _, key ->
        opts |> Keyword.get(String.to_existing_atom(key), key) |> to_string()
      end)
    end)
    |> Enum.map_join("; ", fn {field, errors} -> "#{field} #{inspect_errors(errors)}" end)
  end

  defp inspect_errors(errors) when is_list(errors),
    do: Enum.map_join(errors, ", ", &inspect_errors/1)

  defp inspect_errors(%{} = nested), do: "invalid #{map_size(nested)} field(s)"
  defp inspect_errors(error), do: to_string(error)
end
