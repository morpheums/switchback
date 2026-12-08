---
verdict: CHANGES_REQUESTED
confidence: 85
review_token: d44ee243d1505777
---
# Frontend review GROUP-3 (condensed; look fidelity not judged)
BLOCKING:
1. TASK-014/TASK-015 search panels have no empty state when a query matches nothing (profile_live ul#search-results hidden; goal_live same) (HIGH, 80). Add #search-empty and a test.
2. TASK-014/TASK-015 N+1 build_row (90).
Non-blocking: GoalBand arithmetic/parsing in web layer; GoalBand never rendered by a page; raw param parsing; level/years errors shown only in flash not by field; radio targets 20px (WCAG 2.5.8, want 24); focus lost after confirm/remove; GitHub door label overstates; Start POST forms no double-submit guard. Passes: layout wrapper, live_session, streams, to_form, aria, no raw/1.
