defmodule Switchback.GitHub.CacheEntry do
  @moduledoc "One imported account, keyed by lowercase username, kept for an hour."

  use Ecto.Schema

  schema "github_cache" do
    field :username, :string
    field :payload, :map
    field :fetched_at, :utc_datetime
  end
end
