# Owner to-do

Where the build agent leaves things that need the owner. Remove an item once it is handled.

## On the keyed server (the build has no key and must not use one)

- **Live API check**, in your own terminal with `ANTHROPIC_API_KEY` set:
  - Spend limit: the client matches the documented 429 with `error.details.error_code` `enforced_spend_limit_reached` (TASK-127) and does not retry it. Nothing to provoke; if a real cap is ever hit, it should show "The spend limit was reached." after one request.
  - Whether `claude-opus-5-5` accepts the body the design describes, including `max_tokens` and `output_config.effort`.
  - Refusal fallback: the header `anthropic-beta: server-side-fallback-2026-07-01` plus `"fallbacks": "default"`.
  - Typical latency, to tune the 120 s `receive_timeout`.
  - Whether `retry-after` ever arrives as an HTTP date (only integer seconds are honoured).
- **Smoke run:** `mix switchback.smoke`. It writes key-free fixtures to `test/support/fixtures/anthropic/live/` and prints latencies. Check the fixtures for anything private before committing. Pick the recording's model and effort from the latency (design 16.3). A 429 is not provoked: record one only if it happens.
- **Coach checks (design 15):** the five capabilities end to end; the coach fills a profile, sets a goal, refuses one reorder and makes another when you insist (try a move against the recommended order on Learning path).
- **No key and wrong key:** start with no key, then a wrong key. Expect a clear message, no crash, and every page working by hand.
- **Skip check (addition 11):** with a learner who has no imported repo, run "Check what I can skip" on Gap analysis. Get one `shown` and one `not_shown`: the hours move the right way, each with its banner line, and "Clear check" restores the generic estimate. Then with no key: every credit reads "generic estimate" and the check action says why it is off.
- **Fault switch:** on `/dev/demo`, timeout, 500, 429 and garbage each give the designed message. Check the scripted reply starts with "Scripted stand-in, not the real coach."
- **Coach metrics:** after a demo run, open `/dev/dashboard/metrics` and check the call, retry and failure metrics.
- **Level rubric (TASK-080, D17):** run `mix switchback.live`. "L6 CV" now also checks that each CV-derived row's evidence cites years or job dates. Then, with the coach, answer a level question without years and check it asks for them and names the rubric line before setting the level.
- **Year buttons (TASK-108, D17):** on the next keyed run, ask the coach to check a level and see that its years question shows five buttons, "Under 1 year" to "7 years or more", from the rubric.
- **JSON API:** `curl -H "Authorization: Bearer <resume token>" http://localhost:4000/api/profile` (and `/api/gap`, `/api/path`). Never paste a real token into a file.

## Look in a browser (1440 and 390 px; keyboard and reduced motion too)

- **Skill profile, "What the levels mean" (TASK-080):** open it under the table, then click a row's level label (for example "3 · Working"): the rubric opens and jumps to that line, which is highlighted.

Everything below passes its tests but has not been seen. Judge against `docs/design/learning-path.html` and `docs/design/screens.html`. `docs/design/improvements.md` ends with the status of every UX item.

- **Centred 1600 px frame (TASK-085):** at 1440, 1920 and 2560 with the coach open and folded, and on Start. 1440 has no gutter; wider windows show ground gutters either side, the shell fill still runs edge to edge, the brand lines up with the page's first line, the folded rail and open coach end at the frame's right edge, and the coach still sticks while the page scrolls. Check the toast (bottom-left of the frame) and the account menu. A banner (reconnecting, resume link) should fill the width with its text on the frame's edge. Headless shots looked right; I have not seen a real window.
- **Every screen:** Start, Skill profile, Goal, Gap analysis, Learning path, Progress check. Tab reaches every control with a visible ring. With no key, each page works by hand and the coach rail says why it is off. Start has three equal ways in.
- **Icons:** a mark or glyph before every skill name, names on one edge, the GitHub mark on the Start card and the GitHub chip, nothing coloured.
- **Gap analysis route rows:** every row 52 px, columns on one edge, the table scrolls sideways inside its card at 390; Tab is one stop, Up, Down, Home, End move between steps, a click pins (`?step=`), Esc clears. Should other rows dim when one is pinned? (Left out, see `docs/agent-decisions.md`.)
- **Learning path:** schedule bars under the right weeks, today's disc, flag and month axis not colliding, labels column drops icons under 760 px, the budget drawer's ghost flag and hatch. Point at a bar, a step row and a Gap row (all light together); click a bar to pin; Esc clears; bars draw in (620 ms, 110 ms stagger) and simply appear with reduced motion. Tab into Steps lands on one chevron; arrows, Home, End move between steps. Move RabbitMQ above OTP with Move anyway, then Undo.
- **Coach panel:** starts as the 52 px rail with no key and stays open once unfolded.
- **App-wide states:** the 404 page and the 500 page (force an error in dev); the reconnecting bar (stop the dev server with a page open); the toast after removing a skill (8 s, holds on hover or Tab); the "2 things to fix" summary on the custom-skill form, with focus moving to it; the server-error bar; the dashed outline while a change saves.
- **Smaller details:**
  - Start's CV drop zone reacts to a file dragged over it.
  - Once a path exists, every stage page's continue field shows today's session or links to Progress check.
  - A failed Undo shows its error inside the card that started it.
  - On Learning path, the arrow-key position in the step list survives a page update.
- **GitHub import:** with a real public account, the "Reading public repos... N done" line, skills marked Inferred, repo chips, "Read 9 of 10 repos · 1 skipped", the thin progress bar (running, done, failed write). Try a misspelt username and, if you can, a rate-limited run (the reset time is in UTC; say if you want local time).
- **Progress check:** the done-against-planned chart with icons, and its bars marked when a step is pinned; "Day off today" with Study anyway; the missed-day notice after `/dev/demo` "2 ahead" in the Demo clock section.
- **Goal:** the distance badge, the template chooser (five suggestions, More templates, Replace goal / Keep my goal), the Undo toast after removing a skill, and the trail mark under the Skill profile tab ("You are on Goal").
- **History list** on Learning path: the toggled list of versions (rows, "By you.", Restore).
- **Gap analysis skipped line and helpers (TASK-047):** the line reads "Skipped, you know it:", and the "Helped by" column can name a parent, child, sibling or nearby-language skill.
- **Arguing about the order (TASK-049):** move a step ahead of its hard prerequisite on Learning path. It should refuse with the coach's text and offer "I already know X" and "Drop Y from my goal". Click each and check the path updates.
- **Account menu:** with clipboard access denied (or over plain http), "Copy resume link" keeps the popover open with "Could not copy" and the link selected.
- **Gap analysis "Helped by" column at 900 px (TASK-105):** screenshot it at the 900 px minimum width with a row that has a helper. The skill name, bar, percent and source label should not squeeze their text into an ellipsis too early.
- **Gap analysis "Helped by" with the coach open (TASK-109):** at 1280 and at 1440, with a row helped by a skill such as PostgreSQL. The name shows whole with its level, the family sits under it and ellipsizes, a checked credit is a small badge icon after the percent (hover it for "checked"), and at 1280 the bar drops out. Tests measured the name; no one has looked.
- **Levels typed before TASK-109 still read Estimate.** A skill you added or changed by hand on Skill profile is now saved confirmed, but rows typed before this change were stored as estimates and stay that way (no data migration). Press "Confirm all" once on Skill profile to clear them.
- **Connect your coding agent dialog (TASK-105, TASK-129):** with clipboard access denied, Copy command shows "Could not copy" with the whole command, token included, in a selected field; the button is disabled and busy while it runs; focus lands on Copy command, not Close.
- **Calendar export:** download the `.ics` from the budget drawer, import it into a calendar app, check one event per session with the right dates and titles.
- **Close the browser and reopen:** the app lands on today's session for the same learner; the resume link does the same in a private window.
- **The new look (D12):** open `docs/design/learning-path.html` and `docs/design/screens.html` and say if the book look is right.

## Decisions for you

- **Numbering after a step is finished (TASK-059).** Progress check says "step 2 of 4" once step 1 is done (counts the whole path), while the badges on Gap, Learning path and Progress check and `?step=N` number only open steps. Choose: 1. keep the badges stable (finished steps keep their numbers); 2. make the session line count open steps (it would always say step 1); 3. leave it.
- **Distance badge wording:** it reads "x1.25 hours". Keep it, or use a plain percentage ("about 25% more time")? Is the inline history list with Restore buttons acceptable for UX-45 (which describes Restore in the banner)?
- **AI-off coach wording:** the notice reads "AI coach is off: ANTHROPIC_API_KEY is not set." Design 5.7 and DESIGN.md carry the earlier wording. Keep the new text, or go back?
- **Placeholder key in tests:** the coach tests put the placeholder `"test-key-not-real"` in the app environment (restored on exit) to reach the "ready" state. No real key is read. Say if you want a different seam.
- **Recorded learner:** Gap analysis shows "what you can skip" only for a learner whose skills have an overlay transfer into the goal. For the recording use Express.js and React.js (to Phoenix and LiveView). Should `priv/data/skill_overlay.json` gain an SQL/PostgreSQL to Ecto transfer? That adds a claim, so it is your call.
- **Rule question:** your own plugins (nazgul, agent-comment-lint) are allowed only if public and already used by others.
- **Rule question:** `docs/design/learning-path.html` keeps inline JavaScript as a design reference. I treat it as a design artifact, not product code.
- **Skills seen and not used:** the `dataviz` skill, the `claude-platform` docs plugin and the `easel` chart plugin. I could not tell whether they ship with Claude Code.
- **Stacks per role (TASK-107, D13):** review the authored stack lists in `priv/data/goal_templates.json`, each role's recommended stack (listed first), and the Svelte figures in `priv/data/skill_overlay.json` (35 hours, a hard JavaScript prerequisite, transfers of 50% from React.js and 60% from Vue.js; judgment, as in D5). Restart `mix dev` so the seeds add Svelte to your database.
  - **Full-stack engineer · Elixir (TASK-130):** the role's base in Elixir is HTML 3, CSS 3, JavaScript 2, PostgreSQL 3, REST API 3 and Git 4, and the Elixir stack adds Elixir 4, OTP 3, Phoenix 3, LiveView 3 and Ecto 3 (no Node.js or TypeScript). It sits last in Full-stack's stacks, so React stays recommended. Say which levels or skills to change.
- **Have-against-need chart (TASK-032):** it was folded into Gap analysis's "Have → need" column (DESIGN 3.19, UX-56). Say if you want it back as its own card; `docs/agent-decisions.md` says how.
- **Strike any UX item you do not want** in `docs/design/improvements.md` (37 items).
- **The resume token on the page (TASK-099).** The new "Connect your coding agent" dialog holds no token: "Copy command" asks the server for it on click. But "Copy resume link" already renders the same token in its `data-url` attribute, so the account menu as a whole does not keep the token off the page. The dialog adds no exposure. Say if you want the resume link fetched on click too.
- **Your two look picks (TASK-126).** Built and checked in the agent's own captures at 1440 and 390 px. Hard-reload `mix dev` and look at:
  - Progress, today's session: the line ends at the next stop's small station, with "Next stop" and the skill on one row; on the last step it ends at a terminus bar with "Then you're done: finish <date>".
  - The distance badge on Goal, in the top bar and on the chooser's tiles: Close green, Medium amber, Far red.
  - The next stop's station is numbered too, so the TASK-059 numbering question above now shows twice on the card: past step 1, the stations read 1 and 2 beside "step 2 of 4". Your answer there covers both.

## Editor path (addition section 10)

- **Connect Claude Code to `/mcp` (done 2026-12-08).** You connected it and typed `/mcp__switchback__today`, which works; read_overview, todays_session, search_skills and record_progress all answered. Since TASK-129 the account menu's Copy command copies the whole `claude mcp add` line with your token, so there is nothing to export first. The test logged 5 minutes on SQL (session_logs id 6): undo it on Progress if you do not want it counted.
- **Try "Open in VS Code" (TASK-131).** On a study day, with VS Code open on the folder you connected from, click "Open in VS Code" under "Done for today" on Progress. Confirm that Claude Code's tab opens with `/mcp__switchback__today` typed in, that Enter runs it, and that the agent opens the exercise folder with `code -n`.

## Recording (addition section 10)

- **Choose the account or CV for the recording**, and try the check on it before recording to see which questions come up.
- **Decide the cut of the video** (`docs/video-outline.md`).

## Before the repo goes public and the entry is submitted

- **Session logs:** run `elixir scripts/scrub_session_logs.exs`, skim the new files in `.session-logs/scrubbed/`, add anything private to `.session-logs/scrub-terms.txt` (never committed), then `git add -f .session-logs/scrubbed` and commit. The script knows patterns and listed terms only; on day 1 it passed a log that named a private project. Read the output of commands that touch GitHub or folders outside this repo. A commit cannot be taken back.
- **Nazgul records** (plan, tasks, reviews) are not in git. Copy what judges should see into `docs/` after checking for paths.
- **Search the repo** by hand for the home path, email and key patterns (design 15).
- **Folder paths in history:** two earlier commits of this file (80b7732 and a2ce360) name two folders under your home folder by their tilde path. No username or full path is in them, but they show your folder layout. The current file no longer has them. History cannot be rewritten (hackathon rule), so decide whether that is acceptable before going public.
- **Main holds the build:** the feature branch is merged into `main` with a plain merge commit (no squash), and `main` is the default branch judges see.
- **Fresh clone:** clone into a new folder, follow only the README (`mix setup`, `mix phx.server`) with no key, and open the app.
- **Cut the video** (under 3 minutes, every row of design section 11).
- **Video outline:** the addition's section 9 replaces design section 11; follow `docs/video-outline.md`.
- **Make the repo public** (`gh repo edit --visibility public --accept-visibility-change-consequences`). It is private now and the build never changes that.
- **Submit.**
- Fill in the work log's "Looking back" line.

## Nazgul issues found during the build (for you as the plugin's author)

- `red-run.sh` reads exit 2 as "nothing checked", but `mix test` exits 2 on failures. Worked around with `project.test_command` set to `mix test --exit-status 1`.
- The red-run's pre-change worktree has no `deps/`, so Elixir captures need `MIX_DEPS_PATH` and `MIX_BUILD_PATH`; its output is not parsed into failing case names.
- The IMPLEMENTED gate checks test files in the main checkout, not the task worktree.
- Red-run captures run whatever `mix` is on PATH, which no commit pins.
- The file-scope guard applies the lowest-numbered (or newest) IN_PROGRESS task's scope to every edit, not the scope of the task whose worktree holds the file. A fix would resolve the task from `.worktrees/TASK-NNN/`.
- A task that adds then deletes a test file counts as a changed test file with no red run, and `revert` cannot be scoped to one file.
- A resumed subagent is stopped at once by a stop hook; fresh dispatches work.
- A task with no group (TASK-068) passes IN_REVIEW to DONE on GROUP-1's verdicts, not its own; its own six were all APPROVE, but the gate did not read them. `red-run.sh` also cannot target a ref other than Base SHA, so a rework's new test cannot get a tool capture against the pre-rework code.
- `create_feature_branch` puts the worktree folder outside the project, which conflicts with "never write outside this folder".

## Review concerns, not blocking

- Database CHECK constraints for percent, strength and kind; today these live only in changesets. Shared skill names already have a unique index (migration `20261206023146`).
- `stream_data` is used only lightly; `Readability.Specs` is off in Credo (your call on specs everywhere).
- Group 1 round 2: drop the dead `validate_number(:kit_id)` in `Skill.changeset/2`; rename the one-letter `a` in the two `validate_not_self` guards; `ProfileSkill` casts `source` and `confidence`.
- Group 3: the resume token appears in the logged request path; the session cookie has no `secure` or `max_age`; the GitHub door ignores the typed username until the import exists. Details in `nazgul/reviews/GROUP-3/`.
- `Switchback.Intake.CV.supported?/1` is never called (found by the test audit, which may not change `lib/`). Delete it or use it.
- Group 10 round 6 (test audit), all approved; small follow-ups no task covers (each test change needs a red run the gate cannot get):
  - `assert_receive {:held, request}` in `import_test.exs` and `start_live_test.exs` uses the 100 ms default; give it the same 2 s wait as `render_async`, as it could fail under load.
  - The dead `import Phoenix.ConnTest, only: [get: 2]` in `test/support/import_helpers.ex`; rename `custom_skills/0` in `loop_test.exs` to `skill_count/0`.
  - Cheap checks the audit removed: the coach toggle's `aria-controls`, one h1 per page, the `skills.learner_id` foreign key and `kit_id` uniqueness. Details in `nazgul/reviews/GROUP-10/consolidated-feedback-round6.md`.
  - The CV-never-stored test reads Plug.Upload internals; recheck it when Plug is upgraded.
- DESIGN.md contrast figures were spot-checked, not computed; a real audit of the shipped pages is still worth doing.
- Two empty folders sit beside this project's folder, left by an earlier unquoted path with a space in it: one named for the first word of the parent folder's name, and one with the space written as `%20`. Delete them if they are yours; the build may not write outside this folder.
- Observability audit (post-loop), none blocking; no key, token, prompt or reply reaches a log or event:
  - Group 3's resume-token concern is checked and clear: Phoenix 1.8 logs `request_path` without the query string, and `filter_parameters` (`"token"`, substring match) masks `token` and `cv_token` params.
  - Coach-loop stops (`:refusal`, `:truncated`, `:loop_cap`, `:deadline`, `:crashed`) emit no event or log outside the CV read in `StartLive`; emit `[:switchback, :coach, :failure]` (or a stop event) from `Coach.Loop` so the dashboard counts them. HTTP failures that stop are logged at `:warning`, not `:error`.
  - GitHub calls are spanned (`[:switchback, :github, :request]`) but `SwitchbackWeb.Telemetry` has no GitHub metric, and Req's own GitHub retry (`max_retries: 1`) is uncounted.
  - `lib/switchback/github.ex:84` logs `inspect(reason)` of a cache-write error; a changeset there would print the GitHub username and repo payload. Log only a tag.
  - Dev only: the default `:debug` level prints Ecto query params (display names, skills, GitHub cache payloads) and Req redirect URLs naming GitHub accounts; LiveView 1.2's crash report prints full socket assigns. Keep these terminals out of recordings.
- **Push refused (2026-12-06).** `git push origin` for the feature branch returns 403 "Write access to repository not granted". `gh auth status` shows the active login is a `GITHUB_TOKEN` environment variable, and git pushes through the credential manager. The agent did not touch either. Commits from 750b80b on are local only; once credentials are fixed, `git push origin feat/FEAT-001-build-switchback-as-specified-in-docs-superpowers-` sends them all.
- **CI status (TASK-105):** `gh run list` answers 403 with the agent's token ("Resource not accessible by personal access token"), so the build could not read CI. Open the Actions tab; the last pushed commit is 8dae210 (TASK-084), so CI says nothing yet about the addition. Push is held until you have tested locally.
- **Transit line shell (TASK-110).** Hard-reload `mix dev` and look at the top bar and stage tabs at 1440 px and at 390 px: red disc and underline on the current tab, "Your goal:" at the right (in a sub-bar when narrow), and short tab names on a phone.
- **Skill profile editor (TASK-111).** On `mix dev`, open a row on Skill profile at 1440 px and at 390 px: change the level and years, see "Unsaved changes", Apply, then Undo from the Saved toast; set Years to 0 on a level 4 row and try "Use 1 · Novice"; add a skill and pick its level before Add.
- **Coach panel (TASK-116).** Hard-reload `mix dev`, ask the coach to check a level, and look at the coach's white bubbles, the bold level name with no asterisks, and the five stacked year replies with "3 · Working" tags. Check at 1440 px and in the drawer at 390 px.
- **Coach switch (TASK-117).** The agent ran `mix ecto.migrate` on the dev database after the merge, which adds `coach_on` to `learners`. Your keyed server needs no migration step if it uses the same dev database. Hard-reload `mix dev` (port 4000, no key) and see the locked Off switch and "No API key" in the rail at 1440 px and in the drawer at 390 px. On the keyed server: turn the coach Off and On at 1440 px and at 390 px, change stage and reload while it is Off, and check that the work takes the width.
- **Code-quality panel (docs/quality/joint-signoff.md).** Its one owner-only item is the smoke run above (`mix switchback.smoke` with your key). The panel's T-7 and J-19 score the missing recorded fixtures against the testing grade.
- **Frontend foundations (TASK-113).** Restart `mix dev` so the seeds add the overlay edges, then look at a frontend path: HTML and CSS should come before React.js, Vue.js, Angular and Svelte.
- **Path's line (TASK-113).** Look at Learning path's route line at 1440 px and at 390 px: the stations, the interchange rings, the red "you are here", the terminus, and the open step's white box.
- Try a new learner's first day on Progress, the coach on each page, and the motion with and without reduced motion (TASK-114).
- **Finish review (TASK-115).**
  - **Your look.** Impeccable's finish review returned "fix" with seven items; one correction batch fixed them, and the verdict pass returned "ship". Look at the six screens yourself at 1440 px and at 390 px.
  - **New in this round:**
    - the Goal | Gap analysis switch above both headings;
    - Gap's tools at the right of "Steps to learn";
    - Path keeping its colours with a step open;
    - Start's "How it goes" as a grey line of four stations.
  - **Restart `mix dev`.** Done by the agent on 2026-12-08 at your request. It ran `mix dev` with the shell's key unset, so the server reads your `.env` itself, and the migrations were already up. The server runs at http://localhost:4000, at the feature branch's HEAD.
- **The coach's On state was never captured (TASK-115).** The agent's server has no key. With your key, look at the coach's opening starters, a level check with the five year replies, and Expert reachable from them.
- **DESIGN.md is rewritten from the built app (TASK-115).** It describes the Transit line. The book-look pages in `docs/design/` are kept as history; `docs/design/README.md` says which is current.
- **Text field edges are darker (GROUP-18 fix, TASK-111 rework).** Every text field, select and the coach's ask field now has a 3:1 grey edge (`line-control`), not the 1.4:1 hairline, for WCAG 1.4.11. Look at the skill editor, the Goal search and the coach field.
- **TASK-121 waits on one gate switch (2026-12-08, 03:35 CET).** TASK-121 (one source of coach tool names; keyword options) is merged at 6bed554, and the suite passes 1112.
  - red-run.sh confirmed three of its four changed test files RED. The fourth, test/switchback/coach/tools_test.exs, only tightens a check, so it passes at the base by construction.
  - Your "tightened tests" rule says the full base pass is the evidence, with a logged one-move gate switch. This time the auto-mode classifier blocked the agent from running that switch.
  - Group 19 is a chain (TASK-122 needs TASK-121), so it waits. Either run the switch yourself, or allow it, and the agent continues.
- **TASK-122 waits on one gate switch (2026-12-08, 04:10 CET).** TASK-122 (split Paths into a façade, Versions and Sessions) is merged at 5eed0cb. No test file changed, and the suite passes 1112 on the merged branch. The auto-mode classifier refused the agent's one-move switch. Run `! bash /private/tmp/claude-501/s/316670520783/scratchpad/gate.sh TASK-122 IN_PROGRESS IMPLEMENTED`; TASK-123 to TASK-125 wait on it.
