defmodule SwitchbackWeb.ApiController do
  @moduledoc "JSON API for the profile, gap and path; the resume token is the bearer token."

  use SwitchbackWeb, :controller

  alias Switchback.{Learners, Paths}
  alias Switchback.Learners.Scope

  plug :authorize

  def profile(%{assigns: %{current_scope: scope}} = conn, _params) do
    render(conn, :profile, profile: Learners.list_profile(scope))
  end

  def gap(%{assigns: %{current_scope: scope}} = conn, _params) do
    case Paths.current(scope) do
      {:ok, plan} ->
        goal = Learners.get_goal(scope)
        route = Paths.route(scope, plan)
        render(conn, :gap, goal: goal, plan: plan, route: route)

      {:error, :no_goal} ->
        render(conn, :gap, goal: nil, plan: nil, route: nil)
    end
  end

  def path(%{assigns: %{current_scope: scope}} = conn, _params) do
    case Paths.current(scope) do
      {:ok, plan} ->
        goal = Learners.get_goal(scope)
        render(conn, :path, goal: goal, plan: plan, minutes: scope.learner.minutes_per_day)

      {:error, :no_goal} ->
        render(conn, :path, goal: nil, plan: nil, minutes: scope.learner.minutes_per_day)
    end
  end

  # The token is read from the header only and is never logged or echoed.
  defp authorize(conn, _opts) do
    with ["Bearer " <> token] <- get_req_header(conn, "authorization"),
         {:ok, learner} <- Learners.verify_resume_token(SwitchbackWeb.Endpoint, token) do
      assign(conn, :current_scope, Scope.for_learner(learner))
    else
      _ ->
        conn
        |> put_status(:unauthorized)
        |> put_view(json: SwitchbackWeb.ErrorJSON)
        |> render(:"401")
        |> halt()
    end
  end
end
