defmodule Switchback.GitHubTest do
  use Switchback.DataCase, async: false

  import ExUnit.CaptureLog

  alias Switchback.GitHub
  alias Switchback.GitHub.CacheEntry
  alias Switchback.GitHubFixtures, as: Fx
  alias Switchback.Intake.Signals

  @user Fx.username()
  @token "test-token-not-real"

  defp put_config(changes) do
    config = Application.get_env(:switchback, GitHub)
    on_exit(fn -> Application.put_env(:switchback, GitHub, config) end)

    Application.put_env(
      :switchback,
      GitHub,
      config |> Keyword.delete(:read_own_private) |> Keyword.merge(changes)
    )
  end

  defp own_repos, do: [Fx.repo("alpha-api"), Fx.repo("hidden-svc", %{"private" => true})]

  defp drain_hits(acc \\ []) do
    receive do
      {:hit, host, path} -> drain_hits([{host, path} | acc])
    after
      0 -> Enum.reverse(acc)
    end
  end

  defp raw_headers(acc \\ []) do
    receive do
      {:headers, "raw.githubusercontent.com", _path, auth, _accept} -> raw_headers([auth | acc])
    after
      0 -> acc
    end
  end

  defp by_name(result, name), do: Enum.find(result.repos, &(&1["name"] == name))

  describe "import" do
    test "reads the account, repos, trees and manifests into Signals-ready repos" do
      Fx.stub()

      assert {:ok, result} = GitHub.fetch(@user)
      assert result.cached? == false
      assert result.skipped == []
      assert result.account["created_at"] == "2019-03-01T10:00:00Z"
      assert length(result.repos) == 3

      alpha = by_name(result, "alpha-api")
      assert "src/app.js" in alpha["files"]
      assert %{"package.json" => _} = alpha["manifests"]
      refute Map.has_key?(by_name(result, "gamma-fork"), "files")

      assert Signals.collect(result.repos)["React.js"].repos == 2
    end

    test "scans at most the 10 most recently pushed non-fork repos" do
      names = for n <- 1..14, do: "repo-#{n}"
      Fx.stub(repos: Enum.map(names, &Fx.repo/1))

      assert {:ok, result} = GitHub.fetch(@user)
      scanned = Enum.count(result.repos, &Map.has_key?(&1, "files"))
      assert scanned == 10
      assert length(result.repos) == 14
    end

    test "bounds repo count, tree entries and manifest bytes" do
      many = for n <- 1..130, do: Fx.repo("repo-#{n}")
      big_tree = for n <- 1..5_200, do: "dir/file-#{n}.txt"

      Fx.stub(
        repos: many,
        tree: fn conn, _name -> Req.Test.json(conn, Fx.tree(["package.json" | big_tree])) end,
        manifest: String.duplicate("x", 250_000)
      )

      assert {:ok, result} = GitHub.fetch(@user)
      assert length(result.repos) == 100
      first = hd(result.repos)
      assert length(first["files"]) == 5_000
      assert first["manifests"] == %{}
    end

    test "sends the optional token to the API host only" do
      put_config(token: @token)
      parent = self()

      Req.Test.stub(Switchback.GitHub, fn conn ->
        send(parent, {:auth, conn.host, Plug.Conn.get_req_header(conn, "authorization")})
        send(parent, {:agent, Plug.Conn.get_req_header(conn, "user-agent")})

        case conn.path_info do
          ["users", @user] -> Req.Test.json(conn, Fx.user())
          ["users", @user, "repos"] -> Req.Test.json(conn, [Fx.repo("alpha-api")])
          ["repos" | _] -> Req.Test.json(conn, Fx.tree(["package.json"]))
          _ -> Plug.Conn.send_resp(conn, 200, Fx.package_json())
        end
      end)

      assert {:ok, _} = GitHub.fetch(@user)
      assert_received {:auth, "api.github.com", ["Bearer " <> @token]}
      assert_received {:auth, "raw.githubusercontent.com", []}
      assert_received {:agent, [agent]}
      assert agent != ""
    end

    test "rejects a username that is not a GitHub login before any request" do
      Fx.stub()

      for bad <- [
            "",
            "a b",
            "../etc",
            "-lead",
            "trail-",
            "dou--ble",
            String.duplicate("a", 40),
            "x/y",
            nil,
            5
          ] do
        assert {:error, :invalid_username} = GitHub.fetch(bad)
      end

      assert drain_hits() == []
    end
  end

  describe "private repos" do
    test "with the opt-in off, the token owner's own import stays public and never asks who it is" do
      put_config(token: @token)
      Fx.stub(viewer: %{"login" => @user}, own_repos: own_repos())

      assert {:ok, result} = GitHub.fetch(@user)
      hits = drain_hits()
      assert {"api.github.com", "/users/#{@user}/repos"} in hits
      refute {"api.github.com", "/user"} in hits
      refute {"api.github.com", "/user/repos"} in hits
      refute by_name(result, "hidden-svc")

      assert_received {:headers, "api.github.com", "/users/#{@user}/repos", ["Bearer " <> @token],
                       _}
    end

    test "a token for the imported account lists its own repos, and a private one is evidence" do
      put_config(token: @token, read_own_private: true)
      Fx.stub(viewer: %{"login" => String.upcase(@user)}, own_repos: own_repos())

      assert {:ok, result} = GitHub.fetch(@user)
      hits = drain_hits()
      assert {"api.github.com", "/user/repos"} in hits
      refute {"api.github.com", "/users/#{@user}/repos"} in hits

      refute Enum.any?(hits, fn {host, path} ->
               host == "raw.githubusercontent.com" and path =~ "hidden-svc"
             end)

      assert_received {:query, "/user/repos", query}

      assert %{"affiliation" => "owner", "visibility" => "all", "per_page" => "100"} =
               URI.decode_query(query)

      hidden = by_name(result, "hidden-svc")
      assert hidden["private"] == true
      assert %{"package.json" => _} = hidden["manifests"]

      assert_received {:headers, "api.github.com",
                       "/repos/#{@user}/hidden-svc/contents/package.json", ["Bearer " <> @token],
                       ["application/vnd.github.raw+json"]}

      raw_auth = raw_headers()
      assert raw_auth != []
      assert Enum.all?(raw_auth, &(&1 == []))
      assert Signals.collect(result.repos)["React.js"].repos == 2
    end

    test "a token for another account keeps the public listing" do
      put_config(token: @token, read_own_private: true)
      Fx.stub(viewer: %{"login" => "someone-else"}, own_repos: own_repos())

      assert {:ok, result} = GitHub.fetch(@user)
      hits = drain_hits()
      assert {"api.github.com", "/users/#{@user}/repos"} in hits
      refute {"api.github.com", "/user/repos"} in hits
      refute by_name(result, "hidden-svc")
    end

    test "a token GitHub refuses falls back to the public listing and says so without the token" do
      put_config(token: @token, read_own_private: true)
      Fx.stub(own_repos: own_repos())

      {{:ok, result}, log} = with_log(fn -> GitHub.fetch(@user) end)
      hits = drain_hits()
      assert {"api.github.com", "/users/#{@user}/repos"} in hits
      refute by_name(result, "hidden-svc")
      assert log =~ "GitHub token check failed"
      refute log =~ @token
    end

    test "without a token the import keeps the public listing and never asks who it is" do
      Fx.stub(viewer: %{"login" => @user}, own_repos: own_repos())

      assert {:ok, result} = GitHub.fetch(@user)
      hits = drain_hits()
      assert {"api.github.com", "/users/#{@user}/repos"} in hits
      refute {"api.github.com", "/user"} in hits
      refute {"api.github.com", "/user/repos"} in hits
      refute by_name(result, "hidden-svc")
    end
  end

  describe "cache" do
    test "an own import skips the cache both ways, so no public import sees a private repo" do
      Fx.stub(viewer: %{"login" => @user}, own_repos: own_repos())
      assert {:ok, _public} = GitHub.fetch(@user)

      put_config(token: @token, read_own_private: true)
      assert {:ok, own} = GitHub.fetch(@user)
      assert own.cached? == false
      assert by_name(own, "hidden-svc")

      Application.put_env(
        :switchback,
        GitHub,
        Keyword.delete(Application.get_env(:switchback, GitHub), :token)
      )

      assert {:ok, public} = GitHub.fetch(@user)
      assert public.cached? == true
      refute by_name(public, "hidden-svc")

      stored = Repo.all(CacheEntry) |> Enum.map(& &1.payload) |> Jason.encode!()
      refute stored =~ "hidden-svc"
      refute stored =~ @token
    end

    test "a second import of the same username within an hour makes no HTTP call" do
      Fx.stub()

      assert {:ok, first} = GitHub.fetch(@user)
      assert drain_hits() != []

      assert {:ok, second} = GitHub.fetch(String.upcase(@user))
      assert drain_hits() == []
      assert second.cached? == true
      assert Signals.collect(second.repos) == Signals.collect(first.repos)
      assert second.skipped == []
    end

    test "the stored payload keeps the skills a scan found, not the files or manifests" do
      Fx.stub(manifest: String.duplicate("x", 150_000))
      assert {:ok, first} = GitHub.fetch(@user)

      payload = Repo.one!(CacheEntry).payload
      stored = Enum.filter(payload["repos"], &Map.has_key?(&1, "skills"))

      assert stored != []

      refute Enum.any?(
               payload["repos"],
               &(Map.has_key?(&1, "files") or Map.has_key?(&1, "manifests"))
             )

      assert byte_size(Jason.encode!(payload)) < 20_000
      assert "Node.js" in Enum.flat_map(stored, & &1["skills"])
      assert {:ok, second} = GitHub.fetch(@user)
      assert Signals.collect(second.repos) == Signals.collect(first.repos)
    end

    test "storing a fresh import purges entries past the hour" do
      old = DateTime.add(DateTime.utc_now(), -7_200, :second) |> DateTime.truncate(:second)
      Repo.insert!(%CacheEntry{username: "long-gone", payload: %{}, fetched_at: old})

      Fx.stub()
      assert {:ok, _} = GitHub.fetch(@user)

      assert Repo.all(CacheEntry) |> Enum.map(& &1.username) == [@user]
    end

    test "an entry older than an hour is fetched again" do
      Fx.stub()
      assert {:ok, _} = GitHub.fetch(@user)
      drain_hits()

      old = DateTime.add(DateTime.utc_now(), -3_700, :second)
      Repo.update_all(CacheEntry, set: [fetched_at: DateTime.truncate(old, :second)])

      assert {:ok, %{cached?: false}} = GitHub.fetch(@user)
      assert drain_hits() != []
      assert Repo.aggregate(CacheEntry, :count) == 1
    end

    test "failures and partial imports are not cached" do
      Fx.stub(tree: fn _conn, "alpha-api" -> raise "boom" end)

      capture_log(fn -> assert {:ok, %{skipped: [_ | _]}} = GitHub.fetch(@user) end)
      assert Repo.aggregate(CacheEntry, :count) == 0
    end
  end

  describe "failure table" do
    test "failure row 13: GitHub unreachable gives an error and no crash" do
      Req.Test.stub(Switchback.GitHub, &Req.Test.transport_error(&1, :econnrefused))
      assert {:error, :unreachable} = GitHub.fetch(@user)
    end

    test "failure row 13: an unknown user is reported as not found" do
      Fx.stub()
      assert {:error, :not_found} = GitHub.fetch("nobody-here")
    end

    test "failure row 13: rate limited carries the reset time" do
      Req.Test.stub(Switchback.GitHub, fn conn ->
        conn
        |> Plug.Conn.put_resp_header("x-ratelimit-remaining", "0")
        |> Plug.Conn.put_resp_header("x-ratelimit-reset", "1800000000")
        |> Plug.Conn.put_status(403)
        |> Req.Test.json(%{"message" => "API rate limit exceeded"})
      end)

      assert {:error, {:rate_limited, reset}} = GitHub.fetch(@user)
      assert reset == DateTime.from_unix!(1_800_000_000)
    end

    test "failure row 14: a repo that crashes is skipped and the rest import" do
      Fx.stub(
        tree: fn
          _conn, "alpha-api" -> raise "synthetic crash"
          conn, _name -> Req.Test.json(conn, Fx.tree(["package.json"]))
        end
      )

      log =
        capture_log(fn ->
          assert {:ok, result} = GitHub.fetch(@user)
          assert [%{name: "alpha-api", reason: :crashed}] = result.skipped
          assert Map.has_key?(by_name(result, "beta-ui"), "files")
          refute Map.has_key?(by_name(result, "alpha-api"), "files")
        end)

      assert log =~ "synthetic crash"
    end

    test "failure row 14: a repo that times out is skipped and the rest import" do
      Fx.stub(
        tree: fn
          _conn, "beta-ui" ->
            receive do
              :never -> :ok
            end

          conn, _name ->
            Req.Test.json(conn, Fx.tree(["package.json"]))
        end
      )

      assert {:ok, result} = GitHub.fetch(@user, timeout: 200)
      assert [%{name: "beta-ui", reason: :timeout}] = result.skipped
      assert Map.has_key?(by_name(result, "alpha-api"), "files")
    end

    test "progress is reported once per scanned repo, so the bar can count them" do
      Fx.stub()
      parent = self()
      assert {:ok, _} = GitHub.fetch(@user, on_repo: &send(parent, {:repo, &1}))

      assert_received {:repo, %{name: "alpha-api", status: :ok}}
      assert_received {:repo, %{name: "beta-ui", status: :ok}}
      refute_received {:repo, _}
    end
  end
end
