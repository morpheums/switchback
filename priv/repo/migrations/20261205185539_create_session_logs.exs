defmodule Switchback.Repo.Migrations.CreateSessionLogs do
  use Ecto.Migration

  def change do
    create table(:session_logs) do
      add :learner_id, references(:learners, on_delete: :delete_all), null: false
      add :skill_id, references(:skills, on_delete: :delete_all), null: false
      add :on, :date, null: false
      add :minutes, :integer, null: false

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:session_logs, [:learner_id, :skill_id])
  end
end
