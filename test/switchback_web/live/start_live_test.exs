defmodule SwitchbackWeb.StartLiveTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Switchback.Learners
  alias Switchback.Repo

  setup do
    previous = Application.get_env(:switchback, :anthropic_api_key)
    Application.put_env(:switchback, :anthropic_api_key, "configured")
    on_exit(fn -> Application.put_env(:switchback, :anthropic_api_key, previous) end)
  end

  defp coach_off, do: Application.put_env(:switchback, :anthropic_api_key, nil)

  defp upload(view, name, content, type \\ "application/octet-stream") do
    file_input(view, "#start-cv-form", :cv, [%{name: name, content: content, type: type}])
  end

  test "shows the heading and the three ways in by id, with no coach", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "h1#start-heading", "Where are you starting from?")
    assert has_element?(view, "#start-github-form #start-github-input")
    assert has_element?(view, "#start-cv-form #start-cv-zone")
    assert has_element?(view, "#start-manual-link")
    refute has_element?(view, "#coach-live")
    refute has_element?(view, "#coach-toggle")
  end

  test "Start has no continue field, no ribbon, no running head and three plum buttons", %{
    conn: conn
  } do
    {:ok, view, _html} = live(conn, ~p"/")

    refute has_element?(view, "#continue-field")
    refute has_element?(view, "[data-ribbon]")
    refute has_element?(view, "#running-head")

    for id <- ~w(start-github-submit start-cv-choose start-manual-link) do
      assert has_element?(view, "##{id}.btn-go--solid")
    end

    solid = view |> render() |> LazyHTML.from_fragment() |> LazyHTML.query(".btn-go--solid")
    assert Enum.count(solid) == 3
  end

  test "the three cards are sections named by their titles", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    for {card, title} <- [{"github", "GitHub"}, {"cv", "CV"}, {"manual", "by hand"}] do
      assert has_element?(view, "section#start-#{card}[aria-labelledby=start-#{card}-title]")
      assert has_element?(view, "#start-#{card}-title", title)
    end
  end

  test "the GitHub field has its label, and its help line tied by aria-describedby", %{
    conn: conn
  } do
    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "label[for=start-github-input]", "GitHub username")
    assert has_element?(view, "#start-github-input[aria-describedby=start-github-help]")
    assert has_element?(view, "#start-github-help", "Public repos only, no token")
  end

  test "Read my GitHub with no username says so under the field", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    view |> form("#start-github-form", %{"username" => "  "}) |> render_submit()

    assert has_element?(view, "#start-github-error[role=alert]", "Type a GitHub username first.")
    assert has_element?(view, "#start-github-input[aria-invalid=true]")

    assert has_element?(
             view,
             "#start-github-input[aria-describedby='start-github-error start-github-help']"
           )
  end

  test "How it goes is four stages on one grid, with no connecting line", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    assert view
           |> element("#flow")
           |> render()
           |> LazyHTML.from_fragment()
           |> LazyHTML.query("li")
           |> Enum.count() == 4

    assert has_element?(view, "#flow-replan")
  end

  describe "the CV card" do
    test "reads PDF, DOCX and TXT and hands each to the coach", %{conn: conn} do
      xml = "<w:p><w:t>Elixir</w:t></w:p>"
      {:ok, {_name, docx}} = :zip.create(~c"cv.docx", [{~c"word/document.xml", xml}], [:memory])

      for {name, content} <- [
            {"ana-cv.pdf", "%PDF-1.4 sample"},
            {"ana-cv.docx", docx},
            {"ana-cv.txt", "Elixir, 4 years"}
          ] do
        {:ok, view, _html} = live(conn, ~p"/")
        input = upload(view, name, content)
        render_upload(input, name)

        assert has_element?(view, "#start-cv-file-row", name)
        assert has_element?(view, "#start-cv-remove[aria-label='Remove #{name}']")
        assert has_element?(view, "#start-cv-read.btn-go--solid")
        refute has_element?(view, "#start-cv-choose")

        view |> form("#start-cv-form") |> render_submit()

        assert has_element?(view, "#start-cv-handoff[phx-trigger-action]")
        conn = follow_trigger_action(form(view, "#start-cv-handoff"), conn)
        assert redirected_to(conn) == "/profile"
        assert Repo.aggregate(Learners.Learner, :count) >= 1
        Repo.delete_all(Learners.Learner)
      end
    end

    test "a file over 5 MB shows the named error and reads nothing", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/")
      input = upload(view, "ana-cv-scan.pdf", String.duplicate("a", 7_400_000))
      assert {:error, _} = render_upload(input, "ana-cv-scan.pdf")

      assert has_element?(view, "#start-cv-error[role=alert]", "ana-cv-scan.pdf is 7.4 MB")
      assert has_element?(view, "#start-cv-error", "Choose a file up to 5 MB.")
      assert has_element?(view, "#start-cv-choose[aria-describedby~=start-cv-error]")
      refute has_element?(view, "#start-cv-read")
      refute has_element?(view, "#start-cv-handoff")
    end

    test "a .pages file shows the named error and reads nothing", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/")
      input = upload(view, "ana-cv.pages", "x")
      assert {:error, _} = render_upload(input, "ana-cv.pages")

      assert has_element?(
               view,
               "#start-cv-error",
               "ana-cv.pages is not a PDF, DOCX or TXT file. Export it as PDF and choose it again."
             )

      refute has_element?(view, "#start-cv-handoff")
    end

    test "a DOCX that cannot be read says so and stays on Start", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/")
      input = upload(view, "ana-cv.docx", "not a zip")
      render_upload(input, "ana-cv.docx")
      view |> form("#start-cv-form") |> render_submit()

      assert has_element?(view, "#start-cv-error", "ana-cv.docx could not be read")
      refute has_element?(view, "#start-cv-handoff")
    end

    test "Remove drops the chosen file and brings back Choose a file", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/")
      render_upload(upload(view, "ana-cv.txt", "Elixir"), "ana-cv.txt")

      view |> element("#start-cv-remove") |> render_click()

      refute has_element?(view, "#start-cv-file-row")
      assert has_element?(view, "#start-cv-choose")
    end

    test "with the AI coach off the card stays, disabled, and says why", %{conn: conn} do
      coach_off()
      {:ok, view, _html} = live(conn, ~p"/")

      assert has_element?(view, "#start-cv-zone[aria-disabled=true]")
      assert has_element?(view, "#start-cv-file[disabled]")
      assert has_element?(view, "#start-cv-choose[disabled][aria-describedby~=start-cv-help]")

      assert has_element?(
               view,
               "#start-cv-help",
               "Needs the AI coach, which is off. Start from GitHub or pick skills by hand."
             )
    end
  end

  describe "Pick skills by hand" do
    test "Choose skills posts to Start, which opens Skill profile's add-skill search", %{
      conn: conn
    } do
      {:ok, view, _html} = live(conn, ~p"/")

      assert has_element?(view, "#start-manual-link[data-method=post][data-to='/start?add=1']")
      assert Repo.aggregate(Learners.Learner, :count) == 0

      conn = post(conn, "/start?add=1")

      assert redirected_to(conn) == "/profile?add=1"
      assert Repo.aggregate(Learners.Learner, :count) == 1
      assert get_session(conn, "learner_id") == Repo.one(Learners.Learner).id

      {:ok, profile, _html} = live(recycle(conn), ~p"/profile?add=1")
      refute has_element?(profile, "#add-skill-panel[hidden]")
      assert has_element?(profile, "#add-skill-q[autofocus]")
    end
  end

  test "the GitHub door falls back to manual entry until the import exists", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    conn =
      view |> form("#start-github-form", %{"username" => "octo-cat"}) |> submit_form(conn)

    assert redirected_to(conn) == "/profile"
    assert Repo.aggregate(Learners.Learner, :count) == 1
  end

  test "a returning learner is reused, not duplicated", %{conn: conn} do
    {:ok, learner} = Learners.create_learner()
    conn = init_test_session(conn, %{"learner_id" => learner.id})
    conn = post(conn, "/start")

    assert redirected_to(conn) == "/profile"
    assert Repo.aggregate(Learners.Learner, :count) == 1
  end

  test "an invalid resume link shows its error flash calmly", %{conn: conn} do
    conn = get(conn, ~p"/resume?token=not-a-token")
    {:ok, view, _html} = conn |> recycle() |> live(~p"/")

    assert has_element?(view, "#flash-error", "no longer valid")
  end
end
