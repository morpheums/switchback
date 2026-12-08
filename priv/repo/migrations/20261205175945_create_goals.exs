defmodule Switchback.Repo.Migrations.CreateGoals do
  use Ecto.Migration

  def change do
    create table(:goals) do
      add :learner_id, references(:learners, on_delete: :delete_all), null: false
      add :kind, :string, null: false
      add :title, :string, null: false
      add :template_key, :string
      add :target_stack, :string

      timestamps(type: :utc_datetime)
    end

    create unique_index(:goals, [:learner_id])

    create table(:goal_skills) do
      add :goal_id, references(:goals, on_delete: :delete_all), null: false
      add :skill_id, references(:skills, on_delete: :delete_all), null: false
      add :target_level, :integer, null: false
      add :level_at_add, :integer, null: false, default: 0
      add :auto_added, :boolean, null: false, default: false
      add :removed, :boolean, null: false, default: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:goal_skills, [:goal_id, :skill_id])
    create index(:goal_skills, [:skill_id])
  end
end
