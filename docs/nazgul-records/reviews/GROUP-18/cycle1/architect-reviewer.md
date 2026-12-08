---
verdict: APPROVE
confidence: 86
review_token: 2719563adb83217f
---
Scope: the lib/switchback/ hunks and the context/web boundary.

Architecture checks
- Dependency direction holds. No file under lib/switchback/ references SwitchbackWeb, except application.ex, which lists the settled supervision children.
- No web module calls Repo or builds an Ecto.Query. TASK-111/113 moved the budget rules into `Learners.change_time_budget/2`, and `PageContext` reads state through `Paths.stage_facts/1`.
- New context functions are all scope-first. `revert_profile_skill` also checks that the row's `learner_id` matches the scope.
- The pure core stays pure (Layout, Gap.counts, TemplateRank). `today` is passed as an argument.
- Derived-plan rule holds. `preview_target`, `preview_completion` and `target_impact` store nothing. Stored versions go through `store_if_changed`.
- `Repo.transaction` to `Repo.transact` is consistent. `compare_and_store` and `current_with_version` now return `{:error, changeset}` instead of raising.
- Coach tool changes keep the coach and the buttons on the same operations. The rescue in `store_plan_version` is narrowed. `prune_waivers` logs only the error kind.
- `Clock.today()` is called in `PageContext` (web side), as design 6.1 wants.

Known items
1. Progress open past midnight keeps old `today`: acceptable staleness limit, non-blocking.
2. Rename-only goal change sends no broadcast: leave as a documented limit; broadcasting from Learners.set_goal would make Learners depend on Paths-owned topics.
3. Goal-row e2e sandbox noise: test-only, not weighed.
4. line-graph 2.7:1: a11y's call.
5. td::after offset tied to h-12: CSS coupling only; a custom property on the row would be more robust. Non-blocking.

Non-blocking suggestions
- `Skills.stack_groups/1` calls `Seed.overlay!()` per call, re-parsing the file; cache at compile time as `Rubric` does.
- `Paths.preview_completion` mirrors the profile edit `complete_step` makes, so they can drift; share a private helper and add a preview-vs-real test.
- `Paths.strip_start/2` and `StudyDays.window/2` are only exercised through `progress/3`; pin the first-week boundary (diff 6 and 7) directly.

Required fixes: none.
