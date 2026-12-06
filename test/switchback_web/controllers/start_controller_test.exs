defmodule SwitchbackWeb.StartControllerTest do
  use SwitchbackWeb.ConnCase, async: false

  alias Switchback.Learners
  alias Switchback.Learners.Learner
  alias Switchback.Repo
  alias SwitchbackWeb.StartController

  defp read(learner, extra \\ %{}) do
    Map.merge(%{learner_id: learner.id, file: "ana-cv.pdf", added: 3, skipped: 0}, extra)
  end

  test "a valid CV token signs in that learner and flashes what was added", %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    token = StartController.cv_token(read(learner, %{skipped: 2}))

    conn = post(conn, ~p"/start", %{"cv_token" => token})

    assert redirected_to(conn) == "/profile"
    assert get_session(conn, "learner_id") == learner.id
    assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Added 3 skills from ana-cv.pdf"
    assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "2 skills not added"
    assert Repo.aggregate(Learner, :count) == 1
  end

  test "a forged token falls back to a fresh learner and says nothing was added", %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    forged = Phoenix.Token.sign(String.duplicate("x", 64), "cv read", read(learner))

    conn = post(conn, ~p"/start", %{"cv_token" => forged})

    assert redirected_to(conn) == "/profile"
    assert get_session(conn, "learner_id") != learner.id
    assert Repo.aggregate(Learner, :count) == 2
    refute Phoenix.Flash.get(conn.assigns.flash, :info)
    assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "nothing from it was added"

    plain = post(build_conn(), ~p"/start")
    refute Phoenix.Flash.get(plain.assigns.flash, :error)
  end

  test "a CV token is not single-use: replaying it inside its window signs in the same learner" do
    {:ok, learner} = Learners.create_learner()
    token = StartController.cv_token(read(learner))

    first = post(build_conn(), ~p"/start", %{"cv_token" => token})
    second = post(build_conn(), ~p"/start", %{"cv_token" => token})

    assert get_session(first, "learner_id") == learner.id
    assert get_session(second, "learner_id") == learner.id
    assert Repo.aggregate(Learner, :count) == 1
  end

  test "a token under another salt is refused", %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    token = Phoenix.Token.sign(SwitchbackWeb.Endpoint, "resume", read(learner))

    conn = post(conn, ~p"/start", %{"cv_token" => token})

    assert get_session(conn, "learner_id") != learner.id
  end

  test "an expired token falls back to a fresh learner", %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    stale = System.system_time(:second) - 301

    token =
      Phoenix.Token.sign(SwitchbackWeb.Endpoint, "cv read", read(learner), signed_at: stale)

    conn = post(conn, ~p"/start", %{"cv_token" => token})

    assert get_session(conn, "learner_id") != learner.id
    assert Repo.aggregate(Learner, :count) == 2
  end

  test "a token for a learner that no longer exists falls back to a fresh learner", %{conn: conn} do
    token = StartController.cv_token(%{learner_id: 0, file: "a.pdf", added: 1, skipped: 0})

    conn = post(conn, ~p"/start", %{"cv_token" => token})

    assert redirected_to(conn) == "/profile"
    assert is_integer(get_session(conn, "learner_id"))
  end

  test "?add=1 goes on to Skill profile with the add-skill search open", %{conn: conn} do
    conn = post(conn, "/start?add=1")

    assert redirected_to(conn) == "/profile?add=1"
    assert Repo.aggregate(Learner, :count) == 1
  end

  test "a returning learner is reused, not duplicated", %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    conn = init_test_session(conn, %{"learner_id" => learner.id})
    conn = post(conn, "/start")

    assert redirected_to(conn) == "/profile"
    assert get_session(conn, "learner_id") == learner.id
    assert Repo.aggregate(Learner, :count) == 1
  end
end
