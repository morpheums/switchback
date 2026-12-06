import Config

config :switchback, Switchback.Repo,
  database: Path.expand("../switchback_test.db", __DIR__),
  pool_size: 5,
  pool: Ecto.Adapters.SQL.Sandbox

# The e2e suite serves the endpoint itself (SwitchbackWeb.E2ECase), so `server` stays false here.
config :switchback, SwitchbackWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  url: [host: "localhost", port: 4002],
  secret_key_base: "3O42cQuRvA3bSH0wlhdrAZG5XPueaL3oCfbgyPQLLTZxxwRoULkCVT9sFysA1LRD",
  server: false

config :logger, level: :warning

config :phoenix, :plug_init_mode, :runtime

config :phoenix_live_view,
  enable_expensive_runtime_checks: true

config :phoenix,
  sort_verified_routes_query_params: true

config :switchback, Switchback.Coach.Anthropic,
  req_options: [plug: {Req.Test, Switchback.Coach.Anthropic}]

config :switchback, Switchback.GitHub,
  req_options: [plug: {Req.Test, Switchback.GitHub}, retry: false]

config :switchback, demo_clock: true

config :switchback, sql_sandbox: true

config :phoenix_test,
  otp_app: :switchback,
  playwright: [
    assets_dir: Path.expand("../_build/playwright", __DIR__),
    screenshot_dir: Path.expand("../_build/e2e/screenshots", __DIR__),
    snapshot_dir: Path.expand("../_build/e2e/snapshots", __DIR__),
    trace_dir: Path.expand("../_build/e2e/traces", __DIR__),
    screenshot: System.get_env("PW_SCREENSHOT") in ~w(t true),
    trace: System.get_env("PW_TRACE") in ~w(t true),
    timeout: 5_000,
    browser_launch_timeout: 10_000,
    # Launched from the BEAM on macOS, Chromium's GPU child cannot find icudtl.dat and the browser exits.
    browser_launch_opts: [args: ["--in-process-gpu"]],
    browser_pools: [[id: :default_pool, size: 1]]
  ]
