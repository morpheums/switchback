defmodule SwitchbackWeb.StartController do
  @moduledoc "Every way in posts here, because only a controller can write the session cookie."

  use SwitchbackWeb, :controller

  alias Switchback.Learners
  alias SwitchbackWeb.LearnerAuth

  @cv_salt "cv read"
  @cv_max_age 300

  @doc "Signs what a finished CV read hands to `create/2`: the learner id and the numbers for the toast."
  @spec cv_token(map()) :: String.t()
  def cv_token(%{learner_id: _, file: _, added: _, skipped: _} = read),
    do: Phoenix.Token.sign(SwitchbackWeb.Endpoint, @cv_salt, read)

  # A LiveView cannot write the session cookie, so every way in posts here.
  def create(conn, params) do
    conn
    |> sign_in(params)
    |> redirect(to: if(params["add"] == "1", do: ~p"/profile?add=1", else: ~p"/profile"))
  end

  defp sign_in(conn, %{"cv_token" => token}) when is_binary(token) do
    with {:ok, read} <- verify_cv(token),
         %{} = learner <- Learners.get_learner(read.learner_id) do
      conn |> LearnerAuth.log_in(learner) |> put_flash(:info, cv_message(read))
    else
      _ ->
        conn
        |> sign_in_learner()
        |> put_flash(:error, "That import could not be used, so nothing from it was added.")
    end
  end

  defp sign_in(conn, _params), do: sign_in_learner(conn)

  defp sign_in_learner(conn) do
    case conn.assigns.current_scope do
      nil ->
        {:ok, learner} = Learners.create_learner()
        LearnerAuth.log_in(conn, learner)

      _scope ->
        conn
    end
  end

  defp verify_cv(token),
    do: Phoenix.Token.verify(SwitchbackWeb.Endpoint, @cv_salt, token, max_age: @cv_max_age)

  defp cv_message(%{file: file, added: added, skipped: skipped} = read) do
    base = "Added #{skills(added)} from #{file}"

    base =
      if skipped > 0,
        do: "#{base}. #{skills(skipped)} not added: outside the skill graph.",
        else: base

    with_problem(base, read)
  end

  defp with_problem(base, %{problem: problem}) when is_binary(problem), do: "#{base}. #{problem}"
  defp with_problem(base, _read), do: base

  @doc "The count with its noun, for the hand-off messages."
  @spec skills(non_neg_integer()) :: String.t()
  def skills(1), do: "1 skill"
  def skills(n), do: "#{n} skills"
end
