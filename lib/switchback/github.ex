defmodule Switchback.GitHub do
  @moduledoc """
  The GitHub boundary for intake: reads an account over Req and returns repo maps that
  `Switchback.Intake.Signals` takes as they are. Public repos only, unless the operator sets
  `read_own_private` and the configured token belongs to the account being imported: then its
  own private repos are read too.

  Everything GitHub sends is untrusted: sizes are capped, names are validated before they reach
  a URL, and nothing becomes an atom. Per-repo reads run under `Switchback.TaskSupervisor`, so
  a crash or a hang skips that repo and the import carries on. Complete public imports are
  cached per username for an hour (design 5.2, 6.2); an import with private repos never touches
  the cache, so no other import can be served them.
  """

  require Logger

  alias Switchback.GitHubCache
  alias Switchback.Intake.Signals

  @api "https://api.github.com"
  @raw "https://raw.githubusercontent.com"
  @user_agent "switchback-intake"
  @max_repos 100
  @scan_repos 10
  @max_tree_entries 5_000
  @max_manifest_bytes 200_000
  @max_json_bytes 2_000_000
  @max_text 300
  @manifest_names ~w(package.json composer.json mix.exs requirements.txt pyproject.toml go.mod pom.xml)
  @repo_fields ~w(name private language topics description fork archived size created_at pushed_at default_branch)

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
  Imports an account: its public repos, or all the repos it owns when `read_own_private` is set
  and the token is its own.

  Each repo map is the trimmed GitHub JSON; the ones scanned also carry `"files"` and
  `"manifests"`. A skipped repo keeps its metadata and is listed in `:skipped`.

  Options: `:on_repo` (called in the caller with `%{name:, status: :ok | {:skipped, reason}}`
  per scanned repo), `:timeout` per repo in ms, `:max_concurrency`.
  """
  @spec fetch(term(), keyword()) :: {:ok, result()} | {:error, error()}
  def fetch(username, opts \\ []) do
    with {:ok, name} <- validate_username(username) do
      if own_account?(name), do: import_live(name, :own, opts), else: public(name, opts)
    end
  end

  defp public(name, opts) do
    case GitHubCache.get(name) do
      nil -> import_live(name, :public, opts)
      payload -> {:ok, build(payload, [], true)}
    end
  end

  defp own_account?(name) do
    config = config()

    case config[:token] do
      token when is_binary(token) and token != "" ->
        config[:read_own_private] == true and token_owner?(name)

      _ ->
        false
    end
  end

  defp token_owner?(name) do
    case get_json(:viewer, @api <> "/user", :api) do
      {:ok, %{"login" => login}} when is_binary(login) ->
        String.downcase(login) == name

      {:ok, _} ->
        false

      {:error, _} = error ->
        Logger.warning(
          "GitHub token check failed (#{outcome(error)}); importing public repos only"
        )

        false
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

  defp cache(name, repos, user) do
    stored = Enum.map(repos, &reduce/1)

    case GitHubCache.put(name, %{"account" => Map.take(user, ["created_at"]), "repos" => stored}) do
      :ok -> :ok
      {:error, reason} -> Logger.warning("GitHub cache write failed: #{inspect(reason)}")
    end
  end

  defp reduce(%{"files" => _} = repo) do
    repo |> Map.drop(["files", "manifests"]) |> Map.put("skills", skills(repo))
  end

  defp reduce(repo), do: repo

  defp skills(repo), do: repo |> Signals.for_repo() |> Enum.map(& &1.skill)

  @doc "True when the repo was scanned, whether it is fresh or read back from the cache."
  @spec scanned?(term()) :: boolean()
  def scanned?(%{"files" => _}), do: true
  def scanned?(%{"skills" => skills}) when is_list(skills), do: true
  def scanned?(_), do: false

  defp build(payload, skipped, cached?) do
    %{
      account: payload["account"],
      repos: payload["repos"],
      skipped: skipped,
      cached?: cached?
    }
  end

  defp import_live(name, listing, opts) do
    with {:ok, user} <- get_json(:user, @api <> "/users/#{name}", :api),
         {:ok, listed} <- get_json(:repos, listing_url(listing, name), :api),
         :ok <- shapes(user, listed) do
      repos = listed |> Enum.take(@max_repos) |> Enum.filter(&is_map/1) |> Enum.map(&trim/1)
      notify = Keyword.get(opts, :on_total, fn _ -> :ok end)
      notify.(length(scan_targets(repos)))
      {repos, skipped} = scan(name, repos, opts)
      if skipped == [] and listing == :public, do: cache(name, repos, user)

      payload = %{"account" => Map.take(user, ["created_at"]), "repos" => repos}
      {:ok, build(payload, skipped, false)}
    end
  end

  defp listing_url(:public, name), do: @api <> "/users/#{name}/repos?per_page=100&sort=pushed"

  defp listing_url(:own, _name),
    do: @api <> "/user/repos?affiliation=owner&visibility=all&sort=pushed&per_page=100"

  defp shapes(user, listed) when is_map(user) and is_list(listed), do: :ok
  defp shapes(_user, _listed), do: {:error, :unreachable}

  defp scan_targets(repos) do
    repos
    |> Enum.filter(&(&1["fork"] != true and valid_repo_name?(&1["name"])))
    |> Enum.take(@scan_repos)
  end

  defp trim(repo) do
    repo
    |> Map.take(@repo_fields)
    |> Map.update("description", nil, &truncate/1)
  end

  defp truncate(text) when is_binary(text), do: String.slice(text, 0, @max_text)
  defp truncate(_), do: nil

  defp scan(name, repos, opts) do
    targets = scan_targets(repos)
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
        {:ok, %{"files" => files, "manifests" => manifests(owner, repo, branch, files)}}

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
    for file <- @manifest_names, file in files, reduce: %{} do
      acc ->
        case get_manifest(owner, repo, branch, file) do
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

  # The raw host never gets the token, so a private repo's files come through the contents API.
  defp get_manifest(owner, %{"private" => true, "name" => repo}, branch, file) do
    url = "#{@api}/repos/#{owner}/#{repo}/contents/#{file}?ref=#{URI.encode_www_form(branch)}"
    request(:manifest, url, :contents, @max_manifest_bytes)
  end

  defp get_manifest(owner, %{"name" => repo}, branch, file) do
    path = branch |> String.split("/") |> Enum.map_join("/", &URI.encode_www_form/1)
    request(:manifest, "#{@raw}/#{owner}/#{repo}/#{path}/#{file}", :raw, @max_manifest_bytes)
  end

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

  defp config, do: Application.get_env(:switchback, __MODULE__, [])

  defp client(host) do
    config = config()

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
    |> accept(host)
    |> authorize(host, Keyword.get(config, :token))
  end

  defp accept(req, :contents),
    do: Req.Request.put_header(req, "accept", "application/vnd.github.raw+json")

  defp accept(req, _host), do: req

  defp authorize(req, host, token)
       when host in [:api, :contents] and is_binary(token) and token != "",
       do: Req.Request.put_header(req, "authorization", "Bearer " <> token)

  defp authorize(req, _host, _token), do: req
end
