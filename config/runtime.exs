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

  # Signs the cookies; dev and test keep fixed values, but prod's never enters version control.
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
      # IPv6 on every interface; {0, 0, 0, 0, 0, 0, 0, 1} would allow local access only.
      ip: {0, 0, 0, 0, 0, 0, 0, 0}
    ],
    secret_key_base: secret_key_base
end
