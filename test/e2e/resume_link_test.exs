defmodule SwitchbackWeb.E2E.ResumeLinkTest do
  use SwitchbackWeb.E2ECase

  alias Switchback.Learners
  alias Switchback.Learners.Scope

  @field "document.querySelector('#resume-url-field').value"

  defp open_menu(conn, learner, setup_js \\ "null") do
    conn
    |> sign_in(Scope.for_learner(learner))
    |> visit(~p"/profile")
    |> assert_has(".phx-connected #account")
    |> evaluate(setup_js)
    |> click("#account")
  end

  defp assert_learners_link(url, learner) do
    assert %URI{path: "/resume", query: query} = URI.parse(url)
    %{"token" => token} = URI.decode_query(query)
    assert {:ok, %{id: id}} = Learners.verify_resume_token(SwitchbackWeb.Endpoint, token)
    assert id == learner.id
  end

  # "SFMyNTY" heads every Phoenix.Token; of those, only a resume token verifies, whenever it was signed.
  defp resume_tokens(html) do
    ~r/SFMyNTY\.[\w-]+\.[\w-]+/
    |> Regex.scan(html)
    |> List.flatten()
    |> Enum.filter(&match?({:ok, _}, Learners.verify_resume_token(SwitchbackWeb.Endpoint, &1)))
  end

  @tag browser_context_opts: [permissions: ["clipboard-read", "clipboard-write"]]
  test "E6: Copy resume link puts a link from the server on the clipboard, and it signs this learner in",
       %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    test = self()

    conn
    |> open_menu(learner)
    |> evaluate("document.documentElement.outerHTML", &send(test, {:page, &1}))
    |> click("#copy-resume-link")
    |> assert_has("#toast")
    |> refute_has("#account-menu")
    |> assert_has("#account:focus")
    |> evaluate("navigator.clipboard.readText()", &send(test, {:copied, &1}))

    assert_receive {:page, page}
    assert resume_tokens(page) == []
    assert_receive {:copied, copied}
    assert_learners_link(copied, learner)
  end

  test "when the clipboard refuses, Copy resume link reveals the link to copy by hand until the menu closes",
       %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    test = self()

    conn
    |> open_menu(learner, """
    (() => {
      const refuse = () => Promise.reject(new DOMException("denied", "NotAllowedError"))
      Object.defineProperty(navigator, "clipboard", {value: {write: refuse, writeText: refuse}})
    })()
    """)
    |> evaluate(@field, &send(test, {:before, &1}))
    |> click("#copy-resume-link")
    |> assert_has("#copy-failed", text: "Select the link below")
    |> assert_has("#resume-url-field:focus")
    |> refute_has("#copy-resume-link[aria-busy]")
    |> evaluate(@field, &send(test, {:field, &1}))
    |> press("#resume-url-field", "Escape")
    |> refute_has("#account-menu")
    |> evaluate(@field, &send(test, {:closed, &1}))

    assert_receive {:before, ""}
    assert_receive {:field, link}
    assert_learners_link(link, learner)
    assert_receive {:closed, ""}
  end
end
