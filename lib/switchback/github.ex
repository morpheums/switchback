defmodule Switchback.GitHub do
  @moduledoc """
  The GitHub boundary for intake: reads a public account over Req and returns repo maps that
  `Switchback.Intake.Signals` takes as they are.

  Everything GitHub sends is untrusted: sizes are capped, names are validated before they reach
  a URL, and nothing becomes an atom. Per-repo reads run under `Switchback.TaskSupervisor`, so
  a crash or a hang skips that repo and the import carries on. Complete imports are cached per
  username for an hour (design 5.2, 6.2).
  """

  import Ecto.Query

  alias Switchback.GitHub.CacheEntry
  alias Switchback.Repo

  @api "https://api.github.com"
  @raw "https://raw.githubusercontent.com"
  @user_agent "switchback-intake"
  @cache_ttl_seconds 3_600
  @max_repos 100
  @scan_repos 10
  @max_tree_entries 5_000
  @max_manifest_bytes 200_000
  @max_json_bytes 2_000_000
  @max_text 300
  @manifest_names ~w(package.json composer.json mix.exs requirements.txt pyproject.toml go.mod pom.xml)
  @repo_fields ~w(name language topics description fork archived size created_at pushed_at default_branch)

  @username_format ~r/\A[a-z\d](?:[a-z\d]|-(?=[a-z\d])){0,38}\z/i
  @repo_name_format ~r/\A[\w.-]{1,100}\z/

  @type skip_reason ::
          :timeout | :crashed | :not_found | :rate_limited | :too_large | :unreachable

  @type error ::
          :invalid_username
          | :not_found
          | :unreachable
          | {:rate_limited, DateTime.t() | nil}

  @type result :: %{
          account: map(),
          repos: [map()],
          skipped: [%{name: String.t(), reason: skip_reason()}],
          cached?: boolean()
        }

  @doc """
  Imports a public account.

  Each repo map is the trimmed GitHub JSON; the ones scanned also carry `"files"` and
  `"manifests"`. A skipped repo keeps its metadata and is listed in `:skipped`.

  Options: `:on_repo` (called in the caller with `%{name:, status: :ok | {:skipped, reason}}`
  per scanned repo), `:timeout` per repo in ms, `:max_concurrency`.
  """
  @spec fetch(term(), keyword()) :: {:ok, result()} | {:error, error()}
  def fetch(username, opts \\ []) do
    with {:ok, name} <- validate_username(username) do
      case cached(name) do
        nil -> import_live(name, opts)
        payload -> {:ok, build(payload, [], true)}
      end
    end
  end

  @doc "True when `name` has the shape of a GitHub username; nothing is fetched."
  @spec valid_username?(term()) :: boolean()
  def valid_username?(name), do: match?({:ok, _}, validate_username(name))

  defp validate_username(name) when is_binary(name) do
    if Regex.match?(@username_format, name),
      do: {:ok, String.downcase(name)},
      else: {:error, :invalid_username}
  end

  defp validate_username(_), do: {:error, :invalid_username}

  defp cached(name) do
    cutoff = DateTime.add(DateTime.utc_now(), -@cache_ttl_seconds, :second)

    Repo.one(
      from c in CacheEntry,
        where: c.username == ^name and c.fetched_at > ^cutoff,
        select: c.payload
    )
  end

  defp store(name, payload) do
    entry = %CacheEntry{
      username: name,
      payload: payload,
      fetched_at: DateTime.truncate(DateTime.utc_now(), :second)
    }

    Repo.insert(entry,
      on_conflict: {:replace, [:payload, :fetched_at]},
      conflict_target: :username
    )
  end

  defp build(payload, skipped, cached?) do
    %{
      account: payload["account"],
      repos: payload["repos"],
      skipped: skipped,
      cached?: cached?
    }
  end

  defp import_live(name, opts) do
    with {:ok, user} <- get_json(:user, @api <> "/users/#{name}", :api),
         {:ok, listed} <-
           get_json(:repos, @api <> "/users/#{name}/repos?per_page=100&sort=pushed", :api),
         true <- (is_map(user) and is_list(listed)) || {:error, :unreachable} do
      repos = listed |> Enum.take(@max_repos) |> Enum.filter(&is_map/1) |> Enum.map(&trim/1)
      {repos, skipped} = scan(name, repos, opts)
      payload = %{"account" => Map.take(user, ["created_at"]), "repos" => repos}
      if skipped == [], do: store(name, payload)
      {:ok, build(payload, skipped, false)}
    end
  end

  defp trim(repo) do
    repo
    |> Map.take(@repo_fields)
    |> Map.update("description", nil, &truncate/1)
  end

  defp truncate(text) when is_binary(text), do: String.slice(text, 0, @max_text)
  defp truncate(_), do: nil

  defp scan(name, repos, opts) do
    targets =
      repos
      |> Enum.filter(&(&1["fork"] != true and valid_repo_name?(&1["name"])))
      |> Enum.take(@scan_repos)

    on_repo = Keyword.get(opts, :on_repo, fn _ -> :ok end)

    results =
      Switchback.TaskSupervisor
      |> Task.Supervisor.async_stream_nolink(targets, &scan_repo(name, &1),
        max_concurrency: Keyword.get(opts, :max_concurrency, 4),
        timeout: Keyword.get(opts, :timeout, 15_000),
        on_timeout: :kill_task,
        ordered: true
      )
      |> then(&Stream.zip(targets, &1))
      |> Enum.map(fn {repo, outcome} ->
        outcome = classify(outcome)
        on_repo.(report(repo["name"], outcome))
        {repo["name"], outcome}
      end)

    scanned = for {n, {:ok, extra}} <- results, into: %{}, do: {n, extra}
    skipped = for {n, {:skipped, reason}} <- results, do: %{name: n, reason: reason}

    merged = Enum.map(repos, &Map.merge(&1, Map.get(scanned, &1["name"], %{})))
    {merged, skipped}
  end

  defp classify({:ok, {:ok, extra}}), do: {:ok, extra}
  defp classify({:ok, {:error, reason}}), do: {:skipped, reason}
  defp classify({:exit, :timeout}), do: {:skipped, :timeout}
  defp classify({:exit, _}), do: {:skipped, :crashed}

  defp report(name, {:ok, _}), do: %{name: name, status: :ok}
  defp report(name, {:skipped, reason}), do: %{name: name, status: {:skipped, reason}}

  defp valid_repo_name?(name) when is_binary(name),
    do: Regex.match?(@repo_name_format, name) and name not in [".", ".."]

  defp valid_repo_name?(_), do: false

  defp scan_repo(owner, repo) do
    branch = branch(repo["default_branch"])

    url =
      "#{@api}/repos/#{owner}/#{repo["name"]}/git/trees/#{URI.encode_www_form(branch)}?recursive=1"

    case get_json(:tree, url, :api) do
      {:ok, %{"tree" => tree}} when is_list(tree) ->
        files = files(tree)
        {:ok, %{"files" => files, "manifests" => manifests(owner, repo["name"], branch, files)}}

      {:ok, _} ->
        {:error, :unreachable}

      {:error, {:rate_limited, _}} ->
        {:error, :rate_limited}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp branch(name) when is_binary(name) and byte_size(name) in 1..200 do
    if ".." in String.split(name, "/"), do: "HEAD", else: name
  end

  defp branch(_), do: "HEAD"

  defp files(tree) do
    tree
    |> Stream.filter(&(is_map(&1) and &1["type"] == "blob" and is_binary(&1["path"])))
    |> Stream.map(& &1["path"])
    |> Enum.take(@max_tree_entries)
  end

  defp manifests(owner, repo, branch, files) do
    path = branch |> String.split("/") |> Enum.map_join("/", &URI.encode_www_form/1)

    for file <- @manifest_names, file in files, reduce: %{} do
      acc ->
        case get_raw("#{@raw}/#{owner}/#{repo}/#{path}/#{file}") do
          {:ok, body} -> Map.put(acc, file, body)
          {:error, _} -> acc
        end
    end
  end

  defp get_json(kind, url, host) do
    with {:ok, body} <- request(kind, url, host, @max_json_bytes),
         {:ok, json} <- Jason.decode(body) do
      {:ok, json}
    else
      {:error, %Jason.DecodeError{}} -> {:error, :unreachable}
      {:error, reason} -> {:error, reason}
    end
  end

  defp get_raw(url), do: request(:manifest, url, :raw, @max_manifest_bytes)

  defp request(kind, url, host, limit) do
    :telemetry.span([:switchback, :github, :request], %{kind: kind}, fn ->
      result = do_request(url, host, limit)
      {result, %{kind: kind, outcome: outcome(result)}}
    end)
  end

  defp outcome({:ok, _}), do: :ok
  defp outcome({:error, {tag, _}}), do: tag
  defp outcome({:error, tag}), do: tag

  defp do_request(url, host, limit) do
    case Req.get(client(host), url: url, into: capped(limit)) do
      {:ok, %Req.Response{private: %{too_large: true}}} -> {:error, :too_large}
      {:ok, %Req.Response{status: 200, body: body}} -> {:ok, body}
      {:ok, %Req.Response{status: 404}} -> {:error, :not_found}
      {:ok, %Req.Response{status: status} = resp} when status in [403, 429] -> rate_limit(resp)
      {:ok, %Req.Response{}} -> {:error, :unreachable}
      {:error, _exception} -> {:error, :unreachable}
    end
  end

  defp rate_limit(resp) do
    remaining = Req.Response.get_header(resp, "x-ratelimit-remaining")

    if resp.status == 429 or remaining == ["0"] do
      {:error, {:rate_limited, reset_time(Req.Response.get_header(resp, "x-ratelimit-reset"))}}
    else
      {:error, :unreachable}
    end
  end

  defp reset_time([value | _]) do
    case Integer.parse(value) do
      {seconds, ""} when seconds > 0 -> DateTime.from_unix!(seconds)
      _ -> nil
    end
  end

  defp reset_time(_), do: nil

  defp capped(limit) do
    fn {:data, data}, {req, resp} ->
      body = if is_binary(resp.body), do: resp.body, else: ""

      if byte_size(body) + byte_size(data) > limit do
        {:halt, {req, Req.Response.put_private(resp, :too_large, true)}}
      else
        {:cont, {req, %{resp | body: body <> data}}}
      end
    end
  end

  defp client(host) do
    config = Application.get_env(:switchback, __MODULE__, [])

    base = [
      headers: [{"user-agent", @user_agent}, {"accept", "application/vnd.github+json"}],
      decode_body: false,
      receive_timeout: 10_000,
      max_redirects: 2,
      retry: :transient,
      max_retries: 1
    ]

    base
    |> Keyword.merge(Keyword.get(config, :req_options, []))
    |> Req.new()
    |> authorize(host, Keyword.get(config, :token))
  end

  defp authorize(req, :api, token) when is_binary(token) and token != "",
    do: Req.Request.put_header(req, "authorization", "Bearer " <> token)

  defp authorize(req, _host, _token), do: req
end
