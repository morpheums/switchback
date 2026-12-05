defmodule Switchback.Repo.Migrations.CreatePlanVersions do
  use Ecto.Migration

  def change do
    create table(:plan_versions) do
      add :learner_id, references(:learners, on_delete: :delete_all), null: false
      add :number, :integer, null: false
      add :snapshot, :map, null: false
      add :cause, :string, null: false

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create unique_index(:plan_versions, [:learner_id, :number])
  end
end
