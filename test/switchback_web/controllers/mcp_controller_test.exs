defmodule SwitchbackWeb.McpControllerTest do
  use SwitchbackWeb.ConnCase, async: false

  import ExUnit.CaptureLog

  alias Switchback.{Learners, Paths, Repo, Skills}
  alias Switchback.Learners.Scope
  alias Switchback.Paths.SessionLog
  alias Switchback.Skills.{Skill, Transfer}

  @current "2026-07-28"
  @legacy "2025-11-25"
  @version_key "io.modelcontextprotocol/protocolVersion"

  setup do
    {:ok, learner} = Learners.create_learner()
    {:ok, other} = Learners.create_learner()
    scope = Scope.for_learner(learner)

    ruby = skill("Ruby", "ruby")
    target = skill("Rust", "rust")
    Repo.insert!(%Transfer{from_id: ruby.id, to_id: target.id, percent: 30})
    {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: ruby.id, level: 3})

    {:ok, _} =
      Learners.set_goal(scope, %{
        kind: :project,
        title: "Ship",
        skills: [%{skill_id: target.id, target_level: 3}]
      })

    {:ok, _} = Paths.current_with_version(scope)

    %{
      scope: scope,
      other: Scope.for_learner(other),
      target: target,
      token: Learners.sign_resume_token(scope, SwitchbackWeb.Endpoint)
    }
  end

  defp skill(name, slug),
    do: Repo.insert!(%Skill{name: name, slug: slug, kind: :language, base_hours: 10.0})

  defp meta, do: %{@version_key => @current}

  defp rpc(method, params \\ %{}, id \\ 1),
    do: %{jsonrpc: "2.0", id: id, method: method, params: params}

  defp modern(method, params \\ %{}),
    do: rpc(method, Map.put(params, "_meta", meta()))

  defp post_mcp(conn, token, message, headers \\ []) do
    conn =
      conn
      |> put_req_header("accept", "application/json, text/event-stream")
      |> put_req_header("content-type", "application/json")

    conn = if token, do: put_req_header(conn, "authorization", "Bearer " <> token), else: conn
    conn = Enum.reduce(headers, conn, fn {k, v}, c -> put_req_header(c, k, v) end)
    body = if is_binary(message), do: message, else: Jason.encode!(message)
    post(conn, "/mcp", body)
  end

  defp current_headers(message) do
    base = [{"mcp-protocol-version", @current}, {"mcp-method", message.method}]

    case message.params do
      %{"name" => name} -> [{"mcp-name", name} | base]
      _ -> base
    end
  end

  defp call_current(conn, token, message),
    do: post_mcp(conn, token, message, current_headers(message))

  defp tool_call(name, args), do: modern("tools/call", %{"name" => name, "arguments" => args})

  defp result_text(%{"result" => %{"content" => [%{"type" => "text", "text" => text}]}}),
    do: Jason.decode!(text)

  describe "handshakes" do
    test "the current revision answers server/discover with no initialize", %{
      conn: conn,
      token: token
    } do
      body = conn |> call_current(token, modern("server/discover")) |> json_response(200)

      assert %{"result" => result} = body
      assert result["supportedVersions"] == [@current]
      assert result["resultType"] == "complete"
      assert %{"name" => "switchback"} = result["_meta"]["io.modelcontextprotocol/serverInfo"]
      assert result["ttlMs"] == 3_600_000
      assert result["cacheScope"] == "public"
      assert String.length(result["instructions"]) < 4096
      assert result["capabilities"]["tools"]
    end

    test "the earlier revision answers initialize, accepts its notification and answers ping", %{
      conn: conn,
      token: token
    } do
      init = rpc("initialize", %{"protocolVersion" => @legacy, "capabilities" => %{}})
      body = conn |> post_mcp(token, init) |> json_response(200)

      assert %{"protocolVersion" => @legacy, "serverInfo" => %{}, "capabilities" => %{}} =
               body["result"]

      assert body["id"] == 1

      note = %{jsonrpc: "2.0", method: "notifications/initialized"}
      conn2 = post_mcp(build_conn(), token, note)
      assert response(conn2, 202) == ""

      assert %{"result" => %{}, "id" => 7} =
               build_conn() |> post_mcp(token, rpc("ping", %{}, 7)) |> json_response(200)
    end

    test "both handshakes serve the same instructions, under 4096 characters, naming every tool and the prompt",
         %{conn: conn, token: token} do
      discover = conn |> call_current(token, modern("server/discover")) |> json_response(200)
      init = rpc("initialize", %{"protocolVersion" => @legacy, "capabilities" => %{}})
      legacy = build_conn() |> post_mcp(token, init) |> json_response(200)

      text = discover["result"]["instructions"]
      assert text == legacy["result"]["instructions"]
      assert String.length(text) < 4096

      for name <- ~w(todays_session read_overview search_skills record_progress record_skip_check) do
        assert text =~ name
      end

      assert text =~ "use the today prompt"
    end

    test "an initialize that asks for another version is answered with a supported one", %{
      conn: conn,
      token: token
    } do
      init = rpc("initialize", %{"protocolVersion" => "1999-01-01"})

      assert %{"result" => %{"protocolVersion" => @legacy}} =
               conn |> post_mcp(token, init) |> json_response(200)
    end

    test "no response mints a session id", %{conn: conn, token: token} do
      conn =
        post_mcp(conn, token, rpc("initialize", %{"protocolVersion" => @legacy}), [
          {"mcp-session-id", "abc"}
        ])

      assert get_resp_header(conn, "mcp-session-id") == []
    end
  end

  describe "tools" do
    test "tools/list serves the five tools with inputSchema, no strict and optional nullable fields",
         %{
           conn: conn,
           token: token
         } do
      body = conn |> call_current(token, modern("tools/list")) |> json_response(200)
      tools = body["result"]["tools"]

      assert Enum.sort(Enum.map(tools, & &1["name"])) ==
               ~w(read_overview record_progress record_skip_check search_skills todays_session)

      assert body["result"]["resultType"] == "complete"
      assert body["result"]["ttlMs"] == 300_000
      assert body["result"]["cacheScope"] == "private"

      for tool <- tools do
        refute Map.has_key?(tool, "strict")
        refute Map.has_key?(tool, "input_schema")
        assert tool["inputSchema"]["type"] == "object"
      end

      progress = Enum.find(tools, &(&1["name"] == "record_progress"))
      assert progress["inputSchema"]["required"] == ["minutes", "skill_id"]
      assert progress["inputSchema"]["properties"]["evidence"]["type"] == "string"

      today = Enum.find(tools, &(&1["name"] == "todays_session"))
      assert today["inputSchema"] == %{"type" => "object", "additionalProperties" => false}
    end

    test "record_skip_check serves 500 characters for the question and the quote, 300 for the reason",
         %{conn: conn, token: token} do
      body = conn |> call_current(token, modern("tools/list")) |> json_response(200)
      tool = Enum.find(body["result"]["tools"], &(&1["name"] == "record_skip_check"))
      props = tool["inputSchema"]["properties"]

      assert props["question"]["maxLength"] == 500
      assert props["answer_quote"]["maxLength"] == 500
      assert props["reason"]["maxLength"] == 300
    end

    test "an editor quote of 400 characters is recorded", %{
      conn: conn,
      token: token,
      target: target,
      scope: scope
    } do
      args = %{
        "skill_id" => target.id,
        "verdict" => "shown",
        "question" => "What does Enum.map do?",
        "answer_quote" => String.duplicate("a ", 200),
        "reason" => "Wrote a working version."
      }

      body =
        conn |> call_current(token, tool_call("record_skip_check", args)) |> json_response(200)

      assert result_text(body)["status"] == "recorded"
      assert [%{answer: answer}] = Learners.list_skip_checks(scope)
      assert String.length(answer) == 399
    end

    test "todays_session is the endpoint's own and not in the coach's tool list" do
      refute "todays_session" in Switchback.Coach.Tools.names()
      refute "todays_session" in Enum.map(Switchback.Coach.ToolSpecs.specs(), & &1.name)
    end

    test "the coach cannot run todays_session, with or without a source", %{scope: scope} do
      for opts <- [[], [source: :coach]] do
        assert {:error, "unknown tool: todays_session"} =
                 Switchback.Coach.Tools.dispatch(scope, "todays_session", %{}, opts)
      end

      assert {:ok, %{brief: _}} =
               Switchback.Coach.Tools.dispatch(scope, "todays_session", %{}, source: :editor)
    end

    test "todays_session returns the token learner's brief and no other learner's data", %{
      conn: conn,
      token: token,
      other: other
    } do
      stranger = skill("Zig", "zig")

      {:ok, _} =
        Learners.set_goal(other, %{
          kind: :project,
          title: "Other",
          skills: [%{skill_id: stranger.id, target_level: 3}]
        })

      body = conn |> call_current(token, tool_call("todays_session", %{})) |> json_response(200)

      assert body["result"]["isError"] == false
      brief = result_text(body)["brief"]
      assert brief =~ "Today's skill: Rust"
      refute brief =~ "Zig"
    end

    test "read_overview and search_skills return the learner's data", %{
      conn: conn,
      token: token,
      target: target
    } do
      overview =
        conn |> call_current(token, tool_call("read_overview", %{})) |> json_response(200)

      assert overview["result"]["isError"] == false
      assert result_text(overview)["goal"]["title"] == "Ship"

      found =
        build_conn()
        |> call_current(token, tool_call("search_skills", %{"query" => "Rust"}))
        |> json_response(200)

      assert [%{"skill_id" => id}] = result_text(found)["skills"]
      assert id == target.id
    end

    test "record_progress logs the minutes as the editor with its evidence", %{
      conn: conn,
      token: token,
      target: target,
      scope: scope
    } do
      args = %{
        "skill_id" => target.id,
        "minutes" => 20,
        "evidence" => "GenServer counter, 4 of 4 pass"
      }

      body = conn |> call_current(token, tool_call("record_progress", args)) |> json_response(200)

      assert result_text(body)["status"] == "recorded"

      assert [%{minutes: 20, source: :editor, evidence: "GenServer counter, 4 of 4 pass"}] =
               Repo.all(SessionLog) |> Enum.filter(&(&1.learner_id == scope.learner.id))
    end

    test "an editor record_skip_check stores source editor, an editor plan version and moves the hours",
         %{
           conn: conn,
           token: token,
           target: target,
           scope: scope
         } do
      {:ok, before} = Paths.current(scope)

      args = %{
        "skill_id" => target.id,
        "verdict" => "shown",
        "question" => "What does Enum.map do?",
        "answer_quote" => "it runs the function on each element",
        "reason" => "Wrote a working version."
      }

      body =
        conn |> call_current(token, tool_call("record_skip_check", args)) |> json_response(200)

      assert result_text(body)["verdict"] == "shown"

      assert [%{verdict: :shown, source: :editor}] = Learners.list_skip_checks(scope)
      assert [%{author: :editor} | _] = Paths.versions(scope)
      {:ok, after_check} = Paths.current(scope)
      assert after_check.total_hours < before.total_hours
    end

    test "an editor skip check without the learner's words is a tool error and records nothing",
         %{conn: conn, token: token, target: target, scope: scope} do
      args = %{
        "skill_id" => target.id,
        "verdict" => "shown",
        "question" => "What does Enum.map do?",
        "reason" => "Wrote a working version."
      }

      body =
        conn |> call_current(token, tool_call("record_skip_check", args)) |> json_response(200)

      assert body["result"]["isError"] == true
      assert [%{"text" => text}] = body["result"]["content"]
      assert text =~ "answer_quote"
      assert Learners.list_skip_checks(scope) == []

      listed =
        build_conn()
        |> call_current(token, modern("tools/list"))
        |> json_response(200)

      check = Enum.find(listed["result"]["tools"], &(&1["name"] == "record_skip_check"))
      assert "answer_quote" in check["inputSchema"]["required"]
    end

    test "a skip check for a skill with no skip credit is a tool error and records nothing", %{
      conn: conn,
      token: token,
      scope: scope
    } do
      ruby = Repo.get_by!(Skill, slug: "ruby")
      args = %{"skill_id" => ruby.id, "verdict" => "shown", "question" => "q", "reason" => "r"}

      body =
        conn |> call_current(token, tool_call("record_skip_check", args)) |> json_response(200)

      assert body["result"]["isError"] == true
      assert [%{"text" => text}] = body["result"]["content"]
      assert text =~ "skip credit"
      assert Learners.list_skip_checks(scope) == []
    end

    test "a tool failure is a result with isError, not a protocol error", %{
      conn: conn,
      token: token
    } do
      body =
        conn
        |> call_current(token, tool_call("record_progress", %{"skill_id" => 1, "minutes" => 0}))
        |> json_response(200)

      assert %{"result" => %{"isError" => true, "content" => [%{"type" => "text"}]}} = body
      refute Map.has_key?(body, "error")
    end

    test "an unknown tool and a tool the endpoint does not expose are protocol errors", %{
      token: token
    } do
      for name <- ["nope", "set_goal"] do
        body = build_conn() |> call_current(token, tool_call(name, %{})) |> json_response(200)
        assert %{"error" => %{"code" => -32_602, "message" => "Unknown tool: " <> ^name}} = body
      end
    end

    test "one learner's token cannot read or change another learner's data", %{
      conn: conn,
      token: token,
      other: other,
      scope: scope
    } do
      {:ok, theirs} =
        Skills.create_custom_skill(other, %{name: "Secret", kind: "tool", base_hours: 5})

      known = skill("Known", "known")
      Repo.insert!(%Transfer{from_id: known.id, to_id: theirs.id, percent: 30})
      {:ok, _} = Learners.put_profile_skill(other, %{skill_id: known.id, level: 3})

      {:ok, _} =
        Learners.set_goal(other, %{
          kind: :project,
          title: "Theirs",
          skills: [%{skill_id: theirs.id, target_level: 3}]
        })

      logs = Repo.aggregate(SessionLog, :count)
      args = %{"skill_id" => theirs.id, "minutes" => 30, "evidence" => "x"}

      body = conn |> call_current(token, tool_call("record_progress", args)) |> json_response(200)
      assert body["result"]["isError"] == true
      assert Repo.aggregate(SessionLog, :count) == logs

      check = %{
        "skill_id" => theirs.id,
        "verdict" => "shown",
        "question" => "q",
        "answer_quote" => "their words",
        "reason" => "r"
      }

      body =
        build_conn()
        |> call_current(token, tool_call("record_skip_check", check))
        |> json_response(200)

      assert body["result"]["isError"] == true
      assert Learners.list_skip_checks(scope) == []
      assert Learners.list_skip_checks(other) == []

      assert {:ok, _} =
               Switchback.Coach.Tools.dispatch(other, "record_skip_check", check, source: :editor)

      found =
        build_conn()
        |> call_current(token, tool_call("search_skills", %{"query" => "Secret"}))
        |> json_response(200)

      assert result_text(found)["skills"] == []
    end

    test "a learner_id in the arguments is ignored: the token's learner is the one recorded", %{
      conn: conn,
      token: token,
      target: target,
      scope: scope,
      other: other
    } do
      args = %{"skill_id" => target.id, "minutes" => 15, "learner_id" => other.learner.id}

      conn |> call_current(token, tool_call("record_progress", args)) |> json_response(200)

      assert [%{learner_id: id, minutes: 15}] = Repo.all(SessionLog)
      assert id == scope.learner.id
    end

    test "arguments that are not an object are a protocol error", %{conn: conn, token: token} do
      msg = modern("tools/call", %{"name" => "read_overview", "arguments" => "nope"})
      body = conn |> call_current(token, msg) |> json_response(200)
      assert %{"error" => %{"code" => -32_602, "message" => "arguments must be an object"}} = body
    end

    test "the token never appears in a response or in the logs", %{conn: conn, token: token} do
      previous = Logger.level()
      Logger.configure(level: :debug)
      on_exit(fn -> Logger.configure(level: previous) end)

      {{conn, bad}, log} =
        with_log([level: :debug], fn ->
          {call_current(conn, token, tool_call("read_overview", %{})),
           post_mcp(build_conn(), token <> "x", modern("tools/list"))}
        end)

      assert log =~ "/mcp"
      refute log =~ token
      refute response(conn, 200) =~ token
      refute inspect(conn.resp_headers) =~ token

      assert response(bad, 401)
      refute bad.resp_body =~ token
    end
  end

  describe "prompts" do
    test "prompts/list names the today prompt with no arguments", %{conn: conn, token: token} do
      body = conn |> call_current(token, modern("prompts/list")) |> json_response(200)

      assert %{"resultType" => "complete", "cacheScope" => "private", "ttlMs" => 600_000} =
               body["result"]

      assert [%{"name" => "today", "title" => _, "description" => _, "arguments" => []}] =
               body["result"]["prompts"]
    end

    test "prompts/get today is the token learner's brief as one user text message", %{
      conn: conn,
      token: token,
      other: other
    } do
      stranger = skill("Zig", "zig")

      {:ok, _} =
        Learners.set_goal(other, %{
          kind: :project,
          title: "Other",
          skills: [%{skill_id: stranger.id, target_level: 3}]
        })

      get = modern("prompts/get", %{"name" => "today"})
      body = conn |> call_current(token, get) |> json_response(200)

      assert %{"resultType" => "complete", "description" => _, "messages" => [message]} =
               body["result"]

      assert %{"role" => "user", "content" => %{"type" => "text", "text" => text}} = message
      assert text =~ "Today's skill: Rust"
      refute text =~ "Zig"
    end

    test "prompts/get needs an Mcp-Name equal to the prompt", %{conn: conn, token: token} do
      get = modern("prompts/get", %{"name" => "today"})
      base = [{"mcp-protocol-version", @current}, {"mcp-method", "prompts/get"}]

      assert %{"error" => %{"code" => -32_020}} =
               conn |> post_mcp(token, get, base) |> json_response(400)

      wrong = base ++ [{"mcp-name", "tomorrow"}]

      assert %{"error" => %{"code" => -32_020}} =
               build_conn() |> post_mcp(token, get, wrong) |> json_response(400)
    end

    test "prompts/get of any other name is a protocol error", %{conn: conn, token: token} do
      get = modern("prompts/get", %{"name" => "tomorrow"})
      body = conn |> call_current(token, get) |> json_response(200)
      assert body["error"]["code"] == -32_602
    end
  end

  describe "errors" do
    test "a notification gets 202 with no body", %{conn: conn, token: token} do
      conn =
        post_mcp(conn, token, %{jsonrpc: "2.0", method: "notifications/cancelled", params: %{}})

      assert response(conn, 202) == ""
    end

    test "an unknown method is 404 with -32_601 on the current revision and 200 on the earlier one",
         %{
           conn: conn,
           token: token
         } do
      body = conn |> call_current(token, modern("resources/list")) |> json_response(404)
      assert body["error"]["code"] == -32_601

      body = build_conn() |> post_mcp(token, rpc("resources/list")) |> json_response(200)
      assert body["error"]["code"] == -32_601
    end

    test "ping is gone on the current revision", %{conn: conn, token: token} do
      body = conn |> call_current(token, modern("ping")) |> json_response(404)
      assert body["error"]["code"] == -32_601
    end

    test "malformed JSON gets a parse error", %{conn: conn, token: token} do
      body = conn |> post_mcp(token, "{\"jsonrpc\": ") |> json_response(400)
      assert %{"error" => %{"code" => -32_700}, "id" => nil} = body
    end

    test "a body over 32 KB gets 413 before the token is read", %{conn: conn, token: token} do
      big =
        Jason.encode!(%{
          jsonrpc: "2.0",
          id: 1,
          method: "x",
          params: %{pad: String.duplicate("a", 33_000)}
        })

      assert %{"error" => %{"code" => -32_600}} =
               conn |> post_mcp(token, big) |> json_response(413)
    end

    test "the tool arguments that carry the learner's words are filtered from logs" do
      params = %{
        "params" => %{
          "arguments" => %{"answer_quote" => "secret", "evidence" => "x", "minutes" => 5}
        }
      }

      assert %{"params" => %{"arguments" => args}} = Phoenix.Logger.filter_values(params)
      assert args == %{"answer_quote" => "[FILTERED]", "evidence" => "[FILTERED]", "minutes" => 5}
    end

    test "a body that is not a request gets -32_600", %{conn: conn, token: token} do
      assert %{"error" => %{"code" => -32_600}} =
               conn |> post_mcp(token, "[1,2]") |> json_response(400)

      assert %{"error" => %{"code" => -32_600}} =
               build_conn() |> post_mcp(token, %{hello: "world"}) |> json_response(400)
    end

    test "GET and DELETE answer 405", %{conn: conn} do
      assert conn |> get("/mcp") |> response(405)
      assert build_conn() |> delete("/mcp") |> response(405)
    end

    test "no token and a bad token get 401", %{conn: conn} do
      assert conn |> post_mcp(nil, modern("tools/list")) |> response(401)
      assert build_conn() |> post_mcp("garbage", modern("tools/list")) |> response(401)
    end

    test "a foreign Origin gets 403, the endpoint's own passes, none passes", %{
      conn: conn,
      token: token
    } do
      msg = modern("tools/list")

      foreign =
        post_mcp(conn, token, msg, current_headers(msg) ++ [{"origin", "https://evil.example"}])

      assert response(foreign, 403)

      own =
        post_mcp(
          build_conn(),
          token,
          msg,
          current_headers(msg) ++ [{"origin", SwitchbackWeb.Endpoint.url()}]
        )

      assert json_response(own, 200)

      assert build_conn() |> call_current(token, msg) |> json_response(200)
    end

    test "the origin check runs before the token check", %{conn: conn} do
      assert conn
             |> post_mcp(nil, modern("tools/list"), [{"origin", "https://evil.example"}])
             |> response(403)
    end
  end

  describe "the current revision's header rules" do
    test "a missing MCP-Protocol-Version is 400 with -32_020", %{conn: conn, token: token} do
      msg = modern("tools/list")
      headers = [{"mcp-method", "tools/list"}]
      body = conn |> post_mcp(token, msg, headers) |> json_response(400)
      assert body["error"]["code"] == -32_020
    end

    test "a header that differs from _meta is 400 with -32_020", %{conn: conn, token: token} do
      msg = modern("tools/list")
      headers = [{"mcp-protocol-version", @legacy}, {"mcp-method", "tools/list"}]
      body = conn |> post_mcp(token, msg, headers) |> json_response(400)
      assert body["error"]["code"] == -32_020
    end

    test "an unsupported version is 400 with -32_022 and the supported list", %{
      conn: conn,
      token: token
    } do
      msg = rpc("tools/list", %{"_meta" => %{@version_key => "2099-01-01"}})
      headers = [{"mcp-protocol-version", "2099-01-01"}, {"mcp-method", "tools/list"}]
      body = conn |> post_mcp(token, msg, headers) |> json_response(400)

      assert %{
               "code" => -32_022,
               "data" => %{"supported" => [@current], "requested" => "2099-01-01"}
             } = body["error"]
    end

    test "a missing or wrong Mcp-Method is 400 with -32_020", %{conn: conn, token: token} do
      msg = modern("tools/list")
      bare = [{"mcp-protocol-version", @current}]

      assert %{"error" => %{"code" => -32_020}} =
               conn |> post_mcp(token, msg, bare) |> json_response(400)

      wrong = bare ++ [{"mcp-method", "tools/call"}]

      assert %{"error" => %{"code" => -32_020}} =
               build_conn() |> post_mcp(token, msg, wrong) |> json_response(400)
    end

    test "tools/call needs an Mcp-Name equal to the tool", %{conn: conn, token: token} do
      msg = tool_call("read_overview", %{})
      base = [{"mcp-protocol-version", @current}, {"mcp-method", "tools/call"}]

      assert %{"error" => %{"code" => -32_020}} =
               conn |> post_mcp(token, msg, base) |> json_response(400)

      wrong = base ++ [{"mcp-name", "search_skills"}]

      assert %{"error" => %{"code" => -32_020}} =
               build_conn() |> post_mcp(token, msg, wrong) |> json_response(400)
    end

    test "a missing _meta protocolVersion is 400 with -32_602", %{conn: conn, token: token} do
      msg = rpc("tools/list")
      headers = [{"mcp-protocol-version", @current}, {"mcp-method", "tools/list"}]

      assert %{"error" => %{"code" => -32_602}} =
               conn |> post_mcp(token, msg, headers) |> json_response(400)
    end
  end
end
