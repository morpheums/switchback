defmodule SwitchbackWeb.CalendarControllerTest do
  use SwitchbackWeb.ConnCase, async: false

  alias Switchback.Learners
  alias Switchback.Learners.Scope
  alias Switchback.Repo
  alias Switchback.Skills.Skill

  defp learner_with_goal(skill_name, attrs \\ %{}) do
    {:ok, learner} = Learners.create_learner()
    learner = learner |> Ecto.Changeset.change(attrs) |> Repo.update!()
    scope = Scope.for_learner(learner)

    skill =
      Repo.insert!(%Skill{
        name: skill_name,
        slug: String.downcase(skill_name),
        kind: :tool,
        base_hours: 10.0
      })

    {:ok, _} =
      Learners.set_goal(scope, %{
        kind: :role,
        title: "Backend developer",
        skills: [%{skill_id: skill.id, target_level: 3}]
      })

    learner
  end

  defp export(conn, learner) do
    conn |> init_test_session(%{"learner_id" => learner.id}) |> get(~p"/path.ics")
  end

  test "it downloads the learner's own sessions as a calendar file", %{conn: conn} do
    learner = learner_with_goal("Elixir")
    conn = export(conn, learner)

    assert response(conn, 200) =~ "SUMMARY:Study Elixir"
    assert [type] = get_resp_header(conn, "content-type")
    assert type =~ "text/calendar"
    assert [disposition] = get_resp_header(conn, "content-disposition")
    assert disposition =~ "attachment"
    assert disposition =~ ".ics"
  end

  test "one learner's file never holds another learner's skills", %{conn: conn} do
    a = learner_with_goal("Elixir")
    b = learner_with_goal("Kubernetes")

    body_b = conn |> export(b) |> response(200)
    body_a = build_conn() |> export(a) |> response(200)

    assert body_b =~ "Kubernetes"
    refute body_b =~ "Elixir"
    assert body_a =~ "Elixir"
    refute body_a =~ "Kubernetes"
  end

  test "the file holds skill names and dates, not the learner's id, name or home stack",
       %{conn: conn} do
    learner =
      learner_with_goal("Elixir", %{display_name: "Zebulon Quux", home_stack: "Cobol shop"})

    body = conn |> export(learner) |> response(200)

    refute body =~ "Zebulon"
    refute body =~ "Quux"
    refute body =~ "Cobol"
    assert [_ | _] = uids = Regex.scan(~r/^UID:(.+)\r$/m, body, capture: :all_but_first)
    assert Enum.all?(uids, fn [uid] -> uid =~ ~r/^skill-\d+-\d+@switchback$/ end)
  end

  test "the file's DTSTAMP follows the demo clock", %{conn: conn} do
    previous = Application.fetch_env(:switchback, :clock_offset_days)
    Application.put_env(:switchback, :clock_offset_days, 3)

    on_exit(fn ->
      case previous do
        {:ok, value} -> Application.put_env(:switchback, :clock_offset_days, value)
        :error -> Application.delete_env(:switchback, :clock_offset_days)
      end
    end)

    body = conn |> export(learner_with_goal("Elixir")) |> response(200)
    stamp = Calendar.strftime(Date.add(Date.utc_today(), 3), "%Y%m%d")

    assert body =~ "DTSTAMP:#{stamp}T"
  end

  test "a visitor with no learner is sent to the start page", %{conn: conn} do
    assert conn |> get(~p"/path.ics") |> redirected_to() == "/"
  end

  test "a learner with no goal is sent to Goal", %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    assert conn |> export(learner) |> redirected_to() == "/goal"
  end
end
