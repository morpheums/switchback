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

  defp need_row(id, name, held, target) do
    %{
      skill_id: id,
      name: name,
      icon: nil,
      kind: :tool,
      custom?: false,
      held: held,
      target: target
    }
  end

  describe "have_need_chart/1" do
    test "fills the held cells and outlines the rest up to the need, keyed by skill id" do
      doc = render_doc(&Charts.have_need_chart/1, rows: [need_row(4, "Docker", 1, 3)])

      assert attr(doc, "#have-bar-4", "data-held") == "1"
      assert attr(doc, "#have-bar-4", "data-target") == "3"
      assert doc |> LazyHTML.query("#have-bar-4 [data-cell=held]") |> Enum.count() == 1
      assert doc |> LazyHTML.query("#have-bar-4 [data-cell=need]") |> Enum.count() == 2
      assert doc |> LazyHTML.query("#have-bar-4 [data-cell=beyond]") |> Enum.count() == 2
    end

    test "gives each skill a text alternative, and says when it is already at target" do
      doc =
        render_doc(&Charts.have_need_chart/1,
          rows: [need_row(4, "Docker", 1, 3), need_row(5, "Git", 3, 3)]
        )

      assert text(doc, "#have-row-4") =~ "level 1 of target 3"
      assert text(doc, "#have-row-5") =~ "at target"
      assert text(doc, "caption") =~ "1 of 2 skills at target"
    end
  end
end
