# GROUP-12 consolidated feedback

Verdicts: architect APPROVE 86, security APPROVE 88, db APPROVE 80, code CHANGES_REQUESTED 85, qa CHANGES_REQUESTED 85, frontend CHANGES_REQUESTED 85.
Adversarial cross-check: not run. The diff.ex finding is raised by three reviewers and the coordinator, and the grid finding was confirmed by the orchestrator at route_rows.ex:296-313; both are plain fact, not judgement.

## Blocking (re-open TASK-092 and TASK-095 only)

### TASK-092 (lib/switchback/planning/diff.ex)
Raised by code, qa, frontend. credit_changes/2 must carry the new side's basis (to_basis). describe_credit/1 says "after a check" only when to_basis == "checked", otherwise "after clearing its check". Update @type and @doc. Tests: assert the exact cleared wording in test/switchback/planning/diff_test.exs ("clearing a check reports the way back"); the path banner test (test/switchback_web/live/path_live_test.exs) asserts #banner-line lacks "after a check" after Clear check. Re-run scripts/red-run.sh on the final planning_property_test.exs and versions_test.exs so their manifest entries match the final content.

### TASK-095 (lib/switchback_web/components/route_rows.ex:296-313)
Helped-by grid track is 72px but helper-bar is w-24 (96px): the bar overflows into the saving column. Fix: helper-bar w-full (or a 96px track); keep equal row heights and the fourth credit_source track; recheck total width against the card.

## Recommended while those tasks are open (non-blocking)
- TASK-095 / gap_live.ex clear_check and undo.ex restore: delete and version write are two transactions. Put both in one Paths function in one Repo.transact, or match errors explicitly and reload; fix the "That check is not there" flash and nil name in the toast.
- TASK-095: render check_detail for any pinned row with a stored check, even with no helper (orphaned check cannot be cleared).
- TASK-091: record_skip_check unknown source should return :unknown_source; add test; clear_skip_check spec/guard for integer.
- TASK-093: tools_test name overclaim; not-open branch test; Map.fetch! after has_key?; stale last_shown.
- README failure table rows 15-17; GapComponents import with only:.
