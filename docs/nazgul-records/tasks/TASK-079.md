---
status: DONE
---
# TASK-079: Private-repo reading becomes an operator opt-in, off by default (owner decision 2026-12-06); D16

## Metadata
- **ID**: TASK-079
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-076
- **Files modified**: ["lib/switchback/github.ex", "config/runtime.exs", "test/switchback/github_test.exs", "test/support/fixtures/github.ex", "lib/switchback_web/live/profile_live.ex", "lib/switchback_web/live/start_live.ex", "test/switchback_web/live/profile_live_test.exs", "test/switchback_web/live/start_live_test.exs", "README.md", ".env.example", "docs/agent-decisions.md", ".worklog/README.md"]
- **Traces to**: owner decision 2026-12-06; TASK-075 (D14)
- **Retry count**: 0/3
- **Created at**: 2026-12-06T15:37:45Z
- **Source**: manual (via /nazgul:task add)
- **Base SHA**: 2c269a17d49bc02203d40cb8323b9be324a5eb8e

## Description
Private-repo reading becomes an operator opt-in, off by default (owner decision 2026-12-06).

TASK-075 reads the token owner's private repos whenever `GITHUB_TOKEN` belongs to the imported account. For a published app, that leaks skills derived from private repos to anyone who types the owner's name.

Change:
- Read private repos only when `GITHUB_READ_OWN_PRIVATE=true` AND the token owner is the imported account. `config/runtime.exs` reads the variable into `config :switchback, Switchback.GitHub, read_own_private: boolean`, default `false`.
- Otherwise the token only raises the rate limit, and no `GET /user` call is made.
- Copy on Profile and Start: public repos by default. Mention the opt-in only in the README, not in the UI.
- README env table and Limits: the opt-in is for running Switchback for yourself; a published app should offer a GitHub sign-in instead (future).
- `.env.example` gains `GITHUB_READ_OWN_PRIVATE=` with a one-line comment.

Depends on TASK-076 (one implementer at a time).

## Acceptance Criteria
- [x] With `read_own_private` false (the default), a token whose owner equals the imported name lists public repos only, and no `GET /user` request is made (Req.Test stub asserts it is never hit).
- [x] With `read_own_private` true and the token owner equal to the imported name, the import reads `/user/repos` as today.
- [x] With `read_own_private` true and a token belonging to another account, the import lists public repos only.
- [x] `config/runtime.exs` sets `read_own_private` from `GITHUB_READ_OWN_PRIVATE` (`"true"` means true; anything else or unset means false).
- [x] Profile and Start copy says public repos by default and does not mention the opt-in; existing copy tests are updated only where they guard behaviour (meaningful-tests rule).
- [x] README env table and Limits explain the opt-in and the future GitHub sign-in; `.env.example` has `GITHUB_READ_OWN_PRIVATE=` with a one-line comment.
- [x] D16 logged in `.worklog/README.md` (log stays under 200 lines by tightening wording, never by deleting a decision) and in `docs/agent-decisions.md`; the commit carrying it ends with `Decision: D16` on the last line, after the co-author line.
- [x] `mix precommit` passes.

## Implementation Notes
- D-number: TASK-077's title also names D16. Decision numbers go in commit order: whichever of TASK-077 and TASK-079 commits its decision first takes D16, and the other takes the next free number (check `.worklog/README.md` before writing).
- The work log is at 199 lines at creation time: tighten older wording to make room.

- D16 was free (TASK-077 cancelled); taken by commit f775969. Work log now 199 lines: D3's "Options considered" folded into its Context, D6's "Bearer link" folded into its Why, D12's empty Commits and Looking back on one line; no decision removed.
- `config/runtime.exs` sets `read_own_private: String.downcase(System.get_env("GITHUB_READ_OWN_PRIVATE", "")) == "true"` next to the token, outside any env guard, so it applies in dev, test and prod; `.env` loading stays dev-only. `GitHub.own_account?/1` requires `config[:read_own_private] == true` before calling `GET /user`; a missing key is off.
- `github_test.exs`: `put_token/1` became `put_config/1`, which drops `read_own_private`, merges the changes and restores the app env on exit, so every test starts with the flag absent whatever the shell holds. New: "with the opt-in off, the token owner's own import stays public and never asks who it is" (viewer login == imported name; `/users/<name>/repos` hit, no `/user`, no `/user/repos`, no private repo, token still sent to the API host). The own-import, other-account, refused-token and cache tests now set `read_own_private: true`.
- Copy: Profile and Start help lines read "Reads public repos. An import uses about 12 GitHub requests (60 an hour without a token); public imports are cached for an hour. ..." The Start lead never mentioned repos and is unchanged. `start_live_test.exs` swapped its "your private ones too" assertion for `refute ... "private"` (the UI must not promise private reading). `profile_live_test.exs` had no copy assertion and is untouched.
- README env table gains `GITHUB_READ_OWN_PRIVATE`; Limits explains the opt-in, why it is off, and the future GitHub sign-in. `.env.example` gains the variable with a one-line comment.
- Hand capture at 2c269a1 (detached worktree with a deps symlink, the two changed test files copied in, removed after):
  - `test/switchback/github_test.exs`: 21/22 passed; failing case "private repos with the opt-in off, the token owner's own import stays public and never asks who it is"; `assert {"api.github.com", "/users/#{@user}/repos"} in hits` (base hit `/user` and `/user/repos`). The other changed cases (flag on: own, other account, refused token, cache) pass at base: they guard TASK-075 behaviour this task keeps.
  - `test/switchback_web/live/start_live_test.exs`: 21/22 passed; failing case "Read my GitHub with no username says so under the labelled field"; `refute has_element?(view, "#start-github-help", "private")`.
- Verification: `mix precommit` in the task worktree: compile with warnings as errors, format, credo strict clean; 759 passed (16 doctests, 18 properties, 725 tests), 23 excluded.

## Commits
f775969b465f63ac8e8e5be9c740662895dcc199
801521770bc386546ffa656498cd34794a6c51d2

## Red-Run Evidence
Pointer (coordinator, round 2): red-run.sh's entries below cannot name a case (ExUnit prints no `FAIL:` line; the same limit in every task since TASK-002). The named failing cases are in the hand capture in Implementation Notes, at base 2c269a1: github_test.exs 21/22, failing "private repos with the opt-in off, the token owner's own import stays public and never asks who it is" (`assert {"api.github.com", "/users/#{@user}/repos"} in hits`); start_live_test.exs 21/22, failing "Read my GitHub with no username says so under the labelled field" (the `refute … "private"` line; round 2 adds `assert has_element?(view, "#start-github-help", "Reads public repos")` before it, which also holds at base, so the refute is no longer vacuous). The flag-off test keeps the key absent on purpose: absence is the shipped default, which is what must be guarded; runtime.exs maps any value but "true" to false.
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/github_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 2c269a17d49bc02203d40cb8323b9be324a5eb8e
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/github_test.exs` in a detached worktree at `2c269a17d49bc02203d40cb8323b9be324a5eb8e`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 57s
  - captured-by: scripts/red-run.sh at 2026-12-06T15:52:54Z
- red-run: test/switchback_web/live/start_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 2c269a17d49bc02203d40cb8323b9be324a5eb8e
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/start_live_test.exs` in a detached worktree at `2c269a17d49bc02203d40cb8323b9be324a5eb8e`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 11s
  - captured-by: scripts/red-run.sh at 2026-12-06T15:53:06Z
<!-- red-run.sh:end -->
