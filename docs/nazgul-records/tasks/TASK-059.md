---
status: DONE
---
# TASK-059: Section 7 review: coach, intake boundary and web layer, then fix

## Metadata
- **ID**: TASK-059
- **Group**: 10
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-058
- **Delegates to**: none
- **Files modified**: ["lib/switchback_web/components/session_components.ex", "lib/switchback_web/undo.ex", "lib/switchback_web/action_error.ex", "lib/switchback_web/*.ex", "lib/switchback_web/*/*.ex", "lib/switchback/*.ex", "lib/switchback/*/*.ex", "test/switchback/*_test.exs", "test/switchback/*/*_test.exs", "test/switchback_web/*_test.exs", "test/switchback_web/*/*_test.exs", "test/support/*.ex", "test/support/*/*.ex", "priv/repo/migrations/*.exs", "assets/js/app.js", "assets/css/app.css", ".github/workflows/ci.yml", "lib/mix/tasks/switchback.commit_gate.ex", "test/mix/tasks/switchback_commit_gate_test.exs", ".githooks/pre-commit", "docs/agent-decisions.md", "docs/owner-todo.md", "DESIGN.md", ".worklog/README.md"]
- **Wave**: 45
- **Traces to**: AC2, AC3, AC7; design 5.7, 6.2, 6.3, 7
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T15:00:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 2/3
- **Base SHA**: 21c8401f60eee08b5a67c6058d8cc4b30654a331
- **UI task**: no

## Commits

6f9bceb6d1c3a625721ff04750501f40867f8118
6493d0acb72758fe51dc11527d5d5a2104e52ca2
0e527853baa1900a9f26192b31168662dcc45dd1
9a2d6d63e2d65ec9066243386f3fc53639115772
aa336e3dd4c550daa5ae341ecb0851d52b30bb95
fa11f1f0b683427983d19e12ce83675756013836
91c3f0245916f9abd786e86a20eb9da5f5b0b3b4
073c277790c04624427186987ead4176e833ff24
45ca044f989f027748d9467c54088721bdb46a6f
5d325e72643bc5093550f331abc69cd68d924fb2
ee005a878743ab0c6fe807261365843228fef381
fe2bb4141d2f7f953898e6f983e89265d53b21bf
1facf590f3534c33127577d4fc6f1bc54f04f941
7bc08279aca6bd357e8089798e988043ae3df707
ba828eb57f754201589f2903b40225f8b10e6a42
a642ff784164cf6bc5c418e19848d23f80adbffe
789de526eb089b022aff5ec2ecd2c59170d91dce
e95e7394c877c1f3e45c00f3446646f4f8f54c14
f8d2099b9fca48d96f8c3251bcea36615ffc2503
fd520b576430af596c57ce687dc34696261d40b5
6a16315
c9cf85afcb1b8c8c13ae2cb648861a2c170d4bd9
2426d4f8db4873481bfae119b41dfac048093c7a
d131558728788417da727c26b677337421609498
e8c3675367b4354cfe0a688afbc049eee7695240
16d7816d940087af64315da7d97f13aa5c686007
988c7da5553f3f22af139e1325b6a2bed1b5aaa8
a6496b26ac22e0892041b1df8360113a350281bb

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/coach/anthropic_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 21c8401f60eee08b5a67c6058d8cc4b30654a331
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/anthropic_test.exs` in a detached worktree at `21c8401f60eee08b5a67c6058d8cc4b30654a331`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 26s
  - captured-by: scripts/red-run.sh at 2026-12-06T02:24:55Z
- red-run: test/switchback/coach/demo_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 21c8401f60eee08b5a67c6058d8cc4b30654a331
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/demo_test.exs` in a detached worktree at `21c8401f60eee08b5a67c6058d8cc4b30654a331`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 3s
  - captured-by: scripts/red-run.sh at 2026-12-06T02:37:52Z
- red-run: test/switchback/coach/tools_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 21c8401f60eee08b5a67c6058d8cc4b30654a331
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/tools_test.exs` in a detached worktree at `21c8401f60eee08b5a67c6058d8cc4b30654a331`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 7s
  - captured-by: scripts/red-run.sh at 2026-12-06T02:25:13Z
- red-run: test/switchback/intake/cv_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 21c8401f60eee08b5a67c6058d8cc4b30654a331
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/intake/cv_test.exs` in a detached worktree at `21c8401f60eee08b5a67c6058d8cc4b30654a331`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 4s
  - captured-by: scripts/red-run.sh at 2026-12-06T02:25:22Z
- red-run: test/switchback/skills_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 21c8401f60eee08b5a67c6058d8cc4b30654a331
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/skills_test.exs` in a detached worktree at `21c8401f60eee08b5a67c6058d8cc4b30654a331`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 3s
  - captured-by: scripts/red-run.sh at 2026-12-06T02:37:28Z
- red-run: test/switchback_web/controllers/start_controller_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 21c8401f60eee08b5a67c6058d8cc4b30654a331
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/controllers/start_controller_test.exs` in a detached worktree at `21c8401f60eee08b5a67c6058d8cc4b30654a331`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 6s
  - captured-by: scripts/red-run.sh at 2026-12-06T02:25:33Z
- red-run: test/switchback_web/live/coach_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 21c8401f60eee08b5a67c6058d8cc4b30654a331
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/coach_live_test.exs` in a detached worktree at `21c8401f60eee08b5a67c6058d8cc4b30654a331`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 28s
  - captured-by: scripts/red-run.sh at 2026-12-06T03:13:29Z
- red-run: test/switchback_web/live/gap_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 21c8401f60eee08b5a67c6058d8cc4b30654a331
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/gap_live_test.exs` in a detached worktree at `21c8401f60eee08b5a67c6058d8cc4b30654a331`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 10s
  - captured-by: scripts/red-run.sh at 2026-12-06T03:46:34Z
- red-run: test/switchback_web/live/path_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 21c8401f60eee08b5a67c6058d8cc4b30654a331
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/path_live_test.exs` in a detached worktree at `21c8401f60eee08b5a67c6058d8cc4b30654a331`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 5s
  - captured-by: scripts/red-run.sh at 2026-12-06T03:27:06Z
- red-run: test/switchback_web/live/progress_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 21c8401f60eee08b5a67c6058d8cc4b30654a331
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/progress_live_test.exs` in a detached worktree at `21c8401f60eee08b5a67c6058d8cc4b30654a331`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 12s
  - captured-by: scripts/red-run.sh at 2026-12-06T03:45:59Z
- red-run: test/switchback_web/live/start_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 21c8401f60eee08b5a67c6058d8cc4b30654a331
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/start_live_test.exs` in a detached worktree at `21c8401f60eee08b5a67c6058d8cc4b30654a331`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 26s
  - captured-by: scripts/red-run.sh at 2026-12-06T03:58:19Z
- red-run: test/switchback/github_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 21c8401f60eee08b5a67c6058d8cc4b30654a331
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/github_test.exs` in a detached worktree at `21c8401f60eee08b5a67c6058d8cc4b30654a331`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 19s
  - captured-by: scripts/red-run.sh at 2026-12-06T02:37:19Z
- red-run: test/switchback/learners_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 21c8401f60eee08b5a67c6058d8cc4b30654a331
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/learners_test.exs` in a detached worktree at `21c8401f60eee08b5a67c6058d8cc4b30654a331`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 21s
  - captured-by: scripts/red-run.sh at 2026-12-06T03:45:19Z
- red-run: test/switchback_web/live/import_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 21c8401f60eee08b5a67c6058d8cc4b30654a331
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/import_test.exs` in a detached worktree at `21c8401f60eee08b5a67c6058d8cc4b30654a331`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 3s
  - captured-by: scripts/red-run.sh at 2026-12-06T02:37:37Z
- red-run: test/switchback/coach/loop_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 21c8401f60eee08b5a67c6058d8cc4b30654a331
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/loop_test.exs` in a detached worktree at `21c8401f60eee08b5a67c6058d8cc4b30654a331`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 22s
  - captured-by: scripts/red-run.sh at 2026-12-06T03:26:32Z
- red-run: test/switchback/coach/retry_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 21c8401f60eee08b5a67c6058d8cc4b30654a331
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/retry_test.exs` in a detached worktree at `21c8401f60eee08b5a67c6058d8cc4b30654a331`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 5s
  - captured-by: scripts/red-run.sh at 2026-12-06T02:37:48Z
- red-run: test/switchback/skills/schemas_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 21c8401f60eee08b5a67c6058d8cc4b30654a331
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/skills/schemas_test.exs` in a detached worktree at `21c8401f60eee08b5a67c6058d8cc4b30654a331`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 16s
  - captured-by: scripts/red-run.sh at 2026-12-06T02:39:57Z
- red-run: test/mix/tasks/switchback_commit_gate_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 21c8401f60eee08b5a67c6058d8cc4b30654a331
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/mix/tasks/switchback_commit_gate_test.exs` in a detached worktree at `21c8401f60eee08b5a67c6058d8cc4b30654a331`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 4s
  - captured-by: scripts/red-run.sh at 2026-12-06T02:49:22Z
- red-run: test/switchback_web/live/profile_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 21c8401f60eee08b5a67c6058d8cc4b30654a331
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/profile_live_test.exs` in a detached worktree at `21c8401f60eee08b5a67c6058d8cc4b30654a331`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 7s
  - captured-by: scripts/red-run.sh at 2026-12-06T03:27:15Z
- red-run: test/switchback_web/live/goal_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 21c8401f60eee08b5a67c6058d8cc4b30654a331
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/goal_live_test.exs` in a detached worktree at `21c8401f60eee08b5a67c6058d8cc4b30654a331`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 5s
  - captured-by: scripts/red-run.sh at 2026-12-06T03:26:59Z
- red-run: test/switchback_web/live/coming_back_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 21c8401f60eee08b5a67c6058d8cc4b30654a331
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/coming_back_test.exs` in a detached worktree at `21c8401f60eee08b5a67c6058d8cc4b30654a331`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 10s
  - captured-by: scripts/red-run.sh at 2026-12-06T03:46:48Z
- red-run: test/switchback_web/live/connected_views_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 21c8401f60eee08b5a67c6058d8cc4b30654a331
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/connected_views_test.exs` in a detached worktree at `21c8401f60eee08b5a67c6058d8cc4b30654a331`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 23s
  - captured-by: scripts/red-run.sh at 2026-12-06T03:12:51Z
- red-run: test/switchback_web/components/layouts_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 21c8401f60eee08b5a67c6058d8cc4b30654a331
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/components/layouts_test.exs` in a detached worktree at `21c8401f60eee08b5a67c6058d8cc4b30654a331`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 5s
  - captured-by: scripts/red-run.sh at 2026-12-06T03:13:36Z
- red-run: test/switchback/paths/progress_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 21c8401f60eee08b5a67c6058d8cc4b30654a331
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/paths/progress_test.exs` in a detached worktree at `21c8401f60eee08b5a67c6058d8cc4b30654a331`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 6s
  - captured-by: scripts/red-run.sh at 2026-12-06T03:45:27Z
- red-run: test/switchback_web/controllers/calendar_controller_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 21c8401f60eee08b5a67c6058d8cc4b30654a331
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/controllers/calendar_controller_test.exs` in a detached worktree at `21c8401f60eee08b5a67c6058d8cc4b30654a331`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 10s
  - captured-by: scripts/red-run.sh at 2026-12-06T03:45:43Z
<!-- red-run.sh:end -->

## Merge Evidence

## Description
Judge-style review of the coach (Loop, Anthropic, Retry, Tools, CoachLive), GitHub and the LiveViews against design 5.7, 6.2, 6.3 and 7: one passing test per failure-table row (14 rows), key never logged or inspected, processes only where needed, run references honoured, verified routes, streams, `to_form/2`, forms with ids, async assigns. Fix what is found; list extra files touched in the Implementation Log.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

Carried in from earlier group reviews (coordinator, 2026-12-05). Fix each item or justify leaving it:
- **Group 3 round 3, non-blocking findings** (`nazgul/reviews/GROUP-3/consolidated-feedback-round3.md`):
  - **CV token:** a bad or expired token falls back silently in `StartController.sign_in`. Decide whether it is single-use, and test that decision, since it can be replayed for 300 s.
  - **CV read failures:** `prepare_read` shows the wrong error when `create_learner` fails, and `handle_async` failures are not logged. A failed or empty read leaves an orphan learner row.
  - **DOCX size:** check `byte_size` after unzip as well as the declared size.
  - **Coach tools:** the new `Tools.run/4` "set" clause leaves the "set" branch in `run/3` dead. Merge them into one arity.
  - **`Skills.graph`:** it filters edges in Elixir rather than SQL.
  - **Duplicates and hard-coding:** `skills/1` and `run_opts` are each defined twice. Hard-coded oklch and px values remain in `core_components` and `coach_live`.
  - **Start card:** it drops the retry progress.
- **Group 4 round 1, non-blocking findings** (`nazgul/reviews/GROUP-4/consolidated-feedback.md`):
  - **Real bug:** `parse_minutes(nil)` crashes the Learning path budget event when "minutes" is missing (path_live.ex, around lines 121-137 and 198). Two reviewers found it. Add a test.
  - **Stale pushback:** clear `rule` on `{:plan_changed, _}`, since a stale pushback can apply an old position. Keep the pushback alternative in `request_move`, and report reorder save errors separately from `:not_in_path`.
  - **Submit buttons:** add `phx-disable-with` to the custom-skill, search and budget submits.
- **Group 5 round 1, non-blocking findings** (`nazgul/reviews/GROUP-5/consolidated-feedback.md`):
  - **Real bug:** a double click on "Done for today" inserts two session rows. Add `phx-disable-with` here, and TASK-058 makes `Paths.record_session/2` idempotent.
  - **Account popover:** the `.Account` hook owns DOM without `phx-update="ignore"`, and "Copy resume link" has no failure state.
  - **Dropped results:** the result of `undo_session` is thrown away, and `complete_step` has a silent clause when there is no session.
  - **Hard-coded colour:** the oklch hatch colour at `progress_live.ex:9`.
  - **Resume link:** GET `/resume` is a bearer link. Give it a line in the work log.
- **Group 4 round 2, non-blocking:**
  - Action failures (failed Undo, add, remove, custom-skill save, `undo_move`) still use `put_flash(:error, ...)`. DESIGN.md 3.29 puts them inline, in the card that started them. Move them there.
  - `unverified_path` is still used in `layouts.ex:27` and `goal_live.ex:392` (`/gap`). Switch those to `~p`.
- **Group 7 round 1, non-blocking** (`nazgul/reviews/GROUP-7/consolidated-feedback.md`):
  - **Real bugs:**
    - The coach tool `record_progress` always returns an error.
    - `Skills.search` ignores the learner's own custom skills.
    - An empty `COACH_MODEL` is sent as the model name.
  - **Loop timing:** the deadline is checked only between turns, so retry sleeps can run past 120 s. Retry labels count differently by kind ("n of 3" against attempts), and the retry budgets are typed into the web layer.
  - **Boundaries:** `Coach.Tools` calls `Repo.transaction` directly; move it into a context. `github.ex` uses `Repo` outside a context, and the `Intake` import is not atomic. The skill slug is cast from attrs instead of set with `put_change`.
  - **Demo page:**
    - It has `layout: false` and a nested `<main id="main">`.
    - With scripted mode off and no fault set, "Send test" uses the real key. Say so on the page, or refuse.
    - `set_fault(nil)` returns `false`, not `:ok`.
    - `Coach.Demo` keeps its switches in `:persistent_term`.
    - Check that TASK-048 added the clock-offset control from design 5.7.
  - **Coach panel:** the "Nothing was run" copy contradicts the ticks shown above it, and Send does nothing when there is no learner.
  - **Gate and CI:** the commit gate says nothing on success. CI actions are pinned to major tags, not SHAs. `owner-todo` overclaims what the demo test covers.
- **Group 6 round 1** (`nazgul/reviews/GROUP-6/consolidated-feedback.md`). The code reviewer rejected these, and they were moved here because git blame places them in earlier groups:
  - **Errors shown as an empty page:** load paths turn `{:error, _}` from `Paths` into an empty "no plan" page in progress_live, path_live and gap_live. Show a real error state.
  - **False messages:** catch-all `else` clauses show false messages at `gap_live.ex:103`, `gap_live.ex:178` and `path_live.ex:209`.
  - **Two crashes:** `hd(@learner.weekdays)` at `path_live.ex:746` raises on an empty list, and `held_level` can be nil in progress_live's `confirm_text`.
- **Group 6 connected views, to build:**
  - `docs/design/README.md:61` says "connected views, every screen", so wire the Progress charts (`planned-bar-`, `done-bar-`) to the pinned step, using `handle_params` in ProgressLive.
  - Add Up/Down roving keys to the Learning path step list. The frontend reviewer called this a keyboard-spec gap.
- **Group 6 non-blocking:**
  - **Hooks:** hooks write `tabindex`, which the server also renders, without `phx-update="ignore"` (`path_live.ex:447-496`, `path_live.ex:720-737`, `route_rows.ex:167-196`).
  - **Unused code:** `pinned_number` in `route_rows.ex:24` and `@level_names` in `gap_live.ex`.
  - **Logic in PathLive:** it holds the alternative-budget rule and the history notes, which belong in `Paths`. Its "still to learn" predicate duplicates Layout's and uses `Map.fetch!`.
  - **Duplicated assembly:** graph and profile assembly is duplicated in two LiveViews.
  - **Over-fetching:** ProgressLive loads the whole graph just for icons.
- **Group 7 round 2, non-blocking:**
  - **Real bug:** a settled failed turn keeps a "Try again" button that does nothing. Render the action only when `@turn.current`.
  - **Tidying:** `detail_for` can match `:connection` in the function head, and the catch-all reply clause needs a one-line comment.
  - **Untested code:** `CoachComponents.rows/0` and the `:github` and `:cv` copy are no longer exercised by any test. Delete what is dead.
- **Group 8 round 1, non-blocking** (`nazgul/reviews/GROUP-8/consolidated-feedback.md`):
  - **GitHub cache:**
    - `github_cache` is never purged, and its payload stores raw manifests, up to about 14 MB per row. Store only what the scan needs, and add a TTL purge.
    - Cache writes ignore their result.
    - The cache code and `Intake` call `Repo` outside a context.
    - The import writes are N+1 and not atomic.
    - Kit skill names have no unique index.
  - **Orphan rows:** `StartLive.start_github` creates a learner before the username is validated, so a bad username leaves an orphan row.
  - **Demo clock:** the clock section on `DemoLive` renders without checking `:demo_clock`, and it drops `{:error, :disabled}`.
  - **Idiom:** in `github.ex`, a boolean-or sits inside a `with` clause. `parse_date` has a nested `case`. `Signals.scan` uses the integer capture mode.
  - **Frontend:**
    - `import_line(assigns)` defeats change tracking.
    - Start counts skipped repos as read.
    - The forms do not use `to_form/2`.
  - **Coach route buttons:** they are not built in the coach panel, so "same route buttons as the coach" (TASK-049) holds only for the explanation text. Render the refusal routes as reply buttons in the coach panel too.
- **Group 8 round 2, non-blocking:**
  - profile_live calls the `problem/1` wrapper twice in its template.
  - `cv_message` could match `read[:problem]` in its function head.
  - `problem_text/1` builds the plural with an inline `if`.
- **Group 8 round 3, non-blocking:** while repos are read, the import bar is indeterminate, but DESIGN.md 3.20 describes a fill. Have `Intake.import` send the repo total up front (the 10 newest non-fork repos) before scanning, and make the running bar a real percentage capped at 99. docs/agent-decisions.md explains how to reverse the indeterminate choice.
- **Impeccable critique (TASK-057, 2026-12-06), behaviour items.** The snapshot is `.impeccable/critique/2026-12-06T01-04-11Z__lib-switchback-web-live.md` in the TASK-057 worktree.
  - F2 (P1): Learning path's continue field links to Progress check. DESIGN §4 says it shows today's session ("Today: Elixir, session 1 of N", Done for today). Share Progress check's session field.
  - F1 follow-up, from the TASK-057 final look: the tabs and ribbon now follow the learner's state, but the continue fields don't. With a path saved, Skill profile still says "Next: set your goal / Continue to Goal", and its field carries a second ribbon. Once a path exists, every stage page's continue field points to today's session, or to Progress check. Build this with F2.
  - F5: on a non-study day or before the start date, Progress check still offers "Done for today". Show "Day off today. Next session <date>", with "Study anyway" as the secondary action.
  - F6 (P1): one click on a goal template replaces the goal behind a saved path. Make it select, then confirm (or commit with an Undo toast like Gap's). Group the about 30 templates so there are no more than 5 visible choices.
  - F11: removing a skill on Goal and on Skill profile has no Undo, while Gap's remove does. Use one remove-with-Undo pattern on all three.
  - F13: `/path?step=` takes an internal skill id. Accept the step number the badges show, or say "No step N".
  - F18: with the AI off, default the coach to its 52 px rail unless the learner chose otherwise.
  - F19: on /goal no stage tab is current. Give the page an orientation mark.
- **Group 9 round 2, non-blocking** (`nazgul/reviews/GROUP-9/consolidated-feedback-round2.md`):
  - **Real bug:** `GapLive.standing/1` has no all-partial clause, so it renders "N are part-way." with no subject (`gap_live.ex:479-500`). Add the clause and a test.
  - `ProfileLive` calls `import_open?(assigns)` from the template (`profile_live.ex:299`, `521`, `543`). Assign `github_open?` in `load/1` instead.
  - The move-hint adjacency rule lives in `PathLive.rows/2`; move it into `Paths` or `Planning.Layout`.
  - `demo_live.ex:57` calls `start_async` without `supervisor:`.
- **TASK-039 limit:** with no key set, the coach refuses before any request is built, so the scripted stand-in cannot fill the coach panel. Check the design's demo section. If it expects the stand-in in the panel, add the small dev-only bypass.

## Acceptance Criteria
- [ ] A table in the Implementation Log maps each of the 14 failure rows to its passing test
- [ ] Findings fixed or justified; `mix precommit` green
- [ ] A repo-wide search finds no key pattern, home-folder path or personal email in tracked files

## Pattern Reference
- design 5.7 table
- test names `failure row N` (TASK-034 to TASK-044)

## File Scope

**Creates**:
- none

**Modifies**:
- lib/switchback/coach/loop.ex
- lib/switchback/coach/anthropic.ex
- lib/switchback_web/live/coach_live.ex
- lib/switchback/github.ex

## Traceability
- **PRD Acceptance Criteria**: AC2, AC3, AC7; design 5.7, 6.2, 6.3, 7
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1

Pass 1 bugs

| Item | Fixed how (commit) | Test |
|---|---|---|
| record_progress, Skills.search custom skills, empty COACH_MODEL, budget minutes, Try again on settled turn, load-failure bar, false catch-alls | 6f9bceb | part 1 tests |
| Orphan learner on GitHub and CV start; username checked first | 6493d0a | start_live_test: "a malformed username is refused before any learner is created", "a failed read leaves no learner row behind", CV failure tests assert 0 learners |
| prepare_read error when create_learner fails | 6493d0a (`:not_started`) | none: create_learner cannot fail in tests |
| DOCX size after unzip | 6493d0a | cv_test: "a DOCX whose header understates its size is still refused once unzipped" |
| CV token | 6493d0a, not single-use (docs/agent-decisions.md) | start_controller_test: replay and forged-token tests |
| set_fault(nil) returns :ok | 6493d0a | demo_test: "clearing the fault returns :ok ..." |
| DemoLive clock `:demo_clock` check, {:error, :disabled} shown; real-key note; start_async supervisor | 6493d0a | none: DemoLive compiles in :dev only, not testable; dev compile checked |
| phx-disable-with on Done for today, custom skill | already fixed | progress_live_test "Done for today disables itself..." |
| Search and budget submits | justified: they are phx-change forms, no in-flight state | none |
| hd(weekdays) in path_live | already fixed (List.first); days_label hd guarded by length > 2 | none |
| held_level nil in confirm_text | already fixed: uses session.level_after | none |
| GapLive.standing all-partial | already fixed | gap_live_test standing(0, 3, 0) |
| Stale pushback rule on plan_changed | already fixed | path_live_test line ~506 |

Design 5.7 failure rows (all 14 have a passing test; none added). Paths under test/switchback/ (core) and test/switchback_web/live/ (web).

| Row | Test (file:line) |
|---|---|
| 1 No key | coach/anthropic_test.exs:80 "failure row 1: no key attempts no request"; coach/loop_test.exs:188; coach_live_test.exs:260; coach/retry_test.exs:9 |
| 2 Key rejected | anthropic_test.exs:88; coach_live_test.exs:278 (Try again); retry_test.exs:13 |
| 3 Misconfigured | anthropic_test.exs:98; coach_live_test.exs:306; retry_test.exs:18 |
| 4 Rate limit, spend limit | anthropic_test.exs:108 and :119; coach_live_test.exs:231 and :325; retry_test.exs:24-43 |
| 5 Server error | anthropic_test.exs:126 and :138; coach_live_test.exs:337; retry_test.exs:47 |
| 6 Timeout, connection | anthropic_test.exs:153; retry_test.exs:56 |
| 7 Malformed reply | anthropic_test.exs:166; coach/loop_test.exs:120 and :136; coach_live_test.exs:365; retry_test.exs:63 |
| 8 Refusal, truncated | coach/loop_test.exs:144; coach_live_test.exs:380; retry_test.exs:67 (grouped name) |
| 9 Invalid tool input | coach/tools_test.exs:295 |
| 10 Loop cap, deadline | coach/loop_test.exs:157 and :165; coach_live_test.exs:395; retry_test.exs:67 (grouped) |
| 11 Task crash | coach_live_test.exs:406; retry_test.exs:67 (grouped) |
| 12 Stop, cut off | coach_live_test.exs:189; coach_history_test.exs:58; retry_test.exs:67 (grouped) |
| 13 GitHub unreachable, unknown, rate limited | github_test.exs:161, :166, :171; import_test.exs:100 |
| 14 Repo crash or timeout | github_test.exs:184 (crash), :203 (timeout), :221 (progress) |

Grouped name left for TASK-067: "failure rows 8, 10, 11, 12" (retry_test.exs:67). Line numbers are at 6493d0a, before the new github_test case.

Key and token logging (design 7):
- Logger sites in lib/: anthropic.ex:102 logs kind and status only; start_live.ex:154 and :209 log a failure kind and a fixed string. All safe. github.ex has none; no `inspect` or `dbg` touches a key or token (the other `inspect` calls format changeset errors and schedule arguments; switchback.smoke.ex:81 inspects tool input text).
- The key lives only in the opts keyword and the x-api-key header built per request. Coach.Error holds no request, headers or key (its moduledoc says so and its fields carry none), so there is no struct to redact. The GitHub token sits only in the Req struct built in github.ex, never logged.
- Existing test: anthropic_test.exs:206 "the key never appears in logs or returned errors" (401, 429, 500, timeout, bad 200; checks the log and the results).
- Added test: github_test.exs "the GitHub token never reaches the log when a repo read crashes" (commit 0e52785). No exposure found, so no lib change.

Leak search over tracked files (excluding deps, _build, nazgul): no real hit. Matches are the commit-gate and log-scrubber regexes (lib/mix/tasks/switchback.commit_gate.ex:23,25; scripts/scrub_session_logs.exs:13,15), the gate's fake key and placeholder path tests (switchback_commit_gate_test.exs:6,36), placeholder `/Users/<name>/` in docs/agent-decisions.md:315, and generated agent docs describing the scan (.claude/agents/generated/cicd.md:73, release-manager.md:72). The only other email is `[email]` (switchback_commit_gate_test.exs:106). No `ghp_` or `github_pat_` value, no real home path, no stray address.

Red-run at Base SHA 21c8401, one invocation per changed test file: RED confirmed for anthropic_test, demo_test, tools_test, intake/cv_test, skills_test, start_controller_test, coach_live_test, gap_live_test, path_live_test, progress_live_test, start_live_test (evidence blocks written by red-run.sh; each exited 1 without naming a case, so the attribution is file-level). github_test.exs: VACUOUS, no block written. Its only change is the new token-in-logs test, which covers behaviour that was already correct (no code was fixed), so it cannot go red. No exemption claimed; it is coverage added after the audit.

### Pass 2a (backend: GitHub, import, coach)

Commits: 9a2d6d6 (GitHub cache and import), aa336e3 (coach backend and dev stand-in). Migration: `20261206023146_unique_shared_skill_name` (partial unique index on `skills(name)` where `learner_id IS NULL`; the seed has no duplicate names).

| Item | Status | How (commit) |
|---|---|---|
| GitHub cache: payload size | fixed (9a2d6d6) | rows keep repo metadata plus `"skills"` names; no files or manifests. Test: "the stored payload keeps the skills a scan found..." |
| GitHub cache: no purge | fixed (9a2d6d6) | `GitHubCache.put/2` purges rows past the hour. Test: "storing a fresh import purges entries past the hour" |
| Cache writes ignore result | fixed (9a2d6d6) | `put/2` returns `:ok` or `{:error, _}`; `GitHub.cache/3` logs a warning. No test: a failing write cannot be forced with the stubbed DB |
| Cache calls Repo outside a context | fixed (9a2d6d6) | new context `Switchback.GitHubCache` |
| Import not atomic, N+1 | fixed (9a2d6d6) | `Learners.import_profile_skills/2`: one held read, one visibility read, one `insert_all` in one transaction; `Skills.by_names/1` replaces per-row lookups. Tests: learners_test "writes any number of rows in a fixed number of queries..." and the invalid-row and re-import cases |
| Intake calls Repo outside a context | justified | `Intake` makes no Repo call; it goes through `Learners` and `Skills`. The Repo use was in `GitHub`, fixed above |
| Kit skill names not unique | fixed (9a2d6d6) | migration above; `Skill.changeset` maps the constraint. Test: skills_test "two shared skills cannot carry the same name..." |
| Repo total up front, real percentage | fixed (9a2d6d6) | `Intake.import` sends `{:total, n}` first (also on a cache replay); `Intake.percent/2` caps at 99; ProfileLive bar and line, StartLive line use it. docs/agent-decisions.md entry updated. Tests: import_test "sends the repo total..." and the percent test. The LiveView mid-run bar is not driven in a test (needs a held scan) |
| Start counts skipped repos as read | fixed (9a2d6d6) | `github_run.repos` counts only `:ok`; `seen` drives "n of total done" |
| Boolean-or inside `with` | fixed (9a2d6d6) | `shapes/2` clause |
| `parse_date` nested case | already done | it is a `with` with `else`, no nested case |
| `Signals.scan` integer capture | fixed (9a2d6d6) | `:first` / `:all_but_first` |
| `Tools` calls `Repo.transaction` | fixed (aa336e3) | `Learners.transaction/2` |
| Slug cast from attrs | fixed (aa336e3) | `Skill.custom_changeset/3` uses `put_change`; behaviour unchanged (the slug was overwritten before), so no new test |
| `Tools.run/4` "set" clause, dead branch | fixed (aa336e3) | one `run/4`; the `:source` option reaches the "set" branch |
| `Skills.graph` filters in Elixir | fixed (aa336e3) | subqueries; existing graph tests cover it |
| `skills/1` and `run_opts` twice | fixed (aa336e3) | `StartController.skills/1`, `Coach.run_opts/0` (the `skills/1` in gap_live is a different helper) |
| Loop deadline vs retry sleeps | fixed (aa336e3) | `:remaining` option; sleep is `min(delay, remaining)`. Test: loop_test "a retry never sleeps past the run's deadline" |
| Retry label and budgets in web layer | fixed (aa336e3) | `Retry.max_retries/1`, `Retry.label/2`; every kind counts retries. Tests in retry_test |
| `Coach.Demo` `:persistent_term` | justified | dev/test only, global switches read by any process; logged |
| TASK-039 limit (no key, stand-in) | fixed (aa336e3) | design says the stand-in fills the panel without a key (spec section 9, line 344): dev-only `:coach_demo_active` config, `Coach.status/0` `:ready` while a switch is on. Tests: demo_test "with no API key" |

Red-run at Base SHA 21c8401, one invocation per changed test file: RED (evidence blocks written) for github_test (from the cache tests; the pass 1 token test is coverage-only and was the earlier VACUOUS capture), learners_test, skills_test (re-captured), import_test, loop_test, retry_test, demo_test (re-captured). schemas_test.exs: VACUOUS, no block. Its only change is the fixture helper giving each skill a distinct name so the new index does not trip it; it passes at the base by design, so it is coverage that keeps the suite green, not a behaviour test.
- Coordinator follow-up (fa11f1f): `Skill.changeset`'s new `unique_constraint(:name)` had no test (the skills_test case inserts a bare struct and asserts the raise). Added "a second shared skill with a taken name surfaces as a name error, not a raise" to schemas_test.exs, beside the slug equivalent. It fails at the base (no index, so the insert succeeds): red-run RED confirmed for schemas_test.exs.

Full suite after pass 2a: 761 passed (15 doctests, 18 properties, 728 tests); `mix precommit` clean.

### Pass 2b (web layer, gate and CI)

Commits: 91c3f02 (rules out of PathLive), 073c277 (stale Undo/Done, coach copy, dead code), 45ca044 (gate, CI, notes).

| Item | Status | How |
|---|---|---|
| 1 Logic in PathLive | fixed (91c3f02) | `Paths.alternative_budget/1`, `Paths.history/1`, `Diff.describe/2` (was `PlanComponents.change_text`), `Layout.move_hints/1` (doctest). "Still to learn" predicate already `Paths.path_steps` (TASK-058); `Map.fetch!` kept, both sides derive from `Step.open?` on one plan. Existing LiveView tests cover the behaviour |
| 2 Duplicated graph/profile assembly | fixed (91c3f02) | `Paths.route/2` used by PathLive, GapLive, ApiController |
| 3 Progress loads whole graph | fixed (91c3f02) | `Skills.icon_refs/2` loads only the step skills |
| 4 Unused code | fixed (073c277, 91c3f02) | `pinned_number`, gap_live `@level_names`, `CoachComponents.rows/0`, `:github`/`:cv` copy (no callers) |
| 5 Dropped results | undo_session and complete_step fixed (073c277); reorder split already present; pushback alternative left | tests: progress_live_test "an Undo that finds no step left...", "Done with a step on a page whose path has finished..." |
| 6 Coach panel | fixed (073c277) | coach_live_test "failure row 8: a refusal after a tool ran does not say nothing was run"; "without a learner" |
| 7 detail_for, catch-all comment | fixed (073c277) | no test (tidy) |
| 8 Demo page | nested main fixed (073c277, `div#demo`); clock control already exists (TASK-048) | DemoLive is dev-only, not testable |
| 9 Gate, CI, owner-todo | fixed (45ca044) | gate test "a clean commit message prints one success line"; actions pinned: checkout v7 3d3c42e, setup-beam v1 54075bc (tag object dereferenced), cache v6 55cc834; owner-todo entry corrected |
| 10 Resume bearer link | fixed (45ca044) | one line in D6 of the work log (182 lines) |

Red-run at Base SHA: RED confirmed for progress_live_test, coach_live_test, switchback_commit_gate_test (no case named, file-level). Full suite: 768 passed (16 doctests, 18 properties, 734 tests); `mix precommit` clean.

### Pass 3a (behaviour items from the impeccable critique)

Commits: 5d325e7 (items 1 and 2), ee005a8 (item 4), fe2bb41 (item 3), 1facf59 (docs), 7bc0827 (coming-back test).

| Item | Status | How and test |
|---|---|---|
| F2 and F1 follow-up, continue field | fixed (5d325e7) | `SessionComponents.session_field/1` shared by Progress and Path; `today_link/1` on Profile, Goal, Gap once the ribbon is on Progress. Tests: path_live_test "the continue field holds today's session...", profile_live_test "points at today's session...", goal_live_test "once a path exists the continue field points at Progress check" |
| F5, day off | fixed (5d325e7, 7bc0827) | `Paths.today/3` (`day_off?`, `next_session`). Tests: progress_live_test "on a day off it says so...", path_live_test "on a day off...", coming_back_test "coming back on a day off..." |
| F6, goal templates | fixed (fe2bb41) | select then confirm (Replace goal / Keep my goal) behind a saved goal; direct with no goal; five suggested plus "More templates". Tests: goal_live_test "choosing a template" (3 tests) |
| F11, Undo on remove | fixed (ee005a8) | `SwitchbackWeb.Undo` shared by Goal, Gap, Profile; `Learners.restore_profile_skill/2`. Tests: goal_live_test and profile_live_test "removing ... offers Undo" |

Scope additions: lib/switchback_web/components/session_components.ex, lib/switchback_web/undo.ex. Red-run RED at Base SHA for progress, path, profile, goal, gap and coming_back live tests. Full suite: 777 passed before the last test was added; `mix precommit` clean.

### Pass 3b (F13, F18, F19, connected views, keyboard, flake, DESIGN)

Commits: ba828eb (F13), a642ff7 (F18), 789de52 (F19), e95e739 (Progress connected views), f8d2099 (step list keys), fd520b5 (flake, DESIGN section 4).

| Item | Status | How and test |
|---|---|---|
| F13 | fixed (ba828eb) | `Params.step_from_number/2`; Path and Gap take the badge number, "No step N" in `#step-missing`. Tests: connected_views_test "a step number that is not on the path says so...", "the step in the URL is the number on the badge..."; gap_live_test "a click pins a step in the URL..." |
| F18 | fixed (a642ff7) | `#frame[data-coach-default]` read by `.CoachFold` only when localStorage holds no choice. Test: coach_live_test "the panel defaults to its rail while the AI is off..." (JS is an owner-todo browser check) |
| F19 | fixed (789de52) | trail on the Skill profile tab and "You are on Goal" in the head. Tests: layouts_test (two), goal_live_test "the page says where you are..." |
| Progress connected views | fixed (e95e739) | `handle_params` and a `pin` event in ProgressLive; `data-pinned` on bars. Tests: progress_live_test "connected views" (three) |
| Keyboard | fixed (f8d2099) | step list one tab stop plus Up, Down, Home, End in `roam`. Test: connected_views_test "the step list is one tab stop..."; browser check in owner-todo |
| Flaky test | fixed (fd520b5) | `render_async(coach, @await)` before the assertions; the other async tests already wait. 10 runs of coach_live_test.exs: 10 of 10 passed |
| DESIGN section 4 | fixed (fd520b5) | continue-field note under the screens table |

Scope additions: none. No guard blocks.

### Pass 3c (web-layer tidy-ups)

Commits: 2426d4f (inline action failures), d131558 (~p, hooks, popover, token, Start retry), e8c3675 (to_form, import_line, github_open?, coach routes, cv_message, problem_text), 16d7816 (decisions, owner-todo).

| Item | Status | How and test |
|---|---|---|
| Action failures inline | fixed (2426d4f) | `SwitchbackWeb.ActionError` plus `<.action_error>`; Undo, add, remove, custom-skill save, `undo_move`, Progress stale. Tests: goal, gap, profile, progress selectors now `#<page>-action-error[role=alert]`; path_live_test "an Undo that can no longer be applied..." |
| `unverified_path` | fixed (d131558) | `~p` in `layouts.ex` and `goal_live.ex` |
| Hooks and tabindex | justified and fixed (d131558) | server reset on patch is sound; Path's hook repaints the roved stop in `updated()`; decision logged |
| Account popover | fixed (d131558) | `phx-update="ignore"`; `#copy-failed` and `#resume-url-field`. Test: coming_back_test "when the clipboard write fails..."; browser check in owner-todo |
| Hard-coded values | fixed or justified (d131558) | hatch and button shadow on tokens; 15 px, 13.5 px and 10 px literals are named in DESIGN |
| Start card retry | fixed (d131558) | `#start-cv-retry`. Test: start_live_test "a retry shows in the card..." |
| Forms | fixed (e8c3675) | `to_form(%{})` for the five `for={%{}}` forms |
| `import_line` | fixed (e8c3675) | function component |
| Coach route buttons | fixed (e8c3675) | `Loop.offered/3`. Test: loop_test "a refused move offers its routes as replies..." |
| ProfileLive | fixed (e8c3675) | `import_problem` assigned once; `github_open?` assigned in `put_github_open/1` (load and the import handlers) |
| `cv_message`, `problem_text/1` | fixed (e8c3675) | function head, `skills_failed/1` |

Scope additions: lib/switchback_web/action_error.ex (new file, added to Files modified). Red-run RED at Base SHA for loop, coming_back, gap, goal, path, profile, progress and start_live tests. `mix precommit`: 791 passed.

### Rework 1 (Group 10 round 1, commit 988c7da)

| Item | Change | Test |
|---|---|---|
| 1 Step number | `Paths.today/3` carries `step_number` (place of the current step in the whole schedule, finished steps included) and `steps` is the schedule total; ProgressLive's `today_info` is `Paths.today/3`; component renders `step {@today.step_number} of {@today.steps}`. `path_steps/1` drops finished steps, so its index would always be 0; the whole schedule is what gives "step 2" once step 1 is done | progress_test "numbers the current step among all the path's steps..."; progress_live_test "once the first step is done the session meta names the step..." (asserts `#session-meta`) |
| 2 Real retry | Req.Test counter stub: 500, then a held request, then a tool_use, then text; zero sleep via `coach_run_opts` | start_live_test "a retry shows in the card..." (`has_element?` on `#start-cv-retry`, cleared after the tool tick) |
| 3 `discard_unstarted/1` | returns the delete error; StartLive logs it | learners_test: deletes with no goal, refuses `:has_goal` |
| 4 Stale budget | `progress/3`, `today/3`, `alternative_budget/1` read `Learners.refresh_learner/1`; calendar export too | progress_test "reads a budget changed after the scope was built" |
| 5 Calendar clock | DTSTAMP = now plus `Clock.offset()` days | calendar_controller_test "DTSTAMP follows the demo clock" |
| 6 Skipped repos | `create_reader` and the `:not_started` message removed (an empty learner insert cannot fail a changeset) | start_live_test "the count of repos read leaves out a repo that was skipped" |
| 7 Padding | removed the two `phx-disable-with` assertions (progress_live: whole test; gap_live: one line in a behaviour test); clipboard test renamed to what it asserts | n/a |
| 8 Style | `Params.step_from_number` finds once, plain `case`; `SessionComponents` uses `use SwitchbackWeb, :html` | existing params and component tests |

Red-run RED at Base SHA for learners, paths/progress, calendar_controller, progress_live, start_live, gap_live and coming_back tests. `mix precommit`: 797 passed.

### Rework 2 (Group 10 round 2, commit a6496b2)

| Item | Change | Test |
|---|---|---|
| 1 Blocking | `cv_failure/2` has a `%Ecto.Changeset{}` clause ("X could not be started. Try again, or pick skills by hand."); the catch-all is now `:unsupported`. Atoms checked: `CV.prepare` returns `:unsupported`, `:unreadable`, `:empty`; `File.read` errors are handled at line 96 as `:unreadable`; the upload `:not_accepted` passes `:unsupported` | untestable here: `Learners.create_learner/0` cannot fail without mocking the Repo |
| 2 | `phx-disable-with` on `#manual-submit` and `#done-with-step` | none (attribute only) |
| 3 | Empty goal title pushes `sb:focus` to `#manual-title` | none |
| 4 | `Paths.step_number/2` returns nil when the step is not in the schedule; the session meta drops the step part | none: the nil case cannot be built from a real plan |
| 5 | `discard_unstarted/1` runs the goal check and the delete in one `Learners.transaction/2` | existing learners tests |
| 6 | No move. DESIGN 3.29.2 puts action failures (reading GitHub or a CV) between input and button, which Start does. The `<.action_error>` calls on Goal, Gap, Path, Profile and Progress report row and card actions with no input between, so the card top stays | n/a |
| 7 | `assert_receive {:in_flight, request}, 2_000` | start_live_test |

Red-run: start_live_test RED at Base SHA (the whole file; the timeout edit alone cannot fail). `mix precommit`: 797 passed.

## Review Results

### Attempt 1
GROUP-10 round 1 (token 261c21224d6b5515): CHANGES_REQUESTED. Feedback: nazgul/reviews/GROUP-10/consolidated-feedback.md. Blocking:
1. `session_components.ex:71` hard-codes "step 1 of N". Carry `step_number` in `Paths.today/3` and test it with a learner past step 1.
2. `start_live_test.exs:382-412` sends hand-built retry events. Drive a real retry through Req.Test with an injected sleep, and assert with `has_element?`.

Coordinator note: the db reviewer's non-blocking finding, "`unique_constraint(:name)` should name `skills_shared_name_index`", does not hold on SQLite. SQLite reports `UNIQUE constraint failed: skills.name`, and ecto_sqlite3 maps that to `skills_name_index`, the default. schemas_test "a second shared skill with a taken name surfaces as a name error" passes. Leave the constraint as it is.

### Attempt 2
GROUP-10 round 2 (token 0c44ccd3484f30aa): CHANGES_REQUESTED. Feedback is in nazgul/reviews/GROUP-10/consolidated-feedback-round2.md.

Blocking: in `start_live.ex`, `prepare_read` and `cv_failure` route a failed `Learners.create_learner/0` (`{:error, %Ecto.Changeset{}}`) into the `_unsupported` catch-all. The learner then reads "is not a PDF, DOCX or TXT file". Fix it:
- Give the changeset error its own clause, with "could not be started" copy, as `start_github` does.
- Narrow the catch-all to `:unsupported`.
