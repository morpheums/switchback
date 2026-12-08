defmodule SwitchbackWeb.CoreComponentsTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest

  alias SwitchbackWeb.CoreComponents

  defp doc(html), do: LazyHTML.from_fragment(html)
  defp count(doc, selector), do: doc |> LazyHTML.query(selector) |> Enum.count()

  defp attribute(doc, selector, name),
    do: doc |> LazyHTML.query(selector) |> LazyHTML.attribute(name)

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

    test "is one live region with nothing nested announcing, and it fades out when it leaves" do
      doc = toast(id: "toast", on_undo: "undo", on_close: "close_toast")

      assert count(doc, "#toast[role=status]") == 1
      assert count(doc, "#toast [role], #toast [aria-live]") == 0
      assert count(doc, "#toast[phx-remove]") == 1
    end

    test "hands its close event to the timer hook" do
      doc = toast(id: "toast", on_close: "close_toast")

      assert count(doc, "#toast[phx-hook$=Toast]") == 1
      assert attribute(doc, "#toast", "data-close") == ["close_toast"]
    end
  end

  describe "button" do
    @button_tag ~r/<button\b(?:[^>]|(?<=[|-])>)*>/s
    @underline ~r/(?<![\w-])underline(?![\w-])/

    defp button_classes(variant) do
      assigns = %{variant: variant}

      rendered_to_string(~H"""
      <CoreComponents.button variant={@variant}>Go</CoreComponents.button>
      """)
      |> doc()
      |> attribute("button", "class")
      |> Enum.join(" ")
    end

    test "the default is the anthracite fill, the outline and small draw the ink edge, and no action is underlined: underlined text only navigates" do
      assert button_classes("default") =~ ~r/(?<![\w:-])bg-ink-2(?![\w-])/
      assert button_classes("default") =~ ~r/(?<![\w:-])text-white(?![\w-])/

      for variant <- ~w(outline small),
          do: assert(button_classes(variant) =~ ~r/(?<![\w:-])border-ink(?![\w-])/, variant)

      assert button_classes("quiet") == button_classes("outline")

      for variant <- ~w(solid go default outline small quiet icon danger),
          do: refute(button_classes(variant) =~ @underline, variant)

      underlined =
        for path <- Path.wildcard("lib/**/*.{ex,heex}"),
            [tag] <- Regex.scan(@button_tag, File.read!(path)),
            tag =~ @underline,
            do: Path.basename(path)

      assert underlined == []
    end

    test "small-filled is the anthracite default at 26 px and small is the outline at 26 px: shrinking never changes a colour" do
      filled = button_classes("small-filled")
      outline = button_classes("small")

      for {small, full} <- [
            {filled, button_classes("default")},
            {outline, button_classes("outline")}
          ] do
        assert small =~ "!h-[26px]"
        assert String.split(full) -- String.split(small) == []
      end

      assert filled =~ ~r/(?<![\w:-])bg-ink-2(?![\w-])/
      refute outline =~ ~r/(?<![\w:-])bg-ink-2(?![\w-])/
    end

    test "no text in lib/switchback_web is underlined but the error-summary anchors, and links are only the shell's chrome" do
      sources =
        for path <- Path.wildcard("lib/switchback_web/**/*.{ex,heex}"),
            do: {path, File.read!(path)}

      underlined = for {path, source} <- sources, source =~ @underline, do: Path.basename(path)
      assert underlined == ["core_components.ex"]

      {_path, core} = List.keyfind(sources, "lib/switchback_web/components/core_components.ex", 0)
      assert [[anchor]] = Regex.scan(~r/<a\b[^>]*\bunderline\b[^>]*>/s, core)
      assert anchor =~ ~S(href={"##{field}"})

      linking =
        for {path, source} <- sources,
            source =~ ~r/<\.link\s/,
            uniq: true,
            do: Path.basename(path)

      assert Enum.sort(linking) == ["core_components.ex", "error_html.ex", "layouts.ex"]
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
