# TASK-072 consolidated feedback

Verdicts: architect APPROVE 88, code APPROVE 78, security APPROVE 88, qa CHANGES_REQUESTED 80, db APPROVE 82, frontend APPROVE 82.

## Blocking (qa only)
1. Red-run evidence in nazgul/tasks/TASK-072.md (lines 37, 66, Red-Run Evidence block) is unattributed: no capture names a failing case, so E4/E7/E11 behavioural reds are not actually shown. Verified against the manifest: all 5+ entries read "FAILED (exit 1) ... without naming a case"; line 66 contradicts the e2e entries. Remedy: re-capture goal_live_test, path_live_test, tools_test with deps present at base 7775e17 so each names its case, and reword lines 37 and 66. This is an evidence/documentation defect, not a code defect: qa itself found the three tests guard their bugs (assert_push_event sb:focus #to-gap; #path-lede/#budget-toggle text; assert_receive {:plan_changed,_}). Orchestrator note: the coordinator note at line 36 already states honestly what the e2e reds mean; the overstatement is only "backed by the RED captures" for the three unit files. Caller decides whether to re-capture or accept with the wording fix.

## Non-blocking concerns
- budget form reseeded on every :plan_changed incl. own-tab actions, wiping unsaved input (path_live.ex:316-324; frontend, code; add a test or reseed only on change).
- Coach.Tools.transact discards Paths.current_with_version/1 result; post-commit store is a separate transaction, dispatch/4 docstring (tools.ex:121) "single transaction" now inaccurate; insert_or_raise could raise after commit (tools.ex:140-165, paths.ex:727-732).
- no test that a no-op tool adds no plan version; tools_test covers 1 of 6 @plan_inputs; `reorder` listed though Paths.reorder broadcasts (add comment or drop).
- E8 token vs computed colour comparison (motion_and_theme_test.exs:37-44).
- row 12 assertion trivially true (failure_rows_test.exs:70-95); bare `receive` without `after` (failure_rows_test.exs:533-540).
- two_tabs_test.exs:6-22 depends on PlaywrightEx/build/1 directly.
- mix.exs:325-328 raw :enoent when npm missing.

## Dropped findings
None dropped as false. Orchestrator also did not run pre-checks (test/lint/build) or task-transition per caller instructions and the one-test-run rule; the caller reports mix precommit and e2e passing.
