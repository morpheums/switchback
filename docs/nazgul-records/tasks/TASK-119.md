---
status: DONE
---
# TASK-119: Lift the error blocker: no swallowed write errors, no raise for control flow (panel J-1: D-1, D-10, D-8 minimum)

## Metadata
- **ID**: TASK-119
- **Group**: 18
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: TASK-118
- **Delegates to**: implementer
- **Files modified**: ["lib/switchback/paths.ex", "lib/switchback/coach/tools.ex", "lib/switchback/learners.ex", "lib/switchback/skills/seed.ex", "test/switchback/*_test.exs", "test/switchback/*/*_test.exs", "docs/agent-decisions.md"]
- **Wave**: 70, after TASK-118 (the Depends on chain sets the order)
- **Traces to**: `docs/quality/joint-signoff.md` J-1 and chair rulings 2 and 3; `docs/quality/review-domain.md` D-1, D-8, D-10
- **Retry count**: 0/3
- **Created at**: 2026-12-07T18:47:25Z
- **Claimed at**: 2026-12-07T20:20:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: 5a0c3bb3bde4a1f4c36e77a86b25b309de33e104
- **Decision**: none (no work-log change)
- **UI task**: no
- **Source**: manual (the code-quality panel's joint sign-off, docs/quality/joint-signoff.md; the owner said "Go" on 2026-12-07)

## Description
This removes the score cap on the error-handling category, worth about 3.9 points of 100.
1. **`prune_waivers`** (`paths.ex:220-230`) drops a failed write's `{:error, _}` with no log. It runs on the mount read path, where SQLite errors can happen. It must log the error kind and continue, not crash the page (chair ruling 3). A real SQLite trigger test pins this, in the style of the existing trigger tests.
2. **The rescue in `coach/tools.ex:66-84`** is narrowed to database-driver errors at the Paths storage boundary (D-10). It stays a logged, deliberate degrade.
3. **`insert_or_raise`** (`paths.ex:771-795`, raising at about :794) is replaced by `Repo.rollback/1` inside the transaction, and the error is returned as a tagged tuple.
4. **The five deprecated `Repo.transaction/2` calls** move to `Repo.transact`: `paths.ex:84-88, 253, 376`, `learners.ex:139-146, 456` and `skills/seed.ex:59`. Take `Repo.transact`'s contract from current Ecto 3.15 docs, not from memory.

`test/switchback/coach/tools_test.exs:399-420` must stay green.

## Acceptance Criteria
- [ ] No `{:error, _}` from a write is dropped without a log. The `prune_waivers` trigger test was captured failing at the base.
- [ ] No `Repo.transaction/2` is left in `lib/`, and no raise is used for control flow in `Paths` writes.
- [ ] `tools_test.exs:399-420` passes unchanged.
- [ ] **Checks.**
  - `mix precommit` passes.
  - Comments are one line, and only where the why is not obvious.
  - Each judgment call is logged in `docs/agent-decisions.md` with how to reverse it.
  - Commits are in the repo's style, with pushes held.

## Implementation Notes
1. `prune_waivers` (paths.ex): logs the error kind via `log_prune_failure` for a returned `{:error, _}` and rescues `Exqlite.Error` (set_order raises on a database refusal), then carries on. New test in test/switchback/paths_test.exs uses a `BEFORE UPDATE ON learners` trigger.
2. coach/tools.ex rescue narrowed to `Exqlite.Error` and `DBConnection.ConnectionError` (read from deps). tools_test.exs 399-420 untouched and passing.
3. `insert_or_raise` removed. `compare_and_store` returns `{:ok, {version, previous, stored?}} | {:error, changeset}`; `sync` passes the error on (spec updated). `sync` was split into `store_and_broadcast`/`synced` for credo nesting. No caller outside Paths needed a change.
4. All remaining `Repo.transaction` calls (paths.ex x3, learners.ex write_goal, seed.ex) are now `Repo.transact`; funs return `{:ok, _}` (`restore_version`, `write_goal`, `Seed.run!`). `grep -rn "Repo.transaction" lib/` is empty.

Base (5a0c3bb, paths_test.exs copied in, hand run): 8/9 passed. Failing: "pruning stale order waivers on read a refused write is logged by kind and the plan still loads" (raises Exqlite.Error). The other 8 pass at the base as they are unchanged tests. red-run.sh: RED confirmed, filter test/switchback, copy test/switchback/paths_test.exs.

Commands: `mix precommit` in the worktree: credo no issues, 984 passed (17 doctests, 20 properties, 947 tests), 55 excluded, 0 failures. Judgment calls are in docs/agent-decisions.md under "TASK-119".

**Merge (coordinator).** Merged `--no-ff` at eadf09d. Main-tree `mix test` after the merge: 984 passed (17 doctests, 20 properties, 947 tests), 55 excluded, 0 failures. `grep -rn "Repo.transaction" lib/` is empty.

## Commits
9479df4c024ebfd4936035ec6a1c60023f52f734
eadf09d42595121a3afe130aea369b9cd5ae8c9c

Coordinator notes:
- **Base SHA.** At claim, set it to the previous task's merge commit on the feature branch.
- **Running mix.** Every `mix` run uses `env -u ANTHROPIC_API_KEY`. Never inspect that variable.
- **Test runs.** Only one `mix test` runs at a time in the main tree.
- **New files.** Add each new file's exact path to Files modified before its first write, and log it.
- **Red runs.** Every test file with a real net change needs a genuine failing run at the base. A file that only tightens existing checks uses the full base pass as its evidence, with the one-move gate switch, logged. Never pad a test to satisfy the check.
- **Scope.** Do only what the panel agreed. The over-engineering traps in `docs/quality/joint-signoff.md` stay out: no `Coach.Client` behaviour, no Mox, no Boundary, no blanket `@spec` on `defp`.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/paths_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 5a0c3bb3bde4a1f4c36e77a86b25b309de33e104
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback` in a detached worktree at `5a0c3bb3bde4a1f4c36e77a86b25b309de33e104`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 57s
  - captured-by: scripts/red-run.sh at 2026-12-07T20:12:49Z
<!-- red-run.sh:end -->
