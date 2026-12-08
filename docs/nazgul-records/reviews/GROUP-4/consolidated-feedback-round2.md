# GROUP-4 consolidated feedback, round 2
Pre-checks (main worktree): mix test 610 passed, format clean, compile --warnings-as-errors clean, credo --strict no issues.
Verdicts: code APPROVE 91, frontend APPROVE 85, qa APPROVE 85. Architect, security, db approvals from round 1 stand.
Blocking: none. Both round-1 blockers (undo result handling, gap_path helper) resolved in TASK-022 e81b966 + e2f76cd.

## Non-blocking, worth later tasks
- Move action-failure messages from flash into the card that started the action (role=alert, DESIGN 3.29 rules 2 and 5) across gap, goal, profile, path.
- goal_live.ex:390-392 gap_path helper -> ~p"/gap"; layouts.ex:27 similar helper.
- Red-run entries are file-level; pin the runner and name the case in scripts/red-run.sh (case-level evidence for TASK-022 is prose in the manifest).
- Round-1 non-blocking list in consolidated-feedback.md still applies.
