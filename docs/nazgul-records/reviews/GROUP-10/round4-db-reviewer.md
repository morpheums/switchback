---
verdict: CHANGES_REQUESTED
confidence: 88
review_token: 9c76b7ba063af7f9
---

GROUP-10 round 4 (TASK-060, docs only). Read-only.

BLOCKING (HIGH, confidence 90): docs/owner-todo.md:341 names home-folder paths ~/[folder] and ~/[folder] in a tracked file. History cannot be rewritten. Old list carried the same text; this diff re-adds it. Fix: path-free wording, e.g. "Two empty folders sit next to the project's parent folder (dated March and [redacted]). Delete them if they are yours; the build may not write outside this folder."

CONCERN (LOW, fact confidence 95): docs/owner-todo.md line 336 says CHECK constraints and a unique index on shared skill names live only in changesets. The unique index exists (priv/repo/migrations/20261206023146_unique_shared_skill_name.exs:5-8, skills_shared_name_index, where learner_id IS NULL). CHECK constraints are still absent. Reword.

CONCERN (MEDIUM, confidence 70, pre-existing, not in diff): lib/switchback/skills/skill.ex:49 unique_constraint(:name) looks for skills_name_index, but the index is named skills_shared_name_index; a duplicate shared name would raise Ecto.ConstraintError. Custom skill names are outside the partial index. Not blocking for a docs-only diff.

PASS: failure-row tests exist (checked row 4 anthropic_test:108,119, retry_test:24-43, coach_live_test:252,346); extensions built/not built match design section 10 (tiers.ex, distance_badge.ex, paths.ex restore_version/2, planning/diff.ex, calendar.ex, /path.ics router.ex:34, /api/profile|gap|path router.ex:23-25, telemetry.ex, LiveDashboard under dev_routes router.ex:47-53); path history with Restore real (path_live.ex:167-181, 605-612; paths.ex:310-336); resume-token bearer claim matches api_controller.ex:38-39; no other home paths, emails or tokens; agent-decisions TASK-060 entry consistent with plan.md:810.

Out-of-scope candidate: owner-todo sections on Nazgul plugin behaviour not verified.
