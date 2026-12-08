# GROUP-14 consolidated feedback
All six reviewers APPROVE. No blocking findings (nothing >=80 confidence at HIGH/MEDIUM). Non-blocking items for a follow-up:
- grading_eval_test.exs: per-case tests assert nothing; add `refute recorded == :shown` for expected :not_shown cases (qa 70). Rename test titles to what they do.
- live_harness_test.exs: derive the 7/6 counts in the ceiling pin; drop lines ~174-175 fixture-wording asserts; split pure EvalScore tests into an async file.
- Remove unused Evals.of_kind/1 and dead to_atom clause in grading_eval_test.exs.
- anthropic_test.exs: use a named telemetry handler.
- switchback.live.ex moduledoc: worst case is 161, ceiling 168; reword.
- docs/agent-decisions.md TASK-101: stale ceiling arithmetic (49/97/104).
- TASK-100 red-run entries name no failing case (qa 65).
