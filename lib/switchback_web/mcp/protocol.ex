defmodule SwitchbackWeb.Mcp.Protocol do
  @moduledoc "Revisions, error codes and header rules of the MCP endpoint, taken from the specification pages cited in docs/agent-decisions.md."

  @current "2026-07-28"
  @legacy ["2025-11-25", "2025-06-18", "2025-03-26", "2024-11-05"]
  @version_key "io.modelcontextprotocol/protocolVersion"

  @doc "The current revision."
  @spec current() :: String.t()
  def current, do: @current

  @doc "The earlier revision answered by `initialize`."
  @spec legacy() :: String.t()
  def legacy, do: hd(@legacy)

  @doc "A JSON-RPC error body."
  @spec error_body(term(), integer(), String.t(), term()) :: map()
  def error_body(id, code, message, data \\ nil) do
    error = %{code: code, message: message}
    %{jsonrpc: "2.0", id: id, error: if(data, do: Map.put(error, :data, data), else: error)}
  end

  @doc "A JSON-RPC result body."
  @spec result_body(term(), term()) :: map()
  def result_body(id, result), do: %{jsonrpc: "2.0", id: id, result: result}

  @doc "`:legacy` for an `initialize` or a request that names only an earlier revision, else `:current`."
  @spec revision(Plug.Conn.t(), map()) :: :legacy | :current
  def revision(conn, %{"method" => method} = message) do
    header = header(conn, "mcp-protocol-version")
    meta = meta_version(message)

    if method == "initialize" or (is_nil(meta) and header in [nil | @legacy]),
      do: :legacy,
      else: :current
  end

  @doc """
  Checks the headers a current-revision request must carry. Returns `:ok` or
  `{:error, http_status, code, message, data}`.
  """
  @spec check_headers(Plug.Conn.t(), map()) ::
          :ok | {:error, pos_integer(), integer(), String.t(), map() | nil}
  def check_headers(conn, message) do
    header = header(conn, "mcp-protocol-version")
    meta = meta_version(message)

    case versions(header, meta) do
      :ok -> check_method(conn, message)
      error -> error
    end
  end

  defp versions(header, meta) do
    cond do
      header && header != @current && is_nil(meta) -> unsupported(header)
      is_nil(meta) -> {:error, 400, -32_602, "Missing _meta protocolVersion", nil}
      is_nil(header) -> mismatch("MCP-Protocol-Version header is required")
      header != meta -> mismatch("MCP-Protocol-Version does not match _meta")
      meta != @current -> unsupported(meta)
      true -> :ok
    end
  end

  defp check_method(conn, %{"method" => method} = message) do
    if header(conn, "mcp-method") == method,
      do: check_name(conn, message),
      else: mismatch("Mcp-Method must equal the method")
  end

  defp check_name(conn, %{"method" => method} = message)
       when method in ["tools/call", "prompts/get"] do
    name = with %{"name" => name} <- message["params"], do: name

    if header(conn, "mcp-name") == name and is_binary(name),
      do: :ok,
      else: mismatch("Mcp-Name must equal params.name")
  end

  defp check_name(_conn, _message), do: :ok

  defp unsupported(requested),
    do:
      {:error, 400, -32_022, "Unsupported protocol version",
       %{supported: [@current], requested: requested}}

  defp mismatch(message), do: {:error, 400, -32_020, message, nil}

  defp meta_version(message) do
    case message["params"] do
      %{"_meta" => %{@version_key => version}} when is_binary(version) -> version
      _ -> nil
    end
  end

  defp header(conn, name) do
    case Plug.Conn.get_req_header(conn, name) do
      [value | _] -> value
      [] -> nil
    end
  end
end
