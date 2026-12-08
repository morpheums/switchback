defmodule Mix.Tasks.Switchback.CommitGate do
  @shortdoc "Commit gate: leak scan, Decision trailer and work-log length"

  @moduledoc """
  Git hook logic, run by the shims in `.githooks/`.

      mix switchback.commit_gate pre-commit
      mix switchback.commit_gate commit-msg MESSAGE_FILE
      mix switchback.commit_gate install

  `install` copies the shims into the repository's common `.git/hooks`. It never
  touches `core.hooksPath`, which Nazgul owns and chains from.
  """
  use Mix.Task

  @worklog ".worklog/README.md"
  @worklog_limit 200
  @own_source "lib/mix/tasks/switchback.commit_gate.ex"
  @marker "# switchback-commit-gate"
  @hooks ~w(pre-commit commit-msg)

  @keys [
    ~r/sk-ant-[A-Za-z0-9_-]{10,}/,
    ~r/gh[pousr]_[A-Za-z0-9]{20,}/,
    ~r/github_pat_[A-Za-z0-9_]{20,}/,
    ~r/AKIA[0-9A-Z]{16}/,
    ~r/api[_-]?key["']?\s*[:=]\s*["']?[A-Za-z0-9_\-]{16,}/i
  ]
  @home ~r{/(?:Users|home)/([A-Za-z0-9._-]+)/}
  @home_placeholders ~w(user username you yourname name example runner)
  # Never starts right after a backslash, so the "n" of a JSON "\n" is not read as part of an address.
  @email ~r/(?<!\\)[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*\.([A-Za-z]{2,})/
  @allowed_email ~r/^(noreply@.+|[^@]+@users\.noreply\.github\.com|[^@]+@example\.(com|org))$/
  @file_endings ~w(md ex exs heex json html js css png svg lock)

  @type violation :: %{
          kind: atom(),
          file: String.t() | nil,
          line: pos_integer() | nil,
          detail: String.t()
        }

  @impl Mix.Task
  def run(["pre-commit"]),
    do: report(staged_violations(".") ++ check_worklog_length(read_worklog(".")))

  def run(["commit-msg", file]) do
    report(check_message(File.read!(file), read_worklog(".")))
  end

  def run(["install"]) do
    case install() do
      {:ok, names} -> Mix.shell().info("Installed hooks: #{Enum.join(names, ", ")}")
      {:error, message} -> Mix.raise(message)
    end
  end

  def run(_),
    do: Mix.raise("usage: mix switchback.commit_gate pre-commit | commit-msg FILE | install")

  @doc false
  @spec scan_diff(String.t()) :: [violation()]
  def scan_diff(diff) do
    {violations, _file, _line} =
      diff |> String.split("\n") |> Enum.reduce({[], nil, 0}, &scan_diff_line/2)

    Enum.reverse(violations)
  end

  defp scan_diff_line("+++ b/" <> file, {acc, _, _}), do: {acc, file, 0}
  defp scan_diff_line("+++ " <> _, {acc, _, _}), do: {acc, nil, 0}

  defp scan_diff_line("@@" <> _ = hunk, {acc, file, _}) do
    [_, start] = Regex.run(~r/\+(\d+)/, hunk) || [nil, "1"]
    {acc, file, String.to_integer(start) - 1}
  end

  defp scan_diff_line("+" <> text, {acc, file, n}) when file != nil and file != @own_source do
    found = for kind <- scan_text(text), do: violation(kind, file, n + 1)
    {Enum.reverse(found, acc), file, n + 1}
  end

  defp scan_diff_line("+" <> _, {acc, file, n}), do: {acc, file, n + 1}
  defp scan_diff_line(" " <> _, {acc, file, n}), do: {acc, file, n + 1}
  defp scan_diff_line(_, state), do: state

  defp scan_text(text) do
    Enum.filter([:key, :home_path, :email], &leak?(&1, text))
  end

  defp leak?(:key, text), do: Enum.any?(@keys, &Regex.match?(&1, text))

  defp leak?(:home_path, text) do
    @home |> Regex.scan(text) |> Enum.any?(fn [_, name] -> name not in @home_placeholders end)
  end

  defp leak?(:email, text) do
    @email
    |> Regex.scan(text)
    |> Enum.any?(fn [address, tld] ->
      not Regex.match?(@allowed_email, address) and tld not in @file_endings
    end)
  end

  defp violation(kind, file, line),
    do: %{kind: kind, file: file, line: line, detail: describe(kind)}

  defp describe(:key), do: "looks like an API key or token"
  defp describe(:home_path), do: "contains a home-folder path"
  defp describe(:email), do: "contains an email address other than a noreply one"
  defp describe(:decision), do: "Decision trailer names no entry in the work log"
  defp describe(:worklog_length), do: "work log must stay under #{@worklog_limit} lines"

  @doc false
  @spec check_message(String.t(), String.t()) :: [violation()]
  def check_message(message, worklog) do
    body = message |> String.split("\n") |> Enum.reject(&String.starts_with?(&1, "#"))
    known = ~r/^### (D\d+)\./m |> Regex.scan(worklog) |> MapSet.new(fn [_, id] -> id end)

    leaks =
      for {text, n} <- Enum.with_index(body, 1),
          kind <- scan_text(text),
          do: violation(kind, "commit message", n)

    trailers =
      for {text, n} <- Enum.with_index(body, 1),
          [_, id] <- [Regex.run(~r/^Decision:\s*(D\d+)\s*$/, text)],
          not MapSet.member?(known, id),
          do: %{
            kind: :decision,
            file: "commit message",
            line: n,
            detail: "#{id}: #{describe(:decision)}"
          }

    leaks ++ trailers
  end

  @doc false
  @spec check_worklog_length(String.t()) :: [violation()]
  def check_worklog_length(text) do
    case length(String.split(text, "\n", trim: true)) do
      n when n >= @worklog_limit -> [violation(:worklog_length, @worklog, nil)]
      _ -> []
    end
  end

  @doc false
  @spec staged_violations(Path.t()) :: [violation()]
  def staged_violations(cd) do
    {diff, 0} = System.cmd("git", ~w(diff --cached --unified=0 --no-color --no-ext-diff), cd: cd)
    scan_diff(diff)
  end

  @doc false
  @spec install(keyword()) :: {:ok, [String.t()]} | {:error, String.t()}
  def install(opts \\ []) do
    cd = Keyword.get(opts, :cd, ".")
    source = Keyword.get(opts, :source, Path.expand(".githooks", cd))

    with {:ok, hooks_dir} <- hooks_dir(cd),
         :ok <- ensure_ours_or_absent(hooks_dir) do
      File.mkdir_p!(hooks_dir)

      for name <- @hooks do
        target = Path.join(hooks_dir, name)
        File.cp!(Path.join(source, name), target)
        File.chmod!(target, 0o755)
      end

      {:ok, @hooks}
    end
  end

  defp hooks_dir(cd) do
    case System.cmd("git", ~w(rev-parse --git-common-dir), cd: cd, stderr_to_stdout: true) do
      {out, 0} -> {:ok, out |> String.trim() |> Path.expand(cd) |> Path.join("hooks")}
      {out, _} -> {:error, "not a git repository: #{String.trim(out)}"}
    end
  end

  # Refusing beats chaining: a foreign hook may rely on being the only one.
  defp ensure_ours_or_absent(hooks_dir) do
    foreign =
      Enum.find(@hooks, fn name ->
        path = Path.join(hooks_dir, name)
        File.exists?(path) and not (path |> File.read!() |> String.contains?(@marker))
      end)

    case foreign do
      nil ->
        :ok

      name ->
        {:error,
         "refusing to overwrite existing #{name} hook in #{hooks_dir}; move it aside and rerun"}
    end
  end

  defp read_worklog(cd) do
    case File.read(Path.join(cd, @worklog)) do
      {:ok, text} -> text
      {:error, _} -> ""
    end
  end

  defp report([]), do: Mix.shell().info("commit gate: ok")

  defp report(violations) do
    for v <- violations do
      where = [v.file, v.line] |> Enum.reject(&is_nil/1) |> Enum.join(":")
      Mix.shell().error("commit gate: #{where}: #{v.detail}")
    end

    exit({:shutdown, 1})
  end
end
