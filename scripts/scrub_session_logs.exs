# Scrubs raw agent transcripts into copies safe to commit, and exits 1 if anything sensitive is left.

defmodule ScrubSessionLogs do
  @raw_dir ".session-logs/raw"
  @out_dir ".session-logs/scrubbed"
  @terms_file ".session-logs/scrub-terms.txt"

  @uuid ~r/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/
  # Never starts right after a backslash, so the "n" of a JSON "\n" stays with its escape.
  @email ~r/(?<!\\)[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*\.([A-Za-z]{2,})/
  @image ~r/("type":\s*"base64",\s*"media_type":\s*"[^"]*",\s*"data":\s*")[^"]+"/
  # Screenshots also come with the media type after the data, and from the file reader as "base64".
  @payload ~r/("(?:data|base64)":\s*")[A-Za-z0-9+\/]{200,}={0,2}"/
  @home ~r{/(Users|home)/(?!user\b)[A-Za-z0-9._-]+}
  @keys [
    ~r/sk-ant-[A-Za-z0-9_-]{10,}/,
    ~r/gh[pousr]_[A-Za-z0-9]{20,}/,
    ~r/github_pat_[A-Za-z0-9_]{20,}/,
    ~r/AKIA[0-9A-Z]{16}/
  ]

  # Diagnostics, repeated static text and duplicate tool output; every message, tool call and result stays.
  @dropped_types ~w(api-request-blob api-request api-request-shape data-flow-records queue-operation)
  @dropped_attachments ~w(skill_listing agent_listing_delta nested_memory instructions invoked_skills prompt_snapshot)
  @dropped_fields ~w(toolUseResult cwd version gitBranch userType entrypoint slug)

  # Addresses that are already public in the commit history, and file names that only look like addresses.
  @kept_emails ~r/^(noreply@anthropic\.com|[^@]+@users\.noreply\.github\.com)$/
  @file_endings ~w(md ex exs heex json html js css png svg lock)

  def run do
    terms = terms()
    files = Path.wildcard(Path.join(@raw_dir, "**/*.jsonl"))
    File.rm_rf!(@out_dir)
    File.mkdir_p!(@out_dir)

    leaks =
      Enum.flat_map(files, fn file ->
        text = file |> File.read!() |> slim() |> scrub(terms)
        name = file |> Path.relative_to(@raw_dir) |> replace_uuids()
        out = Path.join(@out_dir, name)
        File.mkdir_p!(Path.dirname(out))
        File.write!(out, text)
        Enum.map(leaks(text, terms), &{name, &1})
      end)

    IO.puts("Scrubbed #{length(files)} transcript(s) into #{@out_dir}.")
    report(leaks)
  end

  defp slim(text) do
    text
    |> String.split("\n", trim: true)
    |> Enum.flat_map(&slim_line/1)
    |> Enum.map_join(&(&1 <> "\n"))
  end

  defp slim_line(line) do
    case JSON.decode(line) do
      {:ok, %{} = entry} ->
        if dropped?(entry),
          do: [],
          else: [entry |> Map.drop(@dropped_fields) |> drop_signatures() |> JSON.encode!()]

      _other ->
        [line]
    end
  end

  defp dropped?(%{"type" => type}) when type in @dropped_types, do: true

  defp dropped?(%{"type" => "attachment", "attachment" => %{"type" => kind}}),
    do: kind in @dropped_attachments

  defp dropped?(_entry), do: false

  defp drop_signatures(%{"message" => %{"content" => [_ | _] = content} = message} = entry) do
    %{entry | "message" => %{message | "content" => Enum.map(content, &drop_signature/1)}}
  end

  defp drop_signatures(entry), do: entry

  defp drop_signature(%{"type" => "thinking"} = item), do: Map.delete(item, "signature")
  defp drop_signature(item), do: item

  defp scrub(text, terms) do
    text =
      text
      |> String.replace(@image, "\\1[image dropped]\"")
      |> String.replace(@payload, "\\1[image dropped]\"")
      |> String.replace(@home, "/\\1/user")
      |> replace_emails()

    text = Enum.reduce(@keys, text, &String.replace(&2, &1, "[key]"))
    text = Enum.reduce(terms, text, &String.replace(&2, &1, "[redacted]"))
    replace_uuids(text)
  end

  defp replace_emails(text) do
    Regex.replace(@email, text, fn address, ending ->
      if keep_email?(address, ending), do: address, else: "[email]"
    end)
  end

  defp keep_email?(address, ending) do
    Regex.match?(@kept_emails, address) or String.downcase(ending) in @file_endings
  end

  # A hash keeps placeholders the same on every run, so re-scrubbing does not rewrite old logs.
  defp replace_uuids(text), do: Regex.replace(@uuid, text, &placeholder/1)

  defp placeholder(uuid) do
    hash = :sha256 |> :crypto.hash(uuid) |> Base.encode16(case: :lower)
    "id-" <> binary_part(hash, 0, 10)
  end

  defp leaks(text, terms) do
    patterns = [
      {"home path", @home},
      {"embedded file", @payload} | Enum.map(@keys, &{"key pattern", &1})
    ]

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
