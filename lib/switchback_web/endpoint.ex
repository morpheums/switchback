defmodule SwitchbackWeb.Endpoint do
  use Phoenix.Endpoint, otp_app: :switchback

  if Application.compile_env(:switchback, :sql_sandbox, false) do
    plug Phoenix.Ecto.SQL.Sandbox
  end

  @session_options [
    store: :cookie,
    key: "_switchback_key",
    signing_salt: "bS+A/PjR",
    same_site: "Lax",
    max_age: 180 * 24 * 60 * 60,
    secure: Application.compile_env(:switchback, :secure_cookie, false)
  ]

  socket "/live", Phoenix.LiveView.Socket,
    websocket: [connect_info: [session: @session_options]],
    longpoll: [connect_info: [session: @session_options]]

  plug Plug.Static,
    at: "/",
    from: :switchback,
    gzip: not code_reloading?,
    only: SwitchbackWeb.static_paths(),
    raise_on_missing_only: code_reloading?

  if Mix.env() == :dev do
    plug SwitchbackWeb.Plugs.KeylessDevTools
    plug Tidewave
  end

  if code_reloading? do
    socket "/phoenix/live_reload/socket", Phoenix.LiveReloader.Socket
    plug Phoenix.LiveReloader
    plug Phoenix.CodeReloader
    plug Phoenix.Ecto.CheckRepoStatus, otp_app: :switchback
  end

  plug Phoenix.LiveDashboard.RequestLogger,
    param_key: "request_logger",
    cookie_key: "request_logger"

  plug Plug.RequestId
  plug Plug.Telemetry, event_prefix: [:phoenix, :endpoint]

  plug SwitchbackWeb.Mcp.BodyParser

  plug Plug.Parsers,
    parsers: [:urlencoded, :multipart, :json],
    pass: ["*/*"],
    json_decoder: Phoenix.json_library()

  plug Plug.MethodOverride
  plug Plug.Head
  plug Plug.Session, @session_options
  plug SwitchbackWeb.Router
end
