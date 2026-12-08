defmodule Switchback.Repo.Migrations.CreateSkills do
  use Ecto.Migration

  def change do
    create table(:skills) do
      add :name, :string, null: false
      add :slug, :string, null: false
      add :kit_id, :integer
      add :parent_id, references(:skills, on_delete: :nilify_all)
      add :kind, :string, null: false
      add :base_hours, :float, null: false
      add :added_by_us, :boolean, null: false, default: false
      add :category, :string
      # SQLite cannot ALTER ADD a foreign key; TASK-009 drops and re-adds this column with one
      add :learner_id, :integer

      timestamps(type: :utc_datetime)
    end

    create unique_index(:skills, [:slug])
    create unique_index(:skills, [:kit_id])
    create index(:skills, [:parent_id])
    create index(:skills, [:learner_id])

    create table(:prerequisites) do
      add :skill_id, references(:skills, on_delete: :delete_all), null: false
      add :requires_id, references(:skills, on_delete: :delete_all), null: false
      add :strength, :string, null: false
    end

    create unique_index(:prerequisites, [:skill_id, :requires_id])
    create index(:prerequisites, [:requires_id])

    create table(:transfers) do
      add :from_id, references(:skills, on_delete: :delete_all), null: false
      add :to_id, references(:skills, on_delete: :delete_all), null: false
      add :percent, :integer, null: false
      add :note, :string
    end

    create unique_index(:transfers, [:from_id, :to_id])
    create index(:transfers, [:to_id])
  end
end
