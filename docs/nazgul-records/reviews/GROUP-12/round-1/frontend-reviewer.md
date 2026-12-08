---
verdict: CHANGES_REQUESTED
confidence: 85
review_token: 18c9a0225651660d
---
Coach panel states, escaping, disabled Check with reason, labels with icon plus text, tokens and size cap (gap_live.ex 571) pass.

Blocking:
1. MEDIUM, 85, planning/diff.ex describe_credit/1 (~1243-1245) and credit_changes/2, TASK-092: banner says "after a check" when a check was cleared or undone. Fix: add to_basis to the credit_change map; describe_credit says "after a check" when to_basis == "checked", else "after clearing a check"; update @type and @doc; add a diff test and a path_live test asserting the cleared wording.
2. MEDIUM, 82 (orchestrator confirmed at route_rows.ex:296-313), TASK-095: helped-by grid track is 72px but helper-bar has w-24 (96px), so the bar overflows into the saving column (grid also widened). Fix: helper-bar w-full, or set the track to 96px; recheck total grid width, keep equal row heights.

Non-blocking:
- MEDIUM, 70 (below bar), route_rows.ex:354-358, gap_live.ex clear_check, TASK-095: a stored check whose credit has gone (e.g. its helper skill removed) renders no detail row, so it cannot be cleared by hand; the toast can read "Cleared the check on ." Fix: render check_detail for any pinned row with an entry in @checks; fall back to the skill name in the toast.
- LOW, 60, coach_live_test.exs, TASK-094: no LiveView test for a faulted record_skip_check run (retry notice, nothing recorded).
- LOW, 60, path_live_test.exs, TASK-095: cleared-check banner wording untested (covered by fix 1).
