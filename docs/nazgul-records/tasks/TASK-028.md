---
status: DONE
---
# TASK-028: Coming back: land on today, since-last-visit summary, resume link

## Metadata
- **ID**: TASK-028
- **Group**: 5
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-027
- **Delegates to**: none
- **Files modified**: ["test/switchback_web/live/coming_back_test.exs", "test/switchback_web/live/start_live_test.exs", "lib/switchback_web/live/start_live.ex", "lib/switchback_web/live/progress_live.ex", "lib/switchback/paths.ex", "lib/switchback_web/learner_auth.ex", "lib/switchback_web/components/layouts.ex", "lib/switchback_web/controllers/resume_controller.ex", "lib/switchback_web/controllers/start_controller.ex", "lib/switchback_web/router.ex", "lib/switchback/learners.ex", "test/switchback/paths/progress_test.exs", "test/switchback_web/components/layouts_test.exs", "test/switchback_web/controllers/start_controller_test.exs"]
- **Wave**: 17
- **Traces to**: R6, AC6; design 5.1 step 8, 5.8 #10, 5.9
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: a6c21966eacc221e18838fb10000268df8f158cb
- **UI task**: yes, builds to the revised look and docs/design/improvements.md

## Commits
- 7e6308e6b7f46b083f6596c1566849516176960f test: coming back, resume link, account popover and Start over
- 640d0d628bec794d6ea5001cc4eb1e299e8f8f26 test: keep the coming-back tests to behaviours
- a67d63f565207162424c2dbfa17743bbf1f08c46 feat: land returning learners on Progress with a since-last-visit summary
- b25ece3eab6a41b7a91e65a6a2018811cd3dc387 feat: account popover, resume link copy, Start over dialog, invalid link bar
- fc4fa4bb26657064abef106bb6e06c1da17cfc4e test: the invalid resume link test lives with Start, once (coordinator)

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/live/coming_back_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: a6c21966eacc221e18838fb10000268df8f158cb
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/coming_back_test.exs` in a detached worktree at `a6c21966eacc221e18838fb10000268df8f158cb`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 3s
  - captured-by: scripts/red-run.sh at 2026-12-05T22:05:37Z
- red-run: test/switchback/paths/progress_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: a6c21966eacc221e18838fb10000268df8f158cb
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/paths/progress_test.exs` in a detached worktree at `a6c21966eacc221e18838fb10000268df8f158cb`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 9s
  - captured-by: scripts/red-run.sh at 2026-12-05T22:03:45Z
- red-run: test/switchback_web/live/start_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: a6c21966eacc221e18838fb10000268df8f158cb
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/start_live_test.exs` in a detached worktree at `a6c21966eacc221e18838fb10000268df8f158cb`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 3s
  - captured-by: scripts/red-run.sh at 2026-12-05T22:05:33Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Opening `/` with a learner who has a goal goes to Progress check; without a cookie or valid link it shows Start (design 5.9). `Paths.since_last_visit(scope, today)` returns sessions missed since `last_seen_at`, how far the dates moved, the finish date and the diff if the path changed; Progress shows it as a short summary, then `Learners.touch_last_seen/2`. The resume link is shown with a copy control (colocated hook or `JS` only) and "Start over" is available.

**Look and states (owner-approved 2026-12-05; moved here from TASK-065).**
- **Account popover** (DESIGN 3.1, 3.25), on the shell's account button. It is a native `popover`, 280 wide. It holds:
  - "Copy resume link", confirmed by the toast "Resume link copied. Open it in another browser to pick up here.";
  - "Start over".
- **Start over** (DESIGN 3.29 item 6) is a native `<dialog>` opened with `showModal()`:
  - Esc cancels.
  - "Cancel" has focus when it opens.
  - "Start over" is a default button with a danger outline. It is the only one in the app.
  - Focus returns to the account button.
  - Wording: "Start over?" then "This browser forgets your profile, goal, path and progress. Only your resume link can bring them back."
  - Start over drops the browser's tie, the cookie. It does not delete data, so the resume link still works.
- **Invalid or expired resume link** (DESIGN 3.24): it lands on Start with a bar under the shell, `role="alert"`, with a close button: "That resume link is no longer valid. Resume links last 180 days. You can start a new path here."
- **Coming back:** the Progress "Since …" summary already exists (TASK-027's missed-days banner). Use `Paths.since_last_visit/2` for it if that adds the finish move and the diff. Do not build a second banner.

Wording comes from `docs/design/states.html`, word for word.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Test: a returning learner (session cookie) lands on Progress check with today's session
- [ ] Test: the resume link opens the same learner in a fresh session; Start over returns to Start
- [ ] Summary and resume link follow the revised look (docs/design/learning-path.html after TASK-005), DESIGN.md tokens and component specs, and the accepted improvements in docs/design/improvements.md (TASK-006) and the accepted UX-n items for Coming back

## Pattern Reference
- lib/switchback_web/learner_auth.ex (TASK-010)
- lib/switchback_web/live/progress_live.ex (TASK-027)

## File Scope

**Creates**:
- test/switchback_web/live/coming_back_test.exs

**Modifies**:
- lib/switchback_web/live/start_live.ex
- lib/switchback_web/live/progress_live.ex
- lib/switchback/paths.ex
- lib/switchback_web/learner_auth.ex

## Traceability
- **PRD Acceptance Criteria**: R6, AC6; design 5.1 step 8, 5.8 #10, 5.9
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
- `Paths.since_last_visit/2` (nil when nothing to say) feeds the one Progress "Since ..." banner; `moved` is the missed study-day count (the schedule only moves forward); `diff` is stored-version change since the visit.
- The visit before today rides in the session key `previous_visit` (set by the plug on the first request of a day) and `on_mount` puts it into `scope.learner.last_seen_at`, because the plug's own touch would otherwise make last_seen always today. `touch_last_seen` stays in the plug.
- `/` redirects (push_navigate) to `/progress` when the learner has a goal.
- Account control is a native popover (280 wide) with a colocated hook `.Account`: clipboard copy, toast (8 s, paused on hover/focus), `showModal()` dialog, focus back to `#account` on close. Cancel has `autofocus`.
- Start over reuses the existing `DELETE /start-over` (ResumeController, form with CSRF and `_method=delete`); no new route or controller needed. Data is untouched.
- Invalid link: controller flash text now has the full wording; StartLive hides it from the flash group and draws `#resume-bar` through the new `:bar` slot of `Layouts.app`. `Layouts.app` gained `head` to keep the running head off Start now that Start passes `current_scope`.
- BLOCKED by file scope: `test/switchback_web/live/start_live_test.exs` test "an invalid resume link shows its error flash calmly" asserts the old `#flash-error`; it is superseded by coming_back_test and needs removing (add the file to Files modified). One test fails until then.
- layouts_test.exs was changed then reverted (rule 13), so it has no red-run entry.

## Review Results

### Attempt 1
