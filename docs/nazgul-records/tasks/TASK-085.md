---
status: DONE
---
# TASK-085: Centre the app at a 1600 px cap (owner decision 2026-12-06)

## Metadata
- **ID**: TASK-085
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-084
- **Files modified**: ["DESIGN.md", "assets/css/app.css", "lib/switchback_web/components/layouts.ex", "test/e2e/layout_test.exs", "docs/agent-decisions.md", "docs/owner-todo.md"]
- **Traces to**: owner decision 2026-12-06, after the designer's consultation
- **Base SHA**: e1b7a80fae1b88ed3be4e009366c0f3e3faaf132
- **Retry count**: 1/3
- **Created at**: 2026-12-06T16:44:46Z
- **Source**: manual (via /nazgul:task add)

## Description
Centre the app at a 1600 px cap (owner decision 2026-12-06, after the designer's consultation). Today the frame has no width cap, so on wide windows the work area and its tables stretch edge to edge and columns drift apart. Depends on TASK-084 (one implementer at a time); TASK-081 depends on this task.

1. **DESIGN.md section 2.** Replace the Body and Frame lines with:
   - "Body. On ground. The shell is sticky at the top. Its fill and bottom rule run the full window width. Its contents sit in the frame box."
   - "Frame. One box, max-width: var(--frame-max) (1600 px), centred with margin-inline: auto, holding the shell contents, the work area and the coach. Grid minmax(0,1fr) var(--coach-w); folded, minmax(0,1fr) var(--rail-w). The cap sits on the container, so the fold animation is unaffected. The coach column stretches the full page height in coach, with its left rule. Its inner box is sticky under the shell, at viewport height. No ancestor of the frame may set overflow. Wider than the cap, the gutters stay ground. The toast anchors at the frame's bottom-left. The drawer stays at the window's right edge. On Start the frame is one column in the same box."

   Add the token `--frame-max: 1600px` to the section 1 tokens. Rule 10 is now tested at 1440 and 1920 (same layout at 2560, with gutters).
2. **Code.**
   - `assets/css/app.css`: the `--frame-max` token.
   - `lib/switchback_web/components/layouts.ex`: the frame grid (~line 219) gets `max-width: var(--frame-max)` and `margin-inline: auto`.
   - The shell keeps its full-width fill and rule, with an inner box capped at the same width so the tabs line up with the work column.
   - The coach keeps `--coach-w`. The folded 52 px rail stays at the frame's right edge.
   - Full-bleed banners keep a full-width fill, with contents aligned to the frame.
   - The toast (~line 398) anchors at `left: max(var(--pad), calc((100vw - var(--frame-max)) / 2 + var(--pad)))`.
   - Under 1180 the drawer stays at the window's right edge.
   - Start is one column in the same box. Its 640 px reading column is unchanged.
   - Never add overflow, contain or transform to the frame or its ancestors: the sticky coach depends on it.
3. **Test and look.**
   - One e2e test (`test/e2e/layout_test.exs`, Playwright, `SwitchbackWeb.E2ECase`) at a 1920x1080 viewport on a stage page with the coach open checks four things. The frame is 1600 wide. It is centred (left gutter equals right gutter within 1 px). The coach's right edge equals the frame's right edge. The shell's tab row left edge equals the work column's left edge.
   - Folded, the rail sits at the frame's right edge.
   - At 1280 the frame fills the window, with no gutter.
   - Use the impeccable skill's shot command to look at 1440, 1920 and 2560, with the coach open and folded, and at Start. Fix what one look shows. Record the look in `docs/owner-todo.md` as an owner visual check.
4. **Record.** In `docs/design/improvements.md` or the decision log, record the owner decision, why and how to reverse. Why: columns drift apart on wide screens, and the coach must stay next to the work it answers. It is 1600 not 1440 so a 1440 window has no gutter and tables get 160 px more room.

## Acceptance Criteria
- [ ] DESIGN.md section 2 Body and Frame lines read as above; `--frame-max: 1600px` is in the section 1 tokens; rule 10 names 1440 and 1920 (2560 with gutters)
- [ ] `--frame-max` token in `assets/css/app.css`; the frame has `max-width: var(--frame-max)` and `margin-inline: auto`
- [ ] Shell fill and bottom rule span the full window; its contents sit in a box capped at `--frame-max`, so the tab row lines up with the work column
- [ ] Coach keeps `--coach-w`; the folded rail stays at the frame's right edge; the fold animation still works
- [ ] Full-bleed banners keep a full-width fill, with contents aligned to the frame
- [ ] Toast anchors at the frame's bottom-left with the `max(var(--pad), calc(...))` rule
- [ ] Under 1180 the drawer stays at the window's right edge; Start is one column in the same box, with its 640 px reading column unchanged
- [ ] No overflow, contain or transform on the frame or any ancestor; the coach stays sticky
- [ ] Test first: one e2e test at 1920x1080 checks that the frame is 1600, centred within 1 px, that the coach's right edge equals the frame's, and that the tab row's left edge equals the work column's. Folded, the rail is at the frame's right edge. At 1280 there is no gutter.
- [ ] Shots at 1440, 1920 and 2560 (coach open and folded) and Start are looked at, and what they show is fixed. The owner visual check is in `docs/owner-todo.md`.
- [ ] The owner decision, why and how to reverse are recorded in `docs/design/improvements.md` or `docs/agent-decisions.md`
- [ ] Meaningful tests only (plan rule 13); `mix precommit` passes

## Implementation Notes
- `lib/switchback_web/components/layouts.ex`: header is now a full-width sticky fill with `#shell-inner` (capped, centred, same flex row); `#frame` has `mx-auto max-w-(--frame-max)`; `#app-bars` wraps the `:bar` slot; the toast uses the `max(var(--pad), calc(...))` left; the account menu uses `right-(--gutter)`. No overflow, contain or transform added.
- `assets/css/app.css`: `--frame-max: 1600px`, `--gutter`, and one rule giving `#connection-bar`/`#app-bars` banners `padding-inline: var(--gutter)` (full-width fill, contents on the frame edge; `app_bar` in core_components.ex stays untouched, outside the file list).
- `test/e2e/layout_test.exs`: 3 tests (1920 open: frame 1600, centred within 1px, coach right edge = frame right edge, brand left = work column left; 1920 folded: rail at frame right edge; 1280: no gutter). The geometry read waits for running animations so the fold has settled. Run alone 3/3; all e2e 19/19; default suite 765 passed; `mix precommit` passed.
- Shots (headless Chromium via a throwaway e2e test, deleted) at 1440, 1920, 2560, coach open and folded, and Start at 2560: gutters are ground, shell fill edge to edge, tabs and brand on the work column's edge, coach/rail on the frame's right edge. Nothing needed fixing. Not looked at in a real window: owner-todo has the check.
- Round 2: `--gutter` now uses `100%` (not `100vw`) so a classic scrollbar cannot shift banner or toast text; the toast uses `left-(--gutter)`; the banner rule moved below the media blocks. A forced classic scrollbar could not be made in headless Chromium (overlay scrollbars; clientWidth equalled innerWidth), so only the no-scrollbar alignment was checked (toast and banner padding at frame left + 32).
- The test measures `#shell-inner` against the frame, brand against the work column's left edge, and the tab row (`#stages`) sitting after the brand inside the box. The tab row cannot share the work column's left edge (it follows the brand); the substitution is logged in docs/agent-decisions.md.
- `coach_live.ex`, `start_live.ex` and `docs/design/improvements.md` needed no change; the decision lives in docs/agent-decisions.md.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/e2e/layout_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: e1b7a80fae1b88ed3be4e009366c0f3e3faaf132
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 --only e2e test/e2e/layout_test.exs:59` in a detached worktree at `e1b7a80fae1b88ed3be4e009366c0f3e3faaf132`; 1 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 34s
  - captured-by: scripts/red-run.sh at 2026-12-06T17:27:05Z
<!-- red-run.sh:end -->
Hand capture (implementer, round 2), attributed because the runner named no case. The single-test red-run.sh captures (`--only e2e test/e2e/layout_test.exs:43` and `:59`, each exit 1 at base e1b7a80) run in a detached worktree with no deps, so their output names no test. The same tests run by hand at e1b7a80 (deps symlinked, `_build` copied, assets rebuilt, the task's layout_test.exs copied in):
- case "at 1920 the frame is a centred 1600 px box; the coach and the shell line up with it": FAILED at `assert_near(g["frame"]["width"], 1600)`, left value 1920 ("1920 is not within 1px of 1600").
- case "folded, the rail still sits at the frame's right edge": FAILED at `assert_near(g["frame"]["width"], 1600)`, left value 1920.
- case "at 1280 the frame fills the window with no gutter": PASSES at base by design; it guards that the cap adds no gutter below 1600, so it cannot be red.

## Commits
d3dd21226fc19388a9f7b59d26fa21ffdc177f1d
e335590634945425b483c664bb8ae784679ef590
