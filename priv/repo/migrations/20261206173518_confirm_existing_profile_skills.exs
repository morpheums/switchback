defmodule Switchback.Repo.Migrations.ConfirmExistingProfileSkills do
  use Ecto.Migration

  # Estimate, then confirm (D18): rows saved before it were the person's own, so none regresses.
  def up do
    execute("UPDATE profile_skills SET confirmed = 1")
  end

  # The column outlives this step, and which rows were estimates is not recoverable.
  def down, do: :ok
end
