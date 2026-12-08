---
verdict: CHANGES_REQUESTED
confidence: 85
review_token: 9c76b7ba063af7f9
---

GROUP-10 round 4 (TASK-060, docs only). Read-only.

BLOCKING (HIGH, confidence 85): docs/owner-todo.md (added line in "Review concerns, not blocking", diff line 341) reads "Two empty folders sit next to the project: ~/[folder] and ~/[folder]" A home-folder path, written with a tilde, kept by TASK-060's rewrite and pushed. Earlier copy (a2ce360) carried it too. Fix: drop the literal paths, e.g. "Two empty folders sit beside the project's parent folder. They look like an unquoted path with a space. Delete them if they are yours." Re-check the file for other ~/ or /Users/ strings.

CONCERN (LOW, confidence 70): owner-todo "History popover" bullet; path_live.ex:579-615 renders a toggle (#history-toggle, aria-expanded) opening an inline ol#history-list with #restore-N buttons, not a popover. Reword to "History list (toggle on Learning path)".

PASS: coach failure states in coach_components.ex (no key, rejected key with Try again, refused, Retrying, Stopped: this took too long, Coach stopped unexpectedly, Stopped., unfinished, Stop button line 448); distance badge (distance_badge.ex, goal_live.ex:301, layouts.ex:508, tiers.ex); path history with diffs and Restore (paths.ex, planning/diff.ex, path_live.ex:167,590-615); .ics (router.ex:34, calendar_controller.ex, #calendar-export path_live.ex:846-852); JSON API (router.ex:20-26, api_controller.ex:38); LiveDashboard (router.ex:47-55, coach telemetry anthropic.ex:69,91,121, telemetry.ex:74-85); six screens routed (router.ex:38-43) and the UI strings named in the owner list exist; not built confirmed absent (no goal-from-repo UI, focus timer, streaming); design references 15 and 16.3 resolve. No other home paths, emails or key-shaped strings.

Out-of-scope candidate: stale copies of the old owner list in history (a2ce360 and earlier) carry the same path; the owner should know before the repo goes public.
