defmodule Switchback.Repo.Migrations.UniqueSharedSkillName do
  use Ecto.Migration

  def change do
    create unique_index(:skills, [:name],
             where: "learner_id IS NULL",
             name: :skills_shared_name_index
           )
  end
end
