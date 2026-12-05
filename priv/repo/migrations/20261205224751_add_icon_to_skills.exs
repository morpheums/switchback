defmodule Switchback.Repo.Migrations.AddIconToSkills do
  use Ecto.Migration

  def change do
    alter table(:skills) do
      add :icon, :string
    end
  end
end
