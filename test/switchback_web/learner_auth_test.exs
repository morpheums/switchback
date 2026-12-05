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
