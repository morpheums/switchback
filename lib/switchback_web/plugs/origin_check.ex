defmodule SwitchbackWeb.Plugs.OriginCheck do
  @moduledoc "Refuses a request whose Origin is not this server's own; a request with no Origin passes."
  @behaviour Plug

  import Plug.Conn

  @impl true
  def init(opts), do: opts

  @impl true
  def call(conn, _opts) do
    case get_req_header(conn, "origin") do
      [] -> conn
      [origin] -> if same?(origin), do: conn, else: forbidden(conn)
      _many -> forbidden(conn)
    end
  end

  defp same?(origin), do: normalize(origin) == normalize(SwitchbackWeb.Endpoint.url())

  defp normalize(url), do: url |> String.downcase() |> String.trim_trailing("/")

  defp forbidden(conn) do
    body = SwitchbackWeb.Mcp.Protocol.error_body(nil, -32_600, "Origin not allowed")

    conn
    |> put_resp_content_type("application/json")
    |> send_resp(403, Jason.encode!(body))
    |> halt()
  end
end
