defmodule SwitchbackWeb.E2E.LayoutTest do
  use SwitchbackWeb.E2ECase

  alias Switchback.{Learners, Paths, Repo}
  alias Switchback.Skills.{Skill, Transfer}

  @moduletag :capture_log

  @geometry """
  (async () => {
    await Promise.all(document.getAnimations().map((a) => a.finished.catch(() => null)));
    const box = (sel) => { const r = document.querySelector(sel).getBoundingClientRect(); return {left: r.left, right: r.right, width: r.width}; };
    return {
      window: document.documentElement.clientWidth,
      frame: box('#frame'),
      coach: box('#coach'),
      head: box('#running-head'),
      brand: box('#brand'),
      stages: box('#stages'),
      inner: box('#shell-inner')
    };
  })()
  """

  setup do
    put_coach_key("test-key-not-real")
  end

  defp open_profile(conn) do
    conn
    |> sign_in(learner_with_goal([{"Elixir", 3}, {"Docker", 3}]))
    |> visit(~p"/profile")
    |> assert_has(".phx-connected #coach-input:not([disabled])")
  end

  defp geometry(conn) do
    test = self()
    evaluate(conn, @geometry, &send(test, {:geometry, &1}))
    assert_receive {:geometry, geometry}
    geometry
  end

  defp assert_near(a, b), do: assert(abs(a - b) <= 1, "#{a} is not within 1px of #{b}")

  @tag browser_context_opts: [viewport: %{width: 1920, height: 1080}]
  test "at 1920 the frame is a centred 1600 px box; the coach and the shell line up with it", %{
    conn: conn
  } do
    g = conn |> open_profile() |> geometry()

    assert_near(g["frame"]["width"], 1600)
    assert_near(g["frame"]["left"], g["window"] - g["frame"]["right"])
    assert_near(g["coach"]["right"], g["frame"]["right"])
    assert_near(g["inner"]["left"], g["frame"]["left"])
    assert_near(g["inner"]["right"], g["frame"]["right"])
    assert g["stages"]["left"] >= g["brand"]["right"]
    assert g["head"]["left"] >= g["stages"]["right"]
    assert g["head"]["right"] <= g["inner"]["right"] + 1
  end

  @tag browser_context_opts: [viewport: %{width: 390, height: 844}]
  test "at 390 all five stage tabs show a visible name, not a bare disc, and none is clipped", %{
    conn: conn
  } do
    test = self()

    conn
    |> sign_in(learner_with_goal([{"Elixir", 3}]))
    |> visit(~p"/profile")
    |> assert_has(".phx-connected #stage-progress")
    |> evaluate(
      """
      Array.from(document.querySelectorAll('#stages a')).map((tab) =>
        Array.from(tab.querySelectorAll('span')).some((s) => s.children.length === 0 && s.textContent.trim().length > 1 && s.getBoundingClientRect().width > 8) &&
          tab.getBoundingClientRect().right <= document.documentElement.clientWidth
      )
      """,
      &send(test, {:named, &1})
    )

    assert_receive {:named, named}
    assert named == List.duplicate(true, 5)
  end

  @tag browser_context_opts: [viewport: %{width: 1920, height: 1080}]
  test "switched off, the coach is a rail at the frame's right edge", %{conn: conn} do
    g =
      conn
      |> open_profile()
      |> press("#coach-switch", "Enter")
      |> assert_has("#coach-switch[aria-checked=false]")
      |> geometry()

    assert g["coach"]["width"] < 100
    assert_near(g["coach"]["right"], g["frame"]["right"])
    assert_near(g["frame"]["width"], 1600)
  end

  @tag browser_context_opts: [viewport: %{width: 1280, height: 800}]
  test "at 1280 the frame fills the window with no gutter", %{conn: conn} do
    g = conn |> open_profile() |> geometry()

    assert_near(g["frame"]["left"], 0)
    assert_near(g["frame"]["width"], g["window"])
  end

  defp open_gap_with_helper(conn, ready \\ ".phx-connected #coach-input:not([disabled])") do
    scope = learner_with_goal([{"Phoenix", 3}])
    [%{skill_id: phoenix}] = Learners.list_goal_skills(scope)

    family =
      Repo.insert!(%Skill{name: "SQL databases", slug: "sql-dbs", kind: :tool, base_hours: 5.0})

    postgres =
      Repo.insert!(%Skill{
        name: "PostgreSQL",
        slug: "postgresql",
        kind: :tool,
        base_hours: 10.0,
        parent_id: family.id
      })

    {:ok, _} = Learners.put_profile_skill(scope, %{skill_id: postgres.id, level: 3})
    Repo.insert!(%Transfer{from_id: postgres.id, to_id: phoenix, percent: 40})

    conn =
      conn
      |> sign_in(scope)
      |> visit(~p"/gap")
      |> assert_has(ready)
      |> assert_has("#helped-by-#{phoenix} [data-part=helper]")

    {conn, phoenix}
  end

  defp assert_helper_name_whole({conn, phoenix}) do
    test = self()

    evaluate(
      conn,
      """
      (async () => {
        await document.fonts.ready;
        await Promise.all(document.getAnimations().map((a) => a.finished.catch(() => null)));
        const name = document.querySelector('#helped-by-#{phoenix} [data-part=helper] b');
        return {text: name.textContent.trim(), scroll: name.scrollWidth, client: name.clientWidth, cell: document.querySelector('#helped-by-#{phoenix}').clientWidth, coach: document.querySelector('#coach').getBoundingClientRect().width};
      })()
      """,
      &send(test, {:name, &1})
    )

    assert_receive {:name, name}
    assert name["coach"] > 300, "the coach is not open: #{name["coach"]} px"
    assert name["text"] == "PostgreSQL"

    assert name["scroll"] <= name["client"],
           "cut: #{name["scroll"]} px in #{name["client"]} px, cell #{name["cell"]} px"
  end

  @tag browser_context_opts: [viewport: %{width: 1280, height: 800}]
  test "at 1280 with the coach open, Gap's helping skill name shows whole", %{conn: conn} do
    conn |> open_gap_with_helper() |> assert_helper_name_whole()
  end

  @tag browser_context_opts: [viewport: %{width: 1440, height: 900}]
  test "at 1440 with the coach open, Gap's helping skill name shows whole", %{conn: conn} do
    conn |> open_gap_with_helper() |> assert_helper_name_whole()
  end

  @tag browser_context_opts: [viewport: %{width: 390, height: 844}]
  test "at 390 Gap does not scroll sideways, and its rows stack", %{conn: conn} do
    test = self()
    {conn, phoenix} = open_gap_with_helper(conn, ".phx-connected #route-rows")

    evaluate(
      conn,
      """
      (async () => {
        await document.fonts.ready;
        const rows = document.querySelector('#route-rows');
        const step = document.querySelector('#gap-row-#{phoenix}');
        return [document.documentElement.scrollWidth - document.documentElement.clientWidth, rows.scrollWidth - rows.clientWidth, getComputedStyle(step).display];
      })()
      """,
      &send(test, {:overflow, &1})
    )

    assert_receive {:overflow, [0, 0, "flex"]}
  end

  @tag browser_context_opts: [viewport: %{width: 390, height: 844}]
  test "at 390 Learning path does not scroll sideways, and its step rows stack", %{conn: conn} do
    test = self()

    conn
    |> sign_in(learner_with_goal([{"Elixir", 3}, {"Phoenix", 3}]))
    |> visit(~p"/path")
    |> assert_has(".phx-connected #steps-table [data-step-button]")
    |> evaluate(
      """
      (async () => {
        await document.fonts.ready;
        const table = document.querySelector('#steps-table');
        const step = table.querySelector('tbody tr');
        return [document.documentElement.scrollWidth - document.documentElement.clientWidth, table.parentElement.scrollWidth - table.parentElement.clientWidth, getComputedStyle(step).display];
      })()
      """,
      &send(test, {:overflow, &1})
    )

    assert_receive {:overflow, [0, 0, "grid"]}
  end

  @tag browser_context_opts: [viewport: %{width: 1440, height: 900}]
  test "with a step open on Learning path the other stations and meters keep their family colours",
       %{conn: conn} do
    test = self()

    conn
    |> sign_in(learner_with_goal([{"Elixir", 3}, {"Phoenix", 3}]))
    |> visit(~p"/path")
    |> assert_has(".phx-connected #steps-table [data-step-button]")
    |> click("#open-1")
    |> assert_has("#steps-table tbody[data-open]")
    |> assert_has("#steps-table tbody[data-lit=off]")
    |> evaluate(
      """
      (() => {
        const probe = document.createElement('i');
        probe.style.color = 'var(--color-line-graph)';
        document.body.append(probe);
        const grey = getComputedStyle(probe).color;
        const off = document.querySelector('#steps-table tbody[data-lit=off]');
        const station = getComputedStyle(off.querySelector('[data-station]')).borderTopColor;
        const meter = getComputedStyle(off.querySelector('svg[data-part=meter]')).getPropertyValue('--line');
        const seg = getComputedStyle(off.querySelector('[data-cell=seg]')).getPropertyValue('--fam');
        return {station_grey: station === grey, meter_grey: meter.includes('line-graph'), seg_grey: seg.includes('line-graph')};
      })()
      """,
      &send(test, {:colours, &1})
    )

    assert_receive {:colours,
                    %{"station_grey" => false, "meter_grey" => false, "seg_grey" => false}}
  end

  test "pinning a Progress row dims the others by colour, never opacity", %{conn: conn} do
    test = self()
    scope = learner_with_goal([{"Elixir", 3}, {"Phoenix", 3}])
    {:ok, _} = Paths.record_session(scope, Date.utc_today())

    conn
    |> sign_in(scope)
    |> visit(~p"/progress")
    |> assert_has(".phx-connected #progress-table [id^=done-bar-]")
    |> click("#progress-table tbody tr:nth-child(2) button[id^=pin-]")
    |> assert_has("#progress-table tbody tr:first-child[data-lit=off]")
    |> evaluate(
      """
      (async () => {
        const colour = (value) => {
          const probe = document.createElement('i');
          probe.style.color = value;
          document.body.append(probe);
          const computed = getComputedStyle(probe).color;
          probe.remove();
          return computed;
        };
        const off = document.querySelector('#progress-table tbody tr[data-lit=off]');
        await Promise.all(off.getAnimations({subtree: true}).map((a) => a.finished));
        return {
          opacity: getComputedStyle(off).opacity,
          name_ink_2: getComputedStyle(off.querySelector('th button .truncate')).color === colour('var(--color-ink-2)'),
          done_soft: getComputedStyle(off.querySelector('[id^=done-bar-]')).backgroundColor === colour('var(--color-primary-soft)'),
          station_grey: getComputedStyle(off.querySelector('[data-station]')).borderTopColor === colour('var(--color-line-graph)')
        };
      })()
      """,
      &send(test, {:dimmed, &1})
    )

    assert_receive {:dimmed,
                    %{
                      "opacity" => "1",
                      "name_ink_2" => true,
                      "done_soft" => true,
                      "station_grey" => false
                    }}
  end

  @tag browser_context_opts: [viewport: %{width: 390, height: 844}]
  test "at 390 Goal does not scroll sideways, and its skill rows stack", %{conn: conn} do
    test = self()

    conn
    |> sign_in(learner_with_goal([{"Elixir", 3}, {"Phoenix", 3}]))
    |> visit(~p"/goal")
    |> assert_has(".phx-connected #goal-skills [data-part=meter]")
    |> evaluate(
      """
      (async () => {
        await document.fonts.ready;
        const table = document.querySelector('#goal-table');
        const row = table.querySelector('#goal-skills tr[id^=goal-skill-]');
        const top = (sel) => row.querySelector(sel).getBoundingClientRect().top;
        return [
          document.documentElement.scrollWidth - document.documentElement.clientWidth,
          table.parentElement.scrollWidth - table.parentElement.clientWidth,
          getComputedStyle(row).display,
          top('[data-part=meter]') > top('button[id^=remove-]')
        ];
      })()
      """,
      &send(test, {:overflow, &1})
    )

    assert_receive {:overflow, [0, 0, "grid", true]}
  end

  defp open_profile_row(conn, attrs \\ %{}) do
    scope = learner_with_goal([{"Elixir", 3}])
    [%{skill_id: id}] = Learners.list_goal_skills(scope)
    {:ok, _} = Learners.put_profile_skill(scope, Map.merge(%{skill_id: id, level: 3}, attrs))

    conn
    |> sign_in(scope)
    |> visit(~p"/profile")
    |> assert_has(".phx-connected #toggle-#{id}")
    |> click("#toggle-#{id}")
    |> assert_has("#toggle-#{id}[aria-expanded=true]")
    |> then(&{&1, id})
  end

  defp measure_spans(conn, id) do
    test = self()

    evaluate(
      conn,
      """
      (() => {
        const right = (el) => el.getBoundingClientRect().right;
        const left = (el) => el.getBoundingClientRect().left;
        const row = document.querySelector('#toggle-#{id}').closest('tr');
        const editor = document.querySelector('#editor-#{id}').closest('td');
        const detail = editor.closest('tr');
        const frame = getComputedStyle(editor, '::after');
        const columns = Array.from(document.querySelectorAll('#skills-table thead th')).reduce((sum, th) => sum + th.getBoundingClientRect().width, 0);
        return {table: right(document.querySelector('#skills-table')), row: right(row), detail: right(detail), row_left: left(row), detail_left: left(detail), edges: [frame.borderTopWidth, frame.borderRightWidth, frame.borderBottomWidth, frame.borderLeftWidth], columns: columns, table_width: document.querySelector('#skills-table').getBoundingClientRect().width};
      })()
      """,
      &send(test, {:spans, &1})
    )

    assert_receive {:spans, spans}
    assert_near(spans["row"], spans["table"])
    assert_near(spans["detail"], spans["table"])
    assert_near(spans["row_left"], spans["detail_left"])
    assert_near(spans["columns"], spans["table_width"])
    refute "0px" in spans["edges"]
  end

  defp toggle_ring(conn, id) do
    test = self()

    conn = assert_has(conn, "#toggle-#{id}:focus")

    evaluate(
      conn,
      """
      (() => {
        const toggle = document.querySelector('#toggle-#{id}');
        return {focused: document.activeElement === toggle, ring: toggle.matches(':focus-visible'), outline: getComputedStyle(toggle).outlineStyle, marked: toggle.hasAttribute('data-pointer-focus')};
      })()
      """,
      &send(test, {:focus, &1})
    )
  end

  @tag browser_context_opts: [viewport: %{width: 390, height: 844}]
  test "at 390 Skill profile does not scroll sideways, with a row's editor open", %{conn: conn} do
    test = self()
    {conn, _id} = open_profile_row(conn, %{years: 4, last_used_on: ~D[2024-05-01]})

    evaluate(
      conn,
      """
      [document.documentElement.scrollWidth - document.documentElement.clientWidth, document.querySelector('#skill-rows').scrollWidth - document.querySelector('#skill-rows').clientWidth]
      """,
      &send(test, {:overflow, &1})
    )

    assert_receive {:overflow, [0, 0]}
  end

  @tag browser_context_opts: [viewport: %{width: 1440, height: 900}]
  test "the open row and its editor are one bordered box the width of the table, with no years or last-used date",
       %{conn: conn} do
    {conn, id} = open_profile_row(conn)
    measure_spans(conn, id)
  end

  @tag browser_context_opts: [viewport: %{width: 1440, height: 900}]
  test "the open row and its editor are one bordered box the width of the table when only Years is hidden",
       %{conn: conn} do
    {conn, id} = open_profile_row(conn, %{last_used_on: ~D[2024-05-01]})
    measure_spans(conn, id)
  end

  @tag browser_context_opts: [viewport: %{width: 1440, height: 900}]
  test "the open row and its editor are one bordered box the width of the table when only Last used is hidden",
       %{conn: conn} do
    {conn, id} = open_profile_row(conn, %{years: 4})
    measure_spans(conn, id)
  end

  @tag browser_context_opts: [viewport: %{width: 1440, height: 900}]
  test "focus moved by the page after a mouse click shows no keyboard ring", %{conn: conn} do
    {conn, id} = open_profile_row(conn)

    conn
    |> press("#confirm-row-#{id}", "Shift")
    |> click("#confirm-row-#{id}")
    |> refute_has("#confirm-row-#{id}")
    |> toggle_ring(id)

    assert_receive {:focus, %{"focused" => true, "ring" => false, "outline" => "none"}}
  end

  @tag browser_context_opts: [viewport: %{width: 1440, height: 900}]
  test "focus moved by the page after a key press shows the keyboard ring", %{conn: conn} do
    {conn, id} = open_profile_row(conn)

    conn
    |> press("#confirm-row-#{id}", "Enter")
    |> refute_has("#confirm-row-#{id}")
    |> toggle_ring(id)

    assert_receive {:focus, %{"focused" => true, "ring" => true, "outline" => outline}}
    refute outline == "none"
  end

  @tag browser_context_opts: [viewport: %{width: 1440, height: 900}]
  test "a key press clears the pointer mark on a toggle focused by the page after a click", %{
    conn: conn
  } do
    {conn, id} = open_profile_row(conn)

    conn
    |> click("#confirm-row-#{id}")
    |> refute_has("#confirm-row-#{id}")
    |> toggle_ring(id)

    assert_receive {:focus, %{"focused" => true, "marked" => true}}

    conn
    |> press("#toggle-#{id}", "ArrowRight")
    |> toggle_ring(id)

    assert_receive {:focus, %{"marked" => false}}
  end

  @tag browser_context_opts: [viewport: %{width: 1440, height: 900}]
  test "at 1440 Start's three buttons share one top, idle and while a read's progress line shows",
       %{conn: conn} do
    test = self()
    Switchback.GitHubFixtures.stub(hold: true)

    tops =
      "['#start-github-submit', '#start-cv-choose', '#start-manual-link'].map((s) => Math.round(document.querySelector(s).getBoundingClientRect().top))"

    conn =
      conn
      |> visit(~p"/")
      |> assert_has(".phx-connected #start-github-input")
      |> evaluate(tops, &send(test, {:idle, &1}))

    assert_receive {:idle, [top, top, top]}

    conn =
      conn
      |> type("#start-github-input", Switchback.GitHubFixtures.username())
      |> click("#start-github-submit")

    assert_receive {:held, request}, 5_000

    conn
    |> assert_has("#start-github-progress li", text: "Reading repos")
    |> evaluate(tops, &send(test, {:busy, &1}))

    assert_receive {:busy, busy}
    send(request, :release)
    assert busy == [top, top, top]
  end
end
