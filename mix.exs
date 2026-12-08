defmodule Switchback.MixProject do
  use Mix.Project

  def project do
    [
      app: :switchback,
      version: "0.1.0",
      elixir: "~> 1.17",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      aliases: aliases(),
      deps: deps(),
      compilers: [:phoenix_live_view] ++ Mix.compilers(),
      listeners: [Phoenix.CodeReloader]
    ]
  end

  def application do
    [
      mod: {Switchback.Application, []},
      extra_applications: [:logger, :runtime_tools]
    ]
  end

  def cli do
    [
      preferred_envs: [precommit: :test, "switchback.live": :test]
    ]
  end

  # The demo controls never compile into prod; the Coach.Demo stand-in also backs its tests.
  defp elixirc_paths(:dev), do: ["lib", "dev_support"]
  defp elixirc_paths(:test), do: ["lib", "dev_support/switchback", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  defp deps do
    [
      {:phoenix, "~> 1.8.17"},
      {:phoenix_ecto, "~> 4.5"},
      {:ecto_sql, "~> 3.13"},
      {:ecto_sqlite3, ">= 0.0.0"},
      {:phoenix_html, "~> 4.1"},
      {:phoenix_live_reload, "~> 1.2", only: :dev},
      {:phoenix_live_view, "~> 1.2.0"},
      {:lazy_html, ">= 0.1.0", only: :test},
      {:phoenix_live_dashboard, "~> 0.8.3"},
      {:tidewave, "~> 0.9", only: :dev},
      {:esbuild, "~> 0.10", runtime: Mix.env() == :dev},
      {:tailwind, "~> 0.5", runtime: Mix.env() == :dev},
      {:heroicons,
       github: "tailwindlabs/heroicons",
       tag: "v2.2.0",
       sparse: "optimized",
       app: false,
       compile: false,
       depth: 1},
      {:telemetry_metrics, "~> 1.0"},
      {:telemetry_poller, "~> 1.0"},
      {:jason, "~> 1.2"},
      {:dns_cluster, "~> 0.2.0"},
      {:bandit, "~> 1.5"},
      {:req, "~> 0.7.5"},
      {:credo, "~> 1.7.19", only: [:dev, :test], runtime: false},
      {:stream_data, "~> 1.4", only: [:dev, :test]},
      {:phoenix_test, "~> 0.14.0", only: :test, runtime: false},
      {:phoenix_test_playwright, "~> 0.19.0", only: :test, runtime: false}
    ]
  end

  defp aliases do
    [
      setup: ["deps.get", "ecto.setup", "assets.setup", "assets.build", "hooks.install"],
      # Seeds ride on phx.server: a separate `mix run` would boot the app without its endpoint.
      dev: [
        "deps.get",
        "ecto.create",
        "ecto.migrate",
        "assets.setup",
        "assets.build",
        "hooks.install",
        "phx.server --open priv/repo/seeds.exs"
      ],
      "hooks.install": ["switchback.commit_gate install"],
      "e2e.setup": &e2e_setup/1,
      "ecto.setup": ["ecto.create", "ecto.migrate", "run priv/repo/seeds.exs"],
      "ecto.reset": ["ecto.drop", "ecto.setup"],
      test: ["ecto.create --quiet", "ecto.migrate --quiet", "test"],
      "assets.setup": ["tailwind.install --if-missing", "esbuild.install --if-missing"],
      "assets.build": ["compile", "tailwind switchback", "esbuild switchback"],
      "assets.deploy": [
        "tailwind switchback --minify",
        "esbuild switchback --minify",
        "phx.digest"
      ],
      precommit: [
        "compile --warnings-as-errors",
        "deps.unlock --unused",
        "format",
        "credo --strict",
        "test --warnings-as-errors"
      ]
    ]
  end

  # Playwright's driver and Chromium stay inside the project: npm's cache too, never the user's.
  defp e2e_setup(_args) do
    dir = Path.expand("_build/playwright")

    env = [
      {"PLAYWRIGHT_BROWSERS_PATH", Path.join(dir, "browsers")},
      {"npm_config_cache", Path.join(dir, "npm-cache")}
    ]

    npm_args =
      ~w(install --no-save --no-audit --no-fund --no-update-notifier --prefix) ++
        [dir, "playwright@1.64.1"]

    npm =
      System.find_executable("npm") ||
        Mix.raise("e2e.setup needs Node.js and npm on PATH. Install Node.js, then run it again.")

    run_e2e_step!(npm, npm_args, env)

    run_e2e_step!(
      Path.join(dir, "node_modules/.bin/playwright"),
      ~w(install --only-shell chromium),
      env
    )
  end

  defp run_e2e_step!(command, args, env) do
    {_, status} = System.cmd(command, args, env: env, into: IO.stream(), stderr_to_stdout: true)
    if status != 0, do: Mix.raise("e2e.setup: #{command} exited with #{status}")
  end
end
