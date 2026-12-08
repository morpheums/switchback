defmodule SwitchbackWeb.Router do
  use SwitchbackWeb, :router

  import SwitchbackWeb.LearnerAuth, only: [fetch_current_scope: 2]

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :fetch_current_scope
    plug :put_root_layout, html: {SwitchbackWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  pipeline :mcp do
    plug :accepts, ["json"]
    plug SwitchbackWeb.Plugs.OriginCheck
    plug SwitchbackWeb.Plugs.BearerAuth
  end

  scope "/mcp", SwitchbackWeb do
    pipe_through :mcp

    post "/", McpController, :message
  end

  scope "/mcp", SwitchbackWeb do
    get "/", McpController, :method_not_allowed
    delete "/", McpController, :method_not_allowed
  end

  scope "/api", SwitchbackWeb do
    pipe_through :api

    get "/profile", ApiController, :profile
    get "/gap", ApiController, :gap
    get "/path", ApiController, :path
  end

  scope "/", SwitchbackWeb do
    pipe_through :browser

    post "/start", StartController, :create
    get "/resume", ResumeController, :show
    delete "/start-over", ResumeController, :start_over
    get "/path.ics", CalendarController, :show

    # Every page joins this one live_session so the sticky coach survives navigation.
    live_session :learner,
      on_mount: [
        {SwitchbackWeb.LearnerAuth, :mount_scope},
        SwitchbackWeb.CoachPage,
        SwitchbackWeb.AgentToken
      ] do
      live "/", StartLive
      live "/profile", ProfileLive
      live "/goal", GoalLive
      live "/gap", GapLive
      live "/path", PathLive
      live "/progress", ProgressLive
    end
  end

  if Application.compile_env(:switchback, :dev_routes) do
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: SwitchbackWeb.Telemetry
      live "/demo", SwitchbackWeb.DemoLive
    end
  end
end
