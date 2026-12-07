defmodule SwitchbackWeb.ProfileImport do
  @moduledoc "The GitHub import's socket updates for the skill profile; the LiveView keeps the callbacks and delegates here."

  import Phoenix.Component, only: [assign: 2]
  import Phoenix.LiveView, only: [start_async: 4, stream: 4, stream_insert: 3]

  alias Switchback.Intake
  alias Switchback.Learners.Scope

  @doc "Typing in the username field."
  def change(socket, name),
    do: socket |> assign(import_name: name, import_error: nil) |> put_github_open()

  @doc "Submitting the form: a blank name is an error, anything else starts the import."
  def submit(socket, name) do
    case String.trim(name) do
      "" ->
        socket
        |> assign(import_error: %{message: "Type a GitHub username first.", field?: true})
        |> put_github_open()

      name ->
        start(socket, name)
    end
  end

  @doc "One repo read or skipped."
  def repo(socket, run, report) do
    run = %{run | read: run.read + if(report.status == :ok, do: 1, else: 0)}
    run = %{run | skipped: run.skipped + if(report.status == :ok, do: 0, else: 1)}
    socket |> assign(import: run) |> stream_insert(:import_repos, report)
  end

  @doc "The repo total is known."
  def total(socket, run, total), do: assign(socket, import: %{run | total: total})

  @doc "The import finished. The caller reloads the profile."
  def finished(socket, summary) do
    assign(socket,
      import: nil,
      import_done: Map.put(summary, :skipped_reasons, skipped_reasons(summary.repos)),
      import_problem: Intake.problem_text(summary),
      current_scope: Scope.for_learner(summary.learner)
    )
  end

  @doc "The import ended in an error."
  def failed(socket, reason) do
    fail(socket, %{
      message: Intake.failure_message(reason, socket.assigns.import.name),
      field?: Intake.username_error?(reason)
    })
  end

  @doc "The import task exited before it finished."
  def stopped(socket) do
    fail(socket, %{
      message: "The import stopped before it finished. Try again, or add skills by hand.",
      field?: false
    })
  end

  @doc "Opens the panel while an import is under way or has something to show."
  def put_github_open(socket) do
    a = socket.assigns

    assign(socket,
      github_open?:
        a.total == 0 or a.import != nil or a.import_done != nil or a.import_error != nil
    )
  end

  defp fail(socket, error),
    do: socket |> assign(import: nil, import_error: error) |> put_github_open()

  defp start(socket, name) do
    scope = socket.assigns.current_scope
    ref = make_ref()
    lv = self()

    socket
    |> assign(
      import: %{ref: ref, name: name, read: 0, skipped: 0, total: nil},
      import_error: nil,
      import_done: nil,
      import_problem: nil,
      import_name: name
    )
    |> put_github_open()
    |> stream(:import_repos, [], reset: true)
    |> start_async(
      :import,
      fn ->
        Intake.import(scope, name, fn
          {:repo, report} -> send(lv, {:import_repo, ref, report})
          {:total, total} -> send(lv, {:import_total, ref, total})
        end)
      end,
      supervisor: Switchback.TaskSupervisor
    )
  end

  defp skipped_reasons(repos) do
    repos
    |> Enum.flat_map(fn
      %{status: {:skipped, reason}} -> [reason]
      _ok -> []
    end)
    |> Enum.uniq()
  end
end
