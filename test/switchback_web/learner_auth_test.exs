defmodule SwitchbackWeb.LearnerAuthTest do
  use SwitchbackWeb.ConnCase, async: false

  alias Phoenix.LiveView.Socket
  alias Switchback.Learners
  alias Switchback.Learners.Scope
  alias SwitchbackWeb.LearnerAuth

  defp socket, do: %Socket{endpoint: SwitchbackWeb.Endpoint, assigns: %{__changed__: %{}}}

  describe "on_mount :mount_scope" do
    test "assigns the scope for the learner in the session" do
      {:ok, learner} = Learners.create_learner()

      assert {:cont, mounted} =
               LearnerAuth.on_mount(:mount_scope, %{}, %{"learner_id" => learner.id}, socket())

      assert %Scope{learner: %{id: id}} = mounted.assigns.current_scope
      assert id == learner.id
    end

    test "assigns nil without a session, with a stale id or with a bad value" do
      for session <- [%{}, %{"learner_id" => 0}, %{"learner_id" => "junk"}] do
        assert {:cont, mounted} = LearnerAuth.on_mount(:mount_scope, %{}, session, socket())
        assert mounted.assigns.current_scope == nil
      end
    end
  end

  describe "on_mount :require_scope" do
    test "continues when there is a learner" do
      {:ok, learner} = Learners.create_learner()
      mounted = Phoenix.Component.assign(socket(), :current_scope, Scope.for_learner(learner))

      assert {:cont, ^mounted} = LearnerAuth.on_mount(:require_scope, %{}, %{}, mounted)
    end

    test "redirects to the start page when there is none" do
      mounted = Phoenix.Component.assign(socket(), :current_scope, nil)

      assert {:halt, halted} = LearnerAuth.on_mount(:require_scope, %{}, %{}, mounted)
      assert halted.redirected == {:redirect, %{to: "/", status: 302}}
    end
  end

  describe "last seen" do
    test "is stored on the first visit of a day and left alone for later visits", %{conn: conn} do
      {:ok, learner} = Learners.create_learner()
      session = %{"learner_id" => learner.id}

      conn |> init_test_session(session) |> LearnerAuth.fetch_current_scope([])
      first = Learners.get_learner(learner.id).last_seen_at
      assert first

      earlier = DateTime.new!(Date.utc_today(), ~T[00:00:01], "Etc/UTC")
      Switchback.Repo.update_all(Learners.Learner, set: [last_seen_at: earlier])
      conn |> init_test_session(session) |> LearnerAuth.fetch_current_scope([])
      assert Learners.get_learner(learner.id).last_seen_at == earlier

      yesterday = DateTime.add(earlier, -86_400)
      Switchback.Repo.update_all(Learners.Learner, set: [last_seen_at: yesterday])
      conn |> init_test_session(session) |> LearnerAuth.fetch_current_scope([])
      assert DateTime.compare(Learners.get_learner(learner.id).last_seen_at, yesterday) == :gt
    end
  end

  describe "previous visit" do
    test "keeps its time of day, so a path change earlier that day is not news", %{conn: conn} do
      {:ok, learner} = Learners.create_learner()
      seen = DateTime.new!(Date.add(Switchback.Clock.today(), -1), ~T[09:30:00], "Etc/UTC")
      Switchback.Repo.update_all(Learners.Learner, set: [last_seen_at: seen])

      conn =
        conn
        |> init_test_session(%{"learner_id" => learner.id})
        |> LearnerAuth.fetch_current_scope([])

      session = %{
        "learner_id" => learner.id,
        "previous_visit" => Plug.Conn.get_session(conn, "previous_visit")
      }

      assert {:cont, mounted} = LearnerAuth.on_mount(:mount_scope, %{}, session, socket())
      assert mounted.assigns.current_scope.learner.last_seen_at == seen
    end

    test "reads a bare date from an older cookie as midnight" do
      {:ok, learner} = Learners.create_learner()
      session = %{"learner_id" => learner.id, "previous_visit" => "2026-12-04"}

      assert {:cont, mounted} = LearnerAuth.on_mount(:mount_scope, %{}, session, socket())
      assert mounted.assigns.current_scope.learner.last_seen_at == ~U[2026-12-04 00:00:00Z]
    end
  end

  describe "fetch_current_scope plug" do
    test "assigns the scope from the session cookie", %{conn: conn} do
      {:ok, learner} = Learners.create_learner()

      conn =
        conn
        |> init_test_session(%{"learner_id" => learner.id})
        |> LearnerAuth.fetch_current_scope([])

      assert conn.assigns.current_scope.learner.id == learner.id
    end

    test "assigns nil for a missing learner", %{conn: conn} do
      conn =
        conn |> init_test_session(%{"learner_id" => 0}) |> LearnerAuth.fetch_current_scope([])

      assert conn.assigns.current_scope == nil
    end
  end
end
