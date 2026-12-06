defmodule SwitchbackWeb.CalendarController do
  @moduledoc "Serves the learner's study sessions as an `.ics` download."

  use SwitchbackWeb, :controller

  alias Switchback.{Calendar, Clock, Learners, Paths}

  def show(%{assigns: %{current_scope: nil}} = conn, _params), do: redirect(conn, to: ~p"/")

  def show(%{assigns: %{current_scope: scope}} = conn, _params) do
    case Paths.current(scope) do
      {:ok, plan} ->
        minutes = Learners.refresh_learner(scope).minutes_per_day
        now = DateTime.add(DateTime.utc_now(:second), Clock.offset(), :day)
        ics = Calendar.to_ics(plan, minutes, now)

        conn
        |> put_resp_content_type("text/calendar")
        |> put_resp_header("content-disposition", ~s(attachment; filename="switchback-path.ics"))
        |> send_resp(200, ics)

      {:error, :no_goal} ->
        redirect(conn, to: ~p"/goal")
    end
  end
end
