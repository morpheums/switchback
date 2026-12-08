# GROUP-9 round 1: consolidated feedback

Verdicts: architect APPROVE, security APPROVE, db APPROVE, qa APPROVE, code CHANGES_REQUESTED, frontend CHANGES_REQUESTED.
Pre-checks: mix test, format, compile --warnings-as-errors, credo --strict all pass (one unreproduced flake at coach_live_test.exs:77 in the first run only; three reruns green).
Re-open: TASK-052, TASK-053, TASK-055. TASK-051, TASK-054, TASK-056 stay IN_REVIEW.

## Blocking

1. TASK-053 (code, HIGH 80): `Paths.apply_restore/4` passes `[]` to `Learners.set_order/3`, which writes `order_waivers` unconditionally, so a restore wipes the learner's current insisted waivers. Keep the live waivers (as `apply_move` does via `live_waivers/2`, filtered to edges still broken in the restored order) and pass them as the third argument. Add a test: learner with one waiver restores a version, the waiver survives. Correct the decision entry in docs/agent-decisions.md.
2. TASK-052 (frontend, 85): delete the dead `distance_meter/1`, its `@words`/`@segments` and `@doc` from `lib/switchback_web/components/core_components.ex` (about lines 260-290). Grep confirms no caller remains. Remove the now-stale "later task" note, or mark it done.
3. TASK-055 (frontend, 82): `ApiJSON.path/1` (api_json.ex:35) re-writes the step-selection rule `held_level < target_level`, also at paths.ex:374 and path_live.ex:348. Add one context function (e.g. `Paths.path_steps/1`) and call it from ApiJSON, PathLive and paths.ex; remove the copies.

## Same-round cheap fixes (non-blocking, in the owning tasks)

- TASK-053: wrap `set_order` + `sync` in `Repo.transaction` (db MEDIUM 70, architect LOW); give `:no_change` its own info flash; add a `restore_version` clause for a missing "number" param; pair versions with `Enum.chunk_every(versions, 2, 1, [nil])` and drop the identity `recent_pair` clause; drop "By you." from the first-version note.
- TASK-052: delete the test that compares the badge to `Tiers.factor/1` and the unused `effect`-attribute test, or make the first assert against `Estimate`.
- TASK-055: match `{:error, :no_goal}` explicitly in `gap/2` and `path/2` instead of `_ ->`; give gap counts a fixture with non-zero held/new; add a positive control to the expired-token test; merge the three looped 401 tests; guard `estimates[skill_id].total`.

## Later tasks / owner notes

- TASK-052 copy "x1.25 hours" vs plain percentage wording; Restore not in the banner (UX-45) and history not a popover: needs an owner decision, record in docs/owner-todo.md.
- TASK-054: `Calendar.take/3` invalid-UTF-8 infinite loop (latent); rename the ICS test that claims "id".
- TASK-056: metric-shape test restates `metrics/0`. Red-run entries name no failing case.
- `Paths.versions/1` is unbounded (predates the group).
- Resume token is a 180-day bearer secret, no revocation (by design).
