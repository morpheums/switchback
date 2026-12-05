defmodule SwitchbackWeb.StartLiveTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Switchback.Learners
  alias Switchback.Repo

  test "shows the heading and the three doors by id", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "h1#start-heading", "Where are you starting from?")
    assert has_element?(view, "#door-github-form #door-github-input")
    assert has_element?(view, "#door-github-form button[type=submit]")
    assert has_element?(view, "#door-cv")
    assert has_element?(view, "#door-hand-form button[type=submit]")
    assert has_element?(view, "#coach-live")
  end

  test "the CV door focuses the coach panel", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    [click] =
      view
      |> element("#door-cv")
      |> render()
      |> LazyHTML.from_fragment()
      |> LazyHTML.attribute("phx-click")

    assert [["focus", %{"to" => "#coach"}]] = Jason.decode!(click)
  end

  test "picking skills by hand creates a learner and goes to Skill profile", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")
    assert Repo.aggregate(Learners.Learner, :count) == 0

    conn = view |> form("#door-hand-form") |> submit_form(conn)

    assert redirected_to(conn) == "/profile"
    assert Repo.aggregate(Learners.Learner, :count) == 1
    assert get_session(conn, "learner_id") == Repo.one(Learners.Learner).id
  end

  test "the GitHub door falls back to manual entry until the import exists", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    conn =
      view |> form("#door-github-form", %{"username" => "octo-cat"}) |> submit_form(conn)

    assert redirected_to(conn) == "/profile"
    assert Repo.aggregate(Learners.Learner, :count) == 1
  end

  test "a returning learner is reused, not duplicated", %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    conn = init_test_session(conn, %{"learner_id" => learner.id})
    {:ok, view, _html} = live(conn, ~p"/")

    conn = view |> form("#door-hand-form") |> submit_form(conn)

    assert redirected_to(conn) == "/profile"
    assert Repo.aggregate(Learners.Learner, :count) == 1
  end

  test "an invalid resume link shows its error flash calmly", %{conn: conn} do
    conn = get(conn, ~p"/resume?token=not-a-token")
    {:ok, view, _html} = conn |> recycle() |> live(~p"/")

    assert has_element?(view, "#flash-error", "no longer valid")
  end
end
