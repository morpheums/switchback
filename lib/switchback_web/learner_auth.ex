defmodule SwitchbackWeb.LearnerAuth do
  @moduledoc "Turns the learner id in the signed session cookie into `current_scope`."

  import Plug.Conn

  alias Switchback.Clock
  alias Switchback.Learners
  alias Switchback.Learners.Scope

  @session_key "learner_id"

  @doc "Plug: assigns `current_scope` from the session, or nil. Stores a visit at most once a day."
  def fetch_current_scope(conn, _opts) do
    scope = scope_from(get_session(conn, @session_key))
    touch_once_a_day(scope)
    assign(conn, :current_scope, scope)
  end

  @doc "on_mount hooks: `:mount_scope` assigns `current_scope` (or nil); `:require_scope` sends a visitor with no learner to `/`."
  def on_mount(:mount_scope, _params, session, socket) do
    {:cont, Phoenix.Component.assign(socket, :current_scope, scope_from(session[@session_key]))}
  end

  def on_mount(:require_scope, _params, _session, socket) do
    case socket.assigns[:current_scope] do
      nil -> {:halt, Phoenix.LiveView.redirect(socket, to: "/")}
      _scope -> {:cont, socket}
    end
  end

  @doc "Ties the browser to a learner, replacing any session id to stop fixation."
  def log_in(conn, %{id: id}) do
    conn
    |> configure_session(renew: true)
    |> put_session(@session_key, id)
  end

  @doc "Drops the whole session, which removes the browser's tie to the learner."
  def log_out(conn), do: configure_session(conn, drop: true)

  defp touch_once_a_day(%Scope{learner: learner} = scope) do
    today = Clock.today()

    if is_nil(learner.last_seen_at) or
         Date.compare(DateTime.to_date(learner.last_seen_at), today) == :lt do
      Learners.touch_last_seen(scope)
    end
  end

  defp touch_once_a_day(nil), do: :ok

  defp scope_from(id) when is_integer(id), do: id |> Learners.get_learner() |> Scope.for_learner()
  defp scope_from(_), do: nil
end
