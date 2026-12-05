defmodule Switchback.Repo.Migrations.CreateProfileSkills do
  use Ecto.Migration

  def change do
    create table(:profile_skills) do
      add :learner_id, references(:learners, on_delete: :delete_all), null: false
      add :skill_id, references(:skills, on_delete: :delete_all), null: false
      add :level, :integer, null: false
      add :years, :float
      add :last_used_on, :date
      add :source, :string, null: false, default: "manual"
      add :confidence, :integer, null: false, default: 100
      add :evidence, :text
      add :confirmed, :boolean, null: false, default: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:profile_skills, [:learner_id, :skill_id])
    create index(:profile_skills, [:skill_id])
  end
end
