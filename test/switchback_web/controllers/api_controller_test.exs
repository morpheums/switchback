defmodule SwitchbackWeb.ApiControllerTest do
  use SwitchbackWeb.ConnCase, async: false

  alias Switchback.Learners
  alias Switchback.Learners.Scope
  alias Switchback.Repo
  alias Switchback.Skills.Skill

  @endpoints ~w(/api/profile /api/gap /api/path)

  defp learner_with_goal(skill_name) do
    {:ok, learner} = Learners.create_learner()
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
        title: "Goal for #{skill_name}",
        skills: [%{skill_id: skill.id, target_level: 3}]
      })

    {:ok, _} =
      Learners.record_profile_skill(scope, %{
        skill_id: skill.id,
        level: 1,
        source: :github,
        confidence: 80,
        evidence: "3 repos use #{skill_name}"
      })

    {learner, skill}
  end

  defp token_for(learner),
    do: Learners.sign_resume_token(Scope.for_learner(learner), SwitchbackWeb.Endpoint)

  defp api_get(conn, path, token) do
    conn
    |> put_req_header("accept", "application/json")
    |> put_req_header("authorization", "Bearer " <> token)
    |> get(path)
  end

  test "a valid token returns the profile with the fields the page shows", %{conn: conn} do
    {learner, skill} = learner_with_goal("Elixir")
    body = conn |> api_get("/api/profile", token_for(learner)) |> json_response(200)

    assert %{"total" => 1, "unconfirmed" => 1, "skills" => [row]} = body
    assert row["skill_id"] == skill.id
    assert row["name"] == "Elixir"
    assert row["level"] == 1
    assert row["source"] == "github"
    assert row["evidence"] == "3 repos use Elixir"
    assert row["confirmed"] == false
    refute Map.has_key?(row, "inserted_at")
    refute Map.has_key?(row, "learner_id")
  end

  test "a valid token returns the gap with its goal, counts and rows", %{conn: conn} do
    {learner, _skill} = learner_with_goal("Elixir")
    body = conn |> api_get("/api/gap", token_for(learner)) |> json_response(200)

    assert body["goal"]["title"] == "Goal for Elixir"
    assert %{"total" => 1, "partial" => 1, "new" => 0, "held" => 0} = body["counts"]

    assert [%{"number" => 1, "status" => "partial", "held" => 1, "target" => 3} = row] =
             body["rows"]

    assert row["skill"]["name"] == "Elixir"
    assert is_integer(row["hours"])
  end

  test "the gap counts split held, partial and new skills", %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    scope = Scope.for_learner(learner)

    [held, partial, new] =
      for name <- ~w(Elixir Ecto Oban) do
        Repo.insert!(%Skill{
          name: name,
          slug: String.downcase(name),
          kind: :tool,
          base_hours: 10.0
        })
      end

    {:ok, _} =
      Learners.set_goal(scope, %{
        kind: :role,
        title: "Mixed goal",
        skills: for(skill <- [held, partial, new], do: %{skill_id: skill.id, target_level: 3})
      })

    for {skill, level} <- [{held, 3}, {partial, 1}] do
      {:ok, _} =
        Learners.record_profile_skill(scope, %{
          skill_id: skill.id,
          level: level,
          source: :github,
          confidence: 80,
          evidence: "repos"
        })
    end

    body = conn |> api_get("/api/gap", token_for(learner)) |> json_response(200)
    assert %{"total" => 3, "held" => 1, "partial" => 1, "new" => 1} = body["counts"]

    path = conn |> api_get("/api/path", token_for(learner)) |> json_response(200)
    assert Enum.map(path["steps"], & &1["name"]) |> Enum.sort() == ["Ecto", "Oban"]
  end

  test "a valid token returns the path with its schedule", %{conn: conn} do
    {learner, _skill} = learner_with_goal("Elixir")
    body = conn |> api_get("/api/path", token_for(learner)) |> json_response(200)

    assert body["goal"]["title"] == "Goal for Elixir"
    assert body["minutes_per_day"] == 20
    assert is_binary(body["finish_date"])
    assert [%{"number" => 1, "name" => "Elixir", "target" => 3} = step] = body["steps"]
    assert step["sessions"] > 0
    assert {:ok, _date} = Date.from_iso8601(step["start_date"])
    refute Map.has_key?(step, "estimate")
  end

  test "a path step with no estimate reports 0 hours instead of failing the document" do
    {learner, skill} = learner_with_goal("Elixir")
    scope = Scope.for_learner(learner)
    {:ok, plan} = Switchback.Paths.current(scope)
    goal = Learners.get_goal(scope)

    assert %{steps: [%{skill_id: id, hours: hours}]} =
             SwitchbackWeb.ApiJSON.path(%{goal: goal, plan: plan, minutes: 20})

    assert {id, hours} == {skill.id, plan.estimates[skill.id].total}

    assert %{steps: [%{hours: 0}]} =
             SwitchbackWeb.ApiJSON.path(%{
               goal: goal,
               plan: %{plan | estimates: %{}},
               minutes: 20
             })
  end

  test "a learner with no goal gets empty documents, not an error", %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    token = token_for(learner)

    assert %{"goal" => nil, "rows" => []} =
             conn |> api_get("/api/gap", token) |> json_response(200)

    assert %{"goal" => nil, "steps" => []} =
             conn |> api_get("/api/path", token) |> json_response(200)
  end

  test "every endpoint gives 401 JSON for a missing, malformed or bad token", %{conn: conn} do
    forged = "Bearer " <> Phoenix.Token.sign(SwitchbackWeb.Endpoint, "other salt", 1)

    headers =
      [nil, "Basic abc", "Bearer", "Bearer ", "bearer-only", "Token abc", "Bearer not-a-token"] ++
        [forged]

    for path <- @endpoints, header <- headers do
      conn = put_req_header(conn, "accept", "application/json")
      conn = if header, do: put_req_header(conn, "authorization", header), else: conn

      assert %{"errors" => %{"detail" => detail}} = conn |> get(path) |> json_response(401)
      assert is_binary(detail), "#{path} with #{inspect(header)}"
    end
  end

  test "an expired token gets 401 while a fresh one for the same learner gets 200", %{conn: conn} do
    {learner, _} = learner_with_goal("Elixir")
    old = System.system_time(:second) - 181 * 24 * 60 * 60

    expired =
      Phoenix.Token.sign(SwitchbackWeb.Endpoint, "switchback resume token", learner.id,
        signed_at: old
      )

    assert conn |> api_get("/api/profile", token_for(learner)) |> json_response(200)
    assert conn |> api_get("/api/profile", expired) |> json_response(401)
  end

  test "a token for a learner who no longer exists gets 401", %{conn: conn} do
    {learner, _} = learner_with_goal("Elixir")
    token = token_for(learner)
    Repo.delete!(learner)

    assert conn |> api_get("/api/profile", token) |> json_response(401)
  end

  test "learner B's token never returns learner A's skills", %{conn: conn} do
    {a, _} = learner_with_goal("Elixir")
    {b, _} = learner_with_goal("Kubernetes")

    for path <- @endpoints do
      from_a = conn |> api_get(path, token_for(a)) |> response(200)
      from_b = conn |> api_get(path, token_for(b)) |> response(200)

      assert from_a =~ "Elixir"
      refute from_a =~ "Kubernetes"
      assert from_b =~ "Kubernetes"
      refute from_b =~ "Elixir"
    end
  end

  test "the bearer token works with no session cookie and no CSRF token", %{conn: conn} do
    {learner, _} = learner_with_goal("Elixir")
    conn = api_get(conn, "/api/profile", token_for(learner))

    assert json_response(conn, 200)
    assert get_resp_header(conn, "set-cookie") == []
  end

  test "a browser session cookie alone does not authorise the API", %{conn: conn} do
    {learner, _} = learner_with_goal("Elixir")

    for path <- @endpoints do
      conn =
        conn
        |> init_test_session(%{"learner_id" => learner.id})
        |> put_req_header("accept", "application/json")
        |> get(path)

      assert %{"errors" => _} = json_response(conn, 401)
    end
  end

  test "a bearer token does not unlock the browser pages", %{conn: conn} do
    {learner, _} = learner_with_goal("Elixir")

    conn =
      conn
      |> put_req_header("authorization", "Bearer " <> token_for(learner))
      |> get(~p"/path.ics")

    assert redirected_to(conn) == "/"
  end
end
