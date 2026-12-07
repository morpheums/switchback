defmodule Switchback.Repo.Migrations.AddSourceAndEvidenceToSessionLogs do
  use Ecto.Migration

  def change do
    alter table(:session_logs) do
      add :source, :string, null: false, default: "you"
      add :evidence, :text
    end
  end
end
