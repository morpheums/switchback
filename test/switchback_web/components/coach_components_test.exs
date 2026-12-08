defmodule SwitchbackWeb.CoachComponentsTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest

  alias SwitchbackWeb.CoachComponents

  defp message(text) do
    assigns = %{text: text}

    ~H"""
    <CoachComponents.message id="m" text={@text} />
    """
    |> rendered_to_string()
    |> LazyHTML.from_fragment()
    |> LazyHTML.query("#m")
  end

  test "a <br> the model writes is a line break, and every other tag stays text" do
    m = message("One<br>two<BR/>three<br />\n**four<br>five** <script>alert(1)</script><b>6</b>")

    assert LazyHTML.text(m) == "One\ntwo\nthree\nfour\nfive <script>alert(1)</script><b>6</b>"
    assert LazyHTML.text(LazyHTML.query(m, "strong")) == "four\nfive"
    assert Enum.empty?(LazyHTML.query(m, "br, script, b"))
    assert hd(LazyHTML.attribute(m, "class")) =~ "whitespace-pre-line"
  end
end
