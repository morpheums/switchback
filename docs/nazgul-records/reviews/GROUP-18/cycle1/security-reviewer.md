---
verdict: APPROVE
confidence: 84
review_token: 2719563adb83217f
---
Scope: coach tools and prompt, learners, paths, skills, params, the coach switch in coach_live, path_budget, and new handle_event clauses in goal, profile and progress LiveViews. Skipped: tests, docs, other LiveViews, CSS.

Required fixes: none.

Checked and passing
- Scoping: every new context function takes the scope first. `Learners.revert_profile_skill/2` refuses a row whose learner_id is not the scope's; the `before` row comes from server-held socket state; a cross-learner test exists. `change_goal/2` sets learner_id on the struct. `set_coach_on/2` takes the id from the scope; `coach_on` is never cast. `preview_target`, `preview_completion`, `target_impact`, `load/2` read through scoped inputs and store nothing.
- Coach switch (TASK-117): the "switch" event takes no client value, flips the server's own assign, is ignored while status is :off, stops a running turn through cancel_async. `can_send?` requires `on`. A failed save shows "Not saved". Migration adds coach_on null: false default true.
- Coach tools: `stack_needs_role` returns an error to the model and writes nothing; the rescue in `store_plan_version` is narrowed and logs only the struct name; the prompt change only asks for plain text.
- Params: `pin_target/3` goes through parse_id and a lookup in the page's own map. `apply_level` and `add_save` use scoped writes and socket state. No String.to_atom, raw( or System.get_env among added lib lines.
- Secrets: no home-folder path, sk-ant or ghp_ token, or email found in any added line, including docs, .impeccable and DESIGN.md.
- Transactions: Repo.transact returns error tuples instead of raising, removing a crash path that could put learner text in a crash report.

Non-blocking
1. Known item 1 (midnight): cosmetic staleness, no data risk.
2. Known item 2 (rename-only goal change): goal name is not in the comparable snapshot; other tabs show the old name until reload. Not a security or data-loss issue.
3. Known item 3: test-only.
4. `set_coach_on/2` Repo.get then change without a lock; harmless race for a boolean.
5. `Paths.prune_waivers` hides a failing write behind a warning; the next sync retries.
6. `change_goal_skill/1` builds a changeset with no learner; validation only, `add_goal_skill/2` stays scoped.
