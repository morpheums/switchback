defmodule Switchback.Repo.Migrations.CreateGithubCache do
  use Ecto.Migration

  def change do
    create table(:github_cache) do
      add :username, :string, null: false
      add :payload, :map, null: false
      add :fetched_at, :utc_datetime, null: false
    end

    create unique_index(:github_cache, [:username])
  end
end
