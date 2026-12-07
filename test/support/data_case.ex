defmodule Switchback.DataCase do
  @moduledoc "Test case for the data layer; database tests run `async: false` on SQLite."

  use ExUnit.CaseTemplate

  using do
    quote do
      alias Switchback.Repo

      import Ecto
      import Ecto.Changeset
      import Ecto.Query
      import Switchback.DataCase
    end
  end

  setup tags do
    Switchback.DataCase.setup_sandbox(tags)
    :ok
  end

  @doc """
  Sets up the sandbox based on the test tags.
  """
  def setup_sandbox(tags) do
    if tags[:async], do: raise(ArgumentError, "database tests must run async: false on SQLite")

    pid = Ecto.Adapters.SQL.Sandbox.start_owner!(Switchback.Repo, shared: true)
    on_exit(fn -> Ecto.Adapters.SQL.Sandbox.stop_owner(pid) end)
  end

  @doc """
  A helper that transforms changeset errors into a map of messages.

      assert {:error, changeset} = Accounts.create_user(%{password: "short"})
      assert "password is too short" in errors_on(changeset).password
      assert %{password: ["password is too short"]} = errors_on(changeset)

  """
  def errors_on(changeset) do
    Ecto.Changeset.traverse_errors(changeset, fn {message, opts} ->
      Regex.replace(~r"%{(\w+)}", message, fn _, key ->
        opts |> Keyword.get(String.to_existing_atom(key), key) |> to_string()
      end)
    end)
  end
end
