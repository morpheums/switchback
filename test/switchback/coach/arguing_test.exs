defmodule Switchback.Coach.ArguingTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  @key "test-key-not-real"

  @moduletag :capture_log

  alias Switchback.Coach.{Anthropic, Loop, Tools}
  alias Switchback.Fixtures.Anthropic, as: Fixture
  alias Switchback.{Learners, Paths}
  alias Switchback.Learners.Scope
  alias Switchback.Repo
  alias Switchback.Skills.{Prerequisite, Skill}

  setup %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    scope = Scope.for_learner(learner)

    skills =
      for name <- ["Elixir", "Phoenix", "OTP", "RabbitMQ"], into: %{} do
        slug = String.downcase(name)
        {name, Repo.insert!(%Skill{name: name, slug: slug, kind: :tool, base_hours: 10.0})}
      end

    Repo.insert!(%Prerequisite{
      skill_id: skills["Phoenix"].id,
      requires_id: skills["Elixir"].id,
      strength: :hard
    })

    Repo.insert!(%Prerequisite{
      skill_id: skills["RabbitMQ"].id,
      requires_id: skills["OTP"].id,
      strength: :recommended
    })

    rows = for {_name, s} <- skills, do: %{skill_id: s.id, target_level: 3}
    {:ok, _} = Learners.set_goal(scope, %{kind: :role, title: "Backend", skills: rows})

    %{
      conn: init_test_session(conn, %{"learner_id" => learner.id}),
      scope: scope,
      skills: skills
    }
  end

  defp coach_reorder(scope, skill, position, insist) do
    input = %{"skill_id" => skill.id, "position" => position, "insist" => insist}
    test = self()

    Req.Test.expect(Anthropic, fn conn ->
      Req.Test.json(conn, Fixture.tool_use([{"reorder", input}]))
    end)

    Req.Test.expect(Anthropic, fn conn ->
      {:ok, raw, conn} = Plug.Conn.read_body(conn)
      send(test, {:request, Jason.decode!(raw)})
      Req.Test.json(conn, Fixture.text("Done."))
    end)

    opts = [api_key: @key, ref: make_ref(), sleep: fn _ -> :ok end, now: fn -> 0 end]
    assert {:ok, %{text: "Done."}} = Loop.run(scope, [], "Move it", opts)

    assert_received {:request, %{"messages" => [_, _, results]}}
    assert %{"content" => [%{"tool_use_id" => "toolu_1", "content" => content}]} = results
    Jason.decode!(content)
  end

  defp order_preferences(scope), do: Learners.get_learner(scope.learner.id).order_preferences

  test "a hard-prerequisite move is refused with the chain and stores nothing", %{
    scope: scope,
    skills: skills
  } do
    result = coach_reorder(scope, skills["Phoenix"], 1, true)

    assert %{"status" => "refused", "chain" => chain, "routes" => routes} = result
    assert Enum.map(chain, & &1["name"]) == ["Phoenix", "Elixir"]
    assert Enum.map(routes, & &1["action"]) == ["mark_known", "drop_skill"]

    assert result["explanation"] ==
             Paths.refusal_text(Enum.map(chain, &atomize/1), skills["Phoenix"].id)

    assert order_preferences(scope) == []
  end

  test "a recommended-order move is pushed back once, then applied on insist", %{
    scope: scope,
    skills: skills
  } do
    {:ok, plan} = Paths.current(scope)
    otp_at = Enum.find_index(plan.steps, &(&1.skill_id == skills["OTP"].id)) + 1

    first = coach_reorder(scope, skills["RabbitMQ"], otp_at, false)

    assert %{"status" => "pushback", "reason" => reason} = first
    assert reason =~ "RabbitMQ is recommended after OTP"
    assert order_preferences(scope) == []

    second = coach_reorder(scope, skills["RabbitMQ"], otp_at, true)

    assert %{"status" => "moved"} = second
    assert order_preferences(scope) != []
  end

  test "insist counts only when it is the boolean true", %{scope: scope, skills: skills} do
    {:ok, plan} = Paths.current(scope)
    otp_at = Enum.find_index(plan.steps, &(&1.skill_id == skills["OTP"].id)) + 1

    for insist <- ["true", 1, "yes", nil] do
      input = %{"skill_id" => skills["RabbitMQ"].id, "position" => otp_at, "insist" => insist}
      assert {:ok, %{status: "pushback"}} = Tools.dispatch(scope, "reorder", input)
    end

    assert order_preferences(scope) == []
  end

  test "the path page gives the same refusal text and the same route buttons", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    phoenix = skills["Phoenix"]
    %{"explanation" => explanation, "routes" => routes} = coach_reorder(scope, phoenix, 1, false)

    {:ok, view, _html} = live(conn, ~p"/path")
    view |> element("#open-#{phoenix.id}") |> render_click()
    view |> element("#move-up-#{phoenix.id}") |> render_click()

    assert render(view)
           |> LazyHTML.from_fragment()
           |> LazyHTML.query("#rule-text")
           |> LazyHTML.text()
           |> String.trim() == explanation

    for {route, index} <- Enum.with_index(routes) do
      assert view
             |> element("#route-#{index}")
             |> render()
             |> LazyHTML.from_fragment()
             |> LazyHTML.text()
             |> String.trim() == route["label"]
    end
  end

  test "taking the drop route from the page removes the dependent skill", %{
    conn: conn,
    scope: scope,
    skills: skills
  } do
    phoenix = skills["Phoenix"]
    {:ok, view, _html} = live(conn, ~p"/path")
    view |> element("#open-#{phoenix.id}") |> render_click()
    view |> element("#move-up-#{phoenix.id}") |> render_click()
    view |> element("#route-1") |> render_click()

    refute has_element?(view, "#step-#{phoenix.id}")
    refute has_element?(view, "#rule-check")
    assert order_preferences(scope) == []
  end

  test "taking the known route from the page lets the prerequisite leave the path", %{
    conn: conn,
    skills: skills
  } do
    phoenix = skills["Phoenix"]
    {:ok, view, _html} = live(conn, ~p"/path")
    view |> element("#open-#{phoenix.id}") |> render_click()
    view |> element("#move-up-#{phoenix.id}") |> render_click()
    view |> element("#route-0") |> render_click()

    refute has_element?(view, "#step-#{skills["Elixir"].id}")
    assert has_element?(view, "#step-#{phoenix.id}")
  end

  defp atomize(%{"skill_id" => id, "name" => name}), do: %{skill_id: id, name: name}
end
