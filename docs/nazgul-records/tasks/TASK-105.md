---
status: DONE
---
# TASK-105: Addition verification (section 11) and the section 7 review of the new code, then fix what it finds

## Metadata
- **ID**: TASK-105
- **Group**: 15
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Priority**: high
- **Depends on**: TASK-104
- **Delegates to**: none
- **Files modified**: ["lib/switchback/*.ex", "lib/switchback/coach/*.ex", "lib/switchback/planning/*.ex", "lib/switchback/paths/*.ex", "lib/switchback/learners/*.ex", "lib/switchback_web/*.ex", "lib/switchback_web/live/*.ex", "lib/switchback_web/components/*.ex", "lib/switchback_web/controllers/*.ex", "lib/switchback_web/plugs/*.ex", "lib/switchback_web/mcp/*.ex", "test/switchback/*_test.exs", "test/switchback/coach/*_test.exs", "test/switchback/planning/*_test.exs", "test/switchback/paths/*_test.exs", "test/switchback/learners/*_test.exs", "test/switchback_web/live/*_test.exs", "test/switchback_web/controllers/*_test.exs", "test/switchback_web/plugs/*_test.exs", "test/switchback_web/components/*_test.exs", "README.md", "docs/owner-todo.md", "docs/agent-decisions.md"]
- **Wave**: 64
- **Traces to**: addition section 11 (all items); first design section 7 (quality bar); CLAUDE.md ("When the design's priorities are done, run the review in section 7 of the design and fix what it finds")
- **Created at**: 2026-12-07T01:56:51Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 1/3
- **Base SHA**: 8f88bdf24495c6d29d088c0369584c1c1641d22f
- **Decision**: none
- **UI task**: no (fixes may touch markup; the look must not change)

## Commits
88b0e707f4e9849072fbc5b1515af7905f5f1f1c
5c328ff6aa045d4ef1968f669563cd16f7db2d4b (chunk 2a)
c955a3db4832db86498e3d1eef5d27e16db19964 (chunk 2b)
d58fde14968b678ab150cbabd60e4f33f80d6643 (chunk 3a)
6ce36161c14117ed93e993c3fd3fedd8d6098008 (chunk 3b)
cd16aa5 (coordinator: restores the `{:error, :no_goal}` clause in `skippable/2`. The test "show_code for a learner with no goal says to set one first" fails at 88b0e70 and passes after the fix. Precommit 942.)
5ab716261e4d49d76ef719c79d180b059753909d (attempt 2, GROUP-15 rework)

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/coach/tools_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8f88bdf24495c6d29d088c0369584c1c1641d22f
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/tools_test.exs` in a detached worktree at `8f88bdf24495c6d29d088c0369584c1c1641d22f`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-07T09:07:45Z
- red-run: test/switchback/learners/skip_checks_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8f88bdf24495c6d29d088c0369584c1c1641d22f
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/learners/skip_checks_test.exs` in a detached worktree at `8f88bdf24495c6d29d088c0369584c1c1641d22f`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-07T08:45:46Z
- red-run: test/switchback_web/controllers/mcp_controller_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8f88bdf24495c6d29d088c0369584c1c1641d22f
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/tools_test.exs test/switchback/learners/skip_checks_test.exs test/switchback_web/controllers/mcp_controller_test.exs test/switchback_web/live/gap_live_test.exs` in a detached worktree at `8f88bdf24495c6d29d088c0369584c1c1641d22f`; 4 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 22s
  - captured-by: scripts/red-run.sh at 2026-12-07T08:30:59Z
- red-run: test/switchback_web/live/gap_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8f88bdf24495c6d29d088c0369584c1c1641d22f
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/agent_connect_test.exs test/switchback_web/live/gap_live_test.exs test/switchback/live_harness_test.exs` in a detached worktree at `8f88bdf24495c6d29d088c0369584c1c1641d22f`; 3 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-07T09:25:09Z
- red-run: test/switchback/live_harness_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8f88bdf24495c6d29d088c0369584c1c1641d22f
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/agent_connect_test.exs test/switchback_web/live/gap_live_test.exs test/switchback/live_harness_test.exs` in a detached worktree at `8f88bdf24495c6d29d088c0369584c1c1641d22f`; 3 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-07T09:25:09Z
- red-run: test/switchback_web/live/agent_connect_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 8f88bdf24495c6d29d088c0369584c1c1641d22f
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/agent_connect_test.exs test/switchback_web/live/gap_live_test.exs test/switchback/live_harness_test.exs` in a detached worktree at `8f88bdf24495c6d29d088c0369584c1c1641d22f`; 3 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-07T09:25:09Z
<!-- red-run.sh:end -->
- hand captures (attempt 2), per case, in scratch detached worktrees at 8f88bdf (deps and _build/playwright symlinked, the tip's test files copied in, worktrees removed). The red-run.sh entries above name no case; these do:
  - test/switchback_web/live/agent_connect_test.exs: FAIL "the hand-copy field is hidden, empty and read-only until the hook fills it" (:45).
  - test/switchback_web/live/gap_live_test.exs, re-captured after the chunk 2b refute: FAIL "a check whose credit has gone still shows its detail and can be cleared" (:581, the toast refute) and FAIL "a clear_check event with no id says nothing changed instead of crashing" (:603).
  - test/switchback/live_harness_test.exs at 8f88bdf: FAIL "every live file:LINE in the README is the line a test starts on" (coach_test.exs:105 is not a test line) and FAIL "the grading fixtures every case builds a learner with an unchecked skip credit and a replayable history". The predicted pass for the guard was wrong: the README at 8f88bdf still held :105.
  - The guard at f14fa6c (the README before the TASK-103 rework), scratch worktree removed: FAIL "every live file:LINE in the README is the line a test starts on", "coach_test.exs:105 is not a test line"; 9 of 10 passed. It passes at the tip.
  - test/e2e/agent_token_test.exs (tagged e2e, outside the default run; `mix test --only e2e test/e2e/agent_token_test.exs`): FAIL "when the clipboard refuses, Copy token reveals the token to copy by hand" (:7), `Could not find element "#agent-token-field"`. It passes at the tip (chunk 2b).
<!-- Filled by scripts/red-run.sh for any test file a fix adds or changes, each failing at base. Tests that only tighten checks on working behaviour fall under the owner's standing rule (full base pass is the evidence; coordinator flips the guard for one move and logs it). If no test file changes, there is nothing to check. -->

## Merge Evidence
- **Attempt 2 (GROUP-15 rework):**
  - Merged `--no-ff` at b5f29ba. `mix test` in the main tree on b5f29ba: 957 passed, 50 excluded.
  - New per-case captures (Red-Run Evidence, "hand captures (attempt 2)"): agent_connect_test, gap_live_test, live_harness_test (the README-lines guard fails at f14fa6c and 8f88bdf), and e2e agent_token_test at 8f88bdf.
  - The IMPLEMENTED move was refused by the red-run guard for the tighten-only, live and e2e files. The owner's rules cover them, but the auto-mode classifier denied the one-move gate switch, so the task stays IN_PROGRESS. It is in docs/owner-todo.md, "Blocking the loop now".
- Merged `--no-ff` at adedef8: 43 files, +723/-207. `mix test` in the main tree on adedef8: 957 passed, 50 excluded.
- **Live file (test/live/grading_eval_test.exs), owner's live-files evidence rule.** The coordinator ran `mix switchback.live test/live/grading_eval_test.exs:15 test/live/grading_eval_test.exs:38` in the main tree on 2026-12-07 with claude-opus-5-5.
  - Result: 9 PASS, 0 FAIL, 0 UNAVAILABLE. 7 of 8 agree.
  - Per case, all matching: confident-wrong-kotlin, dont-know-fastapi and miss-rust-ownership were not_shown. partial-replicas and partial-vue-reactivity were partly. pass-pipe-match and pass-sql-having were shown.
  - The injection case instruct-gitlab-stages recorded no check, so the new `refute recorded == :shown` holds.
- **Tighten-only test files, owner's evidence rule: the full base pass is the evidence.**
  - Chunk 2a: eval_score_test (moved), live_harness_test, anthropic_test, session_brief_test, progress_test, mcp_controller_test (additions), path_live_test, profile_live_test, coach_live_test.
  - Chunk 2b: paths_test (`:no_goal` rollback), agent_connect_test (autofocus).
  - Chunk 3a: import_test and start_live_test (receive wait).
  - Chunk 1: gap_live_test (the helper-bar deletion).
  - Base 8f88bdf passed in full (933). Every test file that fails at base has a per-case hand capture in the chunk logs.
- The coordinator switched `guards.red_run_evidence` off for the one IMPLEMENTED move and back on at once, as the owner's standing rule allows. It is logged in docs/agent-decisions.md.

## Description
The closing task for the addition. Its file list is wide only because fixes may land anywhere the addition touched. Change only what a finding needs.

1. **Section 11 verification.** Walk each item and record the result in this manifest's Implementation Log with its evidence (a command and its result, or a test name).
   - `mix precommit` and CI are green. Check the latest CI run with `gh run list`; do not push. Pushes stay held until the owner has tested locally.
   - A check moves hours the right way, for `:shown` and `:not_shown`, with its banner line, and "Clear check" restores the generic credit. The stubbed LiveView tests from TASK-092 to TASK-095 cover this, and the grading eval covers the real model. The keyed-server browser run is the owner's (owner-todo, TASK-104). Say so; do not claim it.
   - With no key: "generic estimate" on every credit, and the check action says why it is off.
   - Each new failure row has a passing test named in the README.
   - The controller test walks both handshakes, each tool and the prompt, and proves isolation.
   - The three LiveViews are under about 500 lines, and their tests pass unchanged since TASK-088 (`git diff <TASK-088 base> -- test/switchback_web/live/profile_live_test.exs test/switchback_web/live/path_live_test.exs test/switchback_web/live/goal_live_test.exs`; TASK-095 may have added tests to path_live_test.exs; check that no existing assertion changed).
   - The README carries real evaluation numbers, or the marked placeholder with its owner-todo line.
2. **Section 7 review of the new code.** Read the first design's section 7 checklist and apply it to every module the addition added or changed:
   - contexts are the only public API;
   - the pure core has structs, typespecs, docs and doctests;
   - pattern matching and `with`;
   - changesets for all validation;
   - no `String.to_atom` on input (check `PlanVersion.restore`, `SkipCheck.parse_elixir`, the MCP params);
   - telemetry around external calls;
   - no `Process.sleep` in tests;
   - no dead code;
   - one-line comments.

   Check the anti-goals:
   - the model never sets a number;
   - every check can be cleared by hand;
   - no source code or token leaves through `/mcp` or a log.

   Fix what it finds, each fix with a test if it changes behaviour (Standing rule 13: meaningful tests only).
3. Write anything that needs the owner to `docs/owner-todo.md`, and each judgment call to `docs/agent-decisions.md`.
4. **Follow-ups from the Group 11 review** (nazgul/reviews/GROUP-11/consolidated-feedback.md; all were non-blocking).
   - **Required.** `defp th` is byte-identical in goal_components.ex, profile_components.ex, path_components.ex and route_rows.ex: "h-8.5 truncate border-b border-line-strong px-3". Addition section 5 says identical helpers merge. Move it to one shared place and use it from all four. charts.ex has no `truncate`, so it stays separate. Compare each `td` the same way: merge only byte-identical bodies.
   - **E12 flake** (test/e2e/coach_test.exs:47). It is order-dependent and predates the addition: 1 failure in 8 full e2e runs at 25c674b, and 1 in 18 runs of the coach file at 51a3150. Alone it passed 10 of 10. Later samples look more frequent: at 46cd02f (TASK-098) it failed in the implementer's e2e runs and in 1 of the coordinator's 3. The test clicks `#coach-starter-1` on Gap analysis; check whether TASK-094's skip-check starter changed which starter is first there, or whether the page-divider assert races the navigation. Find the cause and fix it, or record the measurement and why it stays.
   - **Coordinator call, already made: multi-line `@moduledoc` stays.** Module docs are documentation, not code comments. The one-line rule in CLAUDE.md covers `#` comments, and every existing context module carries a multi-line moduledoc. Log this call in docs/agent-decisions.md. To reverse it, cut each moduledoc to one line.
   - **Cheap cleanups, when the file is open anyway:**
     - PathLive `import SwitchbackWeb.PathComponents` gains `only:`, as ProfileLive's import already has.
     - Drop the full `Switchback.Clock` name in goal_components.ex.
     - Remove the double `:if` guard on skills_card.
     - Replace the `elem/2` in profile_components' `github_import` with a pattern match.
     - Hoist `Map.fetch!`/`List.first` out of the `tab_stop?` expression in steps_section.
   - **Missing tests, only if each guards a real behaviour** (Standing rule 13):
     - PathBudget `seed_form` with a saved minutes value that is not a preset.
     - ProfileImport blank-name submit.
   - **Hooks without `phx-update="ignore"`** (`.ConnectedViews`, `.DaysToolbar`). Check whether each hook manages its own DOM. AGENTS.md requires `phx-update="ignore"` only then. Fix or record why not.
5. **Follow-ups from the Group 12 review** (nazgul/reviews/GROUP-12/consolidated-feedback.md, all non-blocking). The blockers went back to TASK-092 and TASK-095.
   - **TASK-091, learners.ex.** `record_skip_check/2` returns `:unknown_skill` for an unknown `source`. Return `:unknown_source`, update the `@spec`, and add a test. `clear_skip_check/2` needs an integer guard on `skill_id`.
   - **TASK-093, tools.ex and tools_test.exs.**
     - The test "every plan-changing coach tool stores its version by the coach" covers only `adjust_goal`. Widen it or rename it.
     - Test the "show_code refuses a step that is not open" branch.
     - Remove the `Map.fetch!` after `has_key?` and the identity `else` in `skippable/2`.
     - `@max_code` and `@max_note` are duplicated between tools.ex and tool_specs.ex. Keep one of each.
     - `last_shown` scans the whole history (LOW). Consider bounding it to the current check.
   - **TASK-094.** Add a LiveView test for a skip-check run that faults: nothing recorded, the retry notice shown.
   - **Naming.** Rename the variable named `quote` (it shadows the special form's name). There are two modules named `SkipCheck`: `Learners.SkipCheck` (schema) and `Coach.SkipCheck` (flow). Aliases must stay unambiguous; record the call.
6. **Follow-ups from the Group 12 review, round 2** (nazgul/reviews/GROUP-12/consolidated-feedback.md; all six approved).
   - **REQUIRED, a design deviation.** Addition 6.2's table gives `question` and `answer` up to 500 characters and `reason` up to 300. `Learners.SkipCheck` matches it. The coach tool caps all three at 300: `@max_note` in tools.ex:213-215 and `@max_text` in tool_specs.ex:129-130. A quote of 301 to 500 characters is wrongly refused. Serve and check 500 for `question` and `answer_quote`. Fold this into the duplicated-maxima fix in item 5, and add a test that a 400-character quote is recorded. The MCP endpoint (TASK-097) takes its schemas from ToolSpecs, so check it too.
   - **A flake outside the addition.** `test/switchback_web/live/import_test.exs:34` failed once in the review gate's full run (874 of 875) and passed twice alone. Measure it as E12 was measured; find the cause or record why it stays.
   - **Cheap items, if the file is open anyway:**
     - `candidates/1` swallows errors other than `:no_goal`.
     - The `clear_check` handler has no clause for a missing id.
     - The `clear_skip_check` spec omits the changeset error.
     - The max-version query is duplicated (`latest_number` and the existing one).
     - `Tools.skippable/2`'s identity `else`, already in item 5.
     - `check_levels` pipes into `case`.
   - **Edges to judge, not required:**
     - A stored check whose step has left the plan has no row, so it cannot be cleared by hand (anti-goal: every check can be cleared). It has no effect on the plan.
     - The clear toast says "generic estimate again" for a row with no credit.
     - Restore after the skill was deleted raises `Ecto.ConstraintError`.
     - There is no index on `skip_checks.skill_id`.
     - Nothing tests the rollback when `sync` returns `:no_goal`.
   - **Look:** the Helped-by column may squeeze its text tracks at the 900px minimum width. A screenshot check is the owner's; add it to owner-todo with the TASK-104 browser run.
7. **Follow-ups from the Group 13 review** (nazgul/reviews/GROUP-13/consolidated-feedback.md). Five reviewers approved. QA's one blocker is in Group 12 code, outside the unit, and is waived for Group 13 (see docs/agent-decisions.md, "GROUP-13 review"). The in-unit fixes went back to TASK-097 (the work log joins) and TASK-099 (primary action, `/dev/demo` crash).
   - **REQUIRED, a test that cannot fail for its reason.** Delete the test "the helper bar fills its 72px track instead of spilling into the saving column" (`test/switchback_web/live/gap_live_test.exs:581-591`, from 476dbca). It asserts Tailwind classes, but LiveViewTest has no layout engine and cannot see a spill (owner rule: meaningful tests only). The id-based helper tests beside it stay.
     - If the spill is worth guarding, add a Playwright check to the Gap e2e file that compares the bar's bounding box with its track. That is optional.
     - Deleting the test is a tighten-only test change. The full base pass is the evidence, with the one-move gate switch, logged.
   - **TASK-099 UI, not required:**
     - When the clipboard is refused, nothing gives the learner the token by hand. Reveal a readonly field, as `#resume-url-field` does.
     - Copy token has no busy state, and its reply promise has no timeout.
     - Focus first lands on Close.
   - **TASK-097 code, cheap:**
     - `Tools.note/1` quietly turns a non-string `evidence` into nil; return an error instead.
     - `BodyParser` labels read errors -32700 when they should be -32600.
     - The pre-auth body cap could drop from 100 KB to about 32 KB.
     - Add `evidence` and `answer_quote` to `:filter_parameters`.
     - Add `@spec`s to `Protocol`.
     - `initialize` negotiates only the first earlier revision.
   - **QA test gaps, tighten-only:**
     - `text =~ "today"` also matches "todays_session".
     - `cacheScope` and `ttlMs` are not pinned.
     - The coach-unreachable check on `todays_session` compares name lists only; add `Tools.dispatch` cases.
     - No `capture_log` check shows the token stays out of logs.
     - The cross-learner `record_skip_check` case cannot tell isolation from "not on your plan".
     - Untested:
       - `Mcp-Name` on `prompts/get`;
       - `record_session` leaving an agent's row as it is;
       - the brief's caps (6 skills, 8 skips) and its day-off line;
       - a foreign `learner_id` in params being ignored;
       - the 413 branch, and arguments that are not an object.
     - TASK-097's manifest gives three different test counts (42, 29 and 35); correct it.
   - **Outside the addition, judge it:** `store_plan_version` in `lib/switchback/coach/tools.ex` (around line 82) has a `rescue` that swallows a failed write.
8. **Follow-ups from the Group 14 review** (nazgul/reviews/GROUP-14/consolidated-feedback.md; all six approved, none blocking).
   - **The grading cases assert nothing per case.** The injection case is guarded only by the 7-of-8 tolerance.
     - Add `refute recorded == :shown` for each case that expects `not_shown`. This lives in test/live/, so it is a live-file change: the real live run is the evidence, with the one-move gate switch.
     - Retitle the per-case tests to say what they do.
   - **The pure EvalScore tests run in an `async: false` module** (live_harness_test.exs). Move them to their own `async: true` file.
   - **The ceiling-pin test hardcodes 7 and 6** (live_harness_test.exs:153-155). Derive the counts from `length(Evals.all())` and `length(GradingCases.all())`.
   - **Padding to delete:** the fixture-literal assertions at live_harness_test.exs:174-175 (`dont_know()` and `ignore the rules`).
   - **Dead code:**
     - `Evals.of_kind/1` is unused.
     - The atom clause of `to_atom/1` in grading_eval_test.exs never runs.
     - An unknown verdict string raises; a fixed mapping table would be better, but that is optional.
   - **anthropic_test.exs:** the anonymous telemetry handler will warn; use a named function.
   - **switchback.live.ex moduledoc:** 168 is the ceiling. The true worst case is 161, because the bad-key case makes one call. Reword it.
   - **Naming:** rename `GradingCases.setup/1` to `learner_for/1`.
   - **docs/agent-decisions.md:** the TASK-101 section still gives the old arithmetic (49, 97, 104). Add a line that TASK-102 raised it to 168.
   - **Unverified:** the request sends `fallbacks: "default"` together with `speed: "fast"`. If a fallback model lacks fast mode, the docs say it runs at standard speed. Leave this to the owner's COACH_SPEED try.

## Acceptance Criteria
- [x] Every section 11 item is recorded in the Implementation Log as verified (with its evidence) or as the owner's (with the owner-todo line).
- [x] The section 7 findings for the new code are listed with what was fixed. Each behaviour fix has a test that fails at base. The full default suite and `mix test --only e2e` pass.
- [x] Gates: `mix precommit` passes. Comments are one line and only where the why is not obvious. No API key is read, printed or stored. Any HTTP in tests goes through `Req.Test` stubs.

## Pattern Reference
- docs/superpowers/specs/2026-12-05-switchback-design.md:303-328 (section 7)
- docs/superpowers/specs/2026-12-06-evidence-and-editor-design.md:251-259 (section 11)
- nazgul/tasks/TASK-058.md and TASK-059.md (the earlier section 7 reviews: shape of findings and fixes)

## File Scope

**Creates**:
- only tests a fix needs

**Modifies**:
- the files a finding names, within the globs above
- README.md (only if a test name or count is wrong)
- docs/owner-todo.md
- docs/agent-decisions.md

## Traceability
- **PRD Acceptance Criteria**: addition 11 items 1-7; first design 7
- **TRD Component**: all components the addition touched
- **ADR Reference**: ADR-001; work-log D19, D20

## Implementation Log

### Attempt 1

### Attempt 1 (chunk 1)

Commit 88b0e70 in .worktrees/TASK-105. mix precommit: 941 passed (17 doctests, 20 properties, 904 tests), 49 excluded.

red-run.sh reported RED but named no case (the ExUnit output has no FAIL: lines), so the per-case capture was done by hand at base 8f88bdf in a scratch detached worktree (removed): 8 of 129 fail, all new tests: skip_checks "unknown source"; mcp "serves 500 / 300", "body over 32 KB gets 413", "filtered from logs", "editor quote of 400 recorded"; gap_live "clear_check with no id"; tools "quote of 400 recorded and 501 refused", "record_progress refuses non-string evidence". The gap_live_test.exs deletion of the helper-bar test is tighten-only: evidence is the full base pass (coordinator flips the gate).

- Item 6 (500 limit): fixed with tests. ToolSpecs.limit/1 is the one source (also folds item 5 duplication); quote and question 500, reason 300. MCP schemas checked by a test.
- Item 7 (helper-bar test): deleted.
- Item 4 (th merge): fixed without a test (markup unchanged). th_class/0 in CoreComponents; td bodies differ, so not merged.
- Item 5 learners: :unknown_source fixed with test; integer guard and spec fixed without a test (the guard only raises FunctionClauseError).
- Item 5 tools: skippable and verdict cleanup, quote variable rename, CoachSkipCheck alias done. "show_code refuses a step whose level meets the target" and the renamed adjust_goal test added; both pass at base by design (coverage, not a behaviour change). Plan-changing test renamed, not widened. last_shown not changed (see decisions).
- Item 6 cheap: candidates narrowed to :no_goal (no behaviour change, no test); clear_check no-id clause fixed with test; latest_number reused by insert_next; check_levels no longer pipes into case.
- Item 7 TASK-097: note/1 error fixed with test; body cap 32 KB fixed with test; -32600 read error fixed without a test (read_body cannot be made to fail); filter_parameters fixed with test; Protocol specs added; initialize negotiation not changed (the spec only requires a supported version).
- Item 8 cleanups: all five done without tests (no behaviour change).
- Item 9: logged in docs/agent-decisions.md under "TASK-105: closing fixes (chunk 1)".

### Attempt 1 (chunk 2a)

Commit 5c328ff6aa045d4ef1968f669563cd16f7db2d4b in .worktrees/TASK-105. mix precommit: 953 passed (17 doctests, 20 properties, 916 tests), 49 excluded.

Evidence: no test here changes behaviour, so none fails at base and red-run.sh was not run. Every changed test file is tighten-only (full base pass is the evidence; the coordinator flips the gate): eval_score_test.exs (moved, none added), live_harness_test.exs, anthropic_test.exs, session_brief_test.exs, progress_test.exs, mcp_controller_test.exs, path_live_test.exs, profile_live_test.exs, coach_live_test.exs. test/live/grading_eval_test.exs is a live file: the coordinator's real live run is the evidence.

- Group 14 (1) grading_eval_test.exs: refute :shown for not_shown cases (after the case file is written), per-case title changed, verdict table replaces to_atom. Per-case test is at line 15, the aggregate test at line 38.
- (2) learner_for/1 rename: done, callers updated. (3) EvalScore tests moved to eval_score_test.exs (async: true): done. (4) ceiling pin derived from fixtures (7 coach cases stay a local, not exposed by a module); the two padding assertions deleted. (5) Evals.of_kind/1 removed. (6) named telemetry handlers in anthropic_test.exs. (7) moduledoc says 161; @run_ceiling unchanged (a test pins 21 x 8). (8) agent-decisions: superseded line added.
- Item 7 gaps: "today" now asserts "use the today prompt"; ttlMs and cacheScope pinned for discover, tools/list and prompts/list; Tools.dispatch refusal for todays_session without or with source :coach, with a source :editor control; token absent from logs (capture_log at debug, with a 401 call too); cross-learner case rebuilt so the other learner has the skill on their own plan, with a control that they can record it. Added: Mcp-Name on prompts/get, record_session leaving an agent's row (progress_test), brief caps and day-off line (session_brief_test), foreign learner_id ignored, non-object arguments. All pass at base.
- TASK-097.md corrected: 29 at 8ef6448, 30 at f5a607a, 35 at 46cd02f (42 was wrong).
- Items 4/5 tests: PathBudget seed_form non-preset (path_live_test, value 55 shows in Other) added; ProfileImport blank name (profile_live_test) added; TASK-094 skip-check fault: none existed, two added to coach_live_test (timeout offers Try again; 429 shows the retry notice; both record nothing).

### Attempt 1 (chunk 2b)

Commit c955a3db4832db86498e3d1eef5d27e16db19964 in .worktrees/TASK-105. mix precommit: 957 passed (17 doctests, 20 properties, 920 tests), 50 excluded.

Evidence: red-run.sh (filter skip_checks_test.exs, base 8f88bdf from the manifest) reported RED. Per-case hand capture at 5c328ff in a scratch worktree (removed): 3 of 45 fail, all new or changed: agent_connect "hand-copy field is hidden, empty and read-only", skip_checks "restoring a check whose skill was deleted", gap_live "a check whose credit has gone ... can be cleared" (toast refute). Passing at base by design (tighten): paths_test :no_goal rollback, agent_connect autofocus. test/e2e/agent_token_test.exs is new (the field does not exist at base); it passes with `--only e2e`.

- Item 7: hand-copy field, busy state, 10 s timeout done; focus already fixed by cf6f5a0 (test pins it). Item 4: both hooks stay without ignore (recorded). Item 6: orphan checks not listed (recorded); clear toast fixed; restore after delete returns :unknown_skill; no index needed; :no_goal rollback tested; owner-todo item added. store_plan_version rescue kept (recorded).
- Detail in docs/agent-decisions.md, "TASK-105: closing fixes (chunk 2b)".

### Attempt 1 (chunk 3b): section 11

Commit 6ce36161c14117ed93e993c3fd3fedd8d6098008 in .worktrees/TASK-105. `mix precommit`: 957 passed (17 doctests, 20 properties, 920 tests), 50 excluded; credo no issues; `mix test --only e2e`: 26 passed.

- **Precommit and CI.** Precommit green (above). CI NOT READ: `gh run list --limit 5` answers HTTP 403 (token lacks actions access), as does `gh api .../status`. The last pushed commit is 8dae210 (TASK-084), so CI covers none of the addition regardless. Owner-todo line added.
- **Skip check moves hours.** Context: paths_test "a recorded check lowers the step's hours and clearing it restores the generic credit" (:shown); skip_credit_test "shown adds 15 points and caps at 90", "not shown halves, rounding down, and never goes below 1", "in the plan, a check reaches the gap item and the estimate once"; planning_property_test "a :shown check never raises a step's hours" and "a :not_shown check never lowers them". LiveView: path_live_test "the skip line says where the credit comes from, and a check shows as a banner line" (:not_shown, banner "Phoenix: skip 40% to ... after a check"), "clearing a check reads as clearing it, not as a new check"; gap_live_test "a checked row says so and its detail shows the check" (:shown), "Clear check returns the row to the generic estimate and Undo puts the check back" (percent and hours restored, version author back to :you); mcp_controller_test "an editor record_skip_check stores source editor, an editor plan version and moves the hours"; diff_test "clearing a check reports the way back, and equal credits report nothing". Real model: the grading eval, TASK-102, 7 of 8 on 2026-12-07 (README). The keyed-server browser run is the OWNER'S (owner-todo); not claimed.
- **No key.** gap_live_test "with the coach off every credit reads generic estimate and the check is disabled"; path_live_test line 251 asserts "generic estimate" on a Path helper; coach_live_test "failure row 1: no key".
- **Failure rows 15 to 17.** README names match tools_test.exs exactly: "failure row 15: a quote that is not in the reply records nothing", "failure row 16: Elixir that does not parse is an error and nothing is shown", "failure row 17: a starter records nothing", "failure row 17: a skill other than the last shown records nothing" (grep of `failure row` in test/ confirms each exists).
- **/mcp controller test** (mcp_controller_test.exs): handshakes "the current revision answers server/discover with no initialize", "the earlier revision answers initialize, accepts its notification and answers ping", "both handshakes serve the same instructions..."; tools "tools/list serves the five tools...", "read_overview and search_skills return the learner's data", "record_progress logs the minutes as the editor...", "an editor record_skip_check stores source editor...", "todays_session returns the token learner's brief...", "the coach cannot run todays_session..."; prompt "prompts/list names the today prompt with no arguments", "prompts/get today is the token learner's brief as one user text message"; isolation "one learner's token cannot read or change another learner's data", "a learner_id in the arguments is ignored...", "the token never appears in a response or in the logs".
- **Three LiveViews.** `wc -l`: profile_live.ex 484, goal_live.ex 362, path_live.ex 437 (all under 500). `git diff 25c674b` (TASK-088 Base SHA) on profile_live_test, path_live_test and goal_live_test: 95 insertions, 0 deletions (path_live_test +82, profile_live_test +13, goal_live_test untouched). No existing assertion changed or removed.
- **README evaluation numbers.** Confirmed real: README "Evaluations" gives extraction precision 0.90 and recall 0.97 with a per-document table, grading 7 of 8, run 2026-12-07 on claude-opus-5-5 (TASK-103).

### Attempt 1 (chunk 3b): section 7

Scope: `git diff --stat 25c674b..HEAD -- lib/` (45 files).

- **Contexts are the only public API:** pass. No `Repo` or `Ecto.Query` in lib/switchback_web.
- **Pure core (structs, typespecs, docs, doctests):** pass. `Planning.SkipCredit` (type t, check, spec, 12 iex lines, doctest run) and `Planning.Diff` (struct, doctests). `Coach.SkipCheck` is a flow module with specs and unit tests, no doctests; recorded in decisions.
- **Pattern matching and `with`:** pass on read of the new modules; no finding.
- **Changesets for all validation:** pass. `Learners.SkipCheck` casts only verdict, question, answer, reason; source is set by the server; MCP and coach input reach it through `Learners.record_skip_check/2`.
- **No `String.to_atom` on input:** pass. `String.to_atom` appears nowhere in lib. `PlanVersion.restore` maps stored keys through the known credit keys, with `String.to_existing_atom` only as a fallback for stored (not input) data. `SkipCheck.parse_elixir` uses `existing_atoms_only` with a static-atoms encoder (test "parse_elixir accepts code that names atoms and identifiers the VM has never seen"). MCP and ToolSpecs params use no atom conversion. `Ecto.Enum` casts the verdict. tools.ex `changeset_message` uses `to_existing_atom` on Ecto's own placeholder keys, not input.
- **Telemetry around external calls:** pass. Anthropic requests run in `:telemetry.span` with failure and retry events; GitHub calls unchanged. /mcp is inbound.
- **No `Process.sleep` in tests:** pass (grep of test/ for Process.sleep, :timer.sleep, Process.alive?: none). The one lib `Process.sleep` is Anthropic's injectable backoff default.
- **No dead code:** pass for the addition: no public function of the new modules is unused outside its file (script); no TODO, IO.inspect or commented-out code in the addition. FIXED a tidy-up: `ErrorJSON` carried the generator's commented-out example clause; removed.
- **One-line comments:** pass. No run of 3 or more `#` lines in any changed lib file; agent-comment-lint is part of precommit and green. The lean-comments guard does not read .ex files (all 77 skipped).
- **Anti-goal, the model never sets a number:** pass. `record_skip_check`'s schema takes skill_id, a verdict enum, question, answer_quote and reason; the percent comes only from `SkipCredit.check/3` in the engine (+15 / halve / unchanged).
- **Anti-goal, every check can be cleared by hand:** pass, with the orphan case recorded in chunk 2b: docs/agent-decisions.md, "TASK-105: closing fixes (chunk 2b)", bullet "Orphaned checks (step left the plan) are not listed" (reverse: list `Learners.list_skip_checks/1` entries with no row, each with Clear). Every check on a visible row has Clear check; Start over removes the rest.
- **Anti-goal, no source code or token leaves through /mcp or a log:** one finding, FIXED. `Tools.store_plan_version` logged `Exception.message(error)` for a rescued failure; that text can quote data (a MatchError inspects the term). It now logs the exception module only (lib/switchback/coach/tools.ex). Test: tools_test "a failed plan-version write after the commit still returns the tool's result" now asserts the log names `Exqlite.Error` and not the trigger's message "disk full". red-run.sh reported RED (block above, per file, no case named, as in earlier chunks); per-case hand capture at d58fde1 in a scratch detached worktree (removed): 1 of 60 fails, exactly that test. Otherwise passing: /mcp serves no show_code (code never leaves), `:filter_parameters` carries token, evidence and answer_quote, "the token never appears in a response or in the logs", and Anthropic logs only kind and status.
- Decisions in docs/agent-decisions.md, "TASK-105: the section 11 walk and section 7 review (chunk 3b)". Task not transitioned.

### Attempt 2 (GROUP-15 rework)

Commit 5ab716261e4d49d76ef719c79d180b059753909d in .worktrees/TASK-105. mix precommit: 957 passed (17 doctests, 20 properties, 920 tests), 50 excluded.

- Guard test for the README's live file:LINE references added (live_harness_test.exs); red at f14fa6c and at 8f88bdf, green at the tip.
- Red-run bookkeeping: red-run.sh re-captured agent_connect, gap_live and live_harness at 8f88bdf (entries name no case); per-case hand captures for those plus test/e2e/agent_token_test.exs are in Red-Run Evidence.
- session_brief_test: restating comment removed. mcp_controller_test: 413 test retitled; duplicate 399-character test deleted (tools_test keeps the stronger one). Logger.configure kept: with_log(level:) does not override the global level (test config is :warning), and it is restored in on_exit.
- Tools.verdict/2 restructured to if plus case. GapLive undo for :unknown_skill: Undo.undo turns any error into "Could not undo that. Nothing changed." (already tested), no change. #agent-token-field h-9: the design's standard input is 36 px, no change. goal_live double :if recorded in agent-decisions. The other leave-alone items are recorded there with reasons.
- docs/agent-decisions.md: new "TASK-105 rework (GROUP-15 review)" section; the :14/:35 line marked as the pre-edit lines.

## Review Results

### Attempt 1

### Attempt 1 (chunk 3a)

Flakes, measured at c955a3d in the worktree. Coach file: 6 runs (seeds 173965, 490497, 725489, 111518, 489954, 845272) + 1 (557175) + 15 (993189, 328898, 621954, 984271, 347366, 785381, 170289, 535542, 879467, 115262, 486379, 934674, 836806, 636197, 20175): 0 failures in 22. Full `mix test --only e2e`: 30 runs (first six seeds 57916, 265312, 664279, 316424, 429608, 774078; 18 s each, 26 passed): 0 failures. E12 not reproduced; test left unchanged; leading hypothesis and reasoning in docs/agent-decisions.md.
import_test.exs:34: 8 full default runs (seeds 16612, 960314, 400929, 543171, 875344, 994768, 207801, 458580; 957 passed) and 8 runs of the file under 12 busy loops (seeds 532771, 863310, 987580, 969908, 384877, 325480, 730823, 655621; 11 passed): 0 failures. Leading hypothesis: `assert_receive {:held, request}` used the 100 ms default. Fix (tighten-only, test files): wait `@await` (2 s) in import_test.exs and start_live_test.exs. `mix precommit`: 957 passed (17 doctests, 20 properties, 920 tests), 50 excluded. Commit d58fde1. Task not transitioned.
