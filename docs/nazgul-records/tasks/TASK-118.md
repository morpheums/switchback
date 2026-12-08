---
status: DONE
---
# TASK-118: The Goal page refreshes when the plan changes elsewhere (panel J-2: W-1, T-15)

## Metadata
- **ID**: TASK-118
- **Group**: 18
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: TASK-117
- **Delegates to**: frontend-dev
- **Files modified**: ["lib/switchback_web/live/goal_live.ex", "lib/switchback_web/live/gap_live.ex", "lib/switchback_web/live/progress_live.ex", "lib/switchback_web/live/profile_live.ex", "test/switchback_web/live/*_test.exs", "docs/agent-decisions.md"]
- **Wave**: 70, after TASK-117; runs before TASK-112 (the Depends on chain sets the order)
- **Traces to**: `docs/quality/joint-signoff.md` J-2; `docs/quality/review-web.md` W-1; `docs/quality/review-tests.md` T-15
- **Retry count**: 0/3
- **Created at**: 2026-12-07T18:47:25Z
- **Claimed at**: 2026-12-07T19:05:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: 3c2ef35
- **Decision**: none (no work-log change)
- **UI task**: no (behaviour only)
- **Source**: manual (the code-quality panel's joint sign-off, docs/quality/joint-signoff.md; the owner said "Go" on 2026-12-07)

## Description
A real bug. GoalLive subscribes to no updates (`goal_live.ex:22-49`). After the coach's set-goal tool changes the goal (`coach/tools.ex:112`), the open Goal page and the shell's goal stay stale. "Set my goal from a job ad" is the page's first suggested question. Only Learning path has a test for "a change made elsewhere updates the open page".

The minimum fix:
- On connected mount, GoalLive subscribes to the same plan and learner updates PathLive already listens to, and reloads its data when one arrives.
- The shared PageSync hook is J-18 and is out of scope here.

Add one "a change made elsewhere updates the open page" test each for Goal, Gap, Progress and Profile, red first. Goal fails today. Any other page that also fails gets the same minimum fix. This task lands before TASK-112 restyles GoalLive.

## Acceptance Criteria
- [ ] With the Goal page open, a goal change made through the context, as the coach tool makes it, updates the page and the shell without a reload.
- [ ] Goal, Gap, Progress and Profile each have an "updated elsewhere" test, selected by element ids. The Goal test was captured failing at the base.
- [ ] **Checks.**
  - `mix precommit` passes.
  - Comments are one line, and only where the why is not obvious.
  - Each judgment call is logged in `docs/agent-decisions.md` with how to reverse it.
  - Commits are in the repo's style, with pushes held.

## Implementation Notes
Commit: a136041 (branch feat/FEAT-001/TASK-118).

**Changed.** `goal_live.ex` and `profile_live.ex` subscribe to `Paths.subscribe(scope)` on connected mount and handle `{:plan_changed, _}` by reloading (Profile also re-reads its `goal`). Four tests added, one per page, in `goal_live_test.exs`, `gap_live_test.exs`, `progress_live_test.exs`, `profile_live_test.exs`. Each changes the plan through `Coach.Tools.dispatch`, as the coach does, and selects by id. Judgment calls are in `docs/agent-decisions.md`.

**Root cause.** The set-goal tool already broadcasts: `Tools.dispatch` ends in `Paths.current_with_version`, which broadcasts `{:plan_changed, _}` when the plan differs. GoalLive never subscribed, so its goal and the shell stayed stale. No context change was needed. Known limit: a goal change that leaves the plan identical sends no broadcast.

**Base result (hand-run at 3c2ef35 in a scratch worktree, now removed).** 117/119 passed. Failed: `GoalLiveTest "a goal the coach sets elsewhere updates the open page and the shell"` and `ProfileLiveTest "a skill the coach records elsewhere appears on the open page"`. Passed at the base because those pages already worked: Gap and Progress (both already subscribed and handle `:plan_changed`). The red-run.sh block below says RED confirmed (filter `test/switchback_web/live`, files pinned with `--copy`); it names no case, hence this hand-run.

**After the fix.** The four files: 119 passed. `mix precommit`: passed (credo, no issues). Full `mix test`: 983 passed (17 doctests, 20 properties, 946 tests), 55 excluded.

**Merge (coordinator).** Merged `--no-ff` at f2a1e2e. Main-tree `mix test` after the merge: 983 passed (17 doctests, 20 properties, 946 tests), 55 excluded, 0 failures. Gap and Progress tests pass at the base because those pages already subscribed; they guard working behaviour. The rename-only limit (no broadcast when the plan is identical) is carried to the Group 18 review as a non-blocking follow-up.

**Gate switch (tests on working behaviour).** `gap_live_test.exs` and `progress_live_test.exs` each gain one required test of a page that already subscribed. Base pass at 3c2ef35, with the new tests copied in: 55 of 55 (Gap 25, Progress 30). Their evidence is that pass. The one-move switch is logged in docs/agent-decisions.md.

## Commits
a1360410b0df95e809e5ad1c66386233dcdc6825
f2a1e2eaeb0010912739baaa416a60f453fad77d

Coordinator notes:
- **Base SHA.** At claim, set it to the previous task's merge commit on the feature branch.
- **Running mix.** Every `mix` run uses `env -u ANTHROPIC_API_KEY`. Never inspect that variable.
- **Test runs.** Only one `mix test` runs at a time in the main tree.
- **New files.** Add each new file's exact path to Files modified before its first write, and log it.
- **Red runs.** Every test file with a real net change needs a genuine failing run at the base. A file that only tightens existing checks uses the full base pass as its evidence, with the one-move gate switch, logged. Never pad a test to satisfy the check.
- **Scope.** Do only what the panel agreed. The over-engineering traps in `docs/quality/joint-signoff.md` stay out: no `Coach.Client` behaviour, no Mox, no Boundary, no blanket `@spec` on `defp`.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/live/goal_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 3c2ef35
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live` in a detached worktree at `3c2ef35`; 4 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 15s
  - captured-by: scripts/red-run.sh at 2026-12-07T20:02:13Z
- red-run: test/switchback_web/live/profile_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 3c2ef35
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live` in a detached worktree at `3c2ef35`; 4 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 15s
  - captured-by: scripts/red-run.sh at 2026-12-07T20:02:13Z
<!-- red-run.sh:end -->
