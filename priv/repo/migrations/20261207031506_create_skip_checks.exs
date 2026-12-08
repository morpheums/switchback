defmodule Switchback.Repo.Migrations.CreateSkipChecks do
  use Ecto.Migration

  def change do
    create table(:skip_checks) do
      add :learner_id, references(:learners, on_delete: :delete_all), null: false
      add :skill_id, references(:skills, on_delete: :delete_all), null: false
      add :verdict, :string, null: false
      add :question, :string, null: false
      add :answer, :string, null: false
      add :reason, :string, null: false
      add :source, :string, null: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:skip_checks, [:learner_id, :skill_id])

    alter table(:plan_versions) do
      add :author, :string, null: false, default: "you"
    end
  end
end
