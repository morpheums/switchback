# GROUP-9 round 2: consolidated feedback

Verdicts: architect APPROVE, code APPROVE (agent returned CHANGES_REQUESTED on one finding that did not hold, see below), security APPROVE, qa APPROVE, db APPROVE, frontend APPROVE. All six ran as agents (architect, security on sonnet; the rest haiku).
Pre-checks (main worktree, real exit codes): mix test 0 (715 passed), mix format --check-formatted 0, mix compile --warnings-as-errors 0, mix credo --strict clean.
Round-1 blockers on TASK-052, TASK-053 and TASK-055 are resolved (confirmed by architect, code, db, qa, frontend).

## Blocking
None. The code reviewer's only blocker (dead `count/2` in distance_badge_test.exs:20) was dropped: `count/2` is called at line 30.

## Non-blocking, for later tasks
TASK-057:
- Assign `github_open?` in `ProfileLive.load/1` instead of calling `import_open?(assigns)` in the template (profile_live.ex:299, 521, 543) (code, frontend).
- Add an all-partial clause to `GapLive.standing/1` plus a test (gap_live.ex:479-500) (code, LOW 80).
- Week key lost its off-day line in part 2 with no log entry (progress_live.ex ~424-475): restore it or log it (frontend, code).
- Coach-off copy departs from design 5.7: add the wording question to docs/owner-todo.md (frontend).
- Move-hint adjacency rule lives in PathLive.rows/2: move to Paths/Layout (frontend, 65).
- "Learn " prefix stripped in layouts.ex:476 and tiers.ex:79: one Tiers helper (code, 60).
- Tests (qa): weakened level assertion path_live_test.exs:108; duplicate stage assertions path_live_test.exs:120-138; narrow-January year_mark/2 and Path-steps year logic untested; red-run entries name no case.
TASK-053:
- Tests for the `:no_change` flash and the missing-number clause (path_live.ex:152-161) (qa).
- `store_if_changed` pair pipeline reads worse than a `case` (paths.ex:562, 596-597) (code).
- `store_version` suppresses its broadcast inside any transaction (paths.ex:205) and `store_or_retry` retries inside a tainted outer transaction (paths.ex:577-578) (db, LOW).
TASK-055 / context:
- `Paths.current_step/1` (paths.ex:599) and `Planning.Layout` (layout.ex:63) still carry `held < target`; fold into `path_steps/1` or record why not (frontend, qa).
- `ApiJSON.hours(nil)` guard untested (qa).
Other: demo_live.ex:57 `start_async` without `supervisor:` (architect, TASK-067); `year_mark/2` returns an integer in one clause and a string in another (qa).
Carried from round 1, still open: TASK-054 `Calendar.take/3` invalid-UTF-8 loop; TASK-056 red-run entries name no case; `Paths.versions/1` unbounded.
