---
verdict: CHANGES_REQUESTED
confidence: 82
review_token: d44ee243d1505777
---
# Architecture review GROUP-3 (condensed)
Layering sound; no web->Repo, no lib->web, no GenServer/ETS, one live_session, sticky coach nested.
BLOCKING:
1. TASK-009/TASK-012 learner.ex changeset/2 allows minutes_per_day 1..480 vs budget_changeset 10..240 (MEDIUM, 90). Make 10..240, ideally drop minutes/weekdays from changeset/2 cast.
2. TASK-011 (API), TASK-014, TASK-015 N+1 get_skill! per row in build_row (profile_live.ex, goal_live.ex); preload :skill in list_profile/1 and list_goal_skills/2 (MEDIUM, 85).
Non-blocking: unscoped get_skill!/get_by_name not cross-learner reachable in this group; duplicate nil-scope guard (add :require_scope on_mount); non-atomic double calls in update_row; GoalBand string parsing belongs in Tiers; scope stale after set_time_budget; coach id "coach-live" vs design "coach" should be logged; CoachLive has no learner scope yet (group 4).
