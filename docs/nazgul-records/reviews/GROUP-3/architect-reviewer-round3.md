---
verdict: APPROVE
confidence: 86
review_token: 881dc48a48f400f1
---
Architecture review GROUP-3 round 3. Blocking: none. Web layer reaches data only through contexts; Intake.CV is pure; CV read runs under start_async on Switchback.TaskSupervisor with ref-matched progress; Intake.Handoff removed, no GenServer/ETS added; Tools.dispatch keeps scope first, :source is server-side. Non-blocking: run_opts read duplicated in start_live and coach_live (move to a Coach.run_opts/0); orphan learner row when a CV read fails or finds nothing; task outlives the LiveView (bounded by deadline_ms); skipped count includes validation failures though the toast says outside the skill graph.
