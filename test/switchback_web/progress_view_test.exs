defmodule SwitchbackWeb.ProgressViewTest do
  use ExUnit.Case, async: true

  alias SwitchbackWeb.ProgressView

  defp day(state), do: %{date: ~D[2026-12-07], state: state, letter: "M"}

  test "the week key lists only the states the strip shows, in key order" do
    strip = Enum.map([:off, :planned, :today, :planned, :off], &day/1)

    assert ProgressView.key_states(strip) == [:today, :planned, :off]
    assert ProgressView.key_states([day(:done), day(:missed)]) == [:done, :missed]
  end
end
