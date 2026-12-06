defmodule Switchback.GitHubCache do
  @moduledoc """
  The context for imported GitHub accounts: one row per lowercase username, good for an hour.
  A write purges every row past that hour, so the table stays as small as the live accounts.
  """

  import Ecto.Query

  alias Switchback.GitHub.CacheEntry
  alias Switchback.Repo

  @ttl_seconds 3_600

  @doc "The stored payload for `username`, or nil when there is none within the hour."
  @spec get(String.t()) :: map() | nil
  def get(username) do
    Repo.one(
      from c in CacheEntry,
        where: c.username == ^username and c.fetched_at > ^cutoff(),
        select: c.payload
    )
  end

  @doc "Stores `payload` for `username` and purges expired rows."
  @spec put(String.t(), map()) :: :ok | {:error, term()}
  def put(username, payload) do
    entry = %CacheEntry{
      username: username,
      payload: payload,
      fetched_at: DateTime.truncate(DateTime.utc_now(), :second)
    }

    purge_expired()

    case Repo.insert(entry,
           on_conflict: {:replace, [:payload, :fetched_at]},
           conflict_target: :username
         ) do
      {:ok, _entry} -> :ok
      {:error, reason} -> {:error, reason}
    end
  end

  @doc "Deletes every row older than the hour and returns how many went."
  @spec purge_expired() :: non_neg_integer()
  def purge_expired do
    {count, _} = Repo.delete_all(from c in CacheEntry, where: c.fetched_at <= ^cutoff())
    count
  end

  defp cutoff, do: DateTime.add(DateTime.utc_now(), -@ttl_seconds, :second)
end
