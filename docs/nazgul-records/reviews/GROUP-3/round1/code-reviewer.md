---
verdict: CHANGES_REQUESTED
confidence: 85
review_token: d44ee243d1505777
---
# Code review GROUP-3 (condensed)
BLOCKING:
1. TASK-014/TASK-015 discarded {:error,_} results: profile_live confirm_profile_skill in update_row/confirm/confirm_all/remove/add_skill; goal_live remove_goal_skill (HIGH, 85).
2. TASK-014/TASK-015 bang get_skill! and String.to_integer on client ids crash the LiveView (HIGH, 80).
3. TASK-009/012 minutes range mismatch (known, 90).
4. TASK-011/012/014/015 N+1 build_row (known, widened to GoalLive, 90).
Non-blocking: set_goal silently drops template skills not found (TASK-012); misleading error messages; with/|| true tricks in learners.ex; ~p rule for stage paths and brand link (TASK-008); touch_last_seen unused; Repo.get! re-fetch in set_time_budget; GitHub door drops username (TASK-013); missing @doc on GoalBand; small idiom points.
