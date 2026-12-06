defmodule SwitchbackWeb.ResumeController do
  @moduledoc "Signs in from a resume link, and Start over signs out."

  use SwitchbackWeb, :controller

  alias Switchback.Learners
  alias SwitchbackWeb.LearnerAuth

  # The token rides in the query string: Phoenix logs the request path, not the query.
  def show(conn, params) do
    case Learners.verify_resume_token(SwitchbackWeb.Endpoint, params["token"]) do
      {:ok, learner} ->
        conn |> LearnerAuth.log_in(learner) |> redirect(to: ~p"/")

      {:error, _reason} ->
        conn
        |> put_flash(
          :error,
          "That resume link is no longer valid. Resume links last 180 days. You can start a new path here."
        )
        |> redirect(to: ~p"/")
    end
  end

  def start_over(conn, _params) do
    conn |> LearnerAuth.log_out() |> redirect(to: ~p"/")
  end
end
