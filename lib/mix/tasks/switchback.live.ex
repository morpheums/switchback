defmodule Mix.Tasks.Switchback.Live do
  @shortdoc "Runs the live suite against the real Anthropic API and GitHub (uses your key, costs money)"

  @moduledoc """
  Runs the `:live` tests in `test/live/` against the real Anthropic API and GitHub.

      mix switchback.live [--env-file PATH] [TEST_PATH ...]

  Reads `.env` (or `PATH`) through `Switchback.DotEnv`, so a variable already set in the shell
  wins, and stops with a plain message when `ANTHROPIC_API_KEY` is empty. Then runs
  `mix test --only live` in the test environment. Each case may make 8 model calls and the run
  at most 168, which is 21 cases at 8 calls (7 coach cases, the 6 extraction documents and the
  8 grading cases), so no case starves another. The true worst case is 161, because the
  bad-key case makes one call; the ceiling stays at 21 x 8 so it is a plain product. A typical
  case makes 2 to 4 calls (the work, then the closing reply), so a full run is about 50 to 70.
  Artifacts go to `_build/live/`; afterwards, even when
  a test failed, they are scanned, and the run fails if any holds key-shaped text or the text of
  `ANTHROPIC_API_KEY` or `GITHUB_TOKEN`. The run exits non-zero on any FAIL or UNAVAILABLE.
  The GitHub import test reads the account from `E2E_GITHUB_USER` and is skipped without it.
  Test paths with a line number (such as `test/live/coach_test.exs:105`) narrow the run to those
  cases.
  """

  use Mix.Task

  @default_env_file ".env"
  @key_var "ANTHROPIC_API_KEY"
  @key_prefix "sk-ant-"
  @secret_vars [@key_var, "GITHUB_TOKEN"]
  @case_budget 8
  @run_ceiling 168

  @impl Mix.Task
  def run(args) do
    {env_file, selection} = parse!(args)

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

    Mix.shell().info(
      "Live run: real calls with your key, at most #{@case_budget} model calls per case " <>
        "and #{@run_ceiling} in all."
    )

    # The task bypasses the test alias, which is what creates and migrates the database.
    Mix.Task.run("ecto.create", ["--quiet"])
    Mix.Task.run("ecto.migrate", ["--quiet"])

    try do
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
    after
      check_artifacts!(dir)
    end

    check_summary!(dir)
  end

  @doc "Model calls one case may make."
  @spec call_budget() :: pos_integer()
  def call_budget, do: @case_budget

  @doc "Model calls the whole run may make."
  @spec call_ceiling() :: pos_integer()
  def call_ceiling, do: @run_ceiling

  @doc "The env file and the `mix test` selection for the CLI args; raises on a bad argument."
  @spec parse!([String.t()]) :: {Path.t(), [String.t()]}
  def parse!(args) do
    {opts, paths, invalid} = OptionParser.parse(args, strict: [env_file: :string])

    if invalid != [] do
      names = Enum.map_join(invalid, ", ", &elem(&1, 0))

      Mix.raise(
        "Unknown or incomplete option: #{names}. Usage: mix switchback.live [--env-file PATH] [TEST_PATH:LINE ...]"
      )
    end

    {Keyword.get(opts, :env_file, @default_env_file), selection(paths)}
  end

  @doc "Raises unless `summary.txt` in `dir` has the full PASS, FAIL and UNAVAILABLE counts and no FAIL or UNAVAILABLE."
  @spec check_summary!(Path.t()) :: :ok
  def check_summary!(dir) do
    path = Path.join(dir, "summary.txt")

    case File.read(path) do
      {:ok, text} ->
        verdict!(text)

      {:error, _} ->
        Mix.raise("The live run wrote no summary.txt, so it cannot be called a pass.")
    end
  end

  defp verdict!(text) do
    case Regex.run(~r/(\d+) PASS, (\d+) FAIL, (\d+) UNAVAILABLE\b/, text) do
      [_, "0", "0", "0"] ->
        Mix.raise("Live run not clean: 0 PASS, so no test ran.")

      [_, _pass, "0", "0"] ->
        :ok

      [_, _pass, fail, unavailable] ->
        Mix.raise("Live run not clean: #{fail} FAIL, #{unavailable} UNAVAILABLE.")

      nil ->
        Mix.raise(
          "summary.txt has no \"N PASS, N FAIL, N UNAVAILABLE\" line, so the run cannot be called a pass."
        )
    end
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

  @doc """
  Files under `dir` that hold key-shaped text or the literal text of one of `secrets`
  (default: the key and token in the environment). Compared in memory; the values go nowhere.
  """
  @spec key_shaped_files(Path.t(), [String.t()]) :: [Path.t()]
  def key_shaped_files(dir, secrets \\ env_secrets()) do
    dir
    |> Path.join("**")
    |> Path.wildcard(match_dot: true)
    |> Enum.filter(&(File.regular?(&1) and leaks?(File.read!(&1), secrets)))
    |> Enum.sort()
  end

  defp leaks?(text, secrets),
    do: text =~ @key_prefix or Enum.any?(secrets, &String.contains?(text, &1))

  defp env_secrets,
    do: for(var <- @secret_vars, value = System.get_env(var), value not in [nil, ""], do: value)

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
          "Found key text in: " <>
            Enum.map_join(files, ", ", &Path.relative_to_cwd/1) <> ". Delete these files."
        )
    end
  end
end
