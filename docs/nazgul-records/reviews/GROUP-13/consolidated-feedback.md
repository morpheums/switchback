# GROUP-13 consolidated feedback
Verdicts: architect APPROVE 85, code APPROVE 80, security APPROVE 88, db APPROVE 86, frontend APPROVE 80, qa CHANGES_REQUESTED 80.
Adversarial cross-check: not eligible (the one blocker is MEDIUM, not HIGH, not security).

## Blocking
- QA: delete test "the helper bar fills its 72px track" at test/switchback_web/live/gap_live_test.exs:581-591 (CSS-class assertion). Introduced in 476dbca (TASK-095, Group 12). No Group 13 task owns this file; TASK-096..099 are not implicated.

## Non-blocking, grouped by task
TASK-097: work-log D8-D11 line joins in .worklog/README.md (also flagged by architect, code); stale editor_check comment (tools.ex); note/1 silently drops non-string evidence (return error); BodyParser maps read errors to -32700 (use -32600), 100KB read before auth (consider 32_000), filter_parameters for evidence/answer_quote; initialize negotiates only first legacy revision; Protocol lacks @spec; tests: Mcp-Name on prompts/get, discover cacheScope/ttlMs pinned, "today" substring, learner_id param ignored, 413/non-object arguments, log-absence of token, todays_session dispatch test, skip-check isolation cause; TASK-097 manifest counts.
TASK-096: record_session does not rename agent row (test); blank evidence / 300-accepted tests; source enum has no CHECK (accept).
TASK-098: SessionBrief caps / day_off tests; nested case readability.
TASK-099: Copy token should be variant="solid" (one primary action, conf 70); manual fallback on clipboard denial (conf 65); busy state; promise timeout; AgentToken not attached to /dev/demo (add to DemoLive on_mount); full-command assertion in agent_connect_test.
Out of scope candidate: coach store_plan_version rescue swallows failure.
