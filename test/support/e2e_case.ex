defmodule SwitchbackWeb.E2ECase do
  @moduledoc """
  Browser journeys through Playwright, tagged `:e2e` and excluded by default; run with `mix test --only e2e`.

  The coach and GitHub clients still answer through `Req.Test` stubs, shared with every process so
  a LiveView driven by the browser reaches them. Nothing touches the network.
  """

  import ExUnit.Callbacks, only: [on_exit: 1]

  alias Switchback.{Learners, Repo}
  alias Switchback.Learners.Scope
  alias Switchback.Skills.Skill

  defmacro __using__(_opts) do
    quote do
      use PhoenixTest.Playwright.Case, async: false
      use SwitchbackWeb, :verified_routes

      import SwitchbackWeb.E2ECase,
        only: [sign_in: 2, learner_with_goal: 1, learner_with_goal: 2, put_coach_key: 1]

      @moduletag :e2e

      setup {SwitchbackWeb.E2ECase, :share_stubs}
    end
  end

  @doc "Whether this run includes the `:e2e` tag."
  def included? do
    ExUnit.configuration()
    |> Keyword.get(:include, [])
    |> Enum.any?(&(&1 == :e2e or match?({:e2e, _}, &1)))
  end

  @doc "Serves the endpoint and starts Playwright, with its browsers and temp files under `_build/`."
  def start! do
    playwright_dir = Application.fetch_env!(:phoenix_test, :playwright)[:assets_dir]
    tmp_dir = Path.expand("../e2e/tmp", playwright_dir)
    File.mkdir_p!(tmp_dir)
    System.put_env("PLAYWRIGHT_BROWSERS_PATH", Path.join(playwright_dir, "browsers"))
    System.put_env("TMPDIR", tmp_dir)

    serve_endpoint()
    {:ok, _} = PhoenixTest.Playwright.Supervisor.start_link()
    Application.put_env(:phoenix_test, :base_url, SwitchbackWeb.Endpoint.url())
  end

  @doc "Signs the browser in as the scope's learner through a resume link."
  def sign_in(conn, %Scope{} = scope) do
    token = Learners.sign_resume_token(scope, SwitchbackWeb.Endpoint)
    PhoenixTest.visit(conn, "/resume?token=#{token}")
  end

  @doc "A learner with a goal of `skills` (name to target level), each skill new to the catalogue."
  def learner_with_goal(skills, title \\ "Backend developer") do
    {:ok, learner} = Learners.create_learner()
    scope = Scope.for_learner(learner)

    rows =
      for {name, level} <- skills do
        slug = name |> String.downcase() |> String.replace(~r/[^a-z0-9]+/, "-")
        skill = Repo.insert!(%Skill{name: name, slug: slug, kind: :tool, base_hours: 10.0})
        %{skill_id: skill.id, target_level: level}
      end

    {:ok, _} = Learners.set_goal(scope, %{kind: :role, title: title, skills: rows})
    scope
  end

  @doc "Sets the coach's API key for this test (nil turns the coach off); retries do not sleep."
  def put_coach_key(key) do
    previous = Application.get_all_env(:switchback)
    Application.put_env(:switchback, :anthropic_api_key, key)
    Application.put_env(:switchback, :coach_run_opts, sleep: fn _ -> :ok end)

    on_exit(fn ->
      Enum.each([:anthropic_api_key, :coach_run_opts], &restore_env(previous, &1))
    end)
  end

  defp restore_env(previous, name) do
    case Keyword.fetch(previous, name) do
      {:ok, value} -> Application.put_env(:switchback, name, value)
      :error -> Application.delete_env(:switchback, name)
    end
  end

  @doc "Shares `Req.Test` stubs with every process for this test."
  def share_stubs(_context) do
    Req.Test.set_req_test_to_shared()
    on_exit(fn -> Req.Test.set_req_test_to_private() end)
  end

  # Restarting with server: true keeps the default suite from ever binding the port.
  defp serve_endpoint do
    endpoint = SwitchbackWeb.Endpoint
    config = Application.fetch_env!(:switchback, endpoint)
    # runtime.exs sets the http port from PORT in every env; serve on the test url's port instead.
    http = Keyword.put(config[:http], :port, config[:url][:port])
    :ok = Supervisor.terminate_child(Switchback.Supervisor, endpoint)
    Application.put_env(:switchback, endpoint, Keyword.merge(config, server: true, http: http))
    {:ok, _} = Supervisor.restart_child(Switchback.Supervisor, endpoint)
  end
end
