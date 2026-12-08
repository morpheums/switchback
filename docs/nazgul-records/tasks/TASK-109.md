---
status: DONE
---
# TASK-109: By-hand levels are confirmed, a plain years error, and Gap's Helped-by column (critique F9, F23, F14)

## Metadata
- **ID**: TASK-109
- **Group**: 17
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: TASK-108
- **Delegates to**: none
- **Files modified**: ["lib/switchback_web/live/profile_live.ex", "lib/switchback/learners/profile_skill.ex", "lib/switchback_web/components/profile_components.ex", "lib/switchback_web/components/route_rows.ex", "lib/switchback_web/components/gap_components.ex", "DESIGN.md", "README.md", ".worklog/README.md", "docs/agent-decisions.md", "docs/owner-todo.md", "test/switchback_web/live/profile_live_test.exs", "test/switchback_web/live/gap_live_test.exs", "test/switchback_web/live/path_live_test.exs", "test/switchback_web/components/route_rows_test.exs", "test/switchback/learners/*_test.exs", "test/e2e/*_test.exs"]
- **Wave**: 68
- **Traces to**: owner critique 2026-12-07 (`.impeccable/critique/2026-12-07T12-54-43Z__lib-switchback-web.md`) F9 (P1), F23 (P2) and F14 (P1); work log D18 ("Estimate, then confirm"); DESIGN.md 3.16 errors, 3.17 level meter, and the route rows' "Helped by what you know" column
- **Retry count**: 0/3
- **Created at**: 2026-12-07T13:06:29Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: 9d8bfe3f0d358f8cb33a21f19abce7453e29f1c3
- **Decision**: D18, revised in place (no new D number). The commit that carries it out ends with `Decision: D18`.
- **UI task**: yes (Skill profile rows and the Gap analysis route rows; DESIGN.md; standing rules 10 and 12)
- **Source**: manual (via /nazgul:task add)

## Description
By-hand levels are confirmed, the years error is plain, and Gap's "Helped by" column is readable (critique F9, F23, F14).
- **Confirmed by hand.** Skills added or updated by hand on Skill profile are saved confirmed, with no "Estimate" label. Estimate stays only on GitHub, CV and coach-inferred rows.
- **Years error.** The years validation error reads "Not saved: enter 0 to 80 years.", and the row shows that the change was not saved.
- **Gap's "Helped by what you know".** The cell keeps the known skill's name readable at 1280 and 1440 wide with the coach open:
  - the fourth column is dropped;
  - "checked" shows as an icon;
  - "generic estimate" becomes visually hidden text or a tooltip;
  - the name gets a minimum width.
- Each part has its tests.

Facts. The base is TASK-108's merge commit, which the coordinator sets at claim:
- **Profile today.** Neither save path passes the `confirm` option, so a row typed by hand is stored with the schema default, `confirmed: false`:
  - `add_skill/2` (`profile_live.ex`, about line 292) calls `Learners.put_profile_skill(scope, %{skill_id:, level: 1})`;
  - `write_row/3` (about line 263, called from `update_row`) calls it the same way.

  Those rows show the Estimate tag (`profile_components.ex`, about lines 616 to 620) and the hatched meter (about line 599).
- **The option exists.** `Learners.put_profile_skill/3` already takes `confirm: true` (`learners.ex`, lines 98 to 137). `Paths` uses it for "done or more".
- **The rule being reversed.** D18 in the work log (lines 173 to 178) and README line 92 both say a level "typed by hand is an estimate until you confirm it". On the owner's critique, this task reverses that one part: a level the learner types is their own statement. Imported, CV and coach-inferred levels stay estimates.
- **Tests on the old rule** (`profile_live_test.exs`). They change with the rule:
  - "a skill added by hand starts as an estimate" (about line 360);
  - "changing an estimate's level by hand leaves it an estimate until Confirm" (about line 413).
- **Years validation.** `ProfileSkill.changeset/2` (`profile_skill.ex`, line 35) uses `validate_number(:years, ...)` with Ecto's default message, "must be less than or equal to 80".
  - On `:invalid`, `update_row` reloads the row and focuses the field. The error shows in `row-errors-<id>` and under the field.
  - DESIGN.md 3.16 already specifies "Enter 0 to 80 years.". The owner's text replaces it.
- **Gap's helped-by cell** (`route_rows.ex`, about lines 295 to 330). It is an inner grid, `minmax(0,190px) 72px 40px minmax(0,190px)`, with four parts:
  - the name, level and family;
  - the bar;
  - the percent;
  - `credit_source` (`gap_components.ex`, lines 8 to 28), reading "checked", "reported by your coding agent" or "generic estimate".

  The table is `table-fixed` and `min-w-225`, and the helped-by column takes what the colgroup leaves (lines 46 to 54). At 1440 with the coach open, the name truncates to nothing (F14). DESIGN.md line 475 describes a three-part cell, `minmax(0,236px) 96px 40px`.
- **Shared component.** Learning path also uses `credit_source` (`path_components.ex`, line 664), inline in a sentence, and keeps that form. `Coach.SessionBrief` has its own copy of the wording, and it does not change.
- **Gap tests.** `gap_live_test.exs` lines 466 to 600 find "generic estimate", "checked", "reported by your coding agent" and `[data-basis=checked]` inside `#helped-by-<id>`. `has_element?/3` still matches visually hidden text.
- **E2E.** Playwright is installed (`_build/playwright`), and e2e tests run with `mix test --only e2e`. `test/e2e/layout_test.exs` already measures the frame and the coach at 1280 and 1440.
- **Line budgets.** `profile_live.ex` is 484 lines and must stay under about 500. `gap_live.ex` must not grow (addition section 5).

Decided at planning. The implementer records each call in `docs/agent-decisions.md`, with its reason and how to reverse it:
1. **Confirm at the Profile call sites.** Skill profile passes `confirm: true` from both of its call sites in `profile_live.ex`, add and `update_row`.
   - `Learners.put_profile_skill/3` keeps its default, so no other caller changes.
   - An imported estimate whose level or years the learner changes by hand becomes confirmed.
   - A failed save confirms nothing.
2. **No migration.** Rows added by hand before this change keep Estimate until "Confirm all". There is no data migration; `docs/owner-todo.md` says so.
3. **One message for both bounds.** The years message is "Not saved: enter 0 to 80 years." for both ends of the range. It is set in `ProfileSkill.changeset/2` with the `message:` option, so every caller reads the same.
4. **The new cell.** The helped-by cell has three parts:
   - the name block (icon, name, level and family), with a minimum width for the name so that the family truncates first;
   - the bar;
   - the percent.

   The credit source joins the percent or the name block:
   - "checked" and "reported by your coding agent" become a `hero-check-badge-micro` icon, with that text as its accessible name and as a tooltip;
   - "generic estimate" becomes visually hidden text, and may also be a tooltip.

   `credit_source` gets a compact variant for the route rows, and Learning path keeps the inline text. `data-part="credit-source"` and `data-basis` stay, so the tests keep their hooks.

## Acceptance Criteria
- [ ] **Added by hand.** A skill added from the Skill profile search is stored confirmed, with source `manual`. It shows no Estimate tag and no hatched meter.
- [ ] **Changed by hand.** Changing a level or the years by hand saves the row confirmed, on any row, imported estimates included. An untouched GitHub, CV or coach-inferred row still shows Estimate and its Confirm.
- [ ] **Profile copy.** Any lede or continue-field copy in `profile_components.ex` that says typed levels are estimates is corrected.
- [ ] **Years out of range** (for example 100 or -1).
  - Nothing is saved, and the database keeps the old value.
  - The error reads exactly "Not saved: enter 0 to 80 years." and is tied to the years field (`aria-invalid`, and the error summary's link).
  - The row does not claim the new value was kept.
- [ ] **Gap cell.**
  - The "Helped by what you know" cell has no fourth column.
  - The checked credits show as an icon with an accessible name and a tooltip.
  - "generic estimate" is visually hidden text.
  - The known skill's name has a minimum width.
- [ ] **Readable at 1280 and 1440.** At 1280 x 800 and 1440 x 900, with the coach open, a known skill's name such as "PostgreSQL" shows whole: `scrollWidth <= clientWidth` on the name element. A Playwright e2e test checks this in `test/e2e/`.
- [ ] **Learning path.** The open step's "Helped by" line keeps its inline credit text.
- [ ] **Tests.** Under standing rule 13, one per behaviour:
  - the two Skill profile tests on the old rule, rewritten for the new rule;
  - the years message and the unchanged stored value;
  - the e2e width check at both viewports.

  The `gap_live_test.exs` credit tests keep passing, adjusted only where the markup moved.
- [ ] **DESIGN.md.**
  - The route rows' "Helped by what you know" spec (line 475) describes the new cell.
  - 3.16's years error reads "Not saved: enter 0 to 80 years.".
  - The Estimate rules (the Level column, and 3.17's hatched cells) say an estimate comes from an import, a CV or the coach.
- [ ] **README and work log.**
  - README line 92 says a level typed by hand is saved confirmed.
  - D18's Choice is updated in place: typed by hand is confirmed, and imported, CV and coach-inferred levels stay estimates.
  - `.worklog/README.md` stays under 200 lines. The commit that carries this out ends with `Decision: D18` on the last line, after the co-author line.
- [ ] **Owner list.** `docs/owner-todo.md` gets two lines: rows added by hand before this change keep Estimate until "Confirm all"; and look at Gap with the coach open at 1280 and at 1440.
- [ ] **Checks.**
  - `mix precommit` passes, and the e2e files this task touches pass with `mix test --only e2e <file>`.
  - `profile_live.ex` stays under about 500 lines, and `gap_live.ex` does not grow.
  - Comments are one line, and only where the why is not obvious.
  - Commits are in the repo's style, with pushes held.

## Implementation Notes
Implementation Log (2026-12-07):
- `profile_live.ex`: `add_skill/2` and `write_row/3` pass `confirm: true` (484 lines, unchanged). `gap_live.ex` untouched (576).
- `profile_skill.ex`: years `validate_number` takes `message: "Not saved: enter 0 to 80 years."`.
- `profile_components.ex`: empty-profile lede now says levels from GitHub, a CV or the coach are estimates.
- `gap_components.ex`: `credit_source` gains `compact` (checked: `hero-check-badge-micro` + hidden text + title; generic: hidden text). Path keeps the inline form.
- `route_rows.ex`: helped-by cell is three tracks in a 400 px grid, `minmax(7.5rem,1fr) minmax(0,6rem) 3.25rem`. Name and level sit on one line with the family under them. The bar drops under 15rem via a container query. The colgroup is unchanged.
- Docs: DESIGN.md (route rows helped-by spec, 3.16 Level column and errors, 3.17 estimate cells, 3.29 example), README Limits line, D18 Choice in place (work log 196 lines), agent-decisions TASK-109 section, owner-todo two lines.
- Tests: `profile_live_test.exs` has two old-rule tests rewritten and one years test added. `test/e2e/layout_test.exs` has two width tests (1280 and 1440, coach open). They sit in this existing file because the scope guard matches globs only against files that exist. Gap and Path tests are unchanged and pass.
- Base failures, run by hand at 9d8bfe3: e2e "at 1280 ... name shows whole" fails with "74 px in 0 px", and "at 1440" with "74 px in 2 px". "a skill added by hand is saved confirmed" fails because `[data-inferred]` is present. The level-or-years test fails because `[data-inferred]` is present on the edited row. The years test fails because the `#years-<id>-error` text does not match the new message.
- `mix precommit`: 967 passed (930 tests, 17 doctests, 20 properties), 52 excluded. `mix test --only e2e`: 28 passed.

## Commits
6f199d8f1cd120a25b4ba76960590cbafeb21647

## Merge Evidence
- Merged `--no-ff` at 8a32ba9, and the merged tree is identical to 6f199d8. So the worktree results stand:
  - `mix precommit`: 967 passed (930 tests, 17 doctests, 20 properties), 52 excluded.
  - `mix test --only e2e`: all 28 journeys passed.
- The coordinator checked:
  - every file is in scope;
  - the author email;
  - the subject is followed by a blank line;
  - `Decision: D18` is the last line;
  - the work log is 196 lines;
  - profile_live.ex is 484 lines.

Coordinator notes:
- **Base SHA.** At claim, set it to TASK-108's merge commit on the feature branch.
- **New files.** If the implementer needs a file that is not listed, for example `assets/css/app.css` or `path_components.ex`, the coordinator adds its exact path to `Files modified` with the Edit tool before the first write, and logs the change in `docs/agent-decisions.md`.
- **Red runs.** Every test file with a real net change needs a genuine failing run at the base. The new e2e check needs a hand capture at the base, where the name collapses, as for TASK-105. Never pad a test to satisfy the check.
- **Group review.** This is Group 17's last task. When it is IMPLEMENTED, one six-reviewer board takes the group diff. Its base is the feature-branch commit before TASK-107's merge, 1895e44 if nothing else lands first.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/live/profile_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 9d8bfe3f0d358f8cb33a21f19abce7453e29f1c3
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/profile_live_test.exs` in a detached worktree at `9d8bfe3f0d358f8cb33a21f19abce7453e29f1c3`; 2 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 6s
  - captured-by: scripts/red-run.sh at 2026-12-07T13:55:56Z
<!-- red-run.sh:end -->
- The entry above came from red-run.sh run with `--project-root=<the task worktree>` and `--state-root=<main>`, so it copied the new test files. A first try from the main tree, before the merge, copied the old files and passed at base (35 passed). No evidence was written then.
- Coordinator's per-case hand captures, in a scratch detached worktree at 9d8bfe3 with the tip's test files copied in. `MIX_DEPS_PATH` pointed at the main deps, with a separate `MIX_BUILD_ROOT`, and deps and `_build/playwright` were linked in. The worktree has been removed.
  - **profile_live_test.exs:** `mix test --exit-status 1` gave 3 failures, each for the intended reason.
    - "changing an estimate's level or years by hand confirms it…": the `[data-inferred]` tag is still on the edited row.
    - "a skill added by hand is saved confirmed, with no Estimate tag": the `[data-inferred]` tag is present.
    - "years out of range save nothing and say so…": `#years-<id>-error` does not carry "Not saved: enter 0 to 80 years.".
  - **test/e2e/layout_test.exs (tagged :e2e):** `mix test --only e2e` gave 2 failures, and the file's other journeys pass.
    - "at 1280 with the coach open, Gap's helping skill name shows whole": "cut: 74 px in 0 px, cell 223 px".
    - "at 1440 …": "cut: 74 px in 2 px, cell 270 px".
    - red-run.sh cannot run e2e files, so the IMPLEMENTED move uses the owner's standing one-move gate switch.
