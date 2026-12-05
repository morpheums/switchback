defmodule Switchback.Repo.Migrations.AddOrderWaiversToLearners do
  use Ecto.Migration

  def change do
    alter table(:learners) do
      add :order_waivers, {:array, {:array, :integer}}, null: false, default: []
    end
  end
end
