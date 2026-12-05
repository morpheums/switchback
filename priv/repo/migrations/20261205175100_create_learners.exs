defmodule Switchback.Repo.Migrations.CreateLearners do
  use Ecto.Migration

  def change do
    create table(:learners) do
      add :display_name, :string
      add :home_stack, :string
      add :minutes_per_day, :integer, null: false, default: 20
      add :weekdays, {:array, :integer}, null: false
      add :order_preferences, {:array, :integer}, null: false
      add :last_seen_at, :utc_datetime

      timestamps(type: :utc_datetime)
    end

    # SQLite cannot add a foreign key to an existing column, so swap the (empty) column for a referenced one.
    drop index(:skills, [:learner_id])

    alter table(:skills) do
      remove :learner_id, :integer
      add :learner_id, references(:learners, on_delete: :delete_all)
    end

    create index(:skills, [:learner_id])
  end
end
