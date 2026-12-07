defmodule SwitchbackWeb.CoreComponentsTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest

  alias SwitchbackWeb.CoreComponents

  defp doc(html), do: LazyHTML.from_fragment(html)
  defp count(doc, selector), do: doc |> LazyHTML.query(selector) |> Enum.count()

  defp attribute(doc, selector, name),
    do: doc |> LazyHTML.query(selector) |> LazyHTML.attribute(name)

  describe "meter_cell/3" do
    defp held_classes(level, inferred?) do
      cells = for n <- 1..5, do: CoreComponents.meter_cell(n <= level, inferred?, level)

      classes =
        cells |> List.flatten() |> Enum.filter(&is_binary/1) |> Enum.flat_map(&String.split/1)

      {Enum.count(classes, &(&1 == "meter-l#{level}")),
       classes |> Enum.filter(&String.starts_with?(&1, "meter-l")) |> Enum.uniq()}
    end

    test "held cells carry the colour class of the meter's own level" do
      assert held_classes(2, false) == {2, ["meter-l2"]}
      assert held_classes(5, false) == {5, ["meter-l5"]}
    end

    test "the estimate hatch follows the same level colour" do
      assert held_classes(4, true) == {4, ["meter-l4"]}
    end
  end

  describe "error_summary" do
    defp summary(problems) do
      assigns = %{problems: problems}

      rendered_to_string(~H"""
      <CoreComponents.error_summary id="things" problems={@problems} />
      """)
      |> doc()
    end

    test "one problem shows no summary, because the field message is enough" do
      assert count(summary([{"name", "Enter a name."}]), "#things") == 0
    end

    test "two problems lead the form as an alert that takes focus, one link per field" do
      doc = summary([{"custom-name", "Enter a name."}, {"custom-kind", "Choose a kind."}])

      assert attribute(doc, "#things", "role") == ["alert"]
      assert attribute(doc, "#things", "tabindex") == ["-1"]
      assert LazyHTML.text(LazyHTML.query(doc, "#things h3")) =~ "2 things to fix"
      assert attribute(doc, "#things a", "href") == ["#custom-name", "#custom-kind"]
    end
  end

  describe "toast" do
    defp toast(attrs) do
      assigns = %{attrs: attrs}

      rendered_to_string(~H"""
      <CoreComponents.toast {@attrs}>Removed Git.</CoreComponents.toast>
      """)
      |> doc()
    end

    test "is a status that offers Undo when it can, and always closes" do
      doc = toast(id: "toast", on_undo: "undo", on_close: "close_toast")

      assert attribute(doc, "#toast", "role") == ["status"]
      assert attribute(doc, "#toast-undo", "phx-click") == ["undo"]
      assert attribute(doc, "#toast-close", "phx-click") == ["close_toast"]
      assert count(toast(id: "toast", on_close: "close_toast"), "#toast-undo") == 0
    end

    test "hands its close event to the timer hook" do
      doc = toast(id: "toast", on_close: "close_toast")

      assert count(doc, "#toast[phx-hook$=Toast]") == 1
      assert attribute(doc, "#toast", "data-close") == ["close_toast"]
    end
  end

  describe "app_bar" do
    defp bar(kind) do
      assigns = %{kind: kind}

      rendered_to_string(~H"""
      <CoreComponents.app_bar id="bar" kind={@kind}>
        <:title>Title.</:title>
        Detail.
      </CoreComponents.app_bar>
      """)
      |> doc()
    end

    test "a failure is an alert and a wait is a status, with no spinner" do
      assert attribute(bar(:error), "#bar", "role") == ["alert"]
      assert attribute(bar(:status), "#bar", "role") == ["status"]
      assert count(bar(:status), "[class*=animate-spin]") == 0
    end
  end
end
