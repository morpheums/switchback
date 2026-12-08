---
verdict: CHANGES_REQUESTED
confidence: 85
review_token: 18c9a0225651660d
---
Idiomatic overall: parse_elixir creates no atoms; tools.ex 578 lines; gap_live.ex 571; no String.to_atom; lean comments; doctests run; changesets own validation.

Blocking:
1. MEDIUM, 85, planning/diff.ex credit_changes/2 and describe_credit/1, TASK-092: "after a check" is written for a cleared check (also lands in the plan history note via paths.ex history_note/2). Fix: add to_basis to each credit_changes entry; "after a check" only when to_basis == "checked", otherwise "the check cleared"; assert the cleared wording in diff_test.exs.

Non-blocking:
- MEDIUM, 75 (below bar), gap_live.ex clear_check and undo.ex restore, TASK-095: version-store failure after the committed delete is swallowed with a wrong flash; fix with one Repo.transaction or explicit error matching plus load().
- LOW 80: clear toast can read "Cleared the check on ." (nil name), gap_live.ex, TASK-095.
- LOW 90: :unknown_skill for a bad source, learners.ex, TASK-091.
- LOW 75: clear_skip_check/2 spec allows nil; Repo.get_by raises. TASK-091.
- LOW 80: unrestricted import of GapComponents in gap_live.ex; use only:. TASK-095.
- LOW 70: Map.fetch! after has_key? in tools.ex verdict/2; identity else in skippable/2. TASK-093.
- LOW 60: variable named quote; to_existing_atom fallback in plan_version.ex (55); by(_you) naming in paths.ex; two modules named SkipCheck.
