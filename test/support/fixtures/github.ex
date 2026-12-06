defmodule Switchback.GitHubFixtures do
  @moduledoc "Invented GitHub API data and a Req.Test router. No real accounts."

  @user "octo-test"

  def username, do: @user

  def user, do: %{"login" => @user, "created_at" => "2019-03-01T10:00:00Z"}

  def repo(name, attrs \\ %{}) do
    Map.merge(
      %{
        "name" => name,
        "language" => "JavaScript",
        "topics" => [],
        "description" => "Demo repo #{name}",
        "fork" => false,
        "archived" => false,
        "size" => 120,
        "created_at" => "2020-01-01T00:00:00Z",
        "pushed_at" => "2026-11-20T00:00:00Z",
        "default_branch" => "main"
      },
      attrs
    )
  end

  def repos do
    [repo("alpha-api"), repo("beta-ui"), repo("gamma-fork", %{"fork" => true})]
  end

  def tree(paths), do: %{"tree" => Enum.map(paths, &%{"path" => &1, "type" => "blob"})}

  def package_json do
    Jason.encode!(%{"dependencies" => %{"react" => "^19.0.0"}})
  end

  @doc """
  Installs a Req.Test stub for `Switchback.GitHub`. Every request notifies the caller with
  `{:hit, host, path}`. Options: `:repos`, `:user`, `:tree` (fun of conn and repo name),
  `:manifest` (binary), `:hold` (the account request sends `{:held, pid}` and waits for
  `:release`, so the import is known to be running), `:viewer` (what `GET /user` returns;
  401 without it), `:own_repos` (what `GET /user/repos` returns). Every request also
  sends `{:query, path, query_string}` and `{:headers, host, path, authorization, accept}`,
  each header as the list `Plug.Conn.get_req_header/2` returns.
  """
  def stub(opts \\ []) do
    parent = self()

    Req.Test.stub(Switchback.GitHub, fn conn ->
      send(parent, {:hit, conn.host, conn.request_path})
      send(parent, {:query, conn.request_path, conn.query_string})

      send(
        parent,
        {:headers, conn.host, conn.request_path, Plug.Conn.get_req_header(conn, "authorization"),
         Plug.Conn.get_req_header(conn, "accept")}
      )

      if opts[:hold] && conn.path_info == ["users", @user], do: hold(parent)
      route(conn, conn.host, conn.path_info, opts)
    end)
  end

  defp hold(parent) do
    send(parent, {:held, self()})

    receive do
      :release -> :ok
    end
  end

  defp route(conn, "raw.githubusercontent.com", [_owner, _repo, _branch, _file], opts) do
    Plug.Conn.send_resp(conn, 200, Keyword.get(opts, :manifest, package_json()))
  end

  defp route(conn, _api, ["user"], opts) do
    case Keyword.get(opts, :viewer) do
      nil ->
        conn
        |> Plug.Conn.put_status(401)
        |> Req.Test.json(%{"message" => "Requires authentication"})

      viewer ->
        Req.Test.json(conn, viewer)
    end
  end

  defp route(conn, _api, ["user", "repos"], opts),
    do: Req.Test.json(conn, Keyword.get(opts, :own_repos, repos()))

  defp route(conn, _api, ["repos", @user, _repo, "contents", _file], opts),
    do: Plug.Conn.send_resp(conn, 200, Keyword.get(opts, :manifest, package_json()))

  defp route(conn, _api, ["users", @user], opts),
    do: Req.Test.json(conn, Keyword.get(opts, :user, user()))

  defp route(conn, _api, ["users", @user, "repos"], opts),
    do: Req.Test.json(conn, Keyword.get(opts, :repos, repos()))

  defp route(conn, _api, ["users", _other], _opts),
    do: conn |> Plug.Conn.put_status(404) |> Req.Test.json(%{"message" => "Not Found"})

  defp route(conn, _api, ["repos", @user, name, "git", "trees", _branch], opts) do
    case Keyword.get(opts, :tree) do
      nil -> Req.Test.json(conn, tree(["package.json", "src/app.js"]))
      fun -> fun.(conn, name)
    end
  end
end
