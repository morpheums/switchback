---
status: CANCELLED
---
# TASK-077: Coach confirms imported levels (owner decision 2026-12-06): after a GitHub or CV import, Skill profile offers "Check these levels with the coach"

## Metadata
- **ID**: TASK-077
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-076
- **Files modified**: ["lib/switchback_web/live/profile_live.ex", "lib/switchback_web/live/coach_live.ex", "lib/switchback_web/components/*.ex", "lib/switchback/coach/*.ex", "lib/switchback/learners.ex", "test/switchback_web/live/profile_live_test.exs", "test/switchback_web/live/coach_live_test.exs", "test/switchback/coach/*_test.exs", "test/live/coach_test.exs", "README.md", "docs/agent-decisions.md", ".worklog/README.md"]
- **Traces to**: owner decision 2026-12-06; design 6.3 (system prompt and tool list fixed inside a conversation); design deviation D16
- **Retry count**: 0/3
- **Created at**: 2026-12-06T15:00:23Z
- **Source**: manual (via /nazgul:task add)

## Description
Coach confirms imported levels (owner decision 2026-12-06): after a GitHub or CV import, Skill profile offers one quiet action "Check these levels with the coach" (also reachable from TASK-075's thin-data notice).

It opens the coach with a fixed starter message naming the imported skills and their evidence. The coach asks a few short questions per skill (offer_replies for quick answers) and sets only the levels the person confirms, through the existing update_profile tool, recorded with source answer. A level is never changed silently or without the person's confirming reply.

No new tool unless update_profile cannot express it (it already takes basis answer, and `ProfileSkill` already has the `:answer` source). The system prompt stays fixed (design 6.3): the instructions go in the starter message. After the check, the profile rows show the confirmed level and source.

Tests (scripted coach, Req.Test): the action appears only after an import and sends the starter naming the imported skills; a scripted confirm turn calls update_profile and the row shows the new level with source answer; an imported row the person did not confirm keeps its inferred level and source.

Live check: add an L7 to test/live/coach_test.exs (one scripted user answer confirming one skill's level; assert the profile row changed and source is answer), within the 20-call cap.

Design deviation: log D16 in .worklog/README.md (terse; keep the log under 200 lines) and docs/agent-decisions.md; commit ends with 'Decision: D16'.

Depends on TASK-076 (one implementer at a time).

Files: lib/switchback_web/live/profile_live.ex, lib/switchback_web/live/coach_live.ex, lib/switchback_web/components/*.ex, lib/switchback/coach/*.ex, lib/switchback/learners.ex, test/switchback_web/live/profile_live_test.exs, test/switchback_web/live/coach_live_test.exs, test/switchback/coach/*_test.exs, test/live/coach_test.exs, README.md, docs/agent-decisions.md, .worklog/README.md

## Acceptance Criteria
- [ ] After a GitHub or CV import, Skill profile shows one quiet action "Check these levels with the coach"; it is absent when nothing was imported. TASK-075's thin-data notice links to the same action.
- [ ] The action opens the coach panel and sends a fixed starter message naming each imported skill and its evidence.
- [ ] The system prompt and tool list are unchanged (design 6.3); the confirm instructions live in the starter message. No new coach tool unless update_profile cannot express the change (record why in docs/agent-decisions.md if one is added).
- [ ] The coach asks short questions per skill, offering quick answers through offer_replies.
- [ ] A level changes only on the person's confirming reply, through update_profile with source answer; no level is changed silently.
- [ ] After the check, profile rows show the confirmed level and source answer; unconfirmed imported rows keep their inferred level and import source.
- [ ] Tests (scripted coach, Req.Test, select by element id): the action appears only after an import and sends the starter naming the imported skills; a scripted confirm turn calls update_profile and the row shows the new level with source answer; an imported row the person did not confirm keeps its inferred level and source.
- [ ] Live check: L7 added to `test/live/coach_test.exs` (one scripted user answer confirming one skill's level; asserts the profile row changed and its source is answer), keeping the suite within the 20-call cap.
- [ ] The action follows DESIGN.md's "Clean and readable" rules: quiet, one primary action per screen stays intact.
- [ ] D16 logged in `.worklog/README.md` (before `## Anything else`, terse, log stays under 200 lines) and in `docs/agent-decisions.md`; the commit carrying it ends with `Decision: D16` on the last line after the co-author line.
- [ ] README mentions the coach check of imported levels.
- [ ] Tests are meaningful only (owner rule): one per behaviour, no static-copy or CSS assertions.
- [ ] `mix precommit` passes.

## Implementation Notes
_To be filled by implementer._
