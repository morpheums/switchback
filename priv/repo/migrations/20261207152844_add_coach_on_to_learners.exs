defmodule Switchback.Repo.Migrations.AddCoachOnToLearners do
  use Ecto.Migration

  def change do
    alter table(:learners) do
      add :coach_on, :boolean, null: false, default: true
    end
  end
end
