---
status: DONE
---
# TASK-083: Coach run text and today's date (found by the live run 2026-12-06)

## Metadata
- **ID**: TASK-083
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-080
- **Files modified**: ["lib/switchback/coach/loop.ex", "lib/switchback/coach/*.ex", "lib/switchback_web/coach_page.ex", "lib/switchback_web/live/coach_live.ex", "lib/switchback_web/components/coach_components.ex", "lib/switchback_web/live/start_live.ex", "lib/switchback_web/live/profile_live.ex", "lib/switchback/intake/cv.ex", "test/switchback/coach/*_test.exs", "test/switchback_web/live/coach_live_test.exs", "test/switchback_web/live/start_live_test.exs", "test/switchback_web/live/profile_live_test.exs", "test/support/coach_script.ex", "test/e2e/coach_test.exs", "test/e2e/failure_rows_test.exs", "test/live/coach_test.exs", "test/live/intake_test.exs", "docs/agent-decisions.md"]
- **Base SHA**: 740f1a81bd853fbd5a0564c290f1459fe3e612f9
- **Traces to**: live coach run 2026-12-06 (L4 and CV import findings)
- **Retry count**: 0/3
- **Created at**: 2026-12-06T16:18:18Z
- **Source**: manual (via /nazgul:task add)

## Description
Two coach defects found by the live run on 2026-12-06, plus a live-test update. Depends on TASK-080 (rubric rule). TASK-081 depends on this task (one implementer at a time).

1. **Run text drops earlier messages.** `lib/switchback/coach/loop.ex` returns `text(content)` of the LAST assistant message only. When the model writes its question in an earlier message of the same run (e.g. text + `offer_replies` tool_use, then an empty final message), the question is dropped and the person sees reply buttons with no question (live L4: text `''` with `offer_replies`). Fix: the run's reply text is all text blocks of every assistant message produced in this run, in order, joined with a blank line. History stays exactly as received (append-only, unchanged).
2. **The coach does not know today's date.** In the live CV run the coach said "I treated now as 2025" (today is 2026-12-06), so "to now" periods are miscounted. Fix: the per-message context line that TASK-076 added (`[Page: X]`) also carries today's date from the server clock, e.g. `[Page: Skill profile · Today: 2026-12-06]`. The CV import's sent text carries the same date line. The system prompt stays fixed.
3. **Live test L4.** In `test/live/coach_test.exs`, under the rubric rule the coach asks for depth when an answer gives only years. Make L4's answer complete (years, what was built or owned, recency). Keep the assertion that PostgreSQL lands with source `answer` or `coach`, and add an assertion that the level is 3 or 4 (rubric Working/Strong for that answer). The coordinator re-runs the live suite (it needs the owner's key; tests never read one).

## Acceptance Criteria
- [x] Test first (CoachScript / `Req.Test`): a scripted run of [text "Which did you build?" + `offer_replies` tool_use] then [empty final message] yields text "Which did you build?" and the replies
- [x] A plain single-message run's text is unchanged
- [x] Run text joins every text block of every assistant message from this run, in order, with a blank line; the stored history is unchanged (append-only). Deviation: the blank line goes between messages; text blocks inside one message still run together as before (see notes)
- [x] The request body's user message starts with the page and today's date (injected clock, or `Date.utc_today` in the test)
- [x] The CV import's request carries the same date line
- [x] The system prompt stays fixed (no date in it)
- [x] `test/live/coach_test.exs` L4 answer gives years, what was built or owned, and recency; asserts PostgreSQL lands with source `answer` or `coach` and level 3 or 4
- [x] Judgment calls logged in `docs/agent-decisions.md`
- [x] Tests follow the meaningful-tests rule (plan standing rule 13); `mix precommit` passes

## Implementation Notes
Coordinator, live run after merge (2026-12-06, owner's key, standing rule for test/live/* evidence in docs/agent-decisions.md): 7 PASS, 0 FAIL, 0 UNAVAILABLE; no key-shaped text. L4 PASS: the coach named rubric line 4 ("about 4 years, you own the billing schema end to end, you review the team's SQL, and you use it now") and saved PostgreSQL at level 4, source answer. L6 CV PASS: "2021 to now (2026)", so the date line works (Python about 7 years, 6 when the coach assumed 2025). red_run_evidence switched off for this one IMPLEMENTED move and straight back on.
- **Run text** (`lib/switchback/coach/loop.ex:87-89`, `run_text/1` at :136-142): on `end_turn`/`stop_sequence` the run's messages (`new ++ [assistant]`) go to history unchanged, and the text is each assistant message's text (blocks inside one message joined as before), blank messages skipped, joined by `"\n\n"`. Inside-message blocks are not split by a blank line because the API can split one passage into several blocks; a single-message reply is byte-identical to before. The panel's reply `<p>` gets `whitespace-pre-line` (`lib/switchback_web/components/coach_components.ex:369`) so the blank line shows as a break (file added to scope).
- **Today's date**: `CoachPage.line/2` (`lib/switchback_web/coach_page.ex:96-99`) gives `[Page: <name> · Today: YYYY-MM-DD]\n`, or `[Today: YYYY-MM-DD]\n` when the page is unknown (was `""`). `CoachLive.begin_turn/2` passes `Clock.today()` (`lib/switchback_web/live/coach_live.ex:161`). CV import: `Intake.CV.instruction/1` (`lib/switchback/intake/cv.ex:22-24`) puts `Today: YYYY-MM-DD\n` before the instruction; `StartLive.start_read/5` sends `CV.instruction(Clock.today())` (`lib/switchback_web/live/start_live.ex:344`). The system prompt is untouched.
- **Clock injection**: the existing `Switchback.Clock.today/0` (server UTC date plus the dev/test demo offset in app env `:clock_offset_days`). No new option: it is already the app's one clock, so the coach agrees with the schedule, and tests move it through app env with `DemoClock.restore_on_exit/0` (the coach_live page-line test sets offset 3 and expects utc_today + 3).
- **Tests**: loop_test replaces "a final reply with offered replies returns them" with one test of a three-message run (text + search, text + offer_replies, empty final) checking the joined text, the replies and the unchanged history. coach_live page-line test now pins page + moved date and refutes the date in `system`; other coach_live, e2e E5/E12 and e2e failure row 12 assertions moved to the dated line. start_live CV test pins `"Today: <utc_today>\n" <> CV.instruction()`.
- **Live (not run here)**: `test/live/coach_test.exs` L4 answer now gives years, ownership (billing schema, migrations, tuning, review) and recency; asserts PostgreSQL source `:answer`/`:coach` and level in 3..4. `test/live/intake_test.exs` L6 sends `CV.instruction(Date.utc_today())` like the app (file added to scope). Evidence for both is the coordinator's live run (owner standing rule).
- **Runs**: `mix precommit` 763 passed (16 doctests, 18 properties, 729 tests), 23 excluded, credo clean; e2e coach + failure rows 6/6 passed.

## Commits
c081d329f3e8efef7543134a32f70df2858668ea

## Red-Run Evidence
Hand capture at 740f1a8 (detached worktree, this task's five non-live test files copied in, deps and `_build/playwright` symlinked, removed after) ties each generated entry below to its named cases:
- `loop_test.exs`: 12/13 passed; fails "the reply text is every assistant message's text from the run, so a question asked before the last message survives" (`left: ""`, `right: "Found PostgreSQL.\n\nWhich did you build?"`).
- `coach_live_test.exs`: 25/30 passed; fails "each message carries its page and the app's date in a line the panel does not show; earlier ones stay as sent", "a starter is sent like a typed message, with the page line", "mounting a question shows its replies, and a click sends that answer", "failure row 12: Stop cancels and nothing half-finished is kept", "failure row 12: a turn cut off after a tool call never reaches later requests" (e.g. `left: "[Page: Gap analysis]\nWhich gap should I close first?"`, `right: "[Page: Gap analysis · Today: 2026-12-06]\n..."`).
- `start_live_test.exs`: 21/22 passed; fails "a PDF goes to the coach as a base64 document block, with today's date before the instruction" (`assert instruction == %{"type" => "text", "text" => dated}`: the base sends no `Today:` line).
- `e2e/coach_test.exs` + `e2e/failure_rows_test.exs` (`--only e2e`): 3/6 passed; fail E5, E12 and "failure row 12: Stop cancels a held run and nothing half-finished is kept" (E12: `left: "[Page: Gap analysis]\nExplain my biggest gap"`, `right: "[Page: Gap analysis · Today: 2026-12-06]\n"`). The two e2e entries below were run with `--filter=--only e2e <file>` inside red-run.sh's tree, which has no Playwright install, so their red cannot be attributed to the assertions; this hand capture is the real evidence for them.
- `test/live/coach_test.exs`, `test/live/intake_test.exs`: not run by the implementer; the coordinator's live run is their evidence under the owner's standing rule.
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/coach/loop_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 740f1a81bd853fbd5a0564c290f1459fe3e612f9
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/loop_test.exs` in a detached worktree at `740f1a81bd853fbd5a0564c290f1459fe3e612f9`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 25s
  - captured-by: scripts/red-run.sh at 2026-12-06T16:40:56Z
- red-run: test/switchback_web/live/coach_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 740f1a81bd853fbd5a0564c290f1459fe3e612f9
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/coach_live_test.exs` in a detached worktree at `740f1a81bd853fbd5a0564c290f1459fe3e612f9`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 9s
  - captured-by: scripts/red-run.sh at 2026-12-06T16:41:06Z
- red-run: test/switchback_web/live/start_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 740f1a81bd853fbd5a0564c290f1459fe3e612f9
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/start_live_test.exs` in a detached worktree at `740f1a81bd853fbd5a0564c290f1459fe3e612f9`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 7s
  - captured-by: scripts/red-run.sh at 2026-12-06T16:41:13Z
- red-run: test/e2e/coach_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 740f1a81bd853fbd5a0564c290f1459fe3e612f9
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 --only e2e test/e2e/coach_test.exs` in a detached worktree at `740f1a81bd853fbd5a0564c290f1459fe3e612f9`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 24s
  - captured-by: scripts/red-run.sh at 2026-12-06T16:42:18Z
- red-run: test/e2e/failure_rows_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 740f1a81bd853fbd5a0564c290f1459fe3e612f9
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 --only e2e test/e2e/failure_rows_test.exs` in a detached worktree at `740f1a81bd853fbd5a0564c290f1459fe3e612f9`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 4s
  - captured-by: scripts/red-run.sh at 2026-12-06T16:42:31Z
<!-- red-run.sh:end -->
