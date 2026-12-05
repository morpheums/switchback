defmodule SwitchbackWeb.Plugs.KeylessDevTools do
  @moduledoc """
  Refuses Tidewave requests on a server that holds an API key.

  Tidewave lets a coding agent evaluate code inside the running app, which
  would let it read the key. The keyed server is for people, not agents.
  """
  @behaviour Plug

  import Plug.Conn

  @impl true
  def init(opts), do: opts

  @impl true
  def call(%Plug.Conn{path_info: ["tidewave" | _]} = conn, _opts) do
    if keyed?() do
      conn
      |> send_resp(403, "Tidewave is off on this server because ANTHROPIC_API_KEY is set.")
      |> halt()
    else
      conn
    end
  end

  def call(conn, _opts), do: conn

  defp keyed? do
    Application.get_env(:switchback, :anthropic_api_key) not in [nil, ""]
  end
end
