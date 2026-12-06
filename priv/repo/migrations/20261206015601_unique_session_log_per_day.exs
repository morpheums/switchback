defmodule Switchback.Repo.Migrations.UniqueSessionLogPerDay do
  use Ecto.Migration

  def up do
    execute """
    DELETE FROM session_logs WHERE id NOT IN
      (SELECT MIN(id) FROM session_logs GROUP BY learner_id, skill_id, "on")
    """

    create unique_index(:session_logs, [:learner_id, :skill_id, :on])
  end

  def down do
    drop unique_index(:session_logs, [:learner_id, :skill_id, :on])
  end
end
