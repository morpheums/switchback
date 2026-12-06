defmodule Switchback.Intake.Signals do
  @moduledoc """
  Turns a repo's metadata, file list and manifest contents into skill signals through the
  authored table in `priv/data/github_signals.json`.

  Pure: no Repo and no HTTP. Every input is untrusted: strings are length-bounded, lists are
  capped, and a skill name only ever comes from the table, so nothing from GitHub becomes an atom.
  """

  @path Path.expand("../../../priv/data/github_signals.json", __DIR__)
  @external_resource @path
  @table @path |> File.read!() |> Jason.decode!()

  @max_files 5_000
  @max_topics 30
  @max_manifest_bytes 200_000
  @max_text 300

  @manifest_ecosystems %{
    "package.json" => :npm,
    "composer.json" => :composer,
    "mix.exs" => :hex,
    "requirements.txt" => :pypi,
    "pyproject.toml" => :pypi,
    "go.mod" => :go,
    "pom.xml" => :maven
  }

  @typedoc "One skill a repo points at, and what pointed at it."
  @type signal :: %{skill: String.t(), via: atom()}

  @typedoc "What a skill's signals add up to across repos."
  @type summary :: %{
          repos: pos_integer(),
          since: Date.t() | nil,
          last_used: Date.t() | nil,
          private?: boolean()
        }

  @doc "Every skill name the table can produce."
  @spec table_skills() :: [String.t()]
  def table_skills do
    @table
    |> Map.values()
    |> Enum.flat_map(fn
      m when is_map(m) ->
        m |> Map.values() |> Enum.flat_map(&List.wrap/1) |> Enum.flat_map(&flatten/1)
    end)
    |> Enum.uniq()
    |> Enum.sort()
  end

  defp flatten(name) when is_binary(name), do: [name]
  defp flatten(map) when is_map(map), do: Map.values(map)

  @doc """
  Skill signals for one repo, one per skill.

  The repo is a GitHub repo map (string keys) with two extra keys filled by the caller:
  `"files"` (paths) and `"manifests"` (file name to contents). A repo read back from the cache
  carries `"skills"` instead, the names an earlier scan found.
  """
  @spec for_repo(term()) :: [signal()]
  def for_repo(%{"skills" => skills}) when is_list(skills) do
    for skill <- Enum.take(skills, @max_files),
        is_binary(skill) and byte_size(skill) <= @max_text do
      %{skill: skill, via: :cached}
    end
  end

  def for_repo(repo) when is_map(repo) do
    manifests = manifests(repo["manifests"])

    ([language(repo["language"])] ++
       topics(repo["topics"]) ++
       paths(repo["files"], manifests) ++
       dependencies(manifests))
    |> Enum.reject(&is_nil/1)
    |> Enum.uniq_by(& &1.skill)
  end

  def for_repo(_), do: []

  @doc """
  Sums signals over repos, per skill: repo count, first created date, last pushed date, and
  whether any of those repos is private. Forks are skipped, because they are not the person's own work.
  """
  @spec collect([map()]) :: %{String.t() => summary()}
  def collect(repos) when is_list(repos) do
    repos
    |> Enum.filter(&own_repo?/1)
    |> Enum.flat_map(fn repo ->
      since = parse_date(repo["created_at"])
      last = parse_date(repo["pushed_at"])
      private? = repo["private"] == true
      for %{skill: skill} <- for_repo(repo), do: {skill, since, last, private?}
    end)
    |> Enum.reduce(%{}, fn {skill, since, last, private?}, acc ->
      first = %{repos: 1, since: since, last_used: last, private?: private?}

      Map.update(acc, skill, first, fn s ->
        %{
          repos: s.repos + 1,
          since: earliest(s.since, since),
          last_used: latest(s.last_used, last),
          private?: s.private? or private?
        }
      end)
    end)
  end

  def collect(_), do: %{}

  @doc "Parses an ISO 8601 timestamp or date into a `Date`, or nil."
  @spec parse_date(term()) :: Date.t() | nil
  def parse_date(value) when is_binary(value) and byte_size(value) <= 40 do
    with {:error, _} <- DateTime.from_iso8601(value),
         {:error, _} <- Date.from_iso8601(value) do
      nil
    else
      {:ok, %Date{} = date} -> date
      {:ok, %DateTime{} = dt, _offset} -> DateTime.to_date(dt)
    end
  end

  def parse_date(_), do: nil

  defp own_repo?(%{"fork" => true}), do: false
  defp own_repo?(repo), do: is_map(repo)

  defp earliest(nil, b), do: b
  defp earliest(a, nil), do: a
  defp earliest(a, b), do: Enum.min([a, b], Date)

  defp latest(nil, b), do: b
  defp latest(a, nil), do: a
  defp latest(a, b), do: Enum.max([a, b], Date)

  defp signal(nil, _via), do: nil
  defp signal(skill, via), do: %{skill: skill, via: via}

  defp language(name) when is_binary(name) and byte_size(name) <= @max_text,
    do: signal(@table["languages"][name], :language)

  defp language(_), do: nil

  defp topics(list) when is_list(list) do
    list
    |> Enum.take(@max_topics)
    |> Enum.filter(&(is_binary(&1) and byte_size(&1) <= @max_text))
    |> Enum.map(&signal(@table["topics"][String.downcase(&1)], :topic))
  end

  defp topics(_), do: []

  defp manifests(map) when is_map(map) do
    for {name, body} <- map,
        is_binary(name) and byte_size(name) <= @max_text,
        is_binary(body) and byte_size(body) <= @max_manifest_bytes,
        into: %{},
        do: {name |> Path.basename() |> String.downcase(), body}
  end

  defp manifests(_), do: %{}

  defp paths(files, manifests) do
    listed =
      if is_list(files) do
        files
        |> Enum.take(@max_files)
        |> Enum.filter(&(is_binary(&1) and byte_size(&1) <= @max_text))
        |> Enum.map(&String.downcase/1)
      else
        []
      end

    names = Map.keys(manifests)

    by_name =
      Enum.map(names ++ Enum.map(listed, &Path.basename/1), &signal(@table["files"][&1], :file))

    by_ext = Enum.map(listed, &signal(@table["extensions"][Path.extname(&1)], :extension))

    by_prefix =
      for {prefix, skill} <- @table["path_prefixes"],
          Enum.any?(listed, &prefixed?(&1, prefix)),
          do: signal(skill, :path)

    by_name ++ by_ext ++ by_prefix
  end

  defp prefixed?(path, prefix),
    do: String.starts_with?(path, prefix) or String.contains?(path, "/" <> prefix)

  defp dependencies(manifests) do
    for {name, body} <- manifests,
        ecosystem = @manifest_ecosystems[name],
        dep <- dependency_names(ecosystem, name, body),
        do: signal(@table["dependencies"][Atom.to_string(ecosystem)][dep], :dependency)
  end

  defp dependency_names(:npm, _, body),
    do: json_keys(body, ~w(dependencies devDependencies peerDependencies))

  defp dependency_names(:composer, _, body), do: json_keys(body, ~w(require require-dev))
  defp dependency_names(:hex, _, body), do: scan(~r/\{:([a-z][a-z0-9_]*)\s*,/, body)

  defp dependency_names(:maven, _, body),
    do: scan(~r/<artifactId>\s*([^<\s]+)\s*<\/artifactId>/, body)

  defp dependency_names(:go, _, body),
    do: scan(~r/^\s*(?:require\s+)?([a-z0-9.\-]+\.[a-z]+\/[^\s]+)\s+v/m, body)

  defp dependency_names(:pypi, "requirements.txt", body) do
    body
    |> String.split("\n")
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == "" or String.starts_with?(&1, ["#", "-"])))
    |> Enum.flat_map(&scan(~r/^[A-Za-z0-9_.\-]+/, &1, :first))
    |> Enum.map(&normalize_py/1)
  end

  defp dependency_names(:pypi, _, body),
    do:
      body
      |> then(&scan(~r/["']([A-Za-z][A-Za-z0-9_.\-]*)(?=[\s<>=!~;\["'])/, &1))
      |> Enum.map(&normalize_py/1)

  defp normalize_py(name), do: name |> String.downcase() |> String.replace("_", "-")

  defp scan(regex, body, capture \\ :all_but_first) do
    if String.valid?(body) do
      regex
      |> Regex.scan(body, capture: capture)
      |> Enum.map(&hd/1)
    else
      []
    end
  end

  defp json_keys(body, sections) do
    case Jason.decode(body) do
      {:ok, map} when is_map(map) -> Enum.flat_map(sections, &section_keys(map[&1]))
      _ -> []
    end
  end

  defp section_keys(deps) when is_map(deps),
    do: deps |> Map.keys() |> Enum.filter(&(byte_size(&1) <= @max_text))

  defp section_keys(_), do: []
end
