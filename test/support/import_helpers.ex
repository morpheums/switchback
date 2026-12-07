defmodule SwitchbackWeb.ImportHelpers do
  @moduledoc "Shared steps for the GitHub import tests on Start and Skill profile."

  import Phoenix.ConnTest, only: [get: 2]
  import Phoenix.LiveViewTest

  alias Switchback.Repo
  alias Switchback.Skills.Skill

  @endpoint SwitchbackWeb.Endpoint

  @doc "Makes every profile skill insert fail, as a refused SQLite write would."
  def fail_profile_writes do
    Repo.query!("""
    CREATE TRIGGER fail_profile_writes BEFORE INSERT ON profile_skills
    BEGIN SELECT RAISE(ABORT, 'synthetic write failure'); END
    """)
  end

  @doc "Inserts the catalogue skills the GitHub fixtures point at, keyed by name."
  def insert_skills do
    for {name, kind} <- [
          {"JavaScript", :language},
          {"React.js", :framework},
          {"Node.js", :framework},
          {"Elixir", :language}
        ],
        into: %{} do
      slug = name |> String.downcase() |> String.replace(".", "")
      {name, Repo.insert!(%Skill{name: name, slug: slug, kind: kind, base_hours: 10.0})}
    end
  end

  @doc "Mounts `path` and lets its LiveView use this test's GitHub stub."
  def mount_live(conn, path) do
    {:ok, view, _html} = live(conn, path)
    Req.Test.allow(Switchback.GitHub, self(), view.pid)
    view
  end

  @doc "Stubs GitHub to refuse every request as rate limited, with an optional reset time."
  def stub_rate_limited(status, reset \\ nil) do
    Req.Test.stub(Switchback.GitHub, fn conn ->
      conn
      |> Plug.Conn.put_resp_header("x-ratelimit-remaining", "0")
      |> put_reset(reset)
      |> Plug.Conn.send_resp(status, ~s({"message":"rate limit exceeded"}))
    end)
  end

  defp put_reset(conn, nil), do: conn

  defp put_reset(conn, %DateTime{} = reset),
    do: Plug.Conn.put_resp_header(conn, "x-ratelimit-reset", "#{DateTime.to_unix(reset)}")
end
