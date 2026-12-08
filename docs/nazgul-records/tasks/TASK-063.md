---
status: DONE
---
# TASK-063: Start rebuilt to the three-option board: GitHub, CV upload and pick by hand, equal cards, no coach on Start (DESIGN 3.27, UX-58, UX-59)

## Metadata
- **ID**: TASK-063
- **Group**: 3
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: TASK-062
- **Delegates to**: frontend-dev
- **Files modified**: ["lib/switchback_web/live/start_live.ex", "test/switchback_web/live/start_live_test.exs", "lib/switchback_web/live/profile_live.ex", "test/switchback_web/live/profile_live_test.exs", "lib/switchback/intake/cv.ex", "test/switchback/intake/cv_test.exs", "assets/css/app.css", "lib/switchback_web/controllers/start_controller.ex", "test/switchback_web/controllers/start_controller_test.exs", "lib/switchback_web/components/core_components.ex", "DESIGN.md", "lib/switchback/coach.ex", "lib/switchback/coach/tools.ex", "lib/switchback/coach/loop.ex", "test/switchback/coach/tools_test.exs", "test/switchback/coach/loop_test.exs", "test/switchback/intake/handoff_test.exs", "docs/agent-decisions.md"]
- **Traces to**: AC4; design 5.1, 5.10 (overridden on Start by UX-58); DESIGN 3.27, rule 4; UX-10, UX-39, UX-57, UX-58, UX-59
- **Retry count**: 0/3
- **Base SHA**: 89403f20a517e9dbcd5f9a6ad5b76a644a1c7568
- **Created at**: 2026-12-05T20:03:52Z
- **Source**: manual (via /nazgul:task add)
- **UI task**: yes, builds to the revised Start board in `docs/design/screens.html`, `DESIGN.md` (3.27) and `docs/design/improvements.md` (UX-58, UX-59)

## Description
Start rebuilt to the three-option board: GitHub, CV upload (LiveView `allow_upload`, PDF/DOCX/TXT up to 5 MB, consumed in memory, handed to the coach on Skill profile) and pick by hand, equal cards, no coach on Start (DESIGN 3.27, UX-58, UX-59); un-skip the four Start tests and rewrite them to the new board.

TASK-062 left slice 3 (Start) unbuilt at the coordinator's request; the owner then replaced the Start board twice (UX-57, then UX-58 and UX-59). This task builds the current board. No architecture or data-model change: the file is never stored, only the skills it yields (later, through the coach).

Build:
1. **Layout** (DESIGN 2, Start): top-aligned, no running head, no continue field, no ribbon, no coach column, rail or drawer toggle (`coach={false}` already exists). `h1` and lede in a 640 px column; the three cards 28 px below on `repeat(3, minmax(0,1fr))`, gap 20, as a subgrid over five rows (head, line, body, action, help); stacked at most 640 wide under 960 px; buttons full width under 760 px. "How it goes" on the endpaper 20 px below, then the footnote.
2. **One button style, `.btn-go--solid`**, in all three cards (DESIGN 3.27): 44 px, min 172 wide, plum fill, hover lift, ink focus ring, disabled on `sunken`.
3. **Start from your GitHub**: icon tile, line, the labelled 44 px username field, "Read my GitHub", help line tied by `aria-describedby`; error under the field with `aria-invalid` (UX-34); Reading state with `aria-busy`. The existing GitHub submit flow is kept; the live import stays TASK-045's.
4. **Upload your CV**: `allow_upload(:cv, accept: ~w(.pdf .docx .txt), max_entries: 1, max_file_size: 5_000_000)` (options from current LiveView docs); the drop zone is the label of the hidden `live_file_input` and the `phx-drop-target`; file-chosen row (name, type and size, Remove naming the file) with "Read my CV"; Reading state; errors for type and size naming the file and the recovery, checked on the client and again on the server before anything is read. On "Read my CV" the entry is consumed in memory (`consume_uploaded_entries`), never written to `priv/` or the repo, and handed to Skill profile for the coach.
5. **CV seam** (`Switchback.Intake.CV`, pure, no Repo or HTTP): it turns an upload into the coach's input.
   - A PDF becomes a base64 `document` block (`application/pdf`).
   - A TXT file becomes a plain-text document.
   - A DOCX file becomes plain text on the server first: unzip `word/document.xml` with Erlang `:zip` and strip the markup. No new dependency.

   **The read happens on Start (coordinator decision, 2026-12-05).** Design §6 says "No custom GenServer", and the file must never be stored, so nothing may hold the file between pages. Start therefore does the read itself:
   1. "Read my CV" consumes the entry in memory and runs `CV.prepare`.
   2. It creates the learner with `Learners.create_learner/0` and runs the read with `Switchback.Coach.run/4` (the existing tool loop and profile tools) under `start_async`, with `supervisor: Switchback.TaskSupervisor`.
   3. While it runs, the button shows Reading… with `aria-busy`. The loop's progress lines appear under it in the card, in a `role="status"` list.
   4. When the read ends, the page posts through `phx-trigger-action` to `POST /start` with a `Phoenix.Token` holding the learner id (its own salt, `max_age` 300). `StartController.create` verifies the token, sets that learner's cookie instead of creating a new learner, and redirects to `/profile`. It puts one flash into the success toast: "Added N skills from <file>" plus the not-added count.
   5. Skill profile shows the saved skills with the CV source chip.

   Constraints:
   - The file and the document never leave the Start process. No cookie, URL, table, ETS or custom process holds them.
   - An invalid or expired token falls back to today's behaviour, a new learner.
   - A read that fails shows the action-failure message in the card (DESIGN 3.29 tier 2), and the person stays on Start.
   - The prompt wording for CVs is refined by TASK-046. Here, send the document with one plain instruction to add the skills it shows through the profile tools.
   - Record this in `docs/agent-decisions.md`.
   - **DESIGN.md:** in 3.23, replace the bullet that begins "from the CV card it arrives open" with this text:

     > The CV is read on Start, not here. Design §6 rules out a process to hold the file between pages, and the file is never stored. Start's CV card reads the file under its Reading… button and shows one progress line per stage in the card: "Read ana-cv-2026.pdf: 2 pages", "Found 12 skills", then "Checking them against the skill graph…". Only the saved skills cross to this page. The person arrives here with the skill table filled, each skill with the CV source chip, and the success toast "Added 11 skills from ana-cv-2026.pdf" with Undo, plus a line for any skill outside the graph. The coach then opens with the interview, as after GitHub. The live region announces only the summary.

     Also add one sentence to 3.27, saying that the CV reading state shows those progress lines in the card.
   - **Tests to retract:** the paused attempt committed `test/switchback/intake/handoff_test.exs` and a Profile "cv-waiting" test. Remove both in a new commit, never an amend. Capture red-run evidence for each test file still changed.
6. **AI coach off** (UX-10): the CV card stays; the zone goes flat with `aria-disabled`, the input and "Choose a file" are disabled, and the help line gives the reason "Needs the AI coach, which is off. Start from GitHub or pick skills by hand.", which the button points at.
7. **Pick skills by hand**: the `ground` well listing Languages, Frameworks, Tools, Concepts; "Choose skills" links to Skill profile with the add-skill search open and focused (a query param Profile reads on mount); help "Works without GitHub or the AI coach."
8. **Icons**: the 36 px `sunken` tiles with 20 px `aria-hidden` icons: Heroicons `document-arrow-up` and `list-bullet` through `<.icon>`, and the category glyphs in the by-hand well (`code-bracket`, `cube`, `wrench-screwdriver`, `light-bulb`). The GitHub mark comes from TASK-064's Simple Icons sprite; leave its tile slot ready for it.
9. **Tests**: remove the four `@tag skip: "Start redesign pending (owner, 2026-12-05)"` tags and rewrite those tests to the new board; rewrite "the CV door focuses the coach panel" to the upload flow, since there is no coach on Start.

**Clean and readable (Standing rule 12)** applies; where the board and DESIGN 3.27 disagree, 3.27 wins, and the case goes in `docs/agent-decisions.md`.

## Acceptance Criteria
- [ ] Start matches the Start board and DESIGN 3.27 at 1440, 960 and 390 px: three equal cards on one subgrid with aligned titles, lines, buttons and help lines
- [ ] Start renders no `#coach-live`, no rail or drawer toggle, no running head, no continue field and no ribbon
- [ ] Exactly three plum buttons on Start, all `.btn-go--solid`, one per card, each with its own id (`#start-github-submit`, `#start-cv-choose` or `#start-cv-read`, `#start-manual-link`)
- [ ] The four skipped Start tests are un-skipped and rewritten to the new board, and pass; no `@tag skip` remains in `start_live_test.exs`
- [ ] Upload tests with `file_input/4` and `render_upload/3`: a valid PDF, DOCX and TXT each reach the handoff; a file over 5 MB and a `.pages` file show the named error under the zone and nothing is read
- [ ] `Switchback.Intake.CV` unit tests (async): PDF becomes a base64 `application/pdf` document block; TXT a text document; a fixture DOCX becomes its plain text; an unreadable DOCX returns an error tuple, not a crash
- [ ] The uploaded file is never written to disk outside the upload's temp entry and never logged; fixtures hold no real personal data
- [ ] AI-off: the CV card is present and disabled, its button disabled and described by the reason line
- [ ] "Choose skills" opens Skill profile with the add-skill search open and focused (tested by id)
- [ ] A stubbed test (`Req.Test`, scripted model turns) covers the CV read on Start: the skills are saved with the CV source, the token POST sets the cookie, and Skill profile shows those skills. A forged or expired token creates a fresh learner. A failed read keeps the person on Start with the message in the card.
- [ ] No module holds the file or document outside the Start LiveView process, and no GenServer, Agent or ETS table is added.
- [ ] Every existing Start element id other tests use is kept or its tests updated; the whole suite passes
- [ ] Rendered Start checked in a browser at 1440 and 390, or the check is added to `docs/owner-todo.md`
- [ ] Commit messages cite UX-58 and UX-59; no new decision number unless the handoff warrants one (then the next free Dn in `.worklog/README.md`)
- [ ] Red-run evidence captured with `scripts/red-run.sh` for every changed test file
- [ ] `mix precommit` passes

## Commits
- a7a8a7423c67a0df77f5039c4fe2e973ca778bd9 Let a coach run label the skills it saves with a source (also commits the deletion of handoff_test.exs)
- 62d5482075bc5e27e9eae4371103e9f4f24d58e3 Add the CV seam: PDF as a document block, TXT and DOCX as text
- 24b22cdd65a74618549edd812d018c59f26fa5b6 Rewrite the Start tests to the in-process CV read; drop the handoff tests
- 21aeb7699bf67cbc2330b1b1c0b82a67e77d3de4 Add the solid button, the Start card styles, the token-checked Start post and Profile's ?add=1
- cb2d109b3a66f9e329115a5fd827de9bc4af3197 Rebuild Start as three equal cards with the CV read on Start
- 35e3e7875d101a91061a0a9a36fc55cfdea4a8a0 Record the CV read on Start in DESIGN.md and the decision log
- 29d6c734d40f2b6415bda5ce64f6fa3fc378c872 Fix the Start test aliases and the forged-token key
- e0be8b83f2e8cd38fd60fcc96176d51738ccd12a Keep the CV progress live region in the accessibility tree (coordinator fix)

## Implementation Notes
- The CV is read in StartLive: the upload is consumed in memory, `CV.prepare` builds the document, `Learners.create_learner/0` makes the learner, and `Coach.run/4` runs under `start_async` with `source: :cv` (new `Tools.dispatch/4` option, default `:coach`). Progress ticks from `update_profile` drive the `role="status"` list. On success a `phx-trigger-action` form posts a `Phoenix.Token` (salt "cv read", max_age 300) to `POST /start`; `StartController.create` verifies it, signs in that learner and flashes "Added N skills from <file>". A bad token falls back to the old behaviour.
- A failed read, an empty read or a file that cannot be read leaves the person on Start with the message in the card. Those paths leave one unused learner row.
- `button_class("primary")` is replaced by `"solid"` (`.btn-go--solid`, in app.css). Its only user was the old Start.
- `?add=1` is read in `ProfileLive.mount/3`; `#add-skill-panel` opens and `#add-skill-q` gets `autofocus`.
- DESIGN.md 3.23 and 3.27 updated; the 3.27 "nothing to read" line now says the card on Start reports it.
- Not checked in a browser: layout at 1440, 960 and 390 px, the drop-over state, and that dropping a second file replaces the first. The GitHub tile uses a temporary Heroicon.
- Gates (MIX_ENV=test, shared build dir): `mix compile --warnings-as-errors`, `credo --strict`, `format --check-formatted` and `mix precommit` pass; 486 tests pass.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/intake/cv_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 89403f20a517e9dbcd5f9a6ad5b76a644a1c7568
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/intake/cv_test.exs` in a detached worktree at `89403f20a517e9dbcd5f9a6ad5b76a644a1c7568`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 26s
  - captured-by: scripts/red-run.sh at 2026-12-05T21:25:04Z
- red-run: test/switchback_web/live/start_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 89403f20a517e9dbcd5f9a6ad5b76a644a1c7568
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/start_live_test.exs` in a detached worktree at `89403f20a517e9dbcd5f9a6ad5b76a644a1c7568`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 6s
  - captured-by: scripts/red-run.sh at 2026-12-05T21:25:10Z
- red-run: test/switchback_web/live/profile_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 89403f20a517e9dbcd5f9a6ad5b76a644a1c7568
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/profile_live_test.exs` in a detached worktree at `89403f20a517e9dbcd5f9a6ad5b76a644a1c7568`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 5s
  - captured-by: scripts/red-run.sh at 2026-12-05T21:25:16Z
- red-run: test/switchback_web/controllers/start_controller_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 89403f20a517e9dbcd5f9a6ad5b76a644a1c7568
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/controllers/start_controller_test.exs` in a detached worktree at `89403f20a517e9dbcd5f9a6ad5b76a644a1c7568`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 2s
  - captured-by: scripts/red-run.sh at 2026-12-05T21:25:20Z
- red-run: test/switchback/coach/tools_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 89403f20a517e9dbcd5f9a6ad5b76a644a1c7568
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/tools_test.exs` in a detached worktree at `89403f20a517e9dbcd5f9a6ad5b76a644a1c7568`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 5s
  - captured-by: scripts/red-run.sh at 2026-12-05T21:25:26Z
<!-- red-run.sh:end -->
