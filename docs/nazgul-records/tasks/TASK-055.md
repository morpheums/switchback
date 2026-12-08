---
status: DONE
---
# TASK-055: Extension 4: JSON API for profile, gap and path

## Metadata
- **ID**: TASK-055
- **Group**: 9
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-054
- **Delegates to**: none
- **Files modified**: ["lib/switchback_web/controllers/api_controller.ex", "lib/switchback_web/controllers/api_json.ex", "test/switchback_web/controllers/api_controller_test.exs", "lib/switchback_web/router.ex", "lib/switchback/paths.ex", "lib/switchback_web/live/path_live.ex", "docs/agent-decisions.md", "docs/owner-todo.md"]
- **Wave**: 41
- **Traces to**: design 10 ext 4
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 6304df2942510656b02b96bdb1c5b5857dc874da
- **UI task**: no

## Commits
c49823fcdbc4dc010084fb06cf008b2a1e88b0cf
f3482f7ed49bee5fc1c8c0136be4d51c94c59868

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/controllers/api_controller_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 6304df2942510656b02b96bdb1c5b5857dc874da
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/controllers/api_controller_test.exs` in a detached worktree at `6304df2942510656b02b96bdb1c5b5857dc874da`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 83s
  - captured-by: scripts/red-run.sh at 2026-12-06T01:05:23Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
`GET /api/profile`, `/api/gap`, `/api/path` in the `:api` pipeline, authorised by the resume token in an `Authorization: Bearer` header (verified with `Learners.verify_resume_token/2`); 401 JSON without it. Render through `ApiJSON`; expose only what the UI shows.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Controller tests: valid token returns the three documents; missing or bad token gives 401
- [ ] Responses contain only the token's learner's data
- [ ] Router keeps the API out of the browser pipeline

## Pattern Reference
- lib/switchback_web/controllers/error_json.ex (JSON view)
- lib/switchback_web/router.ex :api pipeline

## File Scope

**Creates**:
- lib/switchback_web/controllers/api_controller.ex
- lib/switchback_web/controllers/api_json.ex
- test/switchback_web/controllers/api_controller_test.exs

**Modifies**:
- lib/switchback_web/router.ex

## Traceability
- **PRD Acceptance Criteria**: design 10 ext 4
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
Added ApiController (bearer plug, three actions), ApiJSON (explicit field lists), `/api` scope in the :api pipeline, 13 tests. Reuses Learners.list_profile, Paths.current and Layout.build as the pages do. Extra files: docs/agent-decisions.md, docs/owner-todo.md. mix precommit: 703 tests pass.

### Attempt 2 (round 2)
Coordinator widened Files modified to paths.ex and path_live.ex for the shared path_steps rule (Group 9 round 1).
Added `Paths.path_steps/1`, used by `progress_rows`, `PathLive.rows/2` and `ApiJSON.path/1` (three copies removed). `gap/2` and `path/2` now match `{:ok, plan}` and `{:error, :no_goal}` with no catch-all and fetch the goal only in the ok branch (decision logged). `ApiJSON.step` reads hours through a `hours/1` clause pair. Tests: gap counts fixture with held, partial and new; expired-token test has a fresh-token positive control; three looped 401 tests became one table over endpoints and header variants (12 tests in the file). mix precommit: 707 pass. Fix commit f3482f7.

## Review Results

### Attempt 1
