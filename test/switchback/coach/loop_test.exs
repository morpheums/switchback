defmodule Switchback.Coach.LoopTest do
  use Switchback.DataCase, async: false

  @key "test-key-not-real"

  @moduletag :capture_log

  import Switchback.CoachScript, only: [script: 1]

  alias Switchback.Coach
  alias Switchback.Coach.Anthropic
  alias Switchback.Coach.Error
  alias Switchback.Coach.Loop
  alias Switchback.Fixtures.Anthropic, as: Fixture
  alias Switchback.Learners
  alias Switchback.Learners.Scope
  alias Switchback.Skills.Skill

  @custom {"add_custom_skill", %{"name" => "Zig", "kind" => "language", "base_hours" => 20}}

  setup {Req.Test, :verify_on_exit!}

  setup do
    {:ok, learner} = Learners.create_learner()
    %{scope: Scope.for_learner(learner), ref: make_ref()}
  end

  defp forever(body) do
    test = self()

    Req.Test.stub(Anthropic, fn conn ->
      send(test, {:request, nil})
      Req.Test.json(conn, body)
    end)
  end

  defp run(scope, ref, opts \\ [], history \\ []) do
    opts =
      Keyword.merge(
        [
          api_key: @key,
          ref: ref,
          sleep: fn _ -> :ok end,
          now: fn -> 0 end
        ],
        opts
      )

    Loop.run(scope, history, "Hello", opts)
  end

  defp requests(n \\ 0) do
    receive do
      {:request, _} -> requests(n + 1)
    after
      0 -> n
    end
  end

  defp custom_skills, do: Repo.aggregate(Skill, :count)

  test "a two-turn exchange returns every result in one user message and keeps content as is",
       %{scope: scope, ref: ref} do
    first =
      Fixture.tool_use([{"search_skills", %{"query" => "x"}}, {"nope", %{}}], [Fixture.thinking()])

    script([first, Fixture.text("Done.")])

    assert {:ok, %{history: history, text: "Done."}} = run(scope, ref)

    assert_received {:request, first_request}
    assert first_request["output_config"] == %{"effort" => "low"}
    assert_received {:request, second}
    assert [user, assistant, results] = second["messages"]
    assert user == %{"role" => "user", "content" => "Hello"}
    assert assistant == %{"role" => "assistant", "content" => first["content"]}
    assert %{"role" => "user", "content" => [one, two]} = results
    assert %{"type" => "tool_result", "tool_use_id" => "toolu_1"} = one
    refute Map.has_key?(one, "is_error")
    assert %{"tool_use_id" => "toolu_2", "is_error" => true} = two
    assert second["system"] == Coach.Prompt.system()
    assert length(second["tools"]) == length(Coach.ToolSpecs.specs())
    assert "import_from_github" in Enum.map(second["tools"], & &1["name"])
    assert length(history) == 4

    assert_received {:coach_progress, ^ref, {:tool, "search_skills", :ok}}
    assert_received {:coach_progress, ^ref, {:tool, "nope", :error}}
  end

  test "the reply text is every assistant message's text from the run, so a question asked before the last message survives",
       %{scope: scope, ref: ref} do
    said = fn text -> [%{"type" => "text", "text" => text}] end

    steps = [
      Fixture.tool_use([{"search_skills", %{"query" => "postgres"}}], said.("Found PostgreSQL.")),
      Fixture.tool_use(
        [{"offer_replies", %{"replies" => ["Yes", "No"]}}],
        said.("Which did you build?")
      ),
      %{Fixture.message() | "content" => []}
    ]

    script(steps)

    history = [
      %{"role" => "user", "content" => "Earlier"},
      %{"role" => "assistant", "content" => "Ok."}
    ]

    assert {:ok, result} = run(scope, ref, [], history)
    assert result.text == "Found PostgreSQL.\n\nWhich did you build?"
    assert result.replies == ["Yes", "No"]

    assistants = for %{"role" => "assistant", "content" => c} <- result.history, do: c
    assert assistants == ["Ok." | Enum.map(steps, & &1["content"])]
    assert Enum.take(result.history, 3) == history ++ [%{"role" => "user", "content" => "Hello"}]
  end

  test "a refused move offers its routes as replies, the same ones the page shows", %{
    scope: scope,
    ref: ref
  } do
    elixir =
      Repo.insert!(%Skill{name: "Elixir", slug: "elixir", kind: :language, base_hours: 10.0})

    phoenix =
      Repo.insert!(%Skill{name: "Phoenix", slug: "phoenix", kind: :tool, base_hours: 10.0})

    Repo.insert!(%Switchback.Skills.Prerequisite{
      skill_id: phoenix.id,
      requires_id: elixir.id,
      strength: :hard
    })

    rows = for s <- [elixir, phoenix], do: %{skill_id: s.id, target_level: 3}
    {:ok, _} = Learners.set_goal(scope, %{kind: :project, title: "Ship", skills: rows})

    move = %{"skill_id" => phoenix.id, "position" => 1, "insist" => false}

    script([
      Fixture.tool_use([{"reorder", move}]),
      Fixture.text("Phoenix needs Elixir first.")
    ])

    assert {:ok, %{replies: ["I already know Elixir", "Drop Phoenix from my goal"]}} =
             run(scope, ref)
  end

  test "the retrying notice reaches the caller tagged with the run", %{scope: scope, ref: ref} do
    test = self()

    Req.Test.expect(Anthropic, fn conn ->
      Req.Test.json(Plug.Conn.put_status(conn, 429), Fixture.error("rate_limit_error", "slow"))
    end)

    Req.Test.expect(Anthropic, fn conn -> Req.Test.json(conn, Fixture.text("Back.")) end)

    assert {:ok, %{text: "Back."}} = run(scope, ref, sleep: fn ms -> send(test, {:slept, ms}) end)
    assert_received {:coach_progress, ^ref, {:retrying, %Error{kind: :rate_limited}, 1, _}}
  end

  test "a retry never sleeps past the run's deadline, and a wait that uses it up sends nothing more",
       %{scope: scope, ref: ref} do
    test = self()
    clock = start_supervised!({Agent, fn -> 0 end})

    Req.Test.expect(Anthropic, fn conn ->
      conn
      |> Plug.Conn.put_resp_header("retry-after", "30")
      |> Plug.Conn.put_status(429)
      |> Req.Test.json(Fixture.error("rate_limit_error", "slow"))
    end)

    sleep = fn ms ->
      send(test, {:slept, ms})
      Agent.update(clock, &(&1 + ms))
    end

    assert {:error, %Error{kind: :deadline}, []} =
             run(scope, ref,
               deadline_ms: 5_000,
               now: fn -> Agent.get(clock, & &1) end,
               sleep: sleep
             )

    assert_received {:slept, 5_000}
  end

  test "failure row 10: a timeout that uses up the deadline is not retried", %{
    scope: scope,
    ref: ref
  } do
    test = self()
    clock = start_supervised!({Agent, fn -> 0 end})

    Req.Test.stub(Anthropic, fn conn ->
      send(test, {:request, nil})
      Agent.update(clock, &(&1 + 120_000))
      Req.Test.transport_error(conn, :timeout)
    end)

    assert {:error, %Error{kind: :deadline}, []} =
             run(scope, ref, now: fn -> Agent.get(clock, & &1) end)

    assert requests() == 1
    refute_received {:coach_progress, ^ref, {:retrying, _, _, _}}
  end

  for {name, body} <- [
        {"an unknown stop reason", %{Fixture.tool_use([@custom]) | "stop_reason" => "bogus"}},
        {"a missing stop reason", Map.delete(Fixture.tool_use([@custom]), "stop_reason")},
        {"content that is not a list", %{Fixture.message() | "content" => "not a list"}},
        {"tool_use with no tool block", %{Fixture.message() | "stop_reason" => "tool_use"}}
      ] do
    test "failure row 7: a malformed reply runs no tool (#{name})", %{scope: scope, ref: ref} do
      before = custom_skills()

      script([unquote(Macro.escape(body))])
      assert {:error, %Error{kind: :malformed}, []} = run(scope, ref)

      assert custom_skills() == before
    end
  end

  test "failure row 7: a 200 that is not JSON runs no tool", %{scope: scope, ref: ref} do
    Req.Test.expect(Anthropic, fn conn ->
      conn |> Plug.Conn.put_resp_content_type("text/html") |> Plug.Conn.send_resp(200, "<html>")
    end)

    assert {:error, %Error{kind: :malformed}, []} = run(scope, ref)
  end

  test "failure row 8: refusal and truncated turns run no tool", %{scope: scope, ref: ref} do
    before = custom_skills()

    script([Fixture.refusal([@custom])])
    assert {:error, %Error{kind: :refusal}, []} = run(scope, ref)

    script([Fixture.max_tokens([@custom])])
    assert {:error, %Error{kind: :truncated}, []} = run(scope, ref)

    assert custom_skills() == before
    refute_received {:coach_progress, _, {:tool, _, _}}
  end

  test "failure row 10: the loop cap stops and reports what was done", %{scope: scope, ref: ref} do
    forever(Fixture.tool_use([{"search_skills", %{"query" => "x"}}]))

    assert {:error, %Error{kind: :loop_cap}, done} = run(scope, ref, max_turns: 3)
    assert done == ["search_skills", "search_skills", "search_skills"]
    assert requests() == 3
  end

  test "failure row 10: the overall deadline stops the run", %{scope: scope, ref: ref} do
    test = self()
    clock = start_supervised!({Agent, fn -> 0 end})

    # Each request takes one simulated second, so the third one crosses the 2.5 s deadline.
    Req.Test.stub(Anthropic, fn conn ->
      send(test, {:request, nil})
      Agent.update(clock, &(&1 + 1_000))
      Req.Test.json(conn, Fixture.tool_use([{"search_skills", %{"query" => "x"}}]))
    end)

    now = fn -> Agent.get(clock, & &1) end

    assert {:error, %Error{kind: :deadline}, done} = run(scope, ref, now: now, deadline_ms: 2_500)
    assert done == ["search_skills", "search_skills", "search_skills"]
    assert requests() == 3
  end

  test "failure row 5: a server error after a tool ran still reports that tool as done", %{
    scope: scope,
    ref: ref
  } do
    before = custom_skills()
    script([Fixture.tool_use([@custom])])

    assert {:error, %Error{kind: :server}, ["add_custom_skill"]} = run(scope, ref)
    assert custom_skills() == before + 1
  end

  test "status is derived from config presence and never exposes the key" do
    previous = Application.get_env(:switchback, :anthropic_api_key)
    on_exit(fn -> Application.put_env(:switchback, :anthropic_api_key, previous) end)

    for value <- [nil, ""] do
      Application.put_env(:switchback, :anthropic_api_key, value)
      assert Coach.status() == :off
    end

    Application.put_env(:switchback, :anthropic_api_key, "test-key-not-real")
    assert Coach.status() == :ready
  end

  test "failure row 1: Coach.run with no key makes no request", %{scope: scope, ref: ref} do
    forever(Fixture.text("never"))

    assert {:error, %Error{kind: :no_key}, []} =
             Coach.run(scope, [], "Hi", api_key: nil, ref: ref)

    assert requests() == 0
  end

  describe "the skip check" do
    setup %{scope: scope} do
      ruby = Repo.insert!(%Skill{name: "Ruby", slug: "ruby", kind: :language, base_hours: 10.0})
      rust = Repo.insert!(%Skill{name: "Rust", slug: "rust", kind: :language, base_hours: 10.0})
      Repo.insert!(%Switchback.Skills.Transfer{from_id: ruby.id, to_id: rust.id, percent: 30})
      {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: ruby.id, level: 3})

      {:ok, _} =
        Learners.set_goal(scope, %{
          kind: :project,
          title: "Ship",
          skills: [%{skill_id: rust.id, target_level: 3}]
        })

      %{rust: rust}
    end

    defp shown_history(skill_id) do
      [
        %{"role" => "user", "content" => "Check my skips"},
        %{
          "role" => "assistant",
          "content" => [
            %{
              "type" => "tool_use",
              "id" => "toolu_old",
              "name" => "show_code",
              "input" => %{"skill_id" => skill_id}
            }
          ]
        },
        %{
          "role" => "user",
          "content" => [
            %{"type" => "tool_result", "tool_use_id" => "toolu_old", "content" => "{}"}
          ]
        },
        %{"role" => "assistant", "content" => [%{"type" => "text", "text" => "What does it do?"}]}
      ]
    end

    test "show_code returns its card, and a reply to it records the check from the loop's facts",
         %{
           scope: scope,
           ref: ref,
           rust: rust
         } do
      show = %{
        "skill_id" => rust.id,
        "language" => "Elixir",
        "code" => "Enum.map([1], & &1)",
        "caption" => "What does this do?"
      }

      script([Fixture.tool_use([{"show_code", show}]), Fixture.text("What does it do?")])
      assert {:ok, %{code: [card]}} = run(scope, ref)
      assert %{skill_id: id, label: "Elixir · parsed", code: "Enum.map([1], & &1)"} = card
      assert id == rust.id
      assert Learners.list_skip_checks(scope) == []

      record = %{
        "skill_id" => rust.id,
        "verdict" => "shown",
        "question" => "What does it do?",
        "answer_quote" => "maps over the list",
        "reason" => "Named it."
      }

      script([Fixture.tool_use([{"record_skip_check", record}]), Fixture.text("Noted.")])

      assert {:ok, %{code: []}} =
               Loop.run(scope, shown_history(rust.id), "It maps over the list",
                 api_key: @key,
                 sleep: fn _ -> :ok end,
                 now: fn -> 0 end,
                 replied: true
               )

      assert [%{verdict: :shown, source: :coach}] = Learners.list_skip_checks(scope)
    end

    test "a reply that was not typed or clicked records nothing even after shown code", %{
      scope: scope,
      ref: ref,
      rust: rust
    } do
      record = %{
        "skill_id" => rust.id,
        "verdict" => "shown",
        "question" => "q",
        "answer_quote" => "maps",
        "reason" => "r"
      }

      script([Fixture.tool_use([{"record_skip_check", record}]), Fixture.text("Done.")])

      assert {:ok, _} =
               Loop.run(scope, shown_history(rust.id), "It maps over the list",
                 api_key: @key,
                 ref: ref,
                 sleep: fn _ -> :ok end,
                 now: fn -> 0 end
               )

      assert Learners.list_skip_checks(scope) == []
    end
  end
end
