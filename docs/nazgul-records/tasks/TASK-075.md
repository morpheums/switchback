---
status: DONE
---
# TASK-075: GitHub import reads your private repos and says when public data is thin (owner decision 2026-12-06, options 1 and 3)

## Metadata
- **ID**: TASK-075
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: none
- **Files modified**: ["lib/switchback/github.ex", "lib/switchback/github_cache.ex", "lib/switchback/intake/*.ex", "lib/switchback_web/live/profile_live.ex", "lib/switchback_web/components/*.ex", "test/switchback/github_test.exs", "test/switchback/intake/*_test.exs", "test/switchback_web/live/profile_live_test.exs", "test/support/fixtures/github.ex", "README.md", "docs/agent-decisions.md", ".worklog/README.md", "lib/switchback/intake.ex", "lib/switchback_web/live/start_live.ex", "test/switchback_web/live/start_live_test.exs"]
- **Round 2 (review round 1 CHANGES_REQUESTED by qa)**: see nazgul/reviews/TASK-075/round1-consolidated-feedback.md.
- **Base SHA**: 26d7e366469250bb25769a2de3e0d044de57f792
- **Traces to**: owner decision 2026-12-06 (options 1 and 3); design deviation D14
- **Retry count**: 0/3
- **Created at**: 2026-12-06T14:58:57Z
- **Source**: manual (via /nazgul:task add)

## Description
GitHub import reads your private repos and says when public data is thin (owner decision 2026-12-06, options 1 and 3):

(1) When GITHUB_TOKEN is set and the token's own account (GET /user) is the username being imported, list repos with GET /user/repos (affiliation=owner, visibility=all; check current GitHub REST docs) so private repos count as evidence; otherwise keep the public listing. Never send the token for another user's import beyond today's behaviour; never log or store the token; cache keys must not mix a with-private result into a public import of the same name (a private repo's name and data stay out of anyone else's view). The evidence sentence notes 'includes private repos' when it does.

(3) On Skill profile, after a GitHub import with thin public data (fewer than 5 repos scanned, or every inferred skill at level 1), show a quiet notice that the levels come from little public code, with a link to the coach check (a task to follow) or editing levels directly.

Tests (Req.Test): token owner == username lists /user/repos and includes a private repo; token for a different account keeps the public listing; no token keeps the public listing; thin-data notice shows and hides by the rule.

Design deviation: log D14 in .worklog/README.md (terse, under 200 lines) and docs/agent-decisions.md; commit ends with 'Decision: D14'.

Files: lib/switchback/github.ex, lib/switchback/github_cache.ex, lib/switchback/intake/*.ex, lib/switchback_web/live/profile_live.ex, lib/switchback_web/components/*.ex, test/switchback/github_test.exs, test/switchback/intake/*_test.exs, test/switchback_web/live/profile_live_test.exs, test/support/fixtures/github.ex, README.md, docs/agent-decisions.md, .worklog/README.md

## Acceptance Criteria
- [x] With GITHUB_TOKEN set and GET /user's login equal (case-insensitively) to the imported username, the repo listing comes from GET /user/repos with affiliation=owner and visibility=all (parameters checked against current GitHub REST docs), and a private repo counts as evidence. Req.Test proves it.
- [x] With a token for a different account, the import keeps the public listing and the token is sent no further than today's behaviour. Req.Test proves it.
- [x] With no token, the import keeps the public listing. Req.Test proves it.
- [x] The token is never logged, stored, cached or put in an error message.
- [x] The cache key separates a with-private result from a public import of the same username, so a private repo's name or data never reaches another import's view. A test proves a public import after a with-private import of the same name shows no private repo.
- [x] The evidence sentence says "includes private repos" when the listing included any, and only then.
- [x] Skill profile shows a quiet thin-data notice after a GitHub import when fewer than 5 repos were scanned or every inferred skill is at level 1, with a link to the coach check (or to editing levels directly until that task exists); it hides otherwise. One LiveView test covers shows and hides by the rule, selecting by element id.
- [x] The notice follows DESIGN.md's "Clean and readable" rules: quiet, inline, not a modal or banner competing with the primary action.
- [x] D14 logged in `.worklog/README.md` (before `## Anything else`, terse, log under 200 lines) and in `docs/agent-decisions.md`; the commit carrying it ends with `Decision: D14` on the last line after the co-author line.
- [x] README's GitHub import section says a token for your own account adds your private repos.
- [x] Tests are meaningful only (owner rule): one per behaviour, no static-copy or CSS assertions.
- [x] `mix precommit` passes.

## Implementation Notes
- **Own import** (`lib/switchback/github.ex`): with a non-empty token, `GET /user` runs first; when its `login` downcased equals the validated (downcased) name, the listing is `GET /user/repos?affiliation=owner&visibility=all&sort=pushed&per_page=100` (parameters, `type` conflict, and the `private` response field checked against docs.github.com REST "List repositories for the authenticated user" and "Get the authenticated user", fetched 2026-12-06). `private` joins the kept repo fields. A private repo's manifests come from `GET /repos/{owner}/{repo}/contents/{file}?ref=` with `accept: application/vnd.github.raw+json` (docs "Get repository content") on the API host; public repos keep the raw host, which never gets the token. Any `/user` failure or another login falls back to the public listing; no token means no `/user` call.
- **Cache**: an own import neither reads nor writes `github_cache` (the brief's "skip caching private results" option); public imports are unchanged. No schema change, so `github_cache.ex` is untouched.
- **Token**: only ever a header on API/contents requests; never in a log, cache payload, telemetry metadata or error (errors stay atoms). The cache test asserts the stored payload holds neither the private repo name nor the token.
- **Evidence**: `Signals.collect/1` adds `private?: boolean` per skill; `Evidence` appends "includes private repos" only for skills a private repo gave.
- **Thin notice**: `Intake` summary gains `thin?` = saved inferred skills exist and (scanned < 5 or every inferred level is 1). `lib/switchback/intake.ex` was added to Files modified for this. Profile shows `#thin-import-notice` (one line, inside the import well, ink-2 small text) with a quiet `#thin-import-edit` button that opens the first inferred row and focuses its level control (`edit_levels` event). TASK-077 adds the coach action inside `#thin-import-notice`.
- **Tests** (one per behaviour): github_test +4 (own token, other token, no token, cache both ways), evidence_test +1, profile_live_test +1 (three imports: thin by count, thin by all-level-1, rich hides); signals_test's two exact-map expectations gained `private?: false`. Fixture: `Fx.stub` gained `:viewer`, `:own_repos`, a contents route and a `{:query, path, qs}` message.
- **Hand red capture** (detached worktree at 26d7e36, this task's test files plus the fixture copied in, `mix test <file>`):
  - github_test.exs: 18/20 passed; failing "a token for the imported account lists its own repos, and a private one is evidence" (`assert {"api.github.com", "/user/repos"} in hits`) and "an own import skips the cache both ways, so no public import sees a private repo" (`assert own.cached? == false`, left true).
  - evidence_test.exs: 11/12; failing "the sentence says it includes private repos only for skills a private repo gave" (left "2 repos, since 2024, last push today").
  - signals_test.exs: 8/10; failing "collect counts repos per skill with the first and last dates" and "bad dates are skipped" (the summary has no `private?`).
  - profile_live_test.exs: 27/28; failing "a thin GitHub import shows a notice that opens an inferred row; a rich one hides it" (`assert has_element?(view, "#thin-import-notice")`).
  - The "other token" and "no token" tests pass at base by design: they guard today's public behaviour against the new branch.
- **Fixture evidence**: `test/support/fixtures/github.ex` is support code, not a test; it was copied in with github_test.exs for both captures because the new tests stub through its new options. Its own red is the github_test red above.
- **Gates**: default suite 752 passed (718 tests, 22 excluded); `mix precommit` clean (credo strict no issues).

### Round 2 (review round 1: QA CHANGES_REQUESTED)
- **QA 2 (blocking), header pinning**: `Fx.stub` now sends `{:headers, host, path, authorization, accept}` per request. The own-token test asserts `{:headers, "api.github.com", "/repos/octo-test/hidden-svc/contents/package.json", ["Bearer " <> token], ["application/vnd.github.raw+json"]}` and that every raw.githubusercontent.com request in that import carried no authorization (and that there was at least one).
- **Mutation check** (temporary, restored, not committed; `mix test test/switchback/github_test.exs` each time): authorize without `:contents` -> 20/21, the own-token test fails on the `{:headers, ...contents/package.json, ["Bearer " <> @token], [raw accept]}` assertion; `accept(req, :contents)` returning `req` unchanged -> 20/21, same assertion; authorize also on `:raw` -> 19/21, "sends the optional token to the API host only" and the own-token test's `Enum.all?(raw_auth, &(&1 == []))`. Restored file -> 21/21.
- **Token check warning** (TDD: test first, red 20/21 with `left: ""` on `assert log =~ "GitHub token check failed"`): when a token is set and `GET /user` errors, `Logger.warning("GitHub token check failed (<reason tag>); importing public repos only")`, the tag being the atom outcome (a 401 is `unreachable`), never the token or body. New test: 401 with token -> public listing, no private repo, warning logged, token absent from the log (`with_log`).
- **Copy**: "Reading repos…" (profile import line, Start progress); Start lead "Reads your repos for languages, frameworks and tools."; "No skills found in NAME's repos."; both help lines: "Reads public repos, and your private ones too if GITHUB_TOKEN is your own. An import uses about 12 GitHub requests (60 an hour without a token); public imports are cached for an hour." plus the existing tail. start_live_test's help assertion now reads "your private ones too" (ids unchanged).
- **Thin notice test** asserts `assert_push_event(view, "sb:focus", %{to: ^levels})` with `levels = "#levels-<js.id>"`; dropping the push from `edit_levels` fails it (27/28, checked and restored).
- **Nits**: `fetch/2` uses `if own_account?` then `public/2` with `case GitHubCache.get` (no binding inside `cond`); `own_account?` split into token guard + `token_owner?`; `@thin_repos` moved to the module top; `first_inferred` from one ordered row list with `Enum.find_value`.
- **Hand red capture** (detached worktree at 26d7e36, the three changed test files plus the fixture copied in, `mix test <file>`):
  - github_test.exs: 18/21; failing "a token GitHub refuses falls back to the public listing and says so without the token" (`assert log =~ "GitHub token check failed"`, left ""), plus round 1's two ("a token for the imported account lists its own repos..." at `assert {"api.github.com", "/user/repos"} in hits`; "an own import skips the cache both ways..." at `assert own.cached? == false`). The new header assertions sit after the round-1 red line, so their red is the mutation check above.
  - profile_live_test.exs: 27/28; failing "a thin GitHub import shows a notice that opens an inferred row; a rich one hides it" (`assert has_element?(view, "#thin-import-notice")`).
  - start_live_test.exs: 21/22; failing "Read my GitHub with no username says so under the labelled field" (`assert has_element?(view, "#start-github-help", "your private ones too")`).
- red-run.sh re-captured github_test.exs (with the fixture), profile_live_test.exs and start_live_test.exs: RED confirmed (exit 1) for each, still without case attribution (ExUnit prints no `FAIL:` lines), as in TASK-073/074.
- **Gates**: default suite 753 passed (16 doctests, 18 properties, 719 tests), 22 excluded; `mix precommit` clean (credo no issues). The four `coach request failed` warnings in the output come from existing coach tests.

## Commits
5e485d5da1758051317551233f2123073b5ae432
1495e688d95a768944b739bc0e27ddba7258b1a7
0a5bf9010920fa513996967c563b25f060f96854
a640041de53d2600408cb704ff98c56df276d835

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/intake/evidence_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 26d7e366469250bb25769a2de3e0d044de57f792
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/intake/evidence_test.exs` in a detached worktree at `26d7e366469250bb25769a2de3e0d044de57f792`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 21s
  - captured-by: scripts/red-run.sh at 2026-12-06T15:08:46Z
- red-run: test/switchback/intake/signals_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 26d7e366469250bb25769a2de3e0d044de57f792
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/intake/signals_test.exs` in a detached worktree at `26d7e366469250bb25769a2de3e0d044de57f792`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 8s
  - captured-by: scripts/red-run.sh at 2026-12-06T15:08:59Z
- red-run: test/switchback_web/live/profile_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 26d7e366469250bb25769a2de3e0d044de57f792
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/profile_live_test.exs` in a detached worktree at `26d7e366469250bb25769a2de3e0d044de57f792`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 5s
  - captured-by: scripts/red-run.sh at 2026-12-06T15:18:39Z
- red-run: test/switchback/github_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 26d7e366469250bb25769a2de3e0d044de57f792
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/github_test.exs` in a detached worktree at `26d7e366469250bb25769a2de3e0d044de57f792`; 2 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 22s
  - captured-by: scripts/red-run.sh at 2026-12-06T15:18:33Z
- red-run: test/switchback_web/live/start_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 26d7e366469250bb25769a2de3e0d044de57f792
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/start_live_test.exs` in a detached worktree at `26d7e366469250bb25769a2de3e0d044de57f792`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 8s
  - captured-by: scripts/red-run.sh at 2026-12-06T15:18:48Z
<!-- red-run.sh:end -->
