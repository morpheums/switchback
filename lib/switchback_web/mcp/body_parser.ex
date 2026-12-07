defmodule SwitchbackWeb.Mcp.BodyParser do
  @moduledoc """
  Reads the JSON body of `POST /mcp` before `Plug.Parsers`, so a malformed body is answered
  with a JSON-RPC parse error instead of a raised `Plug.Parsers.ParseError`. `Plug.Parsers`
  skips a conn whose `body_params` is already fetched.
  """
  @behaviour Plug

  import Plug.Conn

  alias SwitchbackWeb.Mcp.Protocol

  @max_body 32_000

  @impl true
  def init(opts), do: opts

  @impl true
  def call(%Plug.Conn{method: "POST", path_info: ["mcp"]} = conn, _opts) do
    case read_body(conn, length: @max_body) do
      {:ok, body, conn} -> decode(conn, body)
      {:more, _partial, conn} -> reject(conn, -32_600, "Request body too large", 413)
      {:error, _reason} -> reject(conn, -32_600, "Could not read the request body", 400)
    end
  end

  def call(conn, _opts), do: conn

  defp decode(conn, body) do
    case Jason.decode(body) do
      {:ok, %{} = message} -> put_params(conn, message)
      {:ok, other} -> put_params(conn, %{"_json" => other})
      {:error, _} -> reject(conn, -32_700, "Parse error", 400)
    end
  end

  defp put_params(conn, params) do
    conn = fetch_query_params(conn)
    %{conn | body_params: params, params: Map.merge(conn.query_params, params)}
  end

  defp reject(conn, code, message, status) do
    conn
    |> put_resp_content_type("application/json")
    |> send_resp(status, Jason.encode!(Protocol.error_body(nil, code, message)))
    |> halt()
  end
end
