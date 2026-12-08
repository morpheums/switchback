defmodule SwitchbackWeb.LearnerAuth do
  @moduledoc "Turns the learner id in the signed session cookie into `current_scope`."

  import Plug.Conn

  alias Switchback.Clock
  alias Switchback.Learners
  alias Switchback.Learners.Scope

  @session_key "learner_id"
  @visit_key "previous_visit"

  @doc "Plug: assigns `current_scope` from the session, or nil. Stores a visit at most once a day."
  def fetch_current_scope(conn, _opts) do
    scope = scope_from(get_session(conn, @session_key))

    conn
    |> remember_previous_visit(scope)
    |> assign(:current_scope, scope)
  end

  @doc "on_mount hooks: `:mount_scope` assigns `current_scope` (or nil); `:require_scope` sends a visitor with no learner to `/`."
  def on_mount(:mount_scope, _params, session, socket) do
    scope = session[@session_key] |> scope_from() |> with_previous_visit(session[@visit_key])
    {:cont, Phoenix.Component.assign(socket, :current_scope, scope)}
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

  # The visit before today rides in the session because the LiveView loads the learner after this write.
  defp remember_previous_visit(conn, %Scope{learner: learner} = scope) do
    seen = learner.last_seen_at

    cond do
      is_nil(seen) ->
        Learners.touch_last_seen(scope)
        conn

      Date.compare(DateTime.to_date(seen), Clock.today()) == :lt ->
        Learners.touch_last_seen(scope)
        put_session(conn, @visit_key, DateTime.to_iso8601(seen))

      true ->
        conn
    end
  end

  defp remember_previous_visit(conn, nil), do: conn

  defp with_previous_visit(%Scope{} = scope, iso) when is_binary(iso) do
    case parse_visit(iso) do
      {:ok, seen} -> %{scope | learner: %{scope.learner | last_seen_at: seen}}
      :error -> scope
    end
  end

  defp with_previous_visit(scope, _iso), do: scope

  # Cookies written before the time was kept hold a bare date.
  defp parse_visit(iso) do
    with {:error, _} <- DateTime.from_iso8601(iso),
         {:ok, date} <- Date.from_iso8601(iso) do
      {:ok, DateTime.new!(date, ~T[00:00:00], "Etc/UTC")}
    else
      {:ok, seen, _offset} -> {:ok, seen}
      {:error, _} -> :error
    end
  end

  defp scope_from(id) when is_integer(id), do: id |> Learners.get_learner() |> Scope.for_learner()
  defp scope_from(_), do: nil
end
