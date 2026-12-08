---
status: DONE
---
# TASK-010: LearnerAuth on_mount hook, live_session, resume and start-over routes

## Metadata
- **ID**: TASK-010
- **Group**: 3
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-008, TASK-009
- **Delegates to**: none
- **Files modified**: ["lib/switchback_web/learner_auth.ex", "lib/switchback_web/controllers/resume_controller.ex", "test/switchback_web/learner_auth_test.exs", "test/switchback_web/controllers/resume_controller_test.exs", "lib/switchback_web/router.ex"]
- **Wave**: 5
- **Traces to**: R6, AC6; design 5.9, 6.1, 6.4
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T15:00:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 74f8ac025f0fdc4a9e2d27c33ea23129ecb9bf0f
- **UI task**: yes, builds to the revised look and docs/design/improvements.md

## Commits
909e1649d3cff6d884fcbd66ed9ca9e28410b1d2
e7e3084b44bd6dd33b20c2587e313e4111260d63
2a9f074dc3572359e77d09b17b022dc57ebf6f78
dd68b05be7c1fde3ab371b9102b5edc1c88b195f

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/learner_auth_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 74f8ac025f0fdc4a9e2d27c33ea23129ecb9bf0f
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/learner_auth_test.exs` in a detached worktree at `74f8ac025f0fdc4a9e2d27c33ea23129ecb9bf0f`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 1s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:28:09Z
- red-run: test/switchback_web/controllers/resume_controller_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 74f8ac025f0fdc4a9e2d27c33ea23129ecb9bf0f
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/controllers/resume_controller_test.exs` in a detached worktree at `74f8ac025f0fdc4a9e2d27c33ea23129ecb9bf0f`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 2s
  - captured-by: scripts/red-run.sh at 2026-12-05T18:28:12Z
<!-- red-run.sh:end -->

## Merge Evidence
- merge TASK-010: c473bfb; GROUP-3 review fixes merge: da42938 (round 2 approved)

## Description
`SwitchbackWeb.LearnerAuth`: a plug that reads the learner id from the signed session and an `on_mount(:mount_scope, ...)` hook that assigns `current_scope` (`%Scope{}`) or nil. Create one `live_session :learner, on_mount: [{SwitchbackWeb.LearnerAuth, :mount_scope}]` in the router for every page (design 6.4: all pages share one live_session so the sticky coach survives).
`GET /resume/:token` verifies the token, puts the learner id in the session and redirects to `/`; an invalid token shows a flash and goes to Start. `DELETE /start-over` drops the session tie (design 5.9). Trim the router's commented-out generator blocks.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] A valid resume link restores the learner in a fresh conn; an invalid one does not (controller tests)
- [ ] LiveViews in the live_session receive `current_scope` from the session cookie (hook test)
- [ ] Start over clears the session and the next visit has no learner

## Pattern Reference
- lib/switchback_web/router.ex:17-21
- lib/switchback_web/plugs/keyless_dev_tools.ex (plug shape)
- test/support/conn_case.ex

## File Scope

**Creates**:
- lib/switchback_web/learner_auth.ex
- lib/switchback_web/controllers/resume_controller.ex
- test/switchback_web/learner_auth_test.exs
- test/switchback_web/controllers/resume_controller_test.exs

**Modifies**:
- lib/switchback_web/router.ex

## Traceability
- **PRD Acceptance Criteria**: R6, AC6; design 5.9, 6.1, 6.4
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1

## Review Results

### Attempt 1
