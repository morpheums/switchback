defmodule Switchback.Application do
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      SwitchbackWeb.Telemetry,
      Switchback.Repo,
      {Ecto.Migrator,
       repos: Application.fetch_env!(:switchback, :ecto_repos), skip: skip_migrations?()},
      {DNSCluster, query: Application.get_env(:switchback, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: Switchback.PubSub},
      {Task.Supervisor, name: Switchback.TaskSupervisor},
      # Last, so requests arrive only once the repo, PubSub and task supervisor are up.
      SwitchbackWeb.Endpoint
    ]

    opts = [strategy: :one_for_one, name: Switchback.Supervisor]
    Supervisor.start_link(children, opts)
  end

  @impl true
  def config_change(changed, _new, removed) do
    SwitchbackWeb.Endpoint.config_change(changed, removed)
    :ok
  end

  # Boot migrates only inside a release; dev and test migrate through mix.
  defp skip_migrations?() do
    System.get_env("RELEASE_NAME") == nil
  end
end
