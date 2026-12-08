# TASK-073 consolidated feedback

Result: all six reviewers APPROVE (qa after orchestrator verification). No blocking findings.

## Dropped / downgraded
- QA finding "GitHub test can PASS a rate-limited scan": downgraded. The test asserts a github-sourced profile row with evidence exists, which is the stated criterion; skipped repos do not make that false.
- QA finding "no red-run evidence for test/live/* and test_helper.exs": dropped, owner decision logged in docs/agent-decisions.md (26d7e36).

## Non-blocking follow-ups (suggested)
1. switchback.live.ex:114-125: run the key-shape scan even when tests fail (try/after).
2. Restore is incomplete for the real key: runtime.exs:14 sets it in app env at boot, System env never cleared; update the stale runtime.exs:5 comment; also scan for the literal key value, not only sk-ant-.
3. Mix task bypasses the test alias (ecto.create/migrate); README: do not run alongside another mix test; name summary.txt and the non-zero exit rule.
4. coach_test.exs L3: assert map_size(index) == 3; L4 source :answer vs :coach wording.
5. Unknown CLI switches ignored; call-cap refusal reports as :connection.
6. Process: the dispatch unit is TASK-073, but config granularity is group and resolve_review_unit returns GROUP-1 for this task; the .dispatch.json and evidence sit in nazgul/reviews/TASK-073, so the DONE gate may look in GROUP-1.
