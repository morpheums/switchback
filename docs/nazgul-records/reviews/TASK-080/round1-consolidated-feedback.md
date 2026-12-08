# TASK-080 consolidated feedback
Verdicts: architect APPROVE 88, security APPROVE 90, qa APPROVE 76, db APPROVE 80, frontend APPROVE 78, code CHANGES_REQUESTED 82.
## Blocking (verified)
1. lib/switchback/skills/rubric.ex:32-34 Rubric.names/0 is dead (grep: no callers; profile_live.ex:23 recomputes). Delete it, or delegate and use it.
## Non-blocking
- GoalLive duplicate level names (logged); add drift test or use Skills.level_rubric/0.
- GitHub repo span still stored/served as years (tools.ex:442, api_json.ex:59, Years column); alternative years: nil at intake.ex:140. Owner to confirm.
- Rubric wording: L5 recency "using it now" breaks the "used in the last N" pattern; L5 "you set how it is used" unclear; L1 "any time" vague; note "count as much" mild overclaim.
- Tests: prompt_test.exs:14-16 literal phrases; cv_test.exs:83-84 weak "evidence"; hand capture misnames start_live_test case.
- skills.ex:144-152 delegates between private fns; disclosure trigger quiet vs DESIGN 3.8; worklog D1-D12 reformat.
## Dropped false findings
None.
