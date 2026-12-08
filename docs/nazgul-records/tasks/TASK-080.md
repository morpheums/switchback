---
status: DONE
---
# TASK-080: Level rubric with years, depth and recency (owner decision 2026-12-06); D17

## Metadata
- **ID**: TASK-080
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-079
- **Files modified**: ["priv/data/level_rubric.json", "lib/switchback/skills.ex", "lib/switchback/learners.ex", "lib/switchback/coach/prompt.ex", "lib/switchback/intake/*.ex", "lib/switchback_web/live/profile_live.ex", "lib/switchback_web/live/start_live.ex", "lib/switchback_web/components/*.ex", "test/switchback/*_test.exs", "test/switchback/coach/*_test.exs", "test/switchback/intake/*_test.exs", "test/switchback_web/live/profile_live_test.exs", "test/switchback_web/live/start_live_test.exs", "test/live/intake_test.exs", "README.md", "docs/agent-decisions.md", ".worklog/README.md", "lib/switchback/skills/rubric.ex", "docs/owner-todo.md", "test/switchback_web/live/import_test.exs", "lib/switchback/intake.ex", "lib/switchback_web/live/goal_live.ex"]
- **Base SHA**: e84f9b204dd735f830dc6620e6c2476d3c6b2441
- **Traces to**: owner decision 2026-12-06
- **Retry count**: 0/3
- **Created at**: 2026-12-06T16:30:00Z
- **Source**: manual (via /nazgul:task add)

## Description
Level rubric with years, depth and recency (owner decision 2026-12-06).

A visible 1-5 rubric for skill levels from one data source (`priv/data/level_rubric.json` or a module). Each level is described by years of real use, depth (what was built or owned) and recency, in plain short words per `DESIGN.md`. For example:
- 1 Novice: tried it, under a year.
- 3 Intermediate: built and shipped with it, about 2-4 years, used in the last 2 years.
- 5 Expert: years of deep ownership, others rely on you.

Years are an input, never the score alone.

Uses:
- (a) Skill profile shows the rubric in a quiet "What the levels mean" disclosure, and each row's level label links to its rubric line.
- (b) The coach's system prompt carries the rubric text. It is fixed text, changed only in code, so a conversation still never edits it. The prompt tells the coach to state which rubric line an answer meets before setting a level, and to ask for years and what was built when the answer lacks them.
- (c) The CV import asks the coach to take years per skill from the CV's job dates and cite them in the evidence.
- (d) GitHub evidence keeps repo dates as a hint, labelled as such ("repos since 2022", not "years").

The Evidence level rule stays (it is an estimate). No new coach tool.

Depends on TASK-079 (one implementer at a time).

## Acceptance Criteria
- [x] The rubric data loads and has 5 ordered levels, each with years, depth and recency (domain test).
- [x] Skill profile renders the "What the levels mean" disclosure, and a row's level label links to its rubric line (LiveView test, by element id).
- [x] The coach system prompt contains each rubric line and the instruction to name the rubric line met and to ask for years and what was built when missing (unit test).
- [x] The CV import instruction text names job dates as the source of years per skill, cited in the evidence (unit test).
- [x] GitHub evidence labels repo dates as a hint ("repos since YYYY"), never as years.
- [x] No new coach tool; the Evidence level rule is unchanged.
- [x] Live check: `test/live/intake_test.exs` is extended to assert each CV-derived row's evidence cites years or dates, within the 20-call cap. The owner runs it (add to `docs/owner-todo.md`).
- [x] D17 logged in `.worklog/README.md` (stays under 200 lines by tightening wording, never by deleting a decision) and in `docs/agent-decisions.md`; the commit carrying it ends with `Decision: D17` on the last line, after the co-author line.
- [x] Tests follow the meaningful-tests rule: no copy or CSS tests beyond the behaviours above.
- [x] `mix precommit` passes.

## Implementation Notes
Coordinator, round 2 live run after merge (owner's standing rule for test/live/* evidence, docs/agent-decisions.md): 6 PASS, 1 FAIL (L4, the known pre-rubric answer, fixed in TASK-083); L6 CV (the live file this task changed) PASS; no key-shaped text. red_run_evidence switched off for this one IMPLEMENTED move and straight back on.
Coordinator, live run after merge (2026-12-06, owner's key, `mix switchback.live`): 6 PASS, 1 FAIL, 0 UNAVAILABLE; no key-shaped text. L6 CV (extended by this task) PASS: Python 3 "2019 to 2021 at Sample Co and 2021 to now at Example Ltd, about 6 years…", PostgreSQL 3, Docker 3 (4 years), each citing job dates and the rubric line. L4 FAIL: its scripted answer ("PostgreSQL every day at work for four years; solidly intermediate") gives no depth, so under this task's new Levels rule the coach asked a follow-up (offer_replies) instead of setting a level, which is the intended behaviour; L4's answer predates the rubric. The run also exposed two defects outside this task, moved to TASK-083: the loop's reply text keeps only the last assistant message, so a question written before an offer_replies call is dropped (empty text with buttons); and the coach does not know today's date ("treated now as 2025").
- D-number: TASK-077 and TASK-079 both name D16. Decision numbers go in commit order: if D17 is already taken when this task commits, use the next free number (check `.worklog/README.md` first) and update this manifest's title.
- Copy follows `DESIGN.md` plain short words; the disclosure is quiet (detail on request, standing rule 12).

Implemented (D17 was free; the work log is 196 lines after merging each "Options considered" line into its "Context" line, no decision removed):
- One source: `priv/data/level_rubric.json` (five levels, each name/years/depth/recency, plus the note "Years are one input, never the whole score"), read at compile time by the pure `Switchback.Skills.Rubric` with `@external_resource`, as `Intake.Signals` and `Skills.Seed` read their `priv/data` files. `Skills.level_rubric/0` and `level_rubric_note/0` delegate to it for the web layer.
- Skill profile: a quiet "What the levels mean" button (`#level-rubric-toggle`, `aria-expanded`, chevron; DESIGN 3.8) under the skills table opens `#level-rubric`, a table with one row per level (`#rubric-1`..`#rubric-5`, `:target` highlight) and the note. Each row's level label is now a link `#level-link-<skill_id>` to `#rubric-N` whose click first opens the panel (JS command). Profile's level names come from the rubric.
- Coach: `Coach.Prompt` appends `Rubric.text()` at compile time (fixed text) and a Levels rule: name the rubric line met before setting a level, ask how many years and what was built when missing, never set a level from repo data alone; repo dates are a hint.
- CV: the instruction moved to `Intake.CV.instruction/0` (start page and live test share it); it takes each skill's years from the job dates of the roles that used it and cites them in the evidence.
- GitHub evidence now reads "14 repos since 2019, last push 3 days ago" (was "14 repos, since 2019, ..."); the Evidence level rule and `years` field are unchanged.
- Live test `test/live/intake_test.exs` "L6 CV" asserts every CV row's evidence names a year (19xx/20xx) or "year(s)"; not run here (owner item in `docs/owner-todo.md`).
- Left: `GoalLive` keeps its own copy of the five level names (outside scope); GitHub rows still save the repo span as years (logged in `docs/agent-decisions.md`).

Round 2 (review fixes, commit 34556a2):
- Blocking: `Skills.level_names/0` delegates to `Rubric.names/0`; `ProfileLive` and `GoalLive` set `@level_names` from it, both local copies gone. The three `Skills` rubric delegates now sit after `create_custom_skill/2`, before the private helpers.
- Rubric wording (frontend review): L1 recency "no recent use needed"; L5 depth "deep ownership: others rely on you and you decide how it is used"; L5 recency "used in the last year"; note "Years are one input, never the whole score: what you built and how recently you used it count too. Pick the line that fits best." `prompt_test` already compares each line with `Rubric.line/1` and now also checks `Rubric.note/0`; the three Levels-rule phrases stay.
- GitHub years (owner: repo dates are only a hint), test first: `Intake.attrs/2` saves `years: nil`; `Evidence.build/2` and its level rule are unchanged, so levels are the same and the evidence keeps "N repos since YYYY". The Years cell shows "—" and the column folds when no row has years (`#skills-table[data-no-years]`, now asserted after an import); coach tools and the JSON API pass the nil through unchanged.
- Knock-on: the import write-failure tests forced a failure with a 1900 repo (years over 80), which no longer fails. No GitHub row can fail validation now, so `Learners.import_profile_skills/2` rescues `Exqlite.Error` from its one insert and counts the batch as failed (at base the import crashed). Three tests now force that with a SQLite trigger; "Start still hands over what was saved and adds the problem to the toast" was removed, as a single insert cannot partly fail. Both calls are in `docs/agent-decisions.md` (TASK-080).
- `cv_test` now checks "years from the job dates" and "cite those dates and years in the evidence" instead of bare "evidence".
- Manifest: the round 1 hand capture's start_live_test case name corrected to "a PDF goes to the coach as a base64 document block".
- Scope: added `lib/switchback/intake.ex` and `lib/switchback_web/live/goal_live.ex` to Files modified.
- Checks: `mix precommit` passes, 763 passed (16 doctests, 18 properties, 729 tests), 23 excluded.

## Commits
247a05013c48dbea367b1492b446734653963400
34556a2023128226bdb1bdf65e885113f770220e

## Red-Run Evidence
Hand capture (named cases): the seven changed test files from 247a050 copied into a detached worktree at e84f9b2 with a deps symlink, `mix test` on all seven: 91/99 passed, 8 failed, then the worktree was removed. Each red-run entry below maps to these cases:
- prompt_test.exs: "the system prompt carries every rubric line and the rules for setting a level": `UndefinedFunctionError ... Switchback.Skills.Rubric.levels/0 is undefined`.
- cv_test.exs: "the import instruction takes years per skill from the CV's job dates and cites them": `UndefinedFunctionError ... Switchback.Intake.CV.instruction/0 is undefined or private`.
- evidence_test.exs: "the evidence sentence names counts and dates, with repo dates as a hint, never years": `assert e.evidence == "14 repos since 2019, last push 3 days ago"`, left `"14 repos, since 2019, last push 3 days ago"`; and "the sentence says it includes private repos only for skills a private repo gave": left `"2 repos, since 2024, last push today, includes private repos"`.
- skills_test.exs: "the level rubric has five ordered levels, each with years, depth and recency": `UndefinedFunctionError ... Switchback.Skills.level_rubric/0 is undefined or private`.
- import_test.exs: "Skill profile import failure row 14: a repo that crashes is named as skipped, and the rest still import": `assert react.evidence =~ "1 repo since"`, left `"1 repo, since 2020, last push 16 days ago"`.
- profile_live_test.exs: "a row's level label links to its line in the folded level rubric": `assert has_element?(view, "#level-rubric-toggle[aria-controls=level-rubric][aria-expanded=false]")` was false.
- start_live_test.exs: "a PDF goes to the coach as a base64 document block": `UndefinedFunctionError ... Switchback.Intake.CV.instruction/0 is undefined or private`.
- test/live/intake_test.exs: not run by the implementer (live, keyed); the owner runs it.

Round 2 hand capture (named cases): the three test files changed in 34556a2 (prompt_test.exs, cv_test.exs, import_test.exs) copied into a detached worktree at e84f9b2 with a deps symlink, `mix test` on the three: 14/22 passed, 8 failed, then the worktree was removed. The generated entries below for these three files are from this round's `red-run.sh` captures (RED confirmed, exit 1 at e84f9b2):
- prompt_test.exs: "the system prompt carries every rubric line and the rules for setting a level": `UndefinedFunctionError ... Switchback.Skills.Rubric.levels/0 is undefined`.
- cv_test.exs: "the import instruction takes years per skill from the CV's job dates and cites them": `UndefinedFunctionError ... Switchback.Intake.CV.instruction/0 is undefined or private`.
- import_test.exs: "Intake.import/3 a GitHub row saves no years, while its evidence still names the repo span": failed with its own message "JavaScript saved repo span as years".
- import_test.exs: "Skill profile import repos stream in, skills land unconfirmed with evidence, and confirm all keeps them": `assert has_element?(view, "#skills-table[data-no-years]")` was false.
- import_test.exs: "a write that fails Profile says how many skills could not be saved", "a write that fails Start names the failure instead of claiming nothing was found" and "a write that fails Intake counts the failure apart from skills outside the catalogue": the import raised `** (Exqlite.Error) synthetic write failure` from `insert_all` instead of counting the skills as failed.
- import_test.exs: "Skill profile import failure row 14: a repo that crashes is named as skipped, and the rest still import": `assert react.evidence =~ "1 repo since"`, left `"1 repo, since 2020, last push 16 days ago"` (the round 1 evidence change).

<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/coach/prompt_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: e84f9b204dd735f830dc6620e6c2476d3c6b2441
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/prompt_test.exs` in a detached worktree at `e84f9b204dd735f830dc6620e6c2476d3c6b2441`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 20s
  - captured-by: scripts/red-run.sh at 2026-12-06T16:26:43Z
- red-run: test/switchback/intake/cv_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: e84f9b204dd735f830dc6620e6c2476d3c6b2441
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/intake/cv_test.exs` in a detached worktree at `e84f9b204dd735f830dc6620e6c2476d3c6b2441`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 3s
  - captured-by: scripts/red-run.sh at 2026-12-06T16:26:48Z
- red-run: test/switchback/intake/evidence_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: e84f9b204dd735f830dc6620e6c2476d3c6b2441
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/intake/evidence_test.exs` in a detached worktree at `e84f9b204dd735f830dc6620e6c2476d3c6b2441`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 3s
  - captured-by: scripts/red-run.sh at 2026-12-06T16:07:14Z
- red-run: test/switchback/skills_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: e84f9b204dd735f830dc6620e6c2476d3c6b2441
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/skills_test.exs` in a detached worktree at `e84f9b204dd735f830dc6620e6c2476d3c6b2441`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 4s
  - captured-by: scripts/red-run.sh at 2026-12-06T16:07:19Z
- red-run: test/switchback_web/live/import_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: e84f9b204dd735f830dc6620e6c2476d3c6b2441
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/import_test.exs` in a detached worktree at `e84f9b204dd735f830dc6620e6c2476d3c6b2441`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 5s
  - captured-by: scripts/red-run.sh at 2026-12-06T16:26:54Z
- red-run: test/switchback_web/live/profile_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: e84f9b204dd735f830dc6620e6c2476d3c6b2441
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/profile_live_test.exs` in a detached worktree at `e84f9b204dd735f830dc6620e6c2476d3c6b2441`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 5s
  - captured-by: scripts/red-run.sh at 2026-12-06T16:07:34Z
- red-run: test/switchback_web/live/start_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: e84f9b204dd735f830dc6620e6c2476d3c6b2441
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/start_live_test.exs` in a detached worktree at `e84f9b204dd735f830dc6620e6c2476d3c6b2441`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 3s
  - captured-by: scripts/red-run.sh at 2026-12-06T16:07:39Z
<!-- red-run.sh:end -->
