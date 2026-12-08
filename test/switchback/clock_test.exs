defmodule Switchback.ClockTest do
  use ExUnit.Case, async: false

  alias Switchback.Clock

  setup do
    Switchback.DemoClock.restore_on_exit()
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
