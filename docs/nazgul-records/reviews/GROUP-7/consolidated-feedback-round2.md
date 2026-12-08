# GROUP-7 consolidated feedback, round 2
Pre-checks (main worktree): mix test 643 passed, format clean, compile --warnings-as-errors clean, credo --strict no issues.
Verdicts: frontend APPROVE 86; code CHANGES_REQUESTED 80; qa CHANGES_REQUESTED 80. Architect, security, db approvals from round 1 stand.
Round-1 blockers resolved: TASK-038 items 1-5 (spend limit row, current-turn replies, row 10 name, @await, padding tests); TASK-034 vacuous test. Design 5.7 rows 1-14 all have "failure row N:" tests; spend limit is row 4.

## Blocking
1. TASK-034: delete Error.kinds/0 and its @spec in lib/switchback/coach/error.ex:65-66; it is dead since the vacuous test went (@kinds stays for new/2).
2. TASK-037: loop_test.exs:183-200 row-12 test cannot fail (Loop.run is pure in history). Replace it with a seam test: tool_use turn, then 529 cut-off, then a follow-up request through Coach.run or CoachLive; assert the request messages carry only the completed prior history.

## Non-blocking, worth later tasks
- Failed settled turn keeps a no-op Try again button: render action only on the current turn.
- Rename "rows no LiveView test reaches" (only :timeout is unreached); drop bold-copy asserts; ungroup "failure rows 8, 10, 11, 12" in retry_test.exs:67.
- Spend-limit live test title "stops at once" needs a request count or a rename; detail_for guard as head match; comment on the reply catch-all.
- CoachComponents.rows/0 and :github/:cv copy are now untested in this file.
- Round-1 non-blocking list still applies.
