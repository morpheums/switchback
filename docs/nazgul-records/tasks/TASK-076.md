---
status: DONE
---
# TASK-076: Page-aware coach panel (owner decision 2026-12-06): page divider with starters, and a page line on every sent message

## Metadata
- **ID**: TASK-076
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-075
- **Files modified**: ["lib/switchback_web/live/coach_live.ex", "lib/switchback_web/components/coach_components.ex", "lib/switchback_web/components/layouts.ex", "lib/switchback_web/live/*_live.ex", "lib/switchback_web/learner_auth.ex", "lib/switchback/coach/*.ex", "test/switchback_web/live/*_test.exs", "test/switchback/coach/*_test.exs", "assets/css/app.css", "README.md", "docs/agent-decisions.md", ".worklog/README.md", "lib/switchback_web/coach_page.ex", "lib/switchback_web/router.ex", "test/e2e/coach_test.exs", "test/e2e/failure_rows_test.exs"]
- **Base SHA**: 9ecf7f37cf543dc5eeee02842e038a62ca963fa9
- **Traces to**: owner decision 2026-12-06; design 6.3 (system prompt and tool list fixed inside a conversation); design deviation D15
- **Retry count**: 0/3
- **Created at**: 2026-12-06T14:59:42Z
- **Source**: manual (via /nazgul:task add)

## Description
Page-aware coach panel (owner decision 2026-12-06): the sticky coach keeps one conversation, but:

(a) When the person moves to another page, the panel shows a quiet divider naming the new page (e.g. 'Now on Gap analysis') and 2-3 starter questions for that page as reply buttons. The divider is a panel-only UI marker, not a conversation message, and the previous last turn stays above it.

(b) Every message the person sends carries the current page as a short context line prepended to the user text (e.g. '[Page: Gap analysis]'), so the coach answers in context.

The system prompt and tool list stay fixed (design 6.3: never edit them inside a conversation); history stays append-only.

How the sticky child learns the page: check current LiveView docs for a sticky nested LiveView receiving the parent's navigation (e.g. the parent page pushes/broadcasts its page id over a per-learner or per-socket PubSub topic on mount/handle_params, or attach_hook :handle_params in the layout) and pick the simplest documented way.

Starters per page live in one place (a module or priv data), plain and short, matching DESIGN.md voice.

Tests: navigating between two pages shows the divider and that page's starters (find_live_child); a sent message's request body to the stubbed API carries the page line; a starter click sends its text; a running turn is not interrupted by navigation.

Design deviation: log D15 in .worklog/README.md (terse; the log is near its 200-line limit, keep it under 200) and docs/agent-decisions.md; commit ends with 'Decision: D15'.

Depends on TASK-075 (one implementer at a time).

Files: lib/switchback_web/live/coach_live.ex, lib/switchback_web/components/coach_components.ex, lib/switchback_web/components/layouts.ex, lib/switchback_web/live/*_live.ex, lib/switchback_web/learner_auth.ex, lib/switchback/coach/*.ex, test/switchback_web/live/*_test.exs, test/switchback/coach/*_test.exs, assets/css/app.css, README.md, docs/agent-decisions.md, .worklog/README.md

## Acceptance Criteria
- [x] The way the sticky coach child learns the current page is taken from current LiveView docs (hexdocs or Tidewave `get_docs`), is the simplest documented option, and is scoped so one learner's or tab's navigation never reaches another's panel.
- [x] Moving to another page shows a quiet divider in the panel naming that page by its rubric name (e.g. "Now on Gap analysis") with 2-3 starter questions as reply buttons; the previous last turn stays above it.
- [x] The divider and starters are panel-only UI state: they are never stored as conversation messages and never sent to the API.
- [x] Every message the person sends (typed or starter) has the current page prepended as a short context line (e.g. `[Page: Gap analysis]`) in the user text sent to the API.
- [x] The system prompt and tool list are unchanged within a conversation (design 6.3); history stays append-only.
- [x] Starters per page live in one place (a module or priv data), plain and short, in DESIGN.md voice.
- [x] Navigation while a turn is running does not interrupt or cancel that turn; its reply lands in the panel.
- [x] Tests (LiveView, `find_live_child`, Req.Test, select by element id): navigating between two pages shows the divider and that page's starters; a sent message's request body to the stubbed API carries the page line; a starter click sends its text; a running turn is not interrupted by navigation.
- [x] The divider and starters follow DESIGN.md's "Clean and readable" rules: quiet, inline in the panel, keyboard reachable reply buttons.
- [x] D15 logged in `.worklog/README.md` (before `## Anything else`, terse, log stays under 200 lines) and in `docs/agent-decisions.md`; the commit carrying it ends with `Decision: D15` on the last line after the co-author line.
- [x] README's coach section mentions that the coach knows which page you are on.
- [x] Tests are meaningful only (owner rule): one per behaviour, no static-copy or CSS assertions.
- [x] `mix precommit` passes.

## Implementation Notes
Coordinator, browser checks (2026-12-06): Playwright installed in the main tree by `mix e2e.setup` (under _build/playwright only). The whole e2e suite passed after the merge (15, then 16 with E12). The coordinator added journey E12 (b38cad4, test/e2e/coach_test.exs): a real click from Skill profile to Gap analysis shows `#coach-page-divider` naming Gap analysis below the earlier answer; a starter click sends with "[Page: Gap analysis]". This covers the real navigation path the LiveViewTest cases could not (they announce the page by hand). Hand captures at base 9ecf7f3 WITH Playwright linked in (so these reds are behavioural): coach_test 1/3, failing E5 (`assert %{"messages" => [%{"content" => "[Page: Skill profile]\nline one\nline two"}]} = last_request()`) and E12 (`assert_has("#coach-page-divider", text: "Gap analysis")`); failure_rows_test 2/3, failing "failure row 12: Stop cancels a held run…" on the page-line request match. The red-run.sh entries for these two files ran without Playwright in its throwaway tree, so their red is environmental; the hand captures are the evidence.
- **Page signal** (from the LV 1.2.15 sources in deps: `live_render` `:sticky` docs, `attach_hook/4`, `transport_pid/1`; `Phoenix.PubSub.subscribe/3`, `broadcast/3`): new `SwitchbackWeb.CoachPage` is an `on_mount` in the `:learner` live_session (router) that attaches a `:handle_params` hook; when connected it broadcasts `{:coach_page, page}` on `"coach_page:" <> inspect(transport_pid(socket))`. The sticky `CoachLive` subscribes to the same topic on connected mount. The first page arrives through the `live_render` session (`"coach_page"`, set in `Layouts.app` from `@socket.view`), since that page's handle_params runs before the sticky child joins. Per transport pid = per tab: another tab, even of the same learner, has its own socket. A sticky child has no `parent_pid` and no handle_params, so no documented parent-to-child channel exists.
- **Panel**: `@divider` assign rendered after the `:log` stream inside `#coach-log` (`#coach-page-divider`, "Now on <b>Gap analysis</b>" caption, `role=group` of default `<.button>`s `#coach-starter-<n>`, disabled unless status is ready, hidden when the coach is off). Moving again before sending replaces it. The next message (typed, reply or starter) inserts a plain marker `%{id: "p<n>", page: _}` into the stream (no starters, never in history) before the new turn. A running turn stays above the divider; its async keeps going and its reply lands in place.
- **Page line**: each turn keeps `user` (shown) and `sent` (`CoachPage.line(page) <> text`, sent and kept in history); Try again resends `sent`. No page (coach outside the pages) means no line. `Loop`/`Prompt` untouched, so system prompt and tools are fixed.
- **Starters**: in `CoachPage` (3 per page, 5 pages). Start has no coach (UX-59), so no Start starters. The `starter` event sends a text only if it is one of the live divider's starters.
- **Tests** (`coach_live_test.exs`, 5 new + 3 updated for the page line): divider and starters under the last turn; page line on each request with earlier messages unchanged and system/tools equal; starter click sends with the line and the starters go; navigation during a held run leaves it running and its reply lands above the divider; a real page's hook (driven by `render_patch`) announces only on its own tab's topic. LiveViewTest cannot keep a sticky child across `live/2` and its `transport_pid/1` is the test process, so the navigation tests announce the page from the test (`CoachPage.announce(self(), page)`). e2e `coach_test.exs` and `failure_rows_test.exs` content assertions updated for the page line; NOT run (no `_build/playwright` in the worktree, not downloaded).
- **Hand red capture** (detached worktree at 9ecf7f3, deps symlink, the final coach_live_test.exs copied in, `mix test` on it): 22/30, failing: "a starter is sent like a typed message, with the page line", "a page announces itself only on its own tab's transport, where its coach listens", "moving page while a run goes leaves it running...", "moving to another page puts its name and starters under the last turn" (all `UndefinedFunctionError` for `SwitchbackWeb.CoachPage` at `navigate/2` or `CoachPage.subscribe/1`); "each message carries its page in a line..." (`assert [%{"role" => "user", "content" => "[Page: Skill profile]\nHi"}] = first["messages"]`); "a question shows its replies, and a click sends that answer" (left "A little"); "failure row 12: Stop cancels..." (left "Again"); "failure row 12: a turn cut off..." (history match). red-run.sh: RED confirmed (exit 1) for coach_live_test.exs. No red capture for the two e2e files (cannot run without Playwright).
- `mix format` also reflowed one pre-existing over-long line in `start_live.ex` (from TASK-075).
- **Gates**: default suite 758 passed (16 doctests, 18 properties, 724 tests), 22 excluded; `mix precommit` clean (credo no issues).

## Commits
093b9ac3b960482669e98ae2979698a225a86852
1be19fb51685b1f16d35e4ef05c1fde440a10433
b38cad40823a1fe464b962ff1a7437ae554dd528

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/live/coach_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 9ecf7f37cf543dc5eeee02842e038a62ca963fa9
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/coach_live_test.exs` in a detached worktree at `9ecf7f37cf543dc5eeee02842e038a62ca963fa9`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 23s
  - captured-by: scripts/red-run.sh at 2026-12-06T15:40:11Z
- red-run: test/e2e/coach_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 9ecf7f37cf543dc5eeee02842e038a62ca963fa9
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 --only e2e test/e2e/coach_test.exs` in a detached worktree at `9ecf7f37cf543dc5eeee02842e038a62ca963fa9`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 19s
  - captured-by: scripts/red-run.sh at 2026-12-06T15:45:12Z
- red-run: test/e2e/failure_rows_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 9ecf7f37cf543dc5eeee02842e038a62ca963fa9
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 --only e2e test/e2e/failure_rows_test.exs` in a detached worktree at `9ecf7f37cf543dc5eeee02842e038a62ca963fa9`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 6s
  - captured-by: scripts/red-run.sh at 2026-12-06T15:45:19Z
<!-- red-run.sh:end -->
