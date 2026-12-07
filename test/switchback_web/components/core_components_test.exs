defmodule SwitchbackWeb.CoreComponentsTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest

  alias SwitchbackWeb.CoreComponents

  defp doc(html), do: LazyHTML.from_fragment(html)
  defp count(doc, selector), do: doc |> LazyHTML.query(selector) |> Enum.count()

  defp attribute(doc, selector, name),
    do: doc |> LazyHTML.query(selector) |> LazyHTML.attribute(name)

  describe "level_meter" do
    defp held_classes(html) do
      html
      |> doc()
      |> LazyHTML.query("span[class*='meter-l']")
      |> Enum.flat_map(&(&1 |> LazyHTML.attribute("class") |> List.first() |> String.split()))
      |> Enum.filter(&String.starts_with?(&1, "meter-l"))
      |> Enum.uniq()
    end

    test "held cells carry the colour class of the meter's own level" do
      two = render_component(&CoreComponents.level_meter/1, level: 2)
      five = render_component(&CoreComponents.level_meter/1, level: 5)

      assert held_classes(two) == ["meter-l2"]
      assert held_classes(five) == ["meter-l5"]
      assert count(doc(two), "span[class*='meter-l2']") == 2
      assert count(doc(five), "span[class*='meter-l5']") == 5
    end

    test "the estimate hatch follows the same level colour" do
      html = render_component(&CoreComponents.level_meter/1, level: 4, inferred: true)

      assert held_classes(html) == ["meter-l4"]
      assert count(doc(html), "span[class*='meter-l4']") == 4
    end

    test "a missing level draws an empty meter without raising" do
      html = render_component(&CoreComponents.level_meter/1, level: nil)

      assert held_classes(html) == []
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
