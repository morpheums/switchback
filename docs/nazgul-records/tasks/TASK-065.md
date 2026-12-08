---
status: DONE
---
# TASK-065: App-wide states (DESIGN 3.24, 3.29, UX-61): connection bar, success toast with Undo, field errors and error summary, 404 and 500 pages, invalid resume link, Start over dialog

## Metadata
- **ID**: TASK-065
- **Group**: 3
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-062, TASK-064
- **Delegates to**: frontend-dev
- **Files modified**: ["lib/switchback_web/components/layouts.ex", "lib/switchback_web/components/core_components.ex", "lib/switchback_web/controllers/error_html.ex", "lib/switchback_web/controllers/resume_controller.ex", "lib/switchback_web/live/start_live.ex", "assets/css/app.css", "test/switchback_web/components/layouts_test.exs", "test/switchback_web/components/core_components_test.exs", "test/switchback_web/controllers/error_html_test.exs", "test/switchback_web/live/start_live_test.exs"]
- **Traces to**: DESIGN 3.24, 3.29; UX-61 (changes UX-34, UX-35)
- **Base SHA**: eb61005648ab871d6c036817fc9e0c9bf4d549ec
- **Retry count**: 1/3
- **Created at**: 2026-12-05T20:35:58Z
- **Source**: manual (via /nazgul:task add)
- **UI task**: yes, builds to `docs/design/states.html`, `DESIGN.md` 3.24 and 3.29, and `docs/design/improvements.md` (UX-61)

## Description
App-wide states (DESIGN 3.24, 3.29, UX-61). Wording exactly as `docs/design/states.html` and DESIGN 3.29; no paraphrase.

1. **Connection bar** (3.24, 3.29 item 4): a full-width bar right under the shell replacing the generated `client-error` and `server-error` flashes in `Layouts`. Reconnecting: still circular-arrow icon, `role="status"`, goes by itself once the socket is back. Server error: danger exclamation icon, `role="alert"`. No spinner. Stays until the problem is gone, never on a timer.
2. **Success toast with Undo** (3.24, 3.29 item 5): bottom left of the work area, `role="status"`, tick, sentence, small "Undo" and a close button. Stays at least 8 s and its timer pauses while hovered or holding focus (WCAG 2.2.1). One at a time; a new one replaces the old. Never used for an error. Replaces the green status line after an edit. Timer logic as a colocated hook, no inline script.
3. **Shared field-error and error-summary components** (3.29 item 1): field error under the field (16 px exclamation, danger 14/500), 2 px danger border, `aria-invalid="true"`, `aria-describedby` pointing at the message then the help. The "N things to fix" summary appears when one submit finds two or more problems: `role="alert"`, `tabindex="-1"`, one danger link per problem moving focus to its field; field messages stay too. On submit, focus moves to the first invalid field, or to the summary when it shows.
4. **404 and 500 error pages** in the book look (3.29 item 4): endpaper under the shell band alone. 404: "Page not found", "There is nothing at this address. Your path and progress are safe.", "Go to Switchback". 500: "Something went wrong", "Switchback hit an error and could not show this page. Your saved work is safe.", "Reload the page" and "Go to Switchback".
5. **Moved to TASK-028 (coordinator, 2026-12-05):** the invalid resume link bar, the account popover and the Start over dialog. TASK-028 can run now and owns the coming-back flow. If TASK-028 builds a local app bar for the invalid link, this task makes it use the shared app bar component.

## Acceptance Criteria
- [ ] `client-error` and `server-error` flashes are gone; the connection bar renders under the shell with the right role per state, a still icon and the exact wording
- [ ] Toast: success only, `role="status"`, Undo works, at least 8 s, paused on hover and focus, one at a time
- [ ] Field-error and error-summary components exist in `core_components.ex` and are used by the existing Profile and custom-skill forms; summary shows only for two or more problems; focus moves to the first invalid field or the summary on submit
- [ ] 404 and 500 pages render in the book look with the exact wording and links; tests cover both
- [ ] The invalid-resume-link bar from TASK-028 uses the shared app bar component
- [ ] No spinners outside buttons; reduced motion respected; every control shows the focus ring (3.29 keyboard focus)
- [ ] The pages are checked in a browser at 1440 and 390 px
- [ ] The whole suite passes; red-run evidence for every changed test file; `mix precommit` passes

## Implementation Notes
Built: shared `field_error`, `error_summary`, `app_bar` and `toast` (with a colocated `.Toast` hook: 8 s, held while hovered or focused, re-armed when replaced) in `core_components.ex`; the connection bar (`Layouts.connection_bar`, CSS-driven by `phx-client-error` and `phx-server-error`) replacing the generated client-error and server-error flashes; 404 and 500 pages in `error_html.ex`; Start's invalid-resume-link bar now uses `app_bar`. Gap's custom-skill form and the open Profile row use the summary and field error; Gap's toast is the shared one. Files beyond the manifest list: `gap_live.ex`, `profile_live.ex`, `gap_live_test.exs`, `profile_live_test.exs` (see `docs/agent-decisions.md`). `start_live_test.exs` and `resume_controller.ex` needed no change. The browser check at 1440 and 390 px is in `docs/owner-todo.md`: no browser was available.

## Commits
15516fe461c40e07d1737087ab87dc157b1ad148
126f304738bb93eb8fd8704538bf3ed8a26f50be

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/components/core_components_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: eb61005648ab871d6c036817fc9e0c9bf4d549ec
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/components/layouts_test.exs test/switchback_web/components/core_components_test.exs test/switchback_web/controllers/error_html_test.exs test/switchback_web/live/gap_live_test.exs test/switchback_web/live/profile_live_test.exs` in a detached worktree at `eb61005648ab871d6c036817fc9e0c9bf4d549ec`; 5 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 3s
  - captured-by: scripts/red-run.sh at 2026-12-05T22:59:39Z
- red-run: test/switchback_web/components/layouts_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: eb61005648ab871d6c036817fc9e0c9bf4d549ec
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/components/layouts_test.exs test/switchback_web/components/core_components_test.exs test/switchback_web/controllers/error_html_test.exs test/switchback_web/live/gap_live_test.exs test/switchback_web/live/profile_live_test.exs` in a detached worktree at `eb61005648ab871d6c036817fc9e0c9bf4d549ec`; 5 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 3s
  - captured-by: scripts/red-run.sh at 2026-12-05T22:59:39Z
- red-run: test/switchback_web/controllers/error_html_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: eb61005648ab871d6c036817fc9e0c9bf4d549ec
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/components/layouts_test.exs test/switchback_web/components/core_components_test.exs test/switchback_web/controllers/error_html_test.exs test/switchback_web/live/gap_live_test.exs test/switchback_web/live/profile_live_test.exs` in a detached worktree at `eb61005648ab871d6c036817fc9e0c9bf4d549ec`; 5 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 3s
  - captured-by: scripts/red-run.sh at 2026-12-05T22:59:39Z
- red-run: test/switchback_web/live/gap_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: eb61005648ab871d6c036817fc9e0c9bf4d549ec
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/components/layouts_test.exs test/switchback_web/components/core_components_test.exs test/switchback_web/controllers/error_html_test.exs test/switchback_web/live/gap_live_test.exs test/switchback_web/live/profile_live_test.exs` in a detached worktree at `eb61005648ab871d6c036817fc9e0c9bf4d549ec`; 5 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 3s
  - captured-by: scripts/red-run.sh at 2026-12-05T22:59:39Z
- red-run: test/switchback_web/live/profile_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: eb61005648ab871d6c036817fc9e0c9bf4d549ec
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/profile_live_test.exs` in a detached worktree at `eb61005648ab871d6c036817fc9e0c9bf4d549ec`; 5 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 62s
  - captured-by: scripts/red-run.sh at 2026-12-05T23:10:43Z
<!-- red-run.sh:end -->
