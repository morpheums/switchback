# GROUP-6 consolidated feedback, round 2
Pre-checks (main worktree): mix test 657 passed, format clean, compile --warnings-as-errors clean, credo --strict no issues. Known retry_test.exs type warning (TASK-034) is not a Group 6 finding.
Verdicts: code APPROVE 88, frontend APPROVE 85, architect APPROVE 90 (ScheduleView purity confirmed). Security, db and qa approvals from round 1 stand.
Blocking: none. Round-1 blockers resolved: TASK-031 in 3cc9c1f (schedule maths in Planning.ScheduleView), TASK-032 in b319580 (dead have-need chart deleted).

## Non-blocking, worth later tasks
- Aria sentence and summary copy live in ScheduleView; move to the component or record the split as deliberate (frontend, 60).
- Add a freed-span test under one week; the current test restates the formulas (code, 70).
- Rename freed/5 param in schedule_chart.ex:324; consider a struct for ScheduleView.build/2; drop unused @type span.
- docs/owner-todo.md:131 is stale about have_need_chart.
- Round-1 non-blocking list, Progress pin and Up/Down roving keys are filed on TASK-059.
