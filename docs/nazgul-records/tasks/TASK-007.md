---
status: DONE
---
# TASK-007: Remove daisyUI, port tokens to @theme, self-host Geist

## Metadata
- **ID**: TASK-007
- **Group**: 3
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-001, TASK-006
- **Delegates to**: none
- **Files modified**: ["priv/static/fonts/", "mix.exs", "mix.lock", "assets/css/app.css"]
- **Wave**: 3
- **Traces to**: AC4; R7; design 5.10, 6.4
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**: 2026-12-05T13:50:00Z
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 1/3
- **Base SHA**: 57b19ba91d60f10a5050fdb0a1c313a8edef6889
- **UI task**: yes, builds to the revised look and docs/design/improvements.md

## Commits
2811bcd4ce1306c6e9416f4125625b4500c68e7b
74bfdcc5ac3793e0686ddc14e41f36a3042a1162

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/design_system_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 57b19ba91d60f10a5050fdb0a1c313a8edef6889
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/design_system_test.exs` in a detached worktree at `57b19ba91d60f10a5050fdb0a1c313a8edef6889`; 1 changed test file(s) copied in; copy set pinned by --copy; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 18s
  - captured-by: scripts/red-run.sh at 2026-12-05T17:52:24Z
<!-- red-run.sh:end -->

## Merge Evidence
- merge TASK-007: de57415; GROUP-3 review fixes merge: da42938 (round 2 approved)

## Description
Delete the `:daisyui` dep and the daisyUI `@plugin` blocks in `assets/css/app.css` (design 6.4). Keep heroicons and the theme script. Port the tokens from DESIGN.md (TASK-006) into a Tailwind 4 `@theme` block; keep the `@import "tailwindcss" source(none)` syntax from AGENTS.md; never `@apply`.
Self-host Geist (design 5.10): download the official Geist woff2 files (SIL OFL) from the vercel/geist-font GitHub releases into `priv/static/fonts/` with the OFL licence text, and declare `@font-face` with tabular numerals available. If the download fails, use the system stack, add a line to docs/owner-todo.md, and continue.

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] No daisyUI dep, plugin or class source remains; `mix assets.build` succeeds
- [ ] `app.css` `@theme` carries the tokens of the revised look (docs/design/learning-path.html after TASK-005), DESIGN.md tokens and component specs, and the accepted improvements in docs/design/improvements.md (TASK-006)
- [ ] Geist is served from `/fonts/` (or the fallback is recorded in owner-todo)

## Pattern Reference
- assets/css/app.css (current generator file)
- docs/design/learning-path.html:11-40 (tokens)
- AGENTS.md 'JS and CSS guidelines'

## File Scope

**Creates**:
- priv/static/fonts/

**Modifies**:
- mix.exs
- mix.lock
- assets/css/app.css

## Traceability
- **PRD Acceptance Criteria**: AC4; R7; design 5.10, 6.4
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1

## Review Results

### Attempt 1
