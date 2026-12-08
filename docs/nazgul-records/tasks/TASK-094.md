---
status: DONE
---
# TASK-094: Skip check flow in the coach panel: Coach.SkipCheck starter and request, the code card, the "I don't know" reply button

## Metadata
- **ID**: TASK-094
- **Group**: 12
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Priority**: high
- **Depends on**: TASK-093
- **Delegates to**: none
- **Files modified**: ["lib/switchback/coach/skip_check.ex", "lib/switchback_web/live/coach_live.ex", "lib/switchback_web/components/coach_components.ex", "lib/switchback_web/components/code_card.ex", "test/switchback/coach/skip_check_test.exs", "test/switchback_web/live/coach_live_test.exs", "docs/agent-decisions.md", "docs/owner-todo.md"]
- **Wave**: 53
- **Traces to**: addition sections 6.1 (bullets 1-3), 6.4; first design 6.4 (sticky coach), D15, D18
- **Created at**: 2026-12-07T01:56:51Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: f514c4b7fc7b07949c926f16a8c512c86cb63217
- **Decision**: none (D19 is logged by TASK-091)
- **UI task**: yes (the code card follows DESIGN.md: monospace, plain, labelled; one primary action)

## Commits
1e85bd3bb44537380e21981ee12d2acd8cc6f63a
ef01786

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/coach/skip_check_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: f514c4b7fc7b07949c926f16a8c512c86cb63217
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/skip_check_test.exs` in a detached worktree at `f514c4b7fc7b07949c926f16a8c512c86cb63217`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 179s
  - captured-by: scripts/red-run.sh at 2026-12-07T04:16:25Z
- red-run: test/switchback_web/live/coach_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: f514c4b7fc7b07949c926f16a8c512c86cb63217
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/coach_live_test.exs` in a detached worktree at `f514c4b7fc7b07949c926f16a8c512c86cb63217`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 128s
  - captured-by: scripts/red-run.sh at 2026-12-07T04:23:07Z
<!-- red-run.sh:end -->

### Per-case hand capture (red-run.sh named no case; both files exit 1 at base)
Run in a detached scratch worktree at f514c4b7fc7b07949c926f16a8c512c86cb63217 with the two changed test files copied in (since removed). 45 of 54 passed; exactly these 9 new cases failed with UndefinedFunctionError (`SkipCheck.starter/1`, `subscribe/1` or `request/1` undefined):
- skip_check_test.exs: "starter lists at most three steps ...", "starter leaves out a checked step ...", "starter is none without a goal", "a request reaches only a process subscribed on the same transport"
- coach_live_test.exs: "skip check a request begins the run ...", "with nothing to check the panel says so ...", "shown code is drawn escaped in a card ...", "clicking I don't know sends a reply run", "a run that showed no code offers no I don't know"
<!-- Filled by scripts/red-run.sh before IN_PROGRESS -> IMPLEMENTED: one entry per changed test file, each failing at base. -->

## Merge Evidence
- Coordinator commit ef01786: the action list's tool words gain `show_code` ("Showed you a piece of code") and `record_skip_check` ("Recorded a skip check"). The panel now says a check was recorded, or not done, without relying on the model's text. The "clicking I don't know" test asserts the line, and the assertion was red before the change. red-run.sh was re-run on coach_live_test.exs and confirmed RED at f514c4b. Merged `--no-ff` at df7197f. `mix test` passed 854, with 33 excluded.

## Description
Piece B of the addition, the coach flow and the panel (sections 6.1 and 6.4). It follows the levels check (`Coach.Walkthrough`, D18) closely.

1. **Starter.** Add `SkipCheck.starter(scope)` to `lib/switchback/coach/skip_check.ex`.
   - It takes up to three open steps of the current plan that have a skip credit and no check yet. A row whose check was cleared counts as unchecked.
   - Largest first, by the step's remaining hours. This resolves "largest" in 6.1.
   - It returns `{:ok, text}` or `:none`.
   - The text is fixed. It names each step (skill id, name, credit percent and its source skill) and tells the coach the steps:
     - one step at a time;
     - `show_code` with a short piece of the target skill (a config file, a command or a short scenario for a skill that is not code);
     - one question that real carry-over would answer;
     - do not teach before the answer;
     - after the reply, `record_skip_check` with a verdict, the quoted words that decided it and one sentence why.
   - `SkipCheck.shown/0` is the learner-facing label: "Check what I can skip".
2. **Request.** Add `SkipCheck.request(transport)` and `SkipCheck.subscribe(transport)`, mirroring `Walkthrough.request/1`. Use a topic of its own that only `CoachLive` subscribes to. The page LiveViews subscribe to the Walkthrough topic and have no catch-all `handle_info`. A new message on that topic would crash them.
3. **CoachLive.** It handles the request as it handles `:check_levels` (coach_live.ex ~115, ~154): it begins a turn with the starter and the learner-facing label. With `:none`, the panel says there is no step with a skip credit left to check, and makes no call. The reply rule is unchanged (TASK-087): a typed or clicked message is a reply and a starter is not. Add no flow field.
4. **Code card.** A run's shown code (from TASK-093's loop result) is drawn as a monospace card with its label, for example "Elixir · parsed" or "TypeScript · not checked", and the caption. Put the card in a new component module, `SwitchbackWeb.CodeCard` (`lib/switchback_web/components/code_card.ex`), with attr declarations. `coach_components.ex` is already 594 lines. Code is interpolated, never rendered raw. Wrap the `<pre>` in `phx-no-curly-interpolation` only if it needs literal braces; dynamic code goes through `{...}`, which escapes.
5. **"I don't know".** Whenever a run returns shown code, the panel offers an "I don't know" reply button (`SkipCheck.dont_know/0`) beside any the model offered. Clicking it is a reply (`replied: true`).

Follow the Standing rules in nazgul/plan.md and DESIGN.md (one primary action per screen; a checked state is never shown by colour alone).

## Acceptance Criteria
- [ ] SkipCheck tests: the starter lists at most three steps, largest first. It leaves out steps with no credit and steps already checked. It returns `:none` when nothing is left. A CoachLive test: a skip-check request begins the run with the starter. With nothing to check, the panel says so and the Anthropic stub gets no request.
- [ ] A CoachLive test with a stubbed run that calls `show_code`: the card shows the code and its label (by element id). The "I don't know" button is offered, and clicking it sends a reply run with `replied: true`. Code text with HTML in it is escaped.
- [ ] Gates: `mix precommit` passes. Comments are one line and only where the why is not obvious. No API key is read, printed or stored. Every model call in tests goes through `Req.Test` stubs.

## Pattern Reference
- lib/switchback/coach/walkthrough.ex (starter, request, subscribe, topic)
- lib/switchback_web/live/coach_live.ex:115-175 (`:check_levels` handling, `begin_turn` with `shown:`), 132-147 (where a run's replies are settled)
- lib/switchback_web/components/coach_components.ex (reply buttons and the turn markup)
- test/switchback_web/live/coach_live_test.exs (the levels-check tests, `find_live_child/2`)

## File Scope

**Creates**:
- lib/switchback_web/components/code_card.ex

**Modifies**:
- lib/switchback/coach/skip_check.ex
- lib/switchback_web/live/coach_live.ex
- lib/switchback_web/components/coach_components.ex
- test/switchback/coach/skip_check_test.exs
- test/switchback_web/live/coach_live_test.exs
- docs/agent-decisions.md
- docs/owner-todo.md (only if something needs the owner)

## Traceability
- **PRD Acceptance Criteria**: addition 6.1, 6.4; goal 1, goal 2; verification item 2 (coach half)
- **TRD Component**: Coach, CoachLive (nazgul/docs/trd.md, LLM client, Frontend)
- **ADR Reference**: ADR-001; work-log D15, D18, D19

## Implementation Log

### Attempt 1
Built `SkipCheck.starter/1`, `shown/0`, `request/1`, `subscribe/1` (topic `coach_skip_check:<transport>`, message `:check_skips`); CoachLive handles it through a shared `check_flow/4` beside `:check_levels`; `SwitchbackWeb.CodeCard.card/1` (ids `coach-code-N`, `-label`, `-code`, `-caption`); `offered/1` in CoachComponents adds "I don't know" to a turn whose run returned code. Gates: mix test 854 passed, e2e 25 passed, precommit clean. Decisions in docs/agent-decisions.md.

## Review Results

### Attempt 1
