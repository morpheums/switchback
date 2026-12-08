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

  defp progress(rows) do
    render_doc(&Charts.progress_chart/1,
      rows: rows,
      scale: rows |> Enum.map(& &1.planned) |> Enum.max()
    )
  end

  describe "progress_chart/1" do
    test "draws done and planned on one scale, keyed by skill id" do
      doc =
        progress([
          progress_row(7, "Elixir", 1, 20, 40, true),
          progress_row(9, "Phoenix", 2, 0, 20, false)
        ])

      assert attr(doc, "#planned-bar-7", "style") =~ "width: 100.0%"
      assert attr(doc, "#planned-bar-9", "style") =~ "width: 50.0%"
      assert attr(doc, "#done-bar-7", "style") =~ "width: 50.0%"
      refute has?(doc, "#done-bar-9")
    end

    test "a step's badge says done, part-way or to learn, and marks today's step" do
      doc =
        progress([
          progress_row(1, "Git", 1, 10, 10, false),
          progress_row(2, "Elixir", 2, 4, 10, true),
          progress_row(3, "Phoenix", 3, 0, 6, false)
        ])

      assert attr(doc, "#progress-row-1 [data-station]", "data-status") == "done"
      assert attr(doc, "#progress-row-2 [data-station]", "data-status") == "partial"
      assert attr(doc, "#progress-row-3 [data-station]", "data-status") == "learn"
      assert has?(doc, "#progress-row-2 [data-station][data-here]")
      refute has?(doc, "#progress-row-1 [data-here], #progress-row-3 [data-here]")
    end

    test "a step a known skill shortens takes the interchange ring, and the key shows it on request" do
      doc =
        progress([
          progress_row(1, "Git", 1, 0, 10, true),
          Map.put(progress_row(2, "Elixir", 2, 0, 10, false), :interchange?, true)
        ])

      assert has?(doc, "#progress-row-2 [data-station][data-interchange]")
      refute has?(doc, "#progress-row-1 [data-interchange]")

      assert has?(
               render_doc(&Charts.progress_key/1, interchange: true),
               "#progress-key [data-interchange]"
             )

      refute has?(render_doc(&Charts.progress_key/1, []), "#progress-key [data-interchange]")
    end

    test "has no Behind column: missed days only move the finish" do
      doc = progress([progress_row(7, "Elixir", 1, 4, 10, true)])

      assert doc |> LazyHTML.query("thead th") |> Enum.count() == 4
      refute has?(doc, "[id^=missed-bar]")
    end

    test "the caption is a text alternative that states the result" do
      doc = progress([progress_row(7, "Elixir", 1, 4, 10, true)])

      assert text(doc, "caption") =~ "Elixir: 4 done of 10 planned"
    end
  end
end
