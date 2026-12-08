---
status: DONE
---
# TASK-127: Coach seams from the section 7 judge review: the learner's own words, the real spend-cap shape, deadline-bounded retries, tick lines, 400 detail

## Metadata
- **ID**: TASK-127
- **Group**: 19
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: TASK-126
- **Delegates to**: implementer
- **Files modified**: ["lib/switchback/coach.ex", "lib/switchback/coach/*.ex", "lib/switchback_web/live/coach_live.ex", "lib/switchback_web/components/coach_components.ex", "test/switchback/coach/*_test.exs", "test/switchback/coach_test.exs", "test/switchback_web/live/coach_live_test.exs", "test/switchback_web/components/coach_components_test.exs", "test/support/*.ex", "test/support/fixtures/anthropic.ex", "docs/quality/judge-review.md", "docs/agent-decisions.md", "docs/owner-todo.md", "README.md"]
- **Wave**: 80, after TASK-126; blocking bugs, so it runs before TASK-125
- **Traces to**: design §7 ("judge-style review ... findings are fixed"), §5.7 rows 3, 4, 10, 15; addition 6.4; `docs/quality/judge-review.md` B1, B2, S1, S3, S4, N1, N2
- **Retry count**: 0/3
- **Created at**: 2026-12-08T04:20:00Z
- **Claimed at**: 2026-12-08T04:01:57Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: bfb719226c09c62a36344fbe60c9eafc5670bd30
- **Decision**: none (no work-log change)
- **UI task**: no
- **Source**: manual (coordinator, from the section 7 judge review, 2026-12-08)

## Description
The judge's report is at `/private/tmp/claude-501/s/316670520783/scratchpad/judge-review.md`. Copy it into `docs/quality/judge-review.md` as the first commit. The coordinator re-checked B1 and B2 against the code, and B2 against the current API docs.

- **B1 (blocking).** The skip-check rules see `turn.sent`, which is the page line plus the learner's text. So "I don't know" never matches `SkipCheck.dont_know?/1`, and the quote rule accepts words from the page line.
  - Carry the learner's own words beside the API message (for example a `reply:` run option set from `text` in `coach_live.ex`).
  - The Loop passes those words to `Tools.dispatch` as `message:`. The API still gets `turn.sent`.
- **B2 (blocking).** The monthly spend cap is a 429 `rate_limit_error` with `error.details.error_code == "enforced_spend_limit_reached"` and no `retry-after` (platform.claude.com/docs/en/api/errors, "Error codes").
  - Match that code to `:spend_limit`, so it is never retried (row 4).
  - Change the guessed `billing_error` fixtures to the documented body.
  - A 402 `billing_error` is a separate case. Keep whatever the current code does for it, unless the docs say otherwise.
- **S1.** Retries must respect the deadline.
  - `attempt/4` stops when the time left is ≤ 0.
  - Each attempt's `receive_timeout` is `min(configured, max(remaining, 1_000))`.
- **S3.** Add `"import_from_github"` to the coach's tool lines ("Imported your GitHub account" / "import your GitHub account"), plus one drift guard: every `ToolSpecs.names() -- ["offer_replies"]` has a line.
- **S4.** Keep a sliced `error.message` (at most about 200 chars) from 400 bodies on the `Error`, and show it as the notice detail.
  - It is display only; never branch on it.
  - It must never hold the request, the headers or the key.
- **N1.** Delete the never-built `:cancelled` kind, its `row_for` clause and its test.
- **N2.** Add `@spec` to `ToolSpecs.specs/0` and `protocol/1`.

## Acceptance Criteria
- [ ] In the app, "I don't know" in a skill check stores `:not_shown` even when the model says `shown`. A quote found only in the page line is refused. A CoachLive test guards each.
- [ ] A 429 with `enforced_spend_limit_reached` makes exactly one request and shows the spend-limit notice. The fixtures use the documented body.
- [ ] A timeout that uses up the deadline makes exactly one request (simulated clock).
- [ ] A coach-run GitHub import shows its tick line, and the drift guard holds.
- [ ] A 400 notice names the API's reason, sliced.
- [ ] `docs/quality/judge-review.md` is committed, and its B1, B2, S1, S3, S4, N1 and N2 rows say "fixed in TASK-127".
- [ ] **Checks.**
  - `mix precommit` passes.
  - Comments are one line, and only where the why is not obvious.
  - Each judgment call is logged in `docs/agent-decisions.md` with how to reverse it, including the corrected spend-limit guess (agent-decisions.md:271).
  - Commits are in the repo's style, with pushes held.

## Implementation Notes
Worktree .worktrees/TASK-127, branch feat/FEAT-001/TASK-127, base bfb7192. Seven commits, one per slice. `mix precommit` exits 0: 1120 passed (17 doctests, 20 properties, 1083 tests), 66 excluded. The diff is in nazgul/reviews/TASK-127/diff.patch. Every judgment call is in docs/agent-decisions.md under "TASK-127".

- **B1.** CoachLive keeps the learner's words on the turn (`words`) and passes them as the loop's new `:reply` option (default: the message). The loop gives them to `Tools.dispatch` as `message:`; the API still gets `turn.sent`.
- **B2.** `rate_limit/1` matches `error.details.error_code == "enforced_spend_limit_reached"`; the `billing_error` guess is gone. A 402 still falls to `:bad_request` (no retry). The fixture is `Fixtures.Anthropic.spend_limit/0`, the documented body. agent-decisions.md:271 gets a dated correction, and owner-todo's spend-limit item names the documented code.
- **S1.** `Anthropic.attempt/4` makes no retry when `remaining.() <= 0`, checked before the notice and again after the wait; that run ends as `:deadline` (row 10). Each attempt's `receive_timeout` is `min(configured, max(remaining, 1_000))`, computed in the client; the loop no longer computes it once per turn.
- **S3.** `@tools` gains `import_from_github` ("Imported your GitHub account" / "import your GitHub account").
- **S4.** `Coach.Error` gains a display-only `detail`: the body's `error.message`, trimmed and cut to 200 chars, for every `:bad_request`. `detail_for/1` shows it, dropping one trailing full stop. It is not logged and holds no request, headers or key.
- **N1.** `:cancelled` is gone from `Error`, `row_for/1` and retry_test.
- **N2.** `@spec` on `ToolSpecs.specs/0` and `protocol/1`.
- **Scope added.** test/support/fixtures/anthropic.ex (the fixture; `test/support/*.ex` does not reach the subfolder), docs/owner-todo.md (the stale spend-limit item) and README.md (row 12 named N1's deleted test; rows 3, 10 and 15 gain the new tests' names).

Test files:
- **(a) New, failing at bfb7192:** coach_live_test "failure row 15: a quote found only in the page line is refused and records nothing", "a GitHub import run by the coach shows its tick line", "every tool but offer_replies has a tick line", "failure row 3: a 400 names the API's own reason, cut short"; loop_test "failure row 10: a timeout that uses up the deadline is not retried".
- **(b) Tightened or repointed, each failing at bfb7192:** coach_live_test "clicking I don't know records not shown, even when the model says shown" (the model's verdict is now `shown`); coach_live_test and anthropic_test row 4 on `Fixture.spend_limit()`; loop_test "a retry never sleeps past the run's deadline, and a wait that uses it up sends nothing more" (a clock that moves with the sleep); retry_test's struct-field guard lists `:detail` (fails at base, where the field does not exist).
- **(c) Removed:** retry_test "failure row 12: a cancelled run is never retried" (N1).

Coordinator notes:
- **Base SHA.** At claim, set it to the previous task's merge commit on the feature branch.
- **Running mix.** Every `mix` run uses `env -u ANTHROPIC_API_KEY`. Never inspect that variable.
- **Test runs.** Only one `mix test` runs at a time in the main tree.
- **New files.** Add each new file's exact path to Files modified before its first write, and log it.
- **Red runs.** Every test file with a real net change needs a genuine failing run at the base. A file that only tightens existing checks uses the full base pass as its evidence, with the one-move gate switch, logged. Never pad a test to satisfy the check.
- **Scope.** Only the listed findings. The panel's declined items stay out: no `Coach.Client` behaviour, no Mox, no Boundary.

## Commits
3e37f54a57c43650acfe0fe79ccbb614b795947b
4e8278d7e2368616c2a39fb23e40cf6b4a69eda0
ec652f908a22b0e376236555b18fc469bbce2096
3f1f969adf1a75c14824ec3406b8bc00803d889c
f734f26c644cf7a7018da90da420e93d1a1c98af
7fc4e450355b033eb09f74ebbb7413691178234d
91a4f1ea848582ad33188ba8f34b17235eb855ae

Coordinator merge and evidence (2026-12-08):
- **Verified.** The spend cap is matched by `error.details.error_code`, as the API errors page documents. `detail` comes only from the body's `error.message`, cut to 200 characters. Logs and telemetry carry kind, status and attempt only. Each attempt's timeout is bounded by the time left.
- **Red run.** red-run.sh confirmed all five changed test files RED at bfb7192.
- **Merge.** 0640f53. The suite passes 1120 on the merged branch.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/support/fixtures/anthropic.ex :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: bfb719226c09c62a36344fbe60c9eafc5670bd30
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `bfb719226c09c62a36344fbe60c9eafc5670bd30`; 5 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 41s
  - captured-by: scripts/red-run.sh at 2026-12-08T04:11:15Z
- red-run: test/switchback/coach/anthropic_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: bfb719226c09c62a36344fbe60c9eafc5670bd30
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `bfb719226c09c62a36344fbe60c9eafc5670bd30`; 5 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 41s
  - captured-by: scripts/red-run.sh at 2026-12-08T04:11:15Z
- red-run: test/switchback/coach/loop_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: bfb719226c09c62a36344fbe60c9eafc5670bd30
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `bfb719226c09c62a36344fbe60c9eafc5670bd30`; 5 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 41s
  - captured-by: scripts/red-run.sh at 2026-12-08T04:11:15Z
- red-run: test/switchback/coach/retry_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: bfb719226c09c62a36344fbe60c9eafc5670bd30
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `bfb719226c09c62a36344fbe60c9eafc5670bd30`; 5 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 41s
  - captured-by: scripts/red-run.sh at 2026-12-08T04:11:15Z
- red-run: test/switchback_web/live/coach_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: bfb719226c09c62a36344fbe60c9eafc5670bd30
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test` in a detached worktree at `bfb719226c09c62a36344fbe60c9eafc5670bd30`; 5 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 41s
  - captured-by: scripts/red-run.sh at 2026-12-08T04:11:15Z
<!-- red-run.sh:end -->
