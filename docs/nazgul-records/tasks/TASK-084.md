---
status: DONE
---
# TASK-084: Import save follow-ups from the TASK-080 round 2 review (logging, test wording, Skill profile a11y)

## Metadata
- **ID**: TASK-084
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-083
- **Files modified**: ["lib/switchback/learners.ex", "lib/switchback/intake.ex", "lib/switchback_web/live/profile_live.ex", "test/switchback/learners_test.exs", "test/switchback_web/live/import_test.exs", "test/switchback_web/live/profile_live_test.exs", "assets/css/app.css", "docs/agent-decisions.md"]
- **Traces to**: TASK-080 round 2 review (non-blocking findings, raised by 2-4 reviewers each)
- **Retry count**: 0/3
- **Created at**: 2026-12-06T16:34:20Z
- **Source**: manual (via /nazgul:task add)
- **Base SHA**: 9bb20e764710d4184354a07fbe6fedfc2280527a

## Description
Import save follow-ups from the TASK-080 round 2 review. All are non-blocking; each was raised by 2-4 reviewers. Depends on TASK-083 (one implementer at a time); TASK-081 depends on this task.

1. **Log the swallowed save error.** In `lib/switchback/learners.ex` (~198-211) the rescue of `Exqlite.Error` in the imported-skills insert logs nothing. Bind it (`e in Exqlite.Error`) and `Logger.warning` a fixed message plus `Exception.message(e)`, as `github.ex` (~121) and `coach/tools.ex` (~159) do. Never log row contents or personal data. Drop the redundant `Repo.transaction` around the single `insert_all` and its dead `{:error, _}` arm. Record in `docs/agent-decisions.md` that catching every `Exqlite.Error` (busy, disk full, constraint) here is deliberate, because the person gets "N skills could not be saved" and the import never crashes; say how to reverse it.
2. **Test wording.** `test/switchback_web/live/import_test.exs` (~134 and ~146) assert the full count wording (`"3 skills could not be saved."`), not a substring. The test "Intake counts the failure apart from skills outside the catalogue" must set up an outside-catalogue skill, or be renamed to what it checks. Add one page-level test of the mixed result wording ("Added N … M could not be saved") through validation if that path is still reachable (CV rows can still fail validation); if it is not reachable, say why in the implementation notes.
3. **Skill profile accessibility.** In `lib/switchback_web/live/profile_live.ex` (~1041-1046, `format_years` ~1132), the bare "—" in the Years and Last used cells becomes an `aria-hidden` glyph plus sr-only text ("no years given", "not known"), as `route_rows.ex` (~378) does. When the Years column is folded (`data-no-years`), its header and cells are hidden from assistive tech too (`hidden` or `display: none`, not only visual).

## Acceptance Criteria
- [x] The imported-skills insert rescues `e in Exqlite.Error` and logs a fixed warning plus `Exception.message(e)`; no row contents or personal data in the log line
- [x] The redundant `Repo.transaction` and its dead `{:error, _}` arm are gone; behaviour is unchanged ("N skills could not be saved", no crash)
- [x] Test first: `capture_log` on the forced trigger failure shows the warning and no row data (`learners_test.exs` or `import_test.exs`)
- [x] `docs/agent-decisions.md` records the deliberate catch-all of `Exqlite.Error`, why, and how to reverse
- [x] `import_test.exs` asserts the full count wording, not a substring
- [x] The "outside the catalogue" test sets up an outside-catalogue skill, or is renamed to what it checks
- [x] One page-level test of the mixed wording ("Added N … M could not be saved") through validation, or a note on why that path is unreachable
- [x] Years and Last used "—" cells carry an `aria-hidden` glyph plus sr-only text ("no years given", "not known")
- [x] With the Years column folded (`data-no-years`), its header and cells are hidden from assistive tech, not only visually
- [x] Test: `has_element?` on the sr-only text for a GitHub row
- [x] Meaningful tests only (plan rule 13); `mix precommit` passes

## Implementation Notes
Coordinator (2026-12-06): merged; suite 765 passed, 23 excluded. `import_test.exs` only tightens checks on existing behaviour and passes 11/11 at base 9bb20e7; under the owner's standing rule for tightened test files (docs/agent-decisions.md, commit 8dae210) that full base pass is its evidence, and red_run_evidence was switched off for this one IMPLEMENTED move and straight back on. The other two changed test files have real reds (hand capture below).
- **Logged save error** (`lib/switchback/learners.ex:200-213`): `insert_imported/1` is now one `Repo.insert_all` (the `Repo.transaction` and its dead `{:error, _}` arm are gone; a single INSERT is atomic in SQLite) with `rescue e in Exqlite.Error -> Logger.warning("GitHub import: skills not saved: " <> Exception.message(e))`. `Exception.message/1` for `Exqlite.Error` is SQLite's text plus the statement with `?` placeholders (deps/exqlite/lib/exqlite/error.ex), so no skill name or evidence reaches the log; the test refutes both. The docstring says "single statement" instead of "single transaction".
- **Test wording** (`test/switchback_web/live/import_test.exs:134-155`): Profile and Start assert the whole element text with anchored regexes ("3 skills could not be saved." and "3 skills could not be saved. Try again, or pick skills by hand."). The outside-catalogue test (`:163-179`) now adds a Rust repo (Rust is not in the test catalogue) and asserts `outside: 1, failed: 1` while the problem text still says "1 skill could not be saved.", so outside skills are counted apart from failures.
- **Mixed saved-plus-failed wording is unreachable**, so no page test: `import_profile_skills/2`'s only caller is `Intake.save/3` (`intake.ex:113`). Its rows come from `Intake.Evidence.build/2` (level 1..4 via `max(1, ...)`, years nil, confidence clamped 0..100, a short sentence) and its ids from `Skills.by_names/1`, which returns shared skills only, so every row passes `validate_import_row/3`. CV rows go through the coach's `update_profile` tool, one `Learners.record_profile_skill/3` per row (`coach/tools.ex:282`), never this insert. The insert is one statement, so `failed` is 0 or all. The validation mix stays covered at unit level ("a row that fails validation is counted and the valid rows are still saved").
- **Skill profile a11y** (`lib/switchback_web/live/profile_live.ex`): empty Years and Last used cells render a local `dash/1` (`:1142`, the `route_rows.ex` pattern: `aria-hidden` "—" plus sr-only "no years given" / "not known") at `:1041-1054`; the cells got ids `years-cell-<id>` and `last-used-cell-<id>` (`years-<id>` is the detail row's input). Folding: `col`, `th` and `td` take `group-data-no-years/skills:hidden` (display:none) instead of `w-0`/`px-0` (`:826-838`, `:1043`, `:1050`). Last used got the same fix since it folds the same way. The `col` must go too, or the next cells shift into its slot; checked in headless Chromium on a static copy of the table: Last used header and cell both at x=616, width 104, and "Years" absent from the aria snapshot. Firefox/WebKit builds for this Playwright version are not installed, so not checked. Folded look unchanged: the column is gone and Level takes the rest (DESIGN.md 3.16). No CSS file change was needed.
- **Tests**: +1 in `learners_test.exs` (capture_log on the trigger failure), +1 in `profile_live_test.exs` (sr-only text for a GitHub row), 3 tightened in `import_test.exs`. No CSS-class test for the fold (rule 13). `intake.ex` and `assets/css/app.css` unchanged.
- **Decisions**: `docs/agent-decisions.md` "TASK-084" section: the deliberate catch-all of `Exqlite.Error` (why, reverse), the unreachable mixed path, and the fold leaving the accessibility tree. No D-number.
- **Runs**: default suite 765 passed (731 tests, 16 doctests, 18 properties), 23 excluded; `mix precommit` clean (credo no issues).

## Commits
6175a6a7677b53b6c310378dd823fc2a22621c9b

## Red-Run Evidence
Pointer: the `learners_test.exs` entry's red is the case "import_profile_skills/2 a write the database refuses counts every row as failed and logs no row data" (16/17 at base: `assert log =~ "GitHub import: skills not saved: synthetic write failure"`, left `""`). The `profile_live_test.exs` entry's red is "the book look a GitHub row's empty Years and Last used cells are read as words, not a dash" (29/30 at base: `assert has_element?(view, "#years-cell-#{elixir.id} [aria-hidden=true]", "—")` is false). red-run.sh names no case for either file because the runner prints no FAIL: line; the hand captures below name them. `import_test.exs` has no generated entry: red-run.sh exited 2 (VACUOUS), because that file only tightens assertions on behaviour that already existed (11/11 pass at base). The tightening guards the count in the wording ("3 skills", not just "could not be saved") and that outside-catalogue skills are not counted as failures.
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/learners_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 9bb20e764710d4184354a07fbe6fedfc2280527a
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/learners_test.exs` in a detached worktree at `9bb20e764710d4184354a07fbe6fedfc2280527a`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 30s
  - captured-by: scripts/red-run.sh at 2026-12-06T16:54:28Z
- red-run: test/switchback_web/live/profile_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 9bb20e764710d4184354a07fbe6fedfc2280527a
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/profile_live_test.exs` in a detached worktree at `9bb20e764710d4184354a07fbe6fedfc2280527a`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 7s
  - captured-by: scripts/red-run.sh at 2026-12-06T16:54:36Z
<!-- red-run.sh:end -->

### Hand captures at 9bb20e764710d4184354a07fbe6fedfc2280527a
Detached worktree `.worktrees/TASK-084-base` with a deps symlink, the task's version of each test file copied in, `mix test <file>`, worktree removed after.
- `test/switchback/learners_test.exs`: 16/17 passed. Failing: "import_profile_skills/2 a write the database refuses counts every row as failed and logs no row data". Assertion: `assert log =~ "GitHub import: skills not saved: synthetic write failure"` with left `""` (the base rescue logged nothing).
- `test/switchback_web/live/profile_live_test.exs`: 29/30 passed. Failing: "the book look a GitHub row's empty Years and Last used cells are read as words, not a dash". Assertion: `assert has_element?(view, "#years-cell-#{elixir.id} [aria-hidden=true]", "—")` expected truthy, got false.
- `test/switchback_web/live/import_test.exs`: 11/11 passed. No red: tightening only, as above.
