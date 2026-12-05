defmodule SwitchbackWeb.StartController do
  use SwitchbackWeb, :controller

  alias Switchback.Learners
  alias SwitchbackWeb.LearnerAuth

  # A LiveView cannot write the session cookie, so the doors post here.
  # /profile is a plain path until TASK-014 adds the route.
  def create(conn, _params) do
    case conn.assigns.current_scope do
      nil ->
        {:ok, learner} = Learners.create_learner()
        conn |> LearnerAuth.log_in(learner) |> redirect(to: "/profile")

      _scope ->
        redirect(conn, to: "/profile")
    end
  end
end
