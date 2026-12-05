defmodule Switchback.ClockTest do
  use ExUnit.Case, async: false

  alias Switchback.Clock

  setup do
    previous = Application.fetch_env(:switchback, :clock_offset_days)

    on_exit(fn ->
      case previous do
        {:ok, value} -> Application.put_env(:switchback, :clock_offset_days, value)
        :error -> Application.delete_env(:switchback, :clock_offset_days)
      end
    end)
  end

  test "today is the UTC date with no offset" do
    Application.delete_env(:switchback, :clock_offset_days)
    assert Clock.today() == Date.utc_today()
  end

  test "the dev offset moves today by whole days" do
    Application.put_env(:switchback, :clock_offset_days, 3)
    assert Clock.today() == Date.add(Date.utc_today(), 3)
  end
end
