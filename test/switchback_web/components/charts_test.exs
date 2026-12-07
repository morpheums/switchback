defmodule SwitchbackWeb.ChartsTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest

  alias SwitchbackWeb.Charts

  defp render_doc(fun, assigns),
    do: fun |> render_component(assigns) |> LazyHTML.from_fragment()

  defp has?(doc, selector), do: doc |> LazyHTML.query(selector) |> Enum.count() > 0

  defp attr(doc, selector, name),
    do: doc |> LazyHTML.query(selector) |> LazyHTML.attribute(name) |> List.first()

  defp text(doc, selector), do: doc |> LazyHTML.query(selector) |> LazyHTML.text() |> squish()
  defp squish(s), do: s |> String.split() |> Enum.join(" ")

  defp progress_row(id, name, number, done, planned, current?) do
    %{
      id: id,
      number: number,
      name: name,
      skill: %{icon: nil, kind: :language, custom?: false},
      done: done,
      planned: planned,
      current?: current?
    }
  end

  defp progress(rows, behind) do
    render_doc(&Charts.progress_chart/1,
      rows: rows,
      scale: rows |> Enum.map(& &1.planned) |> Enum.max(),
      behind: behind
    )
  end

  describe "progress_chart/1" do
    test "draws done and planned on one scale, keyed by skill id" do
      doc =
        progress(
          [
            progress_row(7, "Elixir", 1, 20, 40, true),
            progress_row(9, "Phoenix", 2, 0, 20, false)
          ],
          0
        )

      assert attr(doc, "#planned-bar-7", "style") =~ "width: 100.0%"
      assert attr(doc, "#planned-bar-9", "style") =~ "width: 50.0%"
      assert attr(doc, "#done-bar-7", "style") =~ "width: 50.0%"
      refute has?(doc, "#done-bar-9")
    end

    test "a step's badge says done, part-way or to learn, and marks today's step" do
      doc =
        progress(
          [
            progress_row(1, "Git", 1, 10, 10, false),
            progress_row(2, "Elixir", 2, 4, 10, true),
            progress_row(3, "Phoenix", 3, 0, 6, false)
          ],
          0
        )

      assert attr(doc, "#progress-row-1 [data-station]", "data-status") == "done"
      assert attr(doc, "#progress-row-2 [data-station]", "data-status") == "partial"
      assert attr(doc, "#progress-row-3 [data-station]", "data-status") == "learn"
      assert has?(doc, "#progress-row-2 [data-station][data-here]")
      refute has?(doc, "#progress-row-1 [data-here], #progress-row-3 [data-here]")
    end

    test "marks missed sessions only on the current step, and says none when on plan" do
      rows = [
        progress_row(7, "Elixir", 1, 4, 10, true),
        progress_row(9, "Phoenix", 2, 0, 6, false)
      ]

      behind = progress(rows, 3)
      assert has?(behind, "#missed-bar-7")
      refute has?(behind, "#missed-bar-9")
      assert text(behind, "#progress-row-7 td:last-child") == "3"

      on_plan = progress(rows, 0)
      refute has?(on_plan, "#missed-bar-7")
      assert text(on_plan, "#progress-row-7 td:last-child") =~ "none"
    end

    test "never draws more missed sessions than are left to do" do
      doc = progress([progress_row(7, "Elixir", 1, 8, 10, true)], 5)

      assert attr(doc, "#missed-bar-7", "style") =~ "width: 20.0%"
    end

    test "the caption is a text alternative that states the result" do
      doc = progress([progress_row(7, "Elixir", 1, 4, 10, true)], 2)

      assert text(doc, "caption") =~ "Elixir: 4 done of 10 planned, 2 behind"
    end
  end
end
