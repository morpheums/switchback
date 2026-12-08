import Config

# Runtime config: runs for every environment, including releases.

# Dev only: tests never read .env; mix switchback.live loads it itself for the live run.
if config_env() == :dev do
  env_file = Path.expand("../.env", __DIR__)

  with {:error, reason} <- Switchback.DotEnv.load(env_file) do
    raise "could not read #{env_file}: #{:file.format_error(reason)}"
  end
end

config :switchback, :anthropic_api_key, System.get_env("ANTHROPIC_API_KEY")
config :switchback, :coach_model, System.get_env("COACH_MODEL", "claude-opus-5-5")
config :switchback, :coach_speed, System.get_env("COACH_SPEED")

config :switchback, Switchback.GitHub,
  token: System.get_env("GITHUB_TOKEN"),
  read_own_private: String.downcase(System.get_env("GITHUB_READ_OWN_PRIVATE", "")) == "true"

if System.get_env("PHX_SERVER") do
  config :switchback, SwitchbackWeb.Endpoint, server: true
end

config :switchback, SwitchbackWeb.Endpoint,
  http: [port: String.to_integer(System.get_env("PORT", "4000"))]

if config_env() == :dev do
  # Anchored at this tree's root, so a save in a task worktree under .worktrees/ never reloads it.
  root = "^" <> Regex.escape(File.cwd!()) <> "/"

  config :switchback, SwitchbackWeb.Endpoint,
    live_reload: [
      web_console_logger: true,
      patterns:
        Enum.map(
          [
            "priv/static/(?!uploads/).*\\.(js|css|png|jpeg|jpg|gif|svg)$",
            "lib/switchback_web/router\\.ex$",
            "lib/switchback_web/(controllers|live|components)/.*\\.(ex|heex)$",
            "dev_support/switchback_web/.*\\.ex$"
          ],
          &Regex.compile!(root <> &1)
        )
    ]
end

if config_env() == :prod do
  database_path =
    System.get_env("DATABASE_PATH") ||
      raise """
      environment variable DATABASE_PATH is missing.
      For example: /etc/switchback/switchback.db
      """

  config :switchback, Switchback.Repo,
    database: database_path,
    pool_size: String.to_integer(System.get_env("POOL_SIZE") || "5")

  # The secret key base is used to sign/encrypt cookies and other secrets.
  # A default value is used in config/dev.exs and config/test.exs but you
  # want to use a different value for prod and you most likely don't want
  # to check this value into version control, so we use an environment
  # variable instead.
  secret_key_base =
    System.get_env("SECRET_KEY_BASE") ||
      raise """
      environment variable SECRET_KEY_BASE is missing.
      You can generate one by calling: mix phx.gen.secret
      """

  host = System.get_env("PHX_HOST") || "example.com"

  config :switchback, :dns_cluster_query, System.get_env("DNS_CLUSTER_QUERY")

  config :switchback, SwitchbackWeb.Endpoint,
    url: [host: host, port: 443, scheme: "https"],
    http: [
      # Enable IPv6 and bind on all interfaces.
      # Set it to  {0, 0, 0, 0, 0, 0, 0, 1} for local network only access.
      # See the documentation on https://bandit.hexdocs.pm/Bandit.html#t:options/0
      # for details about using IPv6 vs IPv4 and loopback vs public addresses.
      ip: {0, 0, 0, 0, 0, 0, 0, 0}
    ],
    secret_key_base: secret_key_base

  # ## SSL Support
  #
  # To get SSL working, you will need to add the `https` key
  # to your endpoint configuration:
  #
  #     config :switchback, SwitchbackWeb.Endpoint,
  #       https: [
  #         ...,
  #         port: 443,
  #         cipher_suite: :strong,
  #         keyfile: System.get_env("SOME_APP_SSL_KEY_PATH"),
  #         certfile: System.get_env("SOME_APP_SSL_CERT_PATH")
  #       ]
  #
  # The `cipher_suite` is set to `:strong` to support only the
  # latest and more secure SSL ciphers. This means old browsers
  # and clients may not be supported. You can set it to
  # `:compatible` for wider support.
  #
  # `:keyfile` and `:certfile` expect an absolute path to the key
  # and cert in disk or a relative path inside priv, for example
  # "priv/ssl/server.key". For all supported SSL configuration
  # options, see https://plug.hexdocs.pm/Plug.SSL.html#configure/1
  #
  # We also recommend setting `force_ssl` in your config/prod.exs,
  # ensuring no data is ever sent via http, always redirecting to https:
  #
  #     config :switchback, SwitchbackWeb.Endpoint,
  #       force_ssl: [hsts: true]
  #
  # Check `Plug.SSL` for all available options in `force_ssl`.
end
