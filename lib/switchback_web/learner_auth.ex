defmodule SwitchbackWeb.LearnerAuth do
  @moduledoc "Turns the learner id in the signed session cookie into `current_scope`."

  import Plug.Conn

  alias Switchback.Learners
  alias Switchback.Learners.Scope

  @session_key "learner_id"

  @doc "Plug: assigns `current_scope` from the session, or nil."
  def fetch_current_scope(conn, _opts) do
    assign(conn, :current_scope, scope_from(get_session(conn, @session_key)))
  end

  @doc "on_mount hook: assigns `current_scope` on the socket, or nil."
  def on_mount(:mount_scope, _params, session, socket) do
    {:cont, Phoenix.Component.assign(socket, :current_scope, scope_from(session[@session_key]))}
  end

  @doc "Ties the browser to a learner, replacing any session id to stop fixation."
  def log_in(conn, %{id: id}) do
    conn
    |> configure_session(renew: true)
    |> put_session(@session_key, id)
  end

  @doc "Drops the whole session, which removes the browser's tie to the learner."
  def log_out(conn), do: configure_session(conn, drop: true)

  defp scope_from(id) when is_integer(id), do: id |> Learners.get_learner() |> Scope.for_learner()
  defp scope_from(_), do: nil
end
