# GROUP-10 round 6 (TASK-067 test audit)

Verdicts (token 23b9af38300ae1f3): architect APPROVE 88, security APPROVE 90, qa APPROVE 80, db APPROVE 85, frontend APPROVE 72, code APPROVE 80. No blocking findings. Unit verdict: APPROVED.

## Dropped finding (recorded reason)
The first code-reviewer pass returned CHANGES_REQUESTED/80 on one finding: the unused `import Phoenix.ConnTest, only: [get: 2]` at test/support/import_helpers.ex:4 "emits a warning that fails precommit". Verified false as a build defect: `MIX_ENV=test mix compile --force` emits no warning, and precommit passed. The line is dead code (no `get(` call), a cosmetic nit. The code-reviewer was re-dispatched with that fact and a fresh brief, and returned APPROVE/80, which is persisted. The `@endpoint` attribute claimed unused by the qa-reviewer is read by `live/2`; not a defect.

## Non-blocking concerns (for the coordinator, all below the gate)
1. test/support/import_helpers.ex:4: delete the dead `import Phoenix.ConnTest` line (qa, frontend, code).
2. import_test.exs (~diff 2304) and start_live_test.exs (~diff 3365): `assert_receive {:held, request}` uses the 100 ms default; add `@await` (qa 50, code 65).
3. loop_test.exs:58: `custom_skills/0` counts all skills; rename `skill_count/0` (code 70).
4. Coverage losses worth one cheap test each (verified: no `#coach-toggle` test remains):
   - coach-toggle button role and aria-controls="coach" (frontend 65);
   - exactly one h1 per page, replacing the deleted screens_smoke_test (frontend 60);
   - `skills.learner_id` FK raises on SQLite, and `kit_id` unique (db 70);
   - aria-describedby=start-github-help and nav#stages aria-label (qa 40).
5. CV-never-stored test depends on Plug.Upload internals (ETS table Plug.Upload.Path, PartitionSupervisor lookup, live_view_upload-* glob). Justified (no public API); add a one-line "recheck on Plug bump" comment (architect 70).
6. Style: parenthesise `dates =~ ~r/.../ == (...)` in path_live_test; clunky `&&` assertion in learner_auth_test; `last_request(acc \\ nil)` public accumulator in coach_script.ex:61; truthy-only font assertion in design_system_test; skill_icon title overclaims "whatever its kind".
7. Notes in TASK-067 Pass 4 say the README is out of scope and stale; afcfd67 updated it inside this task.

## Out of scope for blockers (per brief)
Red-run override (owner-approved); tool-error rollback (does not exist by design 5.7).
