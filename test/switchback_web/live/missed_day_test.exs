defmodule SwitchbackWeb.MissedDayTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Switchback.{Clock, Learners, Paths, Repo}
  alias Switchback.Learners.Scope
  alias Switchback.Skills.Skill

  setup %{conn: conn} do
    previous = Application.fetch_env(:switchback, :clock_offset_days)

    on_exit(fn ->
      case previous do
        {:ok, value} -> Application.put_env(:switchback, :clock_offset_days, value)
        :error -> Application.delete_env(:switchback, :clock_offset_days)
      end
    end)

    {:ok, learner} = Learners.create_learner()

    {:ok, learner} =
      Learners.set_time_budget(Scope.for_learner(learner), %{weekdays: [1, 2, 3, 4, 5, 6, 7]})

    scope = Scope.for_learner(learner)
    skill = Repo.insert!(%Skill{name: "Elixir", slug: "elixir", kind: :tool, base_hours: 10.0})

    {:ok, _} =
      Learners.set_goal(scope, %{
        kind: :role,
        title: "Backend developer, Elixir",
        skills: [%{skill_id: skill.id, target_level: 3}]
      })

    {:ok, _} = Paths.record_session(scope, Clock.today())
    %{conn: init_test_session(conn, %{"learner_id" => learner.id})}
  end

  defp banner_text(view) do
    view |> element("#since-banner") |> render() |> LazyHTML.from_fragment() |> LazyHTML.text()
  end

  test "moving the clock ahead names the missed days and how far the finish moved", %{conn: conn} do
    :ok = Clock.set_offset(3)
    {:ok, view, _html} = live(conn, ~p"/progress")

    text = banner_text(view)
    [first, second] = for n <- [1, 2], do: Calendar.strftime(Date.add(Clock.today(), -n), "%A")
    assert text =~ "You missed #{second} and #{first}"
    assert text =~ "the finish moved 2 study days"
  end

  test "with no offset nothing is missed", %{conn: conn} do
    :ok = Clock.set_offset(0)
    {:ok, view, _html} = live(conn, ~p"/progress")

    refute has_element?(view, "#since-banner")
  end

  test "the offset is ignored when the demo clock is not enabled", %{conn: conn} do
    Application.put_env(:switchback, :clock_offset_days, 3)
    Application.put_env(:switchback, :demo_clock, false)
    on_exit(fn -> Application.put_env(:switchback, :demo_clock, true) end)

    assert Clock.today() == Date.utc_today()
    assert Clock.set_offset(3) == {:error, :disabled}

    {:ok, view, _html} = live(conn, ~p"/progress")
    refute has_element?(view, "#since-banner")
  end
end
