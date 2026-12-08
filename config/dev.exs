import Config

config :switchback, Switchback.Repo,
  database: Path.expand("../switchback_dev.db", __DIR__),
  pool_size: 5,
  stacktrace: true,
  show_sensitive_data_on_connection_error: true

config :switchback, SwitchbackWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}],
  check_origin: false,
  code_reloader: true,
  debug_errors: true,
  secret_key_base: "hlH+SxFepVUP0sjvrLq6iqJ4ZUcApsDbIn/DbM4RhLvPRWue1WZJAKon53SRePyI",
  watchers: [
    esbuild: {Esbuild, :install_and_run, [:switchback, ~w(--sourcemap=inline --watch)]},
    tailwind: {Tailwind, :install_and_run, [:switchback, ~w(--watch)]}
  ]

config :switchback, dev_routes: true

# The demo fault switch and scripted stand-in (/dev/demo); never in test or prod.
config :switchback, Switchback.Coach.Anthropic, req_options: [plugins: [Switchback.Coach.Demo]]

# Lets the fault switch and the stand-in answer with no key; Anthropic asks this {module, function}.
config :switchback, :coach_demo_active, {Switchback.Coach.Demo, :active?}

# The demo clock offset (/dev/demo); without this flag the offset is ignored.
config :switchback, demo_clock: true

config :logger, :default_formatter, format: "[$level] $message\n"

config :phoenix, :stacktrace_depth, 20

config :phoenix, :plug_init_mode, :runtime

config :phoenix_live_view,
  debug_heex_annotations: true,
  debug_attributes: true,
  enable_expensive_runtime_checks: true
