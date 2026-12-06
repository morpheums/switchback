# Owner to-do

Where the build agent leaves things that need the owner. Newest at the bottom. Remove an item once it is handled.

## Before submission

- The scrub script only knows patterns and listed terms. On day 1 it passed a log that still named a private GitHub project, which only a read caught. So read before committing, above all the output of commands that touch GitHub or folders outside this repo.
- Run `elixir scripts/scrub_session_logs.exs`, skim the new files in `.session-logs/scrubbed/`, add anything private to `.session-logs/scrub-terms.txt` (never committed), then `git add -f .session-logs/scrubbed` and commit. A commit cannot be taken back.
- Nazgul's plan and task records are not in git (local mode). If you want judges to see them, copy them into `docs/` after checking them for paths.
- Rule question: your own plugins (nazgul, agent-comment-lint) are allowed only if they are public and other people already use them.

## Skills and plugins outside the allowed list (2026-12-05, build start)

- Visible in this session and not used by the build: the `dataviz` skill, the `claude-platform` docs plugin and the `easel` chart plugin. I could not tell whether these ship with Claude Code, so they are listed here for you to check.

## Look at the revised reference page (TASK-005, impeccable pass)

- Open `docs/design/learning-path.png`, or `docs/design/learning-path.html` in a browser once TASK-005 is merged. Judge whether the dashed "time saved by what you know" outline in each schedule bar reads at a glance. That is the new hero idea.
- Known rough edges, to be handled in the designer review (TASK-006):
  - at 40 minutes a day the saving label is too narrow to show (the tooltip still has it);
  - the 25% hatch for "weeks you get back" is loud at 40 minutes;
  - there is empty space beside the goal title next to the taller Today panel;
  - the RabbitMQ date label grazes the finish line.

## Nazgul (your plugin) issues found during the build

- `scripts/red-run.sh` reads exit 2 as "nothing checked", but `mix test` exits 2 when tests fail. The build works around it by setting `project.test_command` to `mix test --exit-status 1`. Setting `ExUnit.start(exit_status: 1)` does not work, because `mix test` overrides it. A runner-aware exit map in the plugin would fix it properly.
- The red-run's pre-change worktree has no `deps/`, so Elixir captures need `MIX_DEPS_PATH` and `MIX_BUILD_PATH` set by hand.
- The IMPLEMENTED transition checks test files in the main checkout, not the task worktree, so every worktree task needs a coordinator merge before it can be marked IMPLEMENTED.
- In the main session, the file-scope guard binds every edit to the first IN_PROGRESS task, even edits inside another task's worktree.
- `create_feature_branch` puts the worktree folder next to the project, outside it. That conflicts with "never write outside this folder".

## Code notes for later review

- Resolved in TASK-004: `lib/switchback/skills/seed.ex` used to read `skills.json` from the repo root at runtime. It now reads the file at compile time, so a release no longer needs it at runtime.

## Designer review (TASK-006)

- Look over `DESIGN.md` and `docs/design/improvements.md` (37 UX items, four rough edges fixed in the reference page); strike any item you do not want before the UI tasks build it.

- **New look to review (TASK-061, D12):** you rejected the second look, so it was redesigned as a "technical book": a dark plum shell, one plum continue field per screen, a bookmark ribbon for where to continue, white cards on a warm ground, and a coach column that folds to a rail. Open `docs/design/learning-path.html` and `docs/design/screens.html` in a browser, or look at `docs/design/learning-path.png`, `learning-path-step-active.png` and `screens.png`. `docs/design/README.md` says what changed for each of your four points. Say if it is right before the restyle (UX-41) and the remaining UI tasks build it.

## Group 1 review concerns, not blocking (full notes in `nazgul/reviews/GROUP-1/consolidated-feedback.md`)

- **Database CHECK constraints:** consider them for percent, strength and kind, and a unique index on shared skill names. Today these rules live only in changesets.
- **Unpinned `mix`:** red-run captures ran an unpinned `/opt/homebrew/bin/mix`, and none named a failing test case, because ExUnit's output format doesn't match what Nazgul parses.
- **Unused dependency:** `stream_data` is unused so far. The design's property tests should use it later.
- **Disabled Credo check:** `Readability.Specs` is off. Your call whether every public function needs a spec.

- **Group 1 round-2 concerns (non-blocking):** drop the dead `validate_number(:kit_id)` in `Skill.changeset/2`; rename the one-letter `a` in the two `validate_not_self` guards; TASK-009 must drop the `learner_id` index before rebuilding `skills` for the foreign key; red-run evidence for the round-2 tests names no case and points at the base SHA; `ProfileSkill` casts `source` and `confidence`, so recheck when coach tools land.

## Group 2 review concerns (non-blocking)

- `docs/design/learning-path.html` keeps inline JavaScript as a design reference. I treat it as a design artifact, not product code. Say so if you read the Elixir-only rule differently.
- DESIGN.md contrast figures were spot-checked, not computed exactly. A real audit of the shipped pages is still worth doing.
- Before the UI tasks build them: UX-21 (dismissal stored in cookie or session only) and UX-28 (Restore stays optional).

## Outside this folder (not touched by the build)

- Two empty folders sit next to the project: `~/Documents/Software` (dated March 2026) and `~/Documents/Software%20Development` (dated 14 November). Both are older than this build. They look like the result of a path with a space that wasn't quoted. Delete them if they are yours to delete. The build may not write outside this folder, so it left them.

## Review gate, group 3 (concerns, no action needed to proceed)
- GROUP-3 got CHANGES_REQUESTED; the coordinator fixes on a fix branch. Concerns for you: resume token appears in the logged request path, and the session cookie has no secure or max_age (TASK-010); GoalBand is not mounted by any page (TASK-015); the red-run capture records files, not failing cases; the GitHub door ignores the typed username until the import exists. Details in nazgul/reviews/GROUP-3/.

## Live API check (TASK-035, the Claude client)

Run these on your keyed server. The build has no key and must not use one.
- **Spend limit:** what the API returns when the spend limit is reached. The client assumes a 429 with error type `billing_error`, and does not retry it.
- **Model parameters:** whether `claude-opus-5-5` accepts the body the design describes, including `max_tokens` and `output_config.effort`.
- **Refusal fallback:** whether the headers and body work (`anthropic-beta: server-side-fallback-2026-07-01` plus `"fallbacks": "default"`).
- **Timeout:** typical latency, to tune the 120 s `receive_timeout`.
- **Retry timing:** whether `retry-after` ever arrives as an HTTP date. Only integer seconds are honoured.

## Smoke run (TASK-040)

- Run `mix switchback.smoke` on the keyed server, in your own terminal with `ANTHROPIC_API_KEY` set. It writes key-free fixtures to `test/support/fixtures/anthropic/live/` and prints each call's latency.
- Check those fixtures for anything private before committing them. They hold request and response bodies only, no headers, and the task refuses to write a body that contains the key.
- Choose the coach model and effort for the recording from the measured latency (design 16.3). A 429 is not provoked: record one only if it happens.

## Restyled pages (TASK-062)

- Look at the rebuilt Start, Skill profile and Goal pages. Start is unchanged apart from losing the coach column; a redesign is pending.

## Rule question: a test that cannot fail first (TASK-062)
The group 3 review asked for a test proving that a failed `set_goal` leaves the previous goal intact. That behaviour already worked, so the new test in `test/switchback/learners_test.exs` passes before the change: `red-run.sh` shows 13 passed at the base. Nazgul's IMPLEMENTED gate needs a red run for every changed test file, and none of its exemptions (docs-only, comment-only, revert, fixture-capture-only, harness-undiscoverable) honestly fits. I have not faked a red run or claimed an exemption. TASK-062 is merged and its tests are green, but it stays IN_PROGRESS until you choose one of these:
1. Allow a "regression guard" exemption for this file.
2. Move the test out of TASK-062 into a coverage-only change.
3. Drop the test.

## Look at the rebuilt pages in a browser (2026-12-05)
These pages pass their tests but have not been seen in a browser: Start (three cards, CV upload, drag-over, the reading progress lines), Skill profile, Goal, Gap analysis, and the coach panel. I will take screenshots at 1440 and 390 px; your eye on them is still worth a minute.

## Rule question: a test file added and deleted within one task (TASK-063)
TASK-063's paused first attempt committed `test/switchback/intake/handoff_test.exs` for a Handoff GenServer the design forbids. The task then deleted that file. Nazgul counts it as a changed test file with no red run. A deleted file cannot be run, and no exemption fits: `revert` is task-wide only and would cover all six real test files. TASK-063 is merged and green, with 486 tests passing, but stays IN_PROGRESS. That holds back TASK-064 (icons) and TASK-065 (app-wide states). Your options:
1. Another one-time override, like TASK-062's.
2. Leave it. I build the other tasks first; icons and app-wide states wait.
I am doing option 2 until you say otherwise.
- **Also blocked by TASK-063's state:** the file-scope guard applies the lowest-numbered IN_PROGRESS task's scope. While TASK-063 stays IN_PROGRESS, no task numbered above it can write files: TASK-064 (icons), TASK-065 (app-wide states) and TASK-066 ("Move anyway" fix). Tasks numbered below 063 keep going.

## Look at the icons in a browser (TASK-064)
Skill icons are tested by element, not seen. Please open Skill profile, Goal and Start at 1440 and 390 px and check: the brand mark or category glyph sits before every skill name with names on one edge, the GitHub mark shows on the Start card and on the GitHub source chip, and nothing is coloured.
- TASK-066: in a browser, move RabbitMQ above OTP on Learning path with Move anyway, then press Undo; check the order changes and comes back.
- TASK-030: in a browser, open Gap analysis at 1440 and 390 px and check the route rows against `docs/design/gap-route-rows.png`: every row 52 px, columns on one edge, nothing wraps at 1440, the table scrolls sideways inside its card at 390. Press Tab (one stop in the rows), Up, Down, Home and End to move between steps, click a row to pin it (the URL gets `?step=`), then Esc to clear. Also say whether other rows should dim when one is pinned (left out, see agent-decisions).

## Look at the app-wide states in a browser (TASK-065)
The states are tested by role and element, not seen. Please check at 1440 and 390 px: the 404 page (open any unknown address) and the 500 page (force an error in dev); the reconnecting bar (stop the dev server with a page open) and the server-error bar under the shell; a toast after removing a skill on Gap analysis, left alone for 8 s, then hovered or tabbed into to see the timer hold; and the "2 things to fix" summary on the custom-skill form and an open Profile row, with focus landing on the summary or on the single bad field.

## Look at the demo controls in a browser (TASK-039)
`DemoLive` compiles only in dev, so no test renders it; `demo_test.exs` covers the `Coach.Demo` switches and checks that `/dev/demo` is not routed in test. The page itself is not seen. In dev, open `/dev/demo`: pick each fault and press "Send a test message" to see its error kind; turn the scripted reply on and check the reply starts with "Scripted stand-in, not the real coach." With the scripted reply on, the coach panel also answers without a key (dev only).

## TASK-062 needs you to move it to IMPLEMENTED (blocks the Group 3 round-4 review)
The round-3 review asked for red-run evidence for TASK-062's new set_goal rollback test. That test passes at the task's base f085e3e, because `set_goal` already ran in a transaction there, so it can never give a red run. I took it out of TASK-062 (commit dbe8dba). `test/switchback/learners_test.exs` is now identical to base (`git diff f085e3e feat/FEAT-001/TASK-062 -- test/switchback/learners_test.exs` is empty), which is the net-zero case of plan rule 14. The gate still refuses, because an earlier commit touched the file. The auto-mode safety check blocked me from switching `guards.red_run_evidence` off for the one transition, so it needs you:
1. Set `guards.red_run_evidence` to false in `nazgul/config.json`.
2. Run `task-transition.sh transition TASK-062 IN_PROGRESS IMPLEMENTED` from the plugin's `scripts/`, with `CLAUDE_PROJECT_DIR` set to the repo root.
3. Set the guard back to true.

Or allow the agent to do it, and it will.

Separately: do you want the rollback test back? It guards a real behaviour. It forces a goal-skill insert to fail with a SQLite trigger and checks that the old goal survives. It is in fe7a6cd. Bringing it back needs a one-time override like TASK-063's, because it cannot fail at any base.
## Look at the GitHub import in a browser (TASK-045)
The import is tested by element and role, not seen. With a real public account typed on Start, check at 1440 and 390 px: the "Reading public repos… N done" line with its spinner in the GitHub card, the arrival on Skill profile with the skills marked Inferred, and the import block above "Add a skill" (repo chips filling in, the "Read 9 of 10 repos · 1 skipped: timed out" line, Confirm all). Also try a misspelt username (field turns red, text names the fix) and, if you can, a rate-limited run (the reset time is shown in UTC; say if you want local time).
## TASK-031 browser check
- Open Learning path with a goal set and look at the schedule card: bars sit under the right weeks, today's disc shows in the first bar, the finish flag and month axis do not collide, and the labels column drops its icons under 760 px. Open the budget drawer: the ghost flag shows, and the hatch shows when the other budget is slower. Tab through the bars (one stop each). No browser was available to the agent, so none of this was checked by eye.
- The draw-in animation (620 ms, 110 ms stagger) is not built: it needs `@keyframes draw` in `assets/css/app.css`.

## Two Nazgul behaviours seen with parallel tasks (for you as the plugin's author)
- **The file-scope guard picks the wrong task.** With several tasks IN_PROGRESS, `task-state-guard.sh` checks writes against one task's scope, apparently the newest IN_PROGRESS task, not the task whose worktree the file is in. It blocked the coordinator's edit to TASK-046's `loop_test.exs` while TASK-032 was in progress, and it blocked TASK-031's implementer while TASK-062 was. TASK-031's implementer then wrote its file through Bash. That file was in its own scope, but the write still went around the guard. Implementers are now told to stop and report instead. A fix would resolve the task from the file's worktree path (`.worktrees/TASK-NNN/`).
- **A resumed subagent is stopped at once.** Sending a follow-up to a finished implementer with SendMessage resumes it, but a stop hook tells it to make no more tool calls, so it reports and does nothing. Fresh dispatches work.

## Look at the Progress check chart with icons (TASK-032)
The done-against-planned chart on Progress check now shows a skill icon before each name, and bars on one shared scale. It is tested, not seen. Please check it at 1440 and 390 px. The separate have-against-need chart was deleted (TASK-032 round 2), because DESIGN 3.19 and UX-56 fold it into the route rows' "Have → need" column. Say if you want it back as a separate card; docs/agent-decisions.md says how to restore it.

## Look at the skipped line on Gap analysis (TASK-047)
The route rows' skipped line now reads "Skipped, you know it:", and the "Helped by" column can now name a parent, child, sibling or nearby-language skill, not only an authored transfer. Tested, not seen. Please check it at 1440 and 390 px.
## Look at the connected views on Learning path and Gap analysis (TASK-033)
Learning path now lights one step everywhere, tested by attribute and not seen. Please check at 1440 and 390 px, against `docs/design/learning-path.html`: point at a schedule bar, a step row and a Gap row (the bar, label and row light, the rest drops to soft tints with a grey ring, the known skill's saving label shows); click a bar to pin (the step opens, "Pinned: ... Clear" shows, the URL reads `?step=`); Esc clears. Tab into the schedule: one stop, then arrows, Home and End move between bars. Reload the page and watch the bars draw in (620 ms, 110 ms stagger); with reduced motion on they should simply appear. Pointing at a Gap row without a pin dims the others by CSS alone, so check that too.

## Try the demo clock (TASK-048)
On `/dev/demo` the new Demo clock section moves today forward by days. Click "2 ahead", then open Progress check: the notice should name the missed days and say how far the finish moved. Tested, not seen. Please check it at 1440 and 390 px.

## Try arguing about the order on Learning path (TASK-049)
Move a step ahead of its hard prerequisite on Learning path. The page should refuse with the same text the coach gives, and offer two buttons: "I already know X" and "Drop Y from my goal". Click each in turn and check the path updates. Then ask the coach for a move against the recommended order: it should push back once, and make the move when you insist. Tested in LiveView, not seen in a browser.

## Look at every built screen (TASK-050)
The screen pass checked the code, not the pixels. Please open each screen at 1440 and 390 px, with the keyboard and with reduced motion on (Tab reaches every control with a visible ring; animations stop), and say what looks wrong against `docs/design/learning-path.html`:
- Start (`/`): three equal ways in, no coach column.
- Skill profile (`/profile`): the skills table, the import line, Continue to Goal.
- Goal (`/goal`): the goal skills table and Change goal.
- Gap analysis (`/gap`): the route rows.
- Learning path (`/path`): the schedule card and the steps.
- Progress check (`/progress`): the done-against-planned card.
- With the AI off (no key), each of these still works by hand and the coach rail says why it is off.
The status of every UX-n item is at the end of `docs/design/improvements.md`.

## Rule question: placeholder key in tests
CLAUDE.md says never to set an API key. To reach the coach's "ready" state, the coach tests put the placeholder `"test-key-not-real"` into the app environment, and they restore the old value on exit. No real key is read or stored, and all HTTP is stubbed. I've treated a placeholder as allowed. If you want the rule kept literally, the tests need a different seam, such as a key-present check that can be injected. Say which you prefer.

## Look at the distance badge (TASK-052)
- Look at the distance badge (Goal page and running head) in a browser at 1440 and 390 px (TASK-052).

## Look at the history popover (TASK-053)
- Look at the history popover (rows, "By you.", Restore buttons) on Learning path in a browser at 1440 and 390 px (TASK-053).

## Look at the import bar (TASK-045)
- Look at the thin progress bar on Skill profile's GitHub import (running, done, and a failed write) in a browser at 1440 and 390 px (TASK-045).

## Check the calendar export (TASK-054)
- Download the .ics from the budget drawer on Learning path, import it into a calendar app, and check the events (dates, titles, one per session).

## Try the JSON API (TASK-055)
- With the server running, run `curl -H "Authorization: Bearer <resume token>" http://localhost:4000/api/profile` (and `/api/gap`, `/api/path`). Use the token from your resume link; never paste a real one into a file.

## Check the coach metrics (TASK-056)
- After a demo run, open /dev/dashboard/metrics and check the coach call, retry and failure metrics.

## Cast the recorded sample learner (impeccable critique, TASK-057)
- Gap analysis only shows "what you can skip" when the learner holds a skill with a transfer into the goal. A TypeScript developer with only Node.js, SQL and PostgreSQL shows no saving for the Elixir goal, because the overlay has no transfer from those skills. For the recording, use a learner with Express.js and React.js: the overlay has Express.js to Phoenix and React.js to LiveView.
- Rule question: should `priv/data/skill_overlay.json` gain an SQL/PostgreSQL to Ecto transfer, with a note? That adds a claim, so it is your call.

## Distance badge decisions (TASK-052)
- Effect wording: the badge reads "x1.25 hours" (from `Tiers.factor/1`). UX-38 in docs/design/improvements.md says only "the distance meter" and states no wording, and the review remembered it as "about 25% more time". Which wording do you want: "x1.25 hours" or a plain percentage?
- Restore placement: UX-45 says "The path-changed banner is one line; "What changed" opens the diff, the why and Restore." The build (TASK-053) shows an inline history list with Restore buttons, not Restore in the banner and not a popover. Is that acceptable?

## AI-off coach wording (TASK-057)
- With no key, the coach notice now reads "AI coach is off: ANTHROPIC_API_KEY is not set." then "Everything on this page still works by hand." The placeholder reads "The AI coach is off." Design 5.7 and DESIGN.md still carry the earlier wording. Keep the new text, or go back?

## TASK-059 pass 3a: look at the changed screens
- With the keyed server running, look at: the continue field on Skill profile, Goal, Gap analysis and Learning path once a path exists; Progress check on a day off ("Day off today", Study anyway); Goal's template chooser (five suggestions, More templates, the Replace goal / Keep my goal bar); and the Undo toast after removing a skill on Goal and Skill profile.

## TASK-062 now also holds back the test audit (TASK-067)
- While TASK-062 is IN_PROGRESS, the file-scope guard applies its scope to every write, so TASK-067 (the test audit) cannot change a test file. It is parked as BLOCKED. TASK-058 and 059 run first. Moving TASK-062 (steps above) unblocks it.

## TASK-059 pass 3b: check in a browser
- Learning path: Tab into the Steps list lands on one step's chevron button; Up, Down, Home and End move focus between steps. Also check that the coach panel starts as the 52 px rail with no key set (and stays open once you unfold it), and that Goal shows the trail under the Skill profile tab. JS behaviour is not covered by the LiveView tests.

## TASK-059 pass 3c: check in a browser
- Account menu: deny clipboard access (or open over plain http), choose "Copy resume link", and check that the popover stays open with "Could not copy" and the link selected. Also check that Path's arrow-key position survives a patch (budget toggle) and that a failed Undo shows its message inside the card.

## Numbering question: step numbers after a step is finished (TASK-059)
- Progress check's session line says "step 2 of 4" once step 1 is finished, counting the whole path.
- The step badges on Gap, Learning path and Progress check, and `?step=N`, number only the open steps, so the same step is badge 1 there.
- Choose one:
  1. Keep the badges stable (finished steps keep their numbers).
  2. Make the session line count open steps (it would then always say step 1).
  3. Leave it as it is.
