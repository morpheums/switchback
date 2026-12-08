defmodule SwitchbackWeb.McpController do
  @moduledoc "The agent endpoint: JSON-RPC over `POST /mcp`, stateless, for both MCP handshakes."

  use SwitchbackWeb, :controller

  alias Switchback.Coach.{SessionBrief, Tools, ToolSpecs}
  alias SwitchbackWeb.Mcp.Protocol

  @tools ~w(read_overview search_skills record_progress record_skip_check todays_session)

  @server_name "switchback"

  @today_prompt %{
    name: "today",
    title: "Today's study session",
    description: "Today's skill, session, what the learner may skip, and how to coach it.",
    arguments: []
  }

  @instructions """
  Switchback builds a learning path for an engineer and tracks their progress on it. You are the \
  learner's coding agent: coach them through today's session, do not solve it for them.

  At the start of a study session, call todays_session (or use the today prompt): it gives the \
  skill, the session number, the minutes, what the learner may skip and the rules for coaching. \
  Call read_overview to see the learner's goal, profile and whole path. Call search_skills to find \
  a skill id from a name. After the session, call record_progress with the skill id, the minutes and \
  a one-line note. If the learner may skip a skill, ask them a question about it, then call \
  record_skip_check with their own words as answer_quote.

  Send short notes only, never source code.\
  """

  @doc "The name this server reports and the Connect command registers it under; Claude Code's slash command uses it."
  def server_name, do: @server_name

  @doc "What the learner types in Claude Code to run the today prompt."
  def today_command, do: "/mcp__#{@server_name}__#{@today_prompt.name}"

  def message(conn, _params) do
    message = conn.body_params

    cond do
      not request?(message) ->
        reply_error(conn, 400, nil, -32_600, "Invalid Request")

      not Map.has_key?(message, "id") ->
        send_resp(conn, 202, "")

      true ->
        revision = Protocol.revision(conn, message)
        route(conn, revision, message)
    end
  end

  def method_not_allowed(conn, _params) do
    conn |> put_resp_header("allow", "POST") |> send_resp(405, "")
  end

  defp request?(%{"jsonrpc" => "2.0", "method" => method} = message) when is_binary(method),
    do: is_binary(message["id"]) or is_integer(message["id"]) or not Map.has_key?(message, "id")

  defp request?(_message), do: false

  defp route(conn, :current, message) do
    case Protocol.check_headers(conn, message) do
      :ok ->
        handle(conn, :current, message["method"], params(message), message["id"])

      {:error, status, code, text, data} ->
        reply_error(conn, status, message["id"], code, text, data)
    end
  end

  defp route(conn, :legacy, message),
    do: handle(conn, :legacy, message["method"], params(message), message["id"])

  defp params(%{"params" => %{} = params}), do: params
  defp params(_message), do: %{}

  defp handle(conn, _revision, "server/discover", _params, id) do
    reply(conn, id, %{
      supportedVersions: [Protocol.current()],
      capabilities: %{tools: %{listChanged: false}, prompts: %{listChanged: false}},
      _meta: %{"io.modelcontextprotocol/serverInfo" => server_info()},
      instructions: @instructions,
      resultType: "complete",
      ttlMs: 3_600_000,
      cacheScope: "public"
    })
  end

  defp handle(conn, :legacy, "initialize", params, id) do
    requested = params["protocolVersion"]
    version = if requested == Protocol.legacy(), do: requested, else: Protocol.legacy()

    reply(conn, id, %{
      protocolVersion: version,
      capabilities: %{tools: %{listChanged: false}, prompts: %{listChanged: false}},
      serverInfo: server_info(),
      instructions: @instructions
    })
  end

  defp handle(conn, :legacy, "ping", _params, id), do: reply(conn, id, %{})

  defp handle(conn, revision, "tools/list", _params, id) do
    reply(conn, id, listing(revision, %{tools: ToolSpecs.protocol(@tools)}, 300_000))
  end

  defp handle(conn, revision, "tools/call", %{"name" => name} = params, id)
       when is_binary(name) and name in @tools do
    case params do
      %{"arguments" => args} when not is_map(args) ->
        reply_error(conn, 200, id, -32_602, "arguments must be an object")

      _ ->
        run_tool(conn, revision, id, name, Map.get(params, "arguments", %{}))
    end
  end

  defp handle(conn, _revision, "tools/call", params, id) do
    reply_error(conn, 200, id, -32_602, "Unknown tool: #{unknown(params["name"])}")
  end

  defp handle(conn, revision, "prompts/list", _params, id),
    do: reply(conn, id, listing(revision, %{prompts: [@today_prompt]}, 600_000))

  defp handle(conn, revision, "prompts/get", %{"name" => "today"}, id) do
    brief = SessionBrief.build(conn.assigns.current_scope)

    result = %{
      description: @today_prompt.description,
      messages: [%{role: "user", content: text(brief)}]
    }

    reply(conn, id, complete(revision, result))
  end

  defp handle(conn, _revision, "prompts/get", params, id),
    do: reply_error(conn, 200, id, -32_602, "Unknown prompt: #{unknown(params["name"])}")

  defp handle(conn, revision, method, _params, id) do
    status = if revision == :current, do: 404, else: 200
    reply_error(conn, status, id, -32_601, "Method not found: #{unknown(method)}")
  end

  defp run_tool(conn, revision, id, name, args) do
    scope = conn.assigns.current_scope

    result =
      case Tools.dispatch(scope, name, args, source: :editor) do
        {:ok, value} -> %{content: [text(Jason.encode!(value))], isError: false}
        {:error, message} -> %{content: [text(to_string(message))], isError: true}
      end

    reply(conn, id, complete(revision, result))
  end

  defp text(string), do: %{type: "text", text: string}

  defp listing(revision, body, ttl) do
    case revision do
      :current -> Map.merge(body, %{resultType: "complete", ttlMs: ttl, cacheScope: "private"})
      :legacy -> body
    end
  end

  defp complete(:current, result), do: Map.put(result, :resultType, "complete")
  defp complete(:legacy, result), do: result

  defp server_info, do: %{name: @server_name, version: "1.0.0"}

  defp unknown(value) when is_binary(value), do: String.slice(value, 0, 40)
  defp unknown(_value), do: "?"

  defp reply(conn, id, result), do: json(conn, Protocol.result_body(id, result))

  defp reply_error(conn, status, id, code, text, data \\ nil) do
    conn |> put_status(status) |> json(Protocol.error_body(id, code, text, data))
  end
end
