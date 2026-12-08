---
status: DONE
---
# TASK-093: Coach tools for the check: specs to Coach.ToolSpecs, show_code and record_skip_check with server rules, the loop's message and last-shown facts, failure rows 15-17

## Metadata
- **ID**: TASK-093
- **Group**: 12
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Priority**: high
- **Depends on**: TASK-092
- **Delegates to**: none
- **Files modified**: ["lib/switchback/coach/tools.ex", "lib/switchback/coach/tool_specs.ex", "lib/switchback/coach/skip_check.ex", "lib/switchback/coach/loop.ex", "test/switchback/coach/tools_test.exs", "test/switchback/coach/loop_test.exs", "test/switchback/coach/skip_check_test.exs", "test/support/fixtures/anthropic.ex", "test/support/coach_script.ex", "docs/agent-decisions.md", "docs/owner-todo.md"]
- **Wave**: 52
- **Traces to**: addition sections 5 (last bullet), 6.4, 6.5 rows 15-17; first design 5.7, 6.3
- **Created at**: 2026-12-07T01:56:51Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 0/3
- **Base SHA**: 0a8524f220e3d087c9a8aa7fee650b7430dd3a3c
- **Decision**: none (D19 is logged by TASK-091)
- **UI task**: no

## Commits
b8eba0c19e70065027aa379f140a9b83c6cc67e2
832301e

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/coach/skip_check_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 0a8524f220e3d087c9a8aa7fee650b7430dd3a3c
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/skip_check_test.exs` in a detached worktree at `0a8524f220e3d087c9a8aa7fee650b7430dd3a3c`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 59s
  - captured-by: scripts/red-run.sh at 2026-12-07T04:05:41Z
- red-run: test/switchback/coach/tools_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 0a8524f220e3d087c9a8aa7fee650b7430dd3a3c
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/tools_test.exs` in a detached worktree at `0a8524f220e3d087c9a8aa7fee650b7430dd3a3c`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 118s
  - captured-by: scripts/red-run.sh at 2026-12-07T03:59:22Z
- red-run: test/switchback/coach/loop_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 0a8524f220e3d087c9a8aa7fee650b7430dd3a3c
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/loop_test.exs` in a detached worktree at `0a8524f220e3d087c9a8aa7fee650b7430dd3a3c`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 100s
  - captured-by: scripts/red-run.sh at 2026-12-07T04:01:04Z
<!-- red-run.sh:end -->
- per-case hand capture (each case alone, scratch worktree at 0a8524f, removed after; red-run named no case): all FAIL at base: tools_test.exs show_code parsed, show_code not checked, show_code refused, "failure row 16", "failure row 15" (got "unknown tool: record_skip_check"), both "failure row 17" cases, shown check by coach, "I don't know" not_shown, coach-authored versions; loop_test.exs "show_code returns its card..." FAILS.
- loop_test.exs "a reply that was not typed or clicked records nothing even after shown code" PASSES at base: it only tightens a check on behaviour that already works (the tool did not exist, so nothing was recorded). Owner's standing rule: the full file pass at the branch tip is its evidence.
<!-- Filled by scripts/red-run.sh before IN_PROGRESS -> IMPLEMENTED: one entry per changed test file, each failing at base. The failure-row tests must fail at base (the tools do not exist there). -->

## Merge Evidence
- Coordinator commit 832301e: the atom-safety test now checks that each never-seen name is still not an atom. It no longer compares the VM atom count, which another async test could move. red-run.sh was re-run on skip_check_test.exs and confirmed RED at 0a8524f. Merged `--no-ff` at f514c4b. `mix test` passed 845, with 33 excluded.

## Description
Piece B of the addition, the coach's server side (sections 6.4 and 6.5). Read both in full, and the first design's 6.3 (strict tools, `additionalProperties: false`, `required` on every object). The system prompt does not change (D15).

1. **Specs move out.** Move `Tools.specs/0` and its JSON schemas into a new `Switchback.Coach.ToolSpecs` (`lib/switchback/coach/tool_specs.ex`). `Loop.body/2` reads specs from there. TASK-097 adds the protocol transform to this same module. `lib/switchback/coach/tools.ex` must end SMALLER than at 25c674b (595 lines by `wc -l`), even with the two new tools. Put the check's rules in `Switchback.Coach.SkipCheck` (below), so tools.ex only dispatches.
2. **`Switchback.Coach.SkipCheck`** (`lib/switchback/coach/skip_check.ex`) sits beside `Coach.Walkthrough`. This task adds the pure rules. TASK-094 adds the starter and the PubSub request.
   - `parse_elixir(code)`: `Code.string_to_quoted/2` in a way that creates no atoms. Read the current docs for the options (`:existing_atoms_only`, `:static_atoms_encoder`) and pick one that does not reject valid code that names a new atom. Code that does not parse is an error.
   - `quote_in_reply?(quote, reply)`: compared without case and with whitespace collapsed.
   - `dont_know/0`: the "I don't know" reply-button text.
3. **The loop passes two more facts** to `Tools.dispatch/4`, beside `replied`:
   - `message:` the text of the learner's message that started this run;
   - `last_shown:` the skill id of the last `show_code` call in the conversation BEFORE that message. Scan the history's assistant `tool_use` blocks.

   The loop also returns shown code in its result (`%{code: [...]}`, beside `replies`), as it returns reply buttons today. The panel draws it in TASK-094.
4. **`show_code`.** Input: skill id, language, code (max 1,500 characters), caption.
   - The skill must be an open step of the learner's current plan with a skip credit.
   - Elixir is parsed with `SkipCheck.parse_elixir/1`. Code that does not parse is returned to the model as an error and never shown (row 16).
   - Other languages are shown as "not checked".
   - It records nothing.
5. **`record_skip_check`.** Input: skill id, verdict (`shown | partly | not_shown`), question, answer quote, reason. All three conditions are checked on the server:
   - (a) the message is a reply (`replied: true`);
   - (b) the skill is `last_shown`;
   - (c) the quote appears in `message` (row 15).

   A starter, or a different skill, is returned as an error (row 17). When the reply is exactly `SkipCheck.dont_know()`, the recorded verdict is `:not_shown` whatever the model sent. The text is the reply, so it meets the quote rule. Everything runs in one transaction through `Learners.record_skip_check/2` with `source: :coach`. A changed plan is stored as a version with `author: :coach`.
6. **Coach versions are by the coach.** `store_plan_version` (tools.ex ~163) passes `author: :coach` for every plan-changing tool, so the history stops saying "By you." for the coach's changes.
7. **Failure rows.** Add one test per new row, named so the README can list them: `"failure row 15: ..."`, `"failure row 16: ..."`, `"failure row 17: ..."`. Each asserts the model gets an error result and nothing is recorded or shown. A run that fails records nothing: each tool call is one transaction, and a run's messages join the history only when it completes.

Optional, from the builder's list in section 12: the loop's accumulators may become a struct. It is first in the cut order, so skip it if time is short.

Follow the Standing rules in nazgul/plan.md. Library calls from current docs (`Code.string_to_quoted/2`).

## Acceptance Criteria
- [ ] Tests named "failure row 15", "failure row 16" and "failure row 17" pass, and each fails at base. Row 15: a quote not in the reply records nothing. Row 16: Elixir that does not parse is an error and returns no shown code. Row 17: a starter, or a skill other than the last shown, records nothing. A happy-path test records a `:shown` check and stores a plan version with author `:coach`. The "I don't know" reply records `:not_shown`.
- [ ] `wc -l lib/switchback/coach/tools.ex` is below 595. Every spec in `Coach.ToolSpecs` is `strict: true` with `additionalProperties: false` and `required` on every object. Parsing coach-written Elixir creates no new atoms (a test checks the atom count, or parses a snippet with a never-seen atom name).
- [ ] Gates: `mix precommit` passes. Comments are one line and only where the why is not obvious. No API key is read, printed or stored. Every model call in tests goes through `Req.Test` stubs (`plug: {Req.Test, Switchback.Coach.Anthropic}`).

## Pattern Reference
- lib/switchback/coach/tools.ex:33-128 (the specs to move), 141-168 (dispatch and transact), 265-280 (`offer_replies`, a tool whose output the loop returns)
- lib/switchback/coach/loop.ex:37-53, 106-136 (state, `run_tools`, `offered`)
- lib/switchback/coach/walkthrough.ex (the module SkipCheck sits beside)
- test/switchback/coach/tools_test.exs and test/switchback/coach/loop_test.exs (existing failure-row tests and stubs)

## File Scope

**Creates**:
- lib/switchback/coach/tool_specs.ex
- lib/switchback/coach/skip_check.ex
- test/switchback/coach/skip_check_test.exs

**Modifies**:
- lib/switchback/coach/tools.ex
- lib/switchback/coach/loop.ex
- test/switchback/coach/tools_test.exs
- test/switchback/coach/loop_test.exs
- test/support/fixtures/anthropic.ex and test/support/coach_script.ex (only if a stub needs a show_code turn)
- docs/agent-decisions.md
- docs/owner-todo.md (only if something needs the owner)

## Traceability
- **PRD Acceptance Criteria**: addition 6.4, 6.5 rows 15-17; verification item 4 (tests half); goal 2 (works with no repository: the code comes from the target skill, not the learner's files)
- **TRD Component**: Coach (nazgul/docs/trd.md, LLM client)
- **ADR Reference**: ADR-001; work-log D10 (tools bound to the session's learner), D18 (reply rule), D19

## Implementation Log

### Attempt 1
- Specs moved to `Coach.ToolSpecs.specs/0` (plus show_code, record_skip_check); no delegate in Tools. `Coach.SkipCheck`: parse_elixir, quote_in_reply?, dont_know/0, dont_know?/1, last_shown/1. Tools: show_code, record_skip_check, versions stored with author :coach. Loop passes message/last_shown and returns `code:`.
- tools.ex 595 -> 578 lines. Full suite 845 passed; precommit clean.
- Judgment calls in docs/agent-decisions.md (TASK-093).

## Review Results

### Attempt 1
