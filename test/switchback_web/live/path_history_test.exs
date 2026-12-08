defmodule SwitchbackWeb.PathHistoryTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Switchback.{Learners, Paths}
  alias Switchback.Learners.Scope
  alias Switchback.Repo
  alias Switchback.Skills.{Prerequisite, Skill}

  setup %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    scope = Scope.for_learner(learner)

    skills =
      for name <- ["Elixir", "Docker", "Kafka"], into: %{} do
        {name,
         Repo.insert!(%Skill{
           name: name,
           slug: String.downcase(name),
           kind: :tool,
           base_hours: 10.0
         })}
      end

    {:ok, _} =
      Learners.set_goal(scope, %{
        kind: :role,
        title: "Backend developer",
        skills: for({_, s} <- skills, do: %{skill_id: s.id, target_level: 3})
      })

    %{conn: init_test_session(conn, %{"learner_id" => learner.id}), scope: scope, skills: skills}
  end

  defp first_step(scope) do
    {:ok, plan} = Paths.current(scope)
    hd(plan.steps).skill_id
  end

  defp move_to_front(scope, skill_id) do
    {:ok, _} = Paths.reorder(scope, skill_id, 1)
    {:ok, _} = Paths.current_with_version(scope)
  end

  defp make_three_versions(scope, skills) do
    {:ok, _} = Paths.current_with_version(scope)
    move_to_front(scope, skills["Kafka"].id)
    move_to_front(scope, skills["Docker"].id)
  end

  describe "Paths.list_versions/2" do
    test "two changes make three versions, each with its diff to the one before", %{
      scope: scope,
      skills: skills
    } do
      make_three_versions(scope, skills)

      assert [v3, v2, v1] = Paths.list_versions(scope)
      assert Enum.map([v3, v2, v1], & &1.version.number) == [3, 2, 1]
      assert [true, false, false] == Enum.map([v3, v2, v1], & &1.current?)
      assert v1.diff == nil

      assert Enum.map(v2.diff.moved, & &1.skill_id) |> Enum.member?(skills["Kafka"].id)
      assert Enum.map(v3.diff.moved, & &1.skill_id) |> Enum.member?(skills["Docker"].id)
    end

    test "a limit keeps the newest versions and still diffs the oldest shown", %{
      scope: scope,
      skills: skills
    } do
      make_three_versions(scope, skills)

      assert [v3, v2] = Paths.list_versions(scope, limit: 2)
      assert {v3.version.number, v2.version.number} == {3, 2}
      refute is_nil(v2.diff)
    end

    test "another learner never sees these versions", %{scope: scope, skills: skills} do
      make_three_versions(scope, skills)
      {:ok, other} = Learners.create_learner()
      other_scope = Scope.for_learner(other)

      assert Paths.list_versions(other_scope) == []
      assert {:error, :not_found} = Paths.restore_version(other_scope, 1)
      assert length(Paths.list_versions(scope)) == 3
    end
  end

  describe "Paths.restore_version/2" do
    test "puts the old order back as a new version that says what it restored", %{
      scope: scope,
      skills: skills
    } do
      {:ok, %{plan: plan}} = Paths.current_with_version(scope)
      original = Enum.map(plan.steps, & &1.skill_id)
      move_to_front(scope, skills["Kafka"].id)
      assert first_step(scope) == skills["Kafka"].id

      assert {:ok, %{number: 3, cause: "Restored v1"}} = Paths.restore_version(scope, 1)

      assert Enum.map(Paths.current(scope) |> elem(1) |> Map.get(:steps), & &1.skill_id) ==
               original

      assert length(Paths.list_versions(scope)) == 3
    end

    test "an insisted waiver survives a restore to an order that still breaks its edge", %{
      scope: scope,
      skills: %{"Docker" => docker}
    } do
      [otp, rabbit] =
        for name <- ["OTP", "RabbitMQ"] do
          Repo.insert!(%Skill{
            name: name,
            slug: String.downcase(name),
            kind: :tool,
            base_hours: 10.0
          })
        end

      Repo.insert!(%Prerequisite{
        skill_id: rabbit.id,
        requires_id: otp.id,
        strength: :recommended
      })

      {:ok, _} =
        Learners.set_goal(scope, %{
          kind: :role,
          title: "Messaging",
          skills: for(s <- [otp, rabbit, docker], do: %{skill_id: s.id, target_level: 3})
        })

      {:ok, %{plan: plan}} = Paths.current_with_version(scope)
      position = Enum.find_index(plan.steps, &(&1.skill_id == otp.id)) + 1
      {:ok, _} = Paths.reorder(scope, rabbit.id, position, insist: true)
      {:ok, _} = Paths.current_with_version(scope)
      {:ok, _} = Paths.reorder(scope, docker.id, 3)
      {:ok, _} = Paths.current_with_version(scope)
      assert Learners.get_learner(scope.learner.id).order_waivers == [[rabbit.id, otp.id]]

      assert {:ok, %{cause: "Restored v2"}} = Paths.restore_version(scope, 2)

      assert Learners.get_learner(scope.learner.id).order_waivers == [[rabbit.id, otp.id]]
    end

    test "restoring the current version stores nothing", %{scope: scope} do
      {:ok, _} = Paths.current_with_version(scope)
      assert {:error, :no_change} = Paths.restore_version(scope, 1)
      assert length(Paths.list_versions(scope)) == 1
    end
  end

  describe "step numbers" do
    test "history numbers a moved step as the path and its banner do, counting only open steps",
         %{conn: conn, scope: scope} do
      {:ok, _} = Paths.current_with_version(scope)
      {:ok, _} = Paths.complete_step(scope, first_step(scope))
      {:ok, _} = Paths.current_with_version(scope)

      {:ok, plan} = Paths.current(scope)
      last = List.last(plan.steps)
      {:ok, _} = Paths.reorder(scope, last.skill_id, last.position - 1)

      {:ok, view, _html} = live(conn, ~p"/path")
      view |> element("#history-toggle") |> render_click()

      moved = "#{last.skill_name} moved to step 1"
      assert has_element?(view, "#banner-line", moved)
      assert has_element?(view, "#version-3", moved)
    end
  end

  describe "the history popover" do
    test "lists every version with its change and restores an older one", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      make_three_versions(scope, skills)
      {:ok, view, _html} = live(conn, ~p"/path")

      view |> element("#history-toggle") |> render_click()

      assert has_element?(view, "#version-3", "current")
      assert has_element?(view, "#version-3", "Docker moved")
      assert has_element?(view, "#version-2", "Kafka moved")
      assert has_element?(view, "#version-1", "First path from the gap analysis.")
      refute has_element?(view, "#restore-3")
      assert has_element?(view, "#restore-1")

      view |> element("#restore-1") |> render_click()

      assert has_element?(view, "#history-toggle", "v4")
      assert has_element?(view, "#version-4", "Restored v1.")
      assert has_element?(view, "#version-4", "current")
      refute has_element?(view, "#restore-4")

      view |> element("#restore-1") |> render_click()

      assert has_element?(view, "#flash-info", "That is already your path. Nothing changed.")
      assert length(Paths.list_versions(scope)) == 4
    end

    test "a restore with no version number, or a bad one, fails inline and stores nothing", %{
      conn: conn,
      scope: scope,
      skills: skills
    } do
      make_three_versions(scope, skills)
      {:ok, view, _html} = live(conn, ~p"/path")

      for params <- [%{}, %{"number" => "abc"}] do
        render_hook(view, "restore_version", params)

        assert has_element?(
                 view,
                 "#path-action-error[role=alert]",
                 "Could not restore that version"
               )
      end

      assert length(Paths.list_versions(scope)) == 3
    end
  end
end
