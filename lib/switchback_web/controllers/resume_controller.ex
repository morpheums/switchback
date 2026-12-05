defmodule SwitchbackWeb.ResumeController do
  use SwitchbackWeb, :controller

  alias Switchback.Learners
  alias SwitchbackWeb.LearnerAuth

  def show(conn, %{"token" => token}) do
    case Learners.verify_resume_token(SwitchbackWeb.Endpoint, token) do
      {:ok, learner} ->
        conn |> LearnerAuth.log_in(learner) |> redirect(to: ~p"/")

      {:error, _reason} ->
        conn
        |> put_flash(
          :error,
          "That resume link is no longer valid. You can start a new path here."
        )
        |> redirect(to: ~p"/")
    end
  end

  def start_over(conn, _params) do
    conn |> LearnerAuth.log_out() |> redirect(to: ~p"/")
  end
end
