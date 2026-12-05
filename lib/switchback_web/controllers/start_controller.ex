defmodule SwitchbackWeb.StartController do
  use SwitchbackWeb, :controller

  alias Switchback.Learners
  alias SwitchbackWeb.LearnerAuth

  # A LiveView cannot write the session cookie, so the doors post here.
  def create(conn, _params) do
    case conn.assigns.current_scope do
      nil ->
        {:ok, learner} = Learners.create_learner()
        conn |> LearnerAuth.log_in(learner) |> redirect(to: ~p"/profile")

      _scope ->
        redirect(conn, to: ~p"/profile")
    end
  end
end
