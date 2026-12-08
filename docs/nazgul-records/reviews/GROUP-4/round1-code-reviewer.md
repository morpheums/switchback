---
verdict: CHANGES_REQUESTED
confidence: 88
review_token: 1c5700e96b95bf18
---
# Code review GROUP-4
Blocking (verified against files):
1. MEDIUM (88) gap_live.ex:183-197 undo handler discards the result of Learners.add_goal_skill/remove_goal_skill; a failure clears the toast and reloads silently. Match {:ok,_} / {:error,_} and flash on error (pattern path_live.ex:89-95). Owner: TASK-022.
2. MEDIUM (90) gap_live.ex:309-310,374 gap_path/1 wraps unverified_path for "/path", which now exists (router.ex:33). Use ~p"/path" and delete the helper. Owner: TASK-022.
Non-blocking: reorder failures all reported as "not in your path" (path_live.ex:193, paths.ex:86 spec); `||` control flow in add_custom (gap_live.ex:144-160); `else _` flashes (gap_live.ex:95-104,166-180); prune_waivers drops set_order result (paths.ex:119-129); parse_minutes(nil) crash on missing "minutes" (path_live.ex:121-137,198); weekday save shows minutes error (path_live.ex:220); Estimate lacks @enforce_keys (estimate.ex:16); duplicated find_index capture in planner.ex:263,268; duplicated finish_line/pluralisation helpers; long @doc lines. Comments lean; no secrets or home paths.
