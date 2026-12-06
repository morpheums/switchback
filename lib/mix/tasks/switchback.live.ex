defmodule Mix.Tasks.Switchback.Live do
  @shortdoc "Runs the live suite against the real Anthropic API and GitHub (uses your key, costs money)"

  @moduledoc """
  Runs the `:live` tests in `test/live/` against the real Anthropic API and GitHub.

      mix switchback.live [--env-file PATH] [TEST_PATH ...]

  Reads `.env` (or `PATH`) through `Switchback.DotEnv`, so a variable already set in the shell
  wins, and stops with a plain message when `ANTHROPIC_API_KEY` is empty. Then runs
  `mix test --only live` in the test environment, capped at 20 model calls. Artifacts go to
  `_build/live/`; afterwards they are scanned, and the run fails if any holds key-shaped text.
  The GitHub import test reads the account from `E2E_GITHUB_USER` and is skipped without it.
  Test paths with a line number (such as `test/live/coach_test.exs:105`) narrow the run to those
  cases, so one case can have the whole cap.
  """

  use Mix.Task

  @default_env_file ".env"
  @key_var "ANTHROPIC_API_KEY"
  @key_prefix "sk-ant-"

  @impl Mix.Task
  def run(args) do
    {opts, paths, _} = OptionParser.parse(args, strict: [env_file: :string])
    selection = selection(paths)
    env_file = Keyword.get(opts, :env_file, @default_env_file)

    with {:error, reason} <- Switchback.DotEnv.load(env_file) do
      Mix.raise("Could not read #{Path.relative_to_cwd(env_file)}: #{:file.format_error(reason)}")
    end

    report_github_user()

    if System.get_env(@key_var) in [nil, ""] do
      Mix.raise(
        "#{@key_var} is not set. Add it to #{Path.relative_to_cwd(env_file)} " <>
          "(see .env.example) or export it in your shell, then run mix switchback.live again."
      )
    end

    dir = artifacts_dir()
    File.rm_rf!(dir)
    File.mkdir_p!(dir)
    Mix.shell().info("Live run: real calls with your key, at most 20 model calls.")

    Mix.Task.run(
      "test",
      selection ++
        [
          "--seed",
          "0",
          "--formatter",
          "ExUnit.CLIFormatter",
          "--formatter",
          "Switchback.LiveFormatter"
        ]
    )

    check_artifacts!(dir)
  end

  defp selection([]), do: ["--only", "live"]

  defp selection(paths) do
    if Enum.all?(paths, &Regex.match?(~r/:\d+$/, &1)) do
      # An include no tag matches keeps the live harness on; the line numbers pick the cases.
      ["--include", "live:selected" | paths]
    else
      Mix.raise("Give each test path a line number, such as test/live/coach_test.exs:105.")
    end
  end

  @doc "Where live runs write their artifacts."
  @spec artifacts_dir() :: Path.t()
  def artifacts_dir, do: Path.expand("_build/live")

  @doc "Files under `dir` that hold key-shaped text."
  @spec key_shaped_files(Path.t()) :: [Path.t()]
  def key_shaped_files(dir) do
    dir
    |> Path.join("**")
    |> Path.wildcard(match_dot: true)
    |> Enum.filter(&(File.regular?(&1) and File.read!(&1) =~ @key_prefix))
    |> Enum.sort()
  end

  defp report_github_user do
    if System.get_env("E2E_GITHUB_USER") in [nil, ""],
      do: Mix.shell().info("E2E_GITHUB_USER is not set, so the GitHub import test is skipped."),
      else:
        Mix.shell().info("E2E_GITHUB_USER is set, so the GitHub import test reads that account.")
  end

  defp check_artifacts!(dir) do
    case key_shaped_files(dir) do
      [] ->
        Mix.shell().info("Artifacts in #{Path.relative_to_cwd(dir)} hold no key-shaped text.")

      files ->
        Mix.raise(
          "Key-shaped text (#{@key_prefix}) found in: " <>
            Enum.map_join(files, ", ", &Path.relative_to_cwd/1) <> ". Delete these files."
        )
    end
  end
end
