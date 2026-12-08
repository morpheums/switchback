# GROUP-3 round 3: CHANGES_REQUESTED (architect, security, code, db APPROVE; qa and frontend CHANGES_REQUESTED)
Pre-checks passed (576 tests, format, compile warnings-as-errors, credo strict, smoke).

## Blocking (fix these, nothing else is required)
1. TASK-065, lib/switchback_web/live/profile_live.ex ~line 540: the level radiogroup `<div id="levels-<id>" role="radiogroup">` has no tabindex, so `first_invalid/2`'s sb:focus to `#levels-<id>` does nothing. Add `tabindex="-1"` to that div (or focus the checked radio), and make the profile test assert the target is focusable.
2. TASK-065, test/switchback_web/controllers/error_html_test.exs line 2: change `async: true` to `async: false` (ConnCase sets up the SQL sandbox, plan rule 5).
3. TASK-062, test/switchback_web/design_system_test.exs: delete the test "app.css carries the book tokens and none of the old names" (static CSS text, rule 13). Keep the lib-scan test for retired names.
4. TASK-062, test/switchback/learners_test.exs: the set_goal rollback test has no Red-Run Evidence entry. Capture it with scripts/red-run.sh against the base ref and add the entry to TASK-062.md in the format of TASK-063.md lines ~101-109. If the file is net-zero against base, follow plan rule 14.

## Non-blocking, worth a later task
- Tools.run/4 "set" clause makes run/3's "set" branch dead; one arity.
- Bad/expired CV token falls back silently in StartController.sign_in; flash an error. prepare_read shows a wrong error when create_learner fails; log handle_async failures.
- Orphan learner rows from failed CV reads; Skills.graph filters edges in Elixir not SQL; DOCX size also after unzip.
- Start card drops retry progress; hard-coded oklch/px values; duplicated skills/1 and run_opts; 404/500 endpoint test; class-based duplicate tests (plum, size-6); goal focus-after-remove disjunction; four-stages static copy test; toast and sprite test names/restatements; decide whether the CV token is single-use.
