---
status: DONE
---
# TASK-064: Skill and tool icons (DESIGN 3.28, UX-60): Simple Icons sprite, skill icon slug, <.skill_icon> with category fallback, on Profile, Goal and Start

## Metadata
- **ID**: TASK-064
- **Group**: 3
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: medium
- **Depends on**: TASK-062, TASK-063
- **Delegates to**: frontend-dev
- **Files modified**: ["priv/static/images/skill-icons.svg", "lib/switchback/skills/skill.ex", "lib/switchback_web/components/core_components.ex", "lib/switchback_web/live/profile_live.ex", "lib/switchback_web/live/goal_live.ex", "lib/switchback_web/live/start_live.ex", "test/switchback_web/components/skill_icon_test.exs"]
- **Traces to**: DESIGN 3.28; UX-60
- **Base SHA**: b363263f04f4a1f48c227521976383753bad8b18
- **Retry count**: 0/3
- **Created at**: 2026-12-05T20:05:00Z
- **Source**: manual (via /nazgul:task add)
- **UI task**: yes, builds to `DESIGN.md` 3.28 and `docs/design/improvements.md` (UX-60)
- **Note**: manifest rebuilt from its plan entry and DESIGN 3.28 after two concurrent `/nazgul:task add` runs collided on the number; check the scope against the original request before dispatch

## Description
Skill and tool icons (DESIGN 3.28, UX-60): a Simple Icons sprite, a skill icon slug, a `<.skill_icon>` component with the category fallback, used on Profile, Goal and Start.

Build to DESIGN 3.28:
1. **Sprite**: the Simple Icons marks the skill graph needs (monochrome, 24 px grid), plus the GitHub mark, in one self-hosted SVG sprite at `priv/static/images/skill-icons.svg`. No external host, no JS.
2. **Slug**: each skill carries an icon slug (from the authored overlay or a field on `Skill`); a skill with no Simple Icon has none.
3. **`<.skill_icon>`**: a function component taking the skill (or slug and category) and a size; `currentColor` only, never brand colours; `aria-hidden`; a fixed slot before the name with gap 8, never left empty. Fallback to the category glyph in muted (Heroicons mini through `<.icon>`): language `code-bracket`, framework `cube`, tool `wrench-screwdriver`, concept `light-bulb`; a custom skill takes the concept glyph.
4. **Sizes**: 16 px before 13 and 14 px names, 18 px in route and step rows, 20 px in the Start card tiles, 12 px in chips.
6. **No new `category` field.** `Skill` already has `kind` (`:language`, `:framework`, `:tool`, `:practice`, `:platform`) and a user-filled free-text `category`. Add only `icon` (a nullable string, set by the seed or the authored overlay, never cast from user or model input), and derive the fallback glyph from `kind`:
   - language → `code-bracket`
   - framework → `cube`
   - tool and platform → `wrench-screwdriver`
   - practice → `light-bulb`

   A custom skill (`learner_id` set) always takes `light-bulb`. Record this mapping in `docs/agent-decisions.md`.
7. **Slug map (DESIGN 3.28):** the sprite holds exactly these 15 marks:
   - elixir
   - phoenixframework
   - typescript
   - javascript
   - nodedotjs
   - express
   - react
   - jest
   - postgresql
   - rabbitmq
   - docker
   - graphql
   - githubactions
   - github
   - kubernetes

   Take the paths from the current simple-icons release, not from memory.
8. **Where, in this task**: the skill table on Profile, the goal table on Goal, the GitHub source chip, and the GitHub mark in the Start card tile that TASK-063 leaves ready. Later screens (route rows, Learning path) use the component in their own tasks.

## Acceptance Criteria
- [ ] Sprite self-hosted under `priv/static`. It holds exactly the 15 slugs in the 3.28 map, and the layout renders it once.
- [ ] Licence: the CC0 licence and trademark note sit next to the vendored file and in the README.
- [ ] `icon` is not in any `cast` list. It is set only by the seed or overlay, and a test proves that user params cannot set it.
- [ ] The migration adding `icon` can be rolled back.
- [ ] No brand colours: icons use `currentColor` only.
- [ ] The pages are checked in a browser at 1440 and 390 px.
- [ ] `<.skill_icon>` renders the brand mark when a slug exists and the category glyph otherwise; every icon is `aria-hidden` and no icon is the only label of a control
- [ ] Profile and Goal rows show the icon in a fixed slot, names still aligned on one edge; the Start GitHub tile shows the mark
- [ ] Component tests for the brand case, each category fallback and a custom skill
- [ ] The whole suite passes; red-run evidence for every changed test file; `mix precommit` passes

## Implementation Notes
- Sprite: 15 Simple Icons v16.39.0 paths (from the npm package, unchanged) as `<symbol id="si-…">` in `priv/static/images/skill-icons.svg`, read at compile time and inlined once by the root layout (`Layouts.skill_sprite/0`). Licence note: `priv/static/images/skill-icons.LICENSE.md` and the README.
- `skills.icon` (migration, rolls back): set only by `Skill.seed_changeset`, from a new `icons` map in `priv/data/skill_overlay.json`. `changeset/2` does not cast it.
- `<.skill_icon icon kind custom size>` in `core_components.ex`: brand mark via `<use>`, else the kind glyph in muted; custom skills take the concept glyph. Used in Profile rows, Goal rows, the Profile GitHub source chip (12 px) and the Start GitHub tile (20 px).
- Kind-to-glyph mapping logged in `docs/agent-decisions.md`. Browser check at 1440 and 390 px added to `docs/owner-todo.md` (no browser available).
- Files beyond the manifest scope: `lib/switchback/skills/seed.ex`, `lib/switchback_web/components/layouts.ex` and `layouts/root.html.heex`, `priv/data/skill_overlay.json`, the migration, the LICENSE note, README.md, docs.
- Full suite: 554 passed under `mix precommit`.

## Commits
5c2fcc639a6173e25b4382c71da89a03ff84dd1b

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/components/skill_icon_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: b363263f04f4a1f48c227521976383753bad8b18
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/components/skill_icon_test.exs` in a detached worktree at `b363263f04f4a1f48c227521976383753bad8b18`; 1 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 6s
  - captured-by: scripts/red-run.sh at 2026-12-05T22:50:30Z
<!-- red-run.sh:end -->
