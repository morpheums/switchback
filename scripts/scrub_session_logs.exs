# Scrubs raw agent transcripts into copies safe to commit: elixir scripts/scrub_session_logs.exs
# Exits 1 if anything sensitive is still found in what it wrote.

defmodule ScrubSessionLogs do
  @raw_dir ".session-logs/raw"
  @out_dir ".session-logs/scrubbed"
  @terms_file ".session-logs/scrub-terms.txt"

  @uuid ~r/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/
  @email ~r/[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*\.([A-Za-z]{2,})/
  @image ~r/("type":\s*"base64",\s*"media_type":\s*"[^"]*",\s*"data":\s*")[^"]+"/
  @home ~r{/(Users|home)/(?!user\b)[A-Za-z0-9._-]+}
  @keys [
    ~r/sk-ant-[A-Za-z0-9_-]{10,}/,
    ~r/gh[pousr]_[A-Za-z0-9]{20,}/,
    ~r/github_pat_[A-Za-z0-9_]{20,}/,
    ~r/AKIA[0-9A-Z]{16}/
  ]

  # Addresses that are already public in the commit history, and file names that only look like addresses.
  @kept_emails ~r/^(noreply@anthropic\.com|[^@]+@users\.noreply\.github\.com)$/
  @file_endings ~w(md ex exs heex json html js css png svg lock)

  def run do
    terms = terms()
    files = Path.wildcard(Path.join(@raw_dir, "**/*.jsonl"))
    File.rm_rf!(@out_dir)
    File.mkdir_p!(@out_dir)

    {leaks, _uuids} =
      Enum.flat_map_reduce(files, %{}, fn file, uuids ->
        {text, uuids} = file |> File.read!() |> scrub(terms, uuids)
        {name, uuids} = file |> Path.relative_to(@raw_dir) |> replace_uuids(uuids)
        out = Path.join(@out_dir, name)
        File.mkdir_p!(Path.dirname(out))
        File.write!(out, text)
        {Enum.map(leaks(text, terms), &{name, &1}), uuids}
      end)

    IO.puts("Scrubbed #{length(files)} transcript(s) into #{@out_dir}.")
    report(leaks)
  end

  defp scrub(text, terms, uuids) do
    text =
      text
      |> String.replace(@image, "\\1[image dropped]\"")
      |> String.replace(@home, "/\\1/user")
      |> replace_emails()

    text = Enum.reduce(@keys, text, &String.replace(&2, &1, "[key]"))
    text = Enum.reduce(terms, text, &String.replace(&2, &1, "[redacted]"))
    replace_uuids(text, uuids)
  end

  defp replace_emails(text) do
    Regex.replace(@email, text, fn address, ending ->
      if keep_email?(address, ending), do: address, else: "[email]"
    end)
  end

  defp keep_email?(address, ending) do
    Regex.match?(@kept_emails, address) or String.downcase(ending) in @file_endings
  end

  # The same id always becomes the same placeholder, so links between records survive.
  defp replace_uuids(text, uuids) do
    found = @uuid |> Regex.scan(text) |> List.flatten() |> Enum.uniq()

    uuids =
      Enum.reduce(found, uuids, fn uuid, acc ->
        Map.put_new_lazy(acc, uuid, fn -> placeholder(map_size(acc) + 1) end)
      end)

    {Regex.replace(@uuid, text, &Map.fetch!(uuids, &1)), uuids}
  end

  defp placeholder(n), do: "uuid-" <> String.pad_leading(Integer.to_string(n), 5, "0")

  defp leaks(text, terms) do
    patterns = [{"home path", @home} | Enum.map(@keys, &{"key pattern", &1})]

    emails =
      @email
      |> Regex.scan(text)
      |> Enum.reject(fn [address, ending] -> keep_email?(address, ending) end)
      |> Enum.map(fn _match -> "email address" end)

    found = for {label, pattern} <- patterns, Regex.match?(pattern, text), do: label
    listed = for term <- terms, String.contains?(text, term), do: "a listed term"
    Enum.uniq(found ++ emails ++ listed)
  end

  defp terms do
    case File.read(@terms_file) do
      {:ok, body} ->
        body
        |> String.split("\n", trim: true)
        |> Enum.map(&String.trim/1)
        |> Enum.reject(&(&1 == "" or String.starts_with?(&1, "#")))
        |> Enum.sort_by(&String.length/1, :desc)

      {:error, :enoent} ->
        IO.puts("No #{@terms_file}: only paths, emails, keys and ids are scrubbed.")
        []
    end
  end

  defp report([]), do: IO.puts("No sensitive pattern remains.")

  defp report(leaks) do
    for {name, label} <- leaks, do: IO.puts(:stderr, "STILL PRESENT in #{name}: #{label}")
    System.halt(1)
  end
end

ScrubSessionLogs.run()
