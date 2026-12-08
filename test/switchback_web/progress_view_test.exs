defmodule SwitchbackWeb.ProgressViewTest do
  use ExUnit.Case, async: true

  alias SwitchbackWeb.ProgressView

  defp day(state), do: %{date: ~D[2026-12-07], state: state, letter: "M"}

  test "the week key lists only the states the strip shows, in key order" do
    strip = Enum.map([:off, :planned, :today, :planned, :off], &day/1)

    assert ProgressView.key_states(strip) == [:today, :planned, :off]
    assert ProgressView.key_states([day(:done), day(:missed)]) == [:done, :missed]
  end

  defp step(number, name, kind, from) do
    %{
      number: number,
      name: name,
      skill: %{icon: nil, kind: kind, custom?: false},
      slot: %{start_date: from},
      planned: 150
    }
  end

  test "the session card's line ends at the next step, or at the finish on the last step" do
    today = ~D[2026-12-07]
    plan = %{finish_date: ~D[2026-12-18]}
    docker = step(1, "Docker", :tool, today)
    elixir = step(2, "Elixir", :language, ~D[2026-12-18])

    assert {:stop, stop} = ProgressView.next_line([docker, elixir], plan, today)
    assert %{number: 2, name: "Elixir", family: "Language", skill: %{kind: :language}} = stop
    assert stop.meta == "from Fri 18 Dec · 150 sessions"

    assert ProgressView.next_line([docker], plan, today) == {:finish, "finish Fri 18 Dec"}
    assert ProgressView.next_line([], plan, today) == nil
  end
end
