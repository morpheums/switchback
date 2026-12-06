defmodule Switchback.DemoClock do
  @moduledoc "Puts the demo clock's offset back after a test that moves it."

  import ExUnit.Callbacks, only: [on_exit: 1]

  @doc "Restores `:clock_offset_days` to its current value, or unset, once the calling test exits."
  def restore_on_exit do
    previous = Application.fetch_env(:switchback, :clock_offset_days)

    on_exit(fn ->
      case previous do
        {:ok, value} -> Application.put_env(:switchback, :clock_offset_days, value)
        :error -> Application.delete_env(:switchback, :clock_offset_days)
      end
    end)
  end
end
