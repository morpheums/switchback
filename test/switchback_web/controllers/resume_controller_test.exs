defmodule SwitchbackWeb.ResumeControllerTest do
  use SwitchbackWeb.ConnCase, async: false

  alias Switchback.Learners
  alias Switchback.Learners.Scope

  defp token_for(learner),
    do: Learners.sign_resume_token(Scope.for_learner(learner), SwitchbackWeb.Endpoint)

  test "a valid resume link restores the learner in a fresh conn", %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    conn = get(conn, ~p"/resume?token=#{token_for(learner)}")

    assert redirected_to(conn) == "/"
    assert get_session(conn, "learner_id") == learner.id
    [cookie] = get_resp_header(conn, "set-cookie")
    assert cookie =~ "_switchback_key="
    assert cookie =~ "HttpOnly"
    assert cookie =~ "SameSite=Lax"
  end

  test "an invalid token shows a flash and keeps no learner", %{conn: conn} do
    conn = get(conn, ~p"/resume?token=not-a-token")

    assert redirected_to(conn) == "/"
    assert get_session(conn, "learner_id") == nil
    assert Phoenix.Flash.get(conn.assigns.flash, :error)
  end

  test "a resume link without a token shows the same calm flash", %{conn: conn} do
    conn = get(conn, ~p"/resume")

    assert redirected_to(conn) == "/"
    assert Phoenix.Flash.get(conn.assigns.flash, :error)
  end

  test "the session cookie lasts as long as the token", %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    conn = get(conn, ~p"/resume?token=#{token_for(learner)}")
    [cookie] = get_resp_header(conn, "set-cookie")

    assert cookie =~ "max-age=#{180 * 24 * 60 * 60}"
  end

  test "the resume token is filtered from logged parameters" do
    assert "token" in Application.fetch_env!(:phoenix, :filter_parameters)
    assert Phoenix.Logger.filter_values(%{"token" => "secret"}) == %{"token" => "[FILTERED]"}
  end

  test "a token for a deleted learner fails cleanly", %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    token = token_for(learner)
    Switchback.Repo.delete!(learner)
    conn = get(conn, ~p"/resume?token=#{token}")

    assert redirected_to(conn) == "/"
    assert get_session(conn, "learner_id") == nil
  end

  test "start over clears the session", %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    conn = conn |> init_test_session(%{"learner_id" => learner.id}) |> delete(~p"/start-over")

    assert redirected_to(conn) == "/"
    conn = conn |> recycle() |> get(~p"/")
    assert conn.assigns.current_scope == nil
  end
end
