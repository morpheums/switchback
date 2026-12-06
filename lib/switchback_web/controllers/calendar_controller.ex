defmodule SwitchbackWeb.CalendarController do
  use SwitchbackWeb, :controller

  alias Switchback.{Calendar, Paths}

  def show(%{assigns: %{current_scope: nil}} = conn, _params), do: redirect(conn, to: ~p"/")

  def show(%{assigns: %{current_scope: scope}} = conn, _params) do
    case Paths.current(scope) do
      {:ok, plan} ->
        ics = Calendar.to_ics(plan, scope.learner.minutes_per_day, DateTime.utc_now(:second))

        conn
        |> put_resp_content_type("text/calendar")
        |> put_resp_header("content-disposition", ~s(attachment; filename="switchback-path.ics"))
        |> send_resp(200, ics)

      {:error, :no_goal} ->
        redirect(conn, to: ~p"/goal")
    end
  end
end
