defmodule SwitchbackWeb.ConnectedViewsTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Switchback.Learners
  alias Switchback.Learners.Scope
  alias Switchback.Repo
  alias Switchback.Skills.{Prerequisite, Skill}

  setup %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    scope = Scope.for_learner(learner)

    skills =
      for name <- ["Elixir", "Phoenix", "Docker"], into: %{} do
        slug = String.downcase(name)
        {name, Repo.insert!(%Skill{name: name, slug: slug, kind: :tool, base_hours: 10.0})}
      end

    Repo.insert!(%Prerequisite{
      skill_id: skills["Phoenix"].id,
      requires_id: skills["Elixir"].id,
      strength: :hard
    })

    {:ok, _} =
      Learners.set_goal(scope, %{
        kind: :role,
        title: "Backend developer, Elixir",
        skills: for({_, s} <- skills, do: %{skill_id: s.id, target_level: 3})
      })

    %{conn: init_test_session(conn, %{"learner_id" => learner.id}), skills: skills}
  end

  defp ids(skills), do: Map.new(skills, fn {name, s} -> {name, s.id} end)

  defp attr(view, selector, name) do
    view
    |> render()
    |> LazyHTML.from_fragment()
    |> LazyHTML.query(selector)
    |> LazyHTML.attribute(name)
  end

  defp number(view, id) do
    view
    |> render()
    |> LazyHTML.from_fragment()
    |> LazyHTML.query("#step-#{id} [data-part=badge]")
    |> LazyHTML.text()
    |> String.trim()
  end

  test "a step's card, bar, label and route row carry one data-step value", %{
    conn: conn,
    skills: skills
  } do
    {:ok, path, _html} = live(conn, ~p"/path")
    {:ok, gap, _html} = live(conn, ~p"/gap")

    for {_name, %{id: id}} <- skills do
      value = to_string(id)

      assert has_element?(path, "#step-#{id}[data-step=\"#{value}\"]")
      assert has_element?(path, "#bar-#{id}[data-step=\"#{value}\"]")
      assert has_element?(path, "#schedule-label-#{id}[data-step=\"#{value}\"]")
      assert has_element?(gap, "#gap-row-#{id}[data-step=\"#{value}\"]")
    end
  end

  test "pinning a bar pins the step, opens its card and shows the pin in the URL", %{
    conn: conn,
    skills: skills
  } do
    %{"Phoenix" => phoenix, "Docker" => docker} = ids(skills)
    {:ok, view, _html} = live(conn, ~p"/path")
    refute has_element?(view, "#path-views[data-pinned]")

    number = number(view, phoenix)
    view |> element("#bar-#{phoenix}") |> render_click()
    assert_patch(view, ~p"/path?step=#{number}")

    assert has_element?(view, "#path-views[data-pinned=\"#{phoenix}\"]")
    assert has_element?(view, "#bar-#{phoenix}[aria-pressed=true]")
    assert has_element?(view, "#bar-#{docker}[aria-pressed=false]")
    assert has_element?(view, "#step-detail-#{phoenix}")
    assert has_element?(view, "#pin-line", "Phoenix")

    view |> element("#bar-#{phoenix}") |> render_click()
    assert_patch(view, ~p"/path")
    refute has_element?(view, "#path-views[data-pinned]")
    refute has_element?(view, "#step-detail-#{phoenix}")
  end

  test "pinning another step moves the pin, and clear_pin unpins it", %{
    conn: conn,
    skills: skills
  } do
    %{"Phoenix" => phoenix, "Docker" => docker} = ids(skills)
    {:ok, plain, _html} = live(conn, ~p"/path")
    number = number(plain, phoenix)
    {:ok, view, _html} = live(conn, ~p"/path?step=#{number}")
    assert has_element?(view, "#path-views[data-pinned=\"#{phoenix}\"]")

    view |> element("#open-#{docker}") |> render_click()
    assert has_element?(view, "#path-views[data-pinned=\"#{docker}\"]")
    refute has_element?(view, "#step-detail-#{phoenix}")

    render_hook(view, "clear_pin", %{})
    assert_patch(view, ~p"/path")
    refute has_element?(view, "#path-views[data-pinned]")
  end

  test "a step number that is not on the path says so and pins nothing", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/path?step=999999")
    refute has_element?(view, "#path-views[data-pinned]")
    assert has_element?(view, "#step-missing", "No step 999999")

    {:ok, view, _html} = live(conn, ~p"/path?step=abc")
    refute has_element?(view, "#path-views[data-pinned]")
    refute has_element?(view, "#step-missing")
  end

  test "the step in the URL is the number on the badge, not the skill id", %{
    conn: conn,
    skills: skills
  } do
    %{"Phoenix" => phoenix} = ids(skills)
    {:ok, plain, _html} = live(conn, ~p"/path")
    number = number(plain, phoenix)

    {:ok, view, _html} = live(conn, ~p"/path?step=#{number}")
    assert has_element?(view, "#path-views[data-pinned=\"#{phoenix}\"]")
    assert has_element?(view, "#pin-line", "Phoenix")
  end

  test "the plot is one tab stop, on the pinned bar once there is a pin", %{
    conn: conn,
    skills: skills
  } do
    %{"Phoenix" => phoenix} = ids(skills)
    {:ok, view, _html} = live(conn, ~p"/path")

    assert attr(view, "#schedule-plot button[data-step]", "tabindex") |> Enum.count(&(&1 == "0")) ==
             1

    {:ok, view, _html} = live(conn, ~p"/path?step=#{number(view, phoenix)}")
    assert has_element?(view, "#bar-#{phoenix}[tabindex=\"0\"]")

    assert attr(view, "#schedule-plot button[data-step]", "tabindex") |> Enum.count(&(&1 == "0")) ==
             1
  end

  test "the step list is one tab stop, on the pinned step once there is a pin", %{
    conn: conn,
    skills: skills
  } do
    %{"Phoenix" => phoenix} = ids(skills)
    {:ok, view, _html} = live(conn, ~p"/path")

    stops = fn view ->
      attr(view, "#steps-table [data-step-button]", "tabindex") |> Enum.count(&(&1 == "0"))
    end

    assert stops.(view) == 1
    assert attr(view, "#steps-table [data-step-button]", "tabindex") |> length() == 3

    {:ok, view, _html} = live(conn, ~p"/path?step=#{number(view, phoenix)}")
    assert has_element?(view, "#open-#{phoenix}[tabindex=\"0\"]")
    assert stops.(view) == 1
  end

  test "a pinned step names its hard prerequisite on its card", %{conn: conn, skills: skills} do
    %{"Phoenix" => phoenix, "Elixir" => elixir} = ids(skills)
    {:ok, view, _html} = live(conn, ~p"/path")

    assert attr(view, "#step-#{phoenix}", "data-needs") == ["#{elixir}"]
    assert attr(view, "#step-#{elixir}", "data-needs") == [""]
  end

  test "on Gap the pinned row lights, its prerequisite is marked and the rest dims", %{
    conn: conn,
    skills: skills
  } do
    %{"Phoenix" => phoenix, "Elixir" => elixir, "Docker" => docker} = ids(skills)

    {:ok, view, _html} = live(conn, ~p"/gap")
    refute has_element?(view, "#gap-rows [data-lit]")

    {:ok, path, _html} = live(conn, ~p"/path")
    {:ok, view, _html} = live(conn, ~p"/gap?step=#{number(path, phoenix)}")
    assert has_element?(view, "#gap-row-#{phoenix}[data-lit=on]")
    assert has_element?(view, "#gap-row-#{elixir}[data-lit=need]")
    assert has_element?(view, "#gap-row-#{docker}[data-lit=off]")
  end
end
