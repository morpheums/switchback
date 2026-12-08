---
status: DONE
---
# TASK-117: Coach On/Off switch the learner controls

## Metadata
- **ID**: TASK-117
- **Group**: 18
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: TASK-116
- **Delegates to**: frontend-dev
- **Files modified**: ["priv/repo/migrations/20261207152844_add_coach_on_to_learners.exs", "lib/switchback_web/live/coach_live.ex", "lib/switchback_web/components/coach_components.ex", "lib/switchback_web/components/layouts.ex", "assets/css/app.css", "lib/switchback/learners.ex", "lib/switchback/learners/learner.ex", ".worklog/README.md", "docs/agent-decisions.md", "docs/owner-todo.md", "test/switchback_web/live/coach_live_test.exs", "test/switchback_web/components/*_test.exs", "test/e2e/*_test.exs"]
- **Wave**: 70, after TASK-116 (the `Depends on` chain sets the order: TASK-111, TASK-116, TASK-117, TASK-112)
- **Traces to**:
  - the owner's decision on 2026-12-07. The question was "Your approved mockup has an On switch in the AI coach header… What should that header control be?", and they answered "Real switch (Recommended)". The option they picked read: "Let the learner turn the coach off and on themselves, as in the mockup. Off hides the panel's chat and gives the work full width, and the choice is remembered for their session. With no API key the switch shows Off and can't be turned on, with a short reason.";
  - the owner's choice, the same day, to keep the drawer at narrow widths;
  - the comp `.impeccable/mocks/decision/transit-line.html`: `.switch` and `.trk` (about lines 285 to 287) and the header markup (about line 578);
  - the direction contract `.impeccable/surfaces/lib-switchback-web.md`. Its constraints: WCAG 2.2 AA, every coach failure state, and fully usable with the AI off;
  - the Group 18 rules in TASK-110's manifest, and the craft floor;
  - PRODUCT.md: "The app stays fully usable when the AI is down.";
  - the design spec, line 65 (every capability works with the AI off) and line 174 (the no-key row).
- **Retry count**: 0/3
- **Created at**: 2026-12-07T15:19:33Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: 08628ae91198a7e313e7a0d124a0c422493b497c
- **Decision**: none expected. D15 is the coach's entry. If a sentence in it is no longer true, edit it in place. The log stays at 196 lines, and that commit ends with `Decision: D15`. `.worklog/README.md` is in scope only for that.
- **UI task**: yes (the coach column and the shell's frame; Group 18 rules in TASK-110's manifest apply)
- **Source**: manual (via /nazgul:task add), the owner's decision on 2026-12-07

## Description
The learner turns the AI coach Off and On themselves, with the switch the approved comp draws in the coach header:
- a `role="switch"` button with a visible On or Off word;
- Off hides the chat but keeps the header and the switch. At 1180 px and wider the coach becomes a narrow rail, and the work area takes the width. On brings the panel back with its log;
- the choice is stored on the learner, so it survives stage changes, reloads and the resume link;
- with no API key the switch shows Off and cannot be turned on. It is `aria-disabled`, it stays focusable, and a short visible reason says why;
- below 1180 px the drawer stays, and its header holds the switch;
- no coach run starts while the coach is Off.

Follow the Group 18 rules in TASK-110's manifest.

## Facts (as of 755d3d1)
TASK-116 lands first. It rebuilds the header (54 px, a chat-bubble icon, "AI coach" at 17 px), the status dots, the bubbles, the replies and the ask field. Re-read `coach_live.ex` and `coach_components.ex` at claim; the line numbers are approximate.

- **How "AI on" is decided today.**
  - `Switchback.Coach.status/0` (`lib/switchback/coach.ex` about line 11) reads config only. It returns:
    - `:ready` when `:anthropic_api_key` is set and not empty, or the dev demo switch is active (`Anthropic.demo_active?/0`);
    - `:off` otherwise.
  - `CoachLive.mount/3` assigns `status: Coach.status()` (about line 33).
    - A run moves the status to `:busy`, and a retry to `:retrying`.
    - `finish_failed/2` (about line 301) sets `:rejected` on an `:auth` error and `:off` on `:no_key`.
  - `can_send?/1` (about line 209) requires no run, `status == :ready` and a learner. `send`, `reply`, `starter` and the page checks go through it.
  - `retry` (about line 85) has its own check: `run_ref == nil` and `status in [:ready, :rejected]`.
  - The header shows `#coach-status` with `status_word/1`: "AI on", "Working", "Retrying", "Key rejected" or "AI off".
  - Outside the coach, `Coach.status()` is read in four places:
    - `layouts.ex`, for `data-coach-default` (about line 238);
    - ProfileLive's `coach?` (about line 69);
    - GapLive's `coach?` (about line 325);
    - StartLive (about line 42).
- **How the sticky coach gets its session.**
  - **Router.** One `live_session :learner`, with `on_mount: [{LearnerAuth, :mount_scope}, CoachPage, AgentToken]`, covers `/`, `/profile`, `/goal`, `/gap`, `/path` and `/progress`.
    - Every stage page also has `on_mount {LearnerAuth, :require_scope}`, so a page with the coach always has a learner.
    - Start renders `coach={false}`.
  - **Layout.** `Layouts.app` calls `live_render(@socket, SwitchbackWeb.CoachLive, id: "coach-live", sticky: true, session: coach_session(@current_scope, @socket))` (about lines 259 to 264).
    - `coach_session/2` (about line 642) builds the session: `%{"learner_id" => id}`, merged with `CoachPage.session(view)`, for example `%{"coach_page" => "gap"}`.
  - **Mount.** `CoachLive.mount/3` runs `LearnerAuth.on_mount(:mount_scope, ...)` itself, which loads the learner fresh from the DB by `session["learner_id"]`.
  - **Lifetime.** The coach mounts once per tab load and keeps its process across live navigation.
    - Page changes arrive as `{:coach_page, page}` on a PubSub topic named after the transport pid.
    - A reload, a new tab or the resume link mounts a new coach, and the log starts empty.
  - **The Plug session** is written only by controllers (`StartController`'s moduledoc, `LearnerAuth.log_in/2`). A LiveView event cannot write it.
  - **Tests.** LiveViewTest has no sticky navigation.
    - `coach_live_test.exs` announces pages with `CoachPage.announce(self(), page)`.
    - Its `mount_coach/1` mounts `/profile` and takes `find_live_child(view, "coach-live")`.
- **Layout of the work area and the coach.**
  - **The frame.** `#frame` (`layouts.ex` about lines 235 to 247) is a grid.
    - At 1180 px and wider its columns are `minmax(0,1fr) var(--coach-w)`. Folded, they are `minmax(0,1fr) var(--rail-w)` (`in-data-[coach=folded]:min-[1180px]:…`).
    - It transitions `grid-template-columns` over 240 ms.
  - **The fold.** `data-coach` sits on `<html>`. The colocated `.CoachFold` hook on `#frame` (about lines 270 to 320) sets it at mount, from one of two sources:
    - `localStorage["switchback:coach"]`;
    - failing that, `#frame[data-coach-default]`: "open" when `Coach.status() == :ready`, else "folded".

    Two buttons flip it and save it: the header's fold button (`data-coach-action="fold"`, hidden below 1180) and the rail's `#coach-rail-open` (`data-coach-action="unfold"`).
  - **The wrapper.** `#coach` (about line 253) wraps the coach: `bg-coach` with a left hairline.
  - **Tokens** in `app.css`:
    - `--coach-w: 360px`, or 336 px at 1366 and below;
    - `--rail-w: 52px`;
    - `--z-drawer: 35`.
  - **`CoachLive.render/1`** (about lines 322 to 397). `#coach-panel` is an `aside`, sticky under the shell, at full height. It holds two parts.
    - A column, hidden when folded (`in-data-[coach=folded]:min-[1180px]:hidden`). It holds:
      - the header;
      - `#coach-log` (`role="log"`, `aria-live="polite"`), around the stream `#coach-turns`, `#coach-page-divider` and `#coach-levels-note`;
      - the compose: `#coach-form`, `#coach-input`, `#coach-send` and `#coach-stop`.
    - Then `CoachComponents.rail/1`.
  - **The rail** (`coach_components.ex` about lines 564 to 614) shows only when folded at 1180 and wider. Its parts:
    - `#coach-rail`;
    - `#coach-rail-open`, the mark with `data-coach-action="unfold"`;
    - `#coach-rail-dot`, a danger dot after a failed run (the `failed` assign);
    - `#coach-rail-status`, the dot only;
    - `#coach-rail-label`, the vertical text: "AI coach", "AI coach · Key rejected" or "AI coach · Did not finish".
- **The narrow-screen drawer** (below 1180 px).
  - `#coach` becomes a fixed drawer at the right, `min(380px, 100vw)` wide. It stays off-screen until `html[data-drawer=open]`.
  - **Opening it.** The top bar's `#coach-toggle` (`layouts.ex` about lines 215 to 226) opens it.
    - It reads "AI coach", or "Coach" at 760 px and below.
    - It has `aria-controls="coach"`, `aria-expanded` and `data-coach-action="drawer-open"`.

    The hook makes `#main` inert and focuses the drawer's close button. That button (`data-coach-action="drawer-close"`) sits in the header and shows only below 1180.
  - **Closing it.** Close or Escape closes the drawer and returns focus to the toggle.
  - **Page buttons.** `#check-levels` (`profile_components.ex` about line 83) and `#check-skips` (`gap_components.ex` about line 64) carry `data-coach-action="unfold" data-coach-drawer`.
    - At 1180 and wider they unfold the rail. Below 1180 they open the drawer.
    - The page then asks the coach over PubSub (`Walkthrough.request/1` or `SkipCheck.request/1`).
    - `CoachLive.check_flow/4` (about line 181) either begins the check or writes a note into `#coach-levels-note`.
- **Where AI off already renders.**
  - **In CoachLive:** `<CoachComponents.notice :if={@status == :off} id="coach-off" row={:no_key} />` (about line 358).
    - It reads "AI coach is off: ANTHROPIC_API_KEY is not set." and "Everything on this page still works by hand."
    - `#coach-empty` and the page divider are hidden.
    - The compose is disabled, with the placeholder "The AI coach is off." and `aria-describedby="coach-off"`.
  - **In `check_flow/4`:** the note "The coach is off, so it cannot …".
  - **In the frame:** it starts folded, through `data-coach-default`.
  - **On the pages:**
    - Gap's `#check-skips` is disabled, with `#check-skips-reason`;
    - Profile hides `#check-levels` (`check_levels?`, `profile_live.ex` about line 422).
  - **In the design's failure table** (design spec line 174): "Coach panel: 'AI coach is off: ANTHROPIC_API_KEY is not set. Everything else works.' No call is attempted."
- **Streams live on the client.** The log is a LiveView stream. The server keeps no copy of its items, only `history` for the API. If `#coach-turns` leaves the DOM and comes back, its items are gone, so hiding the chat must keep it in the DOM.
- **Learner storage.**
  - `Switchback.Learners.Learner` (`lib/switchback/learners/learner.ex`) holds:
    - the display name and the home stack;
    - the time budget;
    - order preferences and waivers;
    - `last_seen_at`.
  - `Learners` updates learner fields through scoped functions such as `set_home_stack/2` and `set_time_budget/2` (about lines 387 to 397). `learners.ex` is 620 lines.
  - The last migration on `learners` is `20261205224823_add_order_waivers_to_learners.exs`.
- **Tests on the old rules.**
  - In `coach_live_test.exs`:
    - "the panel defaults to its rail while the AI is off, and stays open when it is on" (about :83), which checks `#frame[data-coach-default=…]`;
    - "failure row 1: no key" (about :313);
    - the rail assertions in failure rows 2 and 3 and in the crash test (about :341 to :346, :375 and :513);
    - nine `#coach-status` assertions of "AI on" or "AI off".
  - In the E2E files:
    - `coach_test.exs` E5 folds and unfolds by keyboard, then checks Shift+Enter and Enter;
    - `failure_rows_test.exs` row 1 opens the rail to read `#coach-off`;
    - `layout_test.exs` has "folded, the rail still sits at the frame's right edge" (1920 px).
- **Line counts.** `coach_live.ex` is 403 lines at 755d3d1, and TASK-116 may add some. It stays under about 500.
- **The comp** (`.impeccable/mocks/decision/transit-line.html`).
  - **CSS** (lines 285 to 287):
    - `.switch` is an inline-flex button with gap 8 and padding 4 by 2, no border and no fill. Its text is 14 px, weight 600, in `ink-2`.
    - The track is 32 by 18, radius 9, filled `shell` (anthracite).
    - A 14 px white knob sits at left 16 px, which is On.
  - **Markup** (line 578): `<button type="button" class="switch" role="switch" aria-checked="true" aria-label="AI coach on"><span class="trk" aria-hidden="true"></span>On</button>`. It sits at the right of `.coach-h`, which is 54 px tall with `justify-content: space-between`.
  - The comp draws no Off state and no fold button.

## Decided at planning
The implementer records each call in `docs/agent-decisions.md`, with its reason and how to reverse it.

1. **Where the choice lives: a field on the learner row.** One migration adds `coach_on :boolean, default: true, null: false` to `learners`.
   - **Why the field is clearly simpler than a Plug session key.** The switch flips in a CoachLive event, and an event cannot write the Plug session. That would take an HTTP request, in one of two ways:
     - a form POST or `phx-trigger-action`. It reloads the page, which remounts the sticky coach and loses its log, so "On keeps the log" would fail;
     - a background `fetch`. It needs a hook, a route, a controller and CSRF handling, and it leaves two copies of the state that can disagree.

     With the field, the same event writes the choice through `Learners`, and every new coach mount reads it from the learner it already loads.
   - **What it survives:** live navigation (the sticky process), reloads, new tabs and the resume link. The first HTTP render already has the right width.
   - **Privacy.** A boolean preference identifies no one, and nothing else is stored.
   - **Schema.** `Learner` gets `field :coach_on, :boolean, default: true`, kept out of `changeset/2`'s cast list.
   - **Context.** `Learners.set_coach_on(%Scope{}, on?) when is_boolean(on?)` sets the field with `change/2`, on the scope's learner only.
   - **The event** carries no value: the server flips its own state. No coach tool, MCP method or API route reads or writes the field.
   - **The migration** is created with `mix ecto.gen.migration add_coach_on_to_learners`. It is reversible, and safe on SQLite (a constant default on `ADD COLUMN`).
2. **The switch replaces the fold.**
   - **Why.** The comp's header holds only the switch. The owner's Off does what the fold did: it hides the chat and gives the work the width. Two ways to collapse the panel would be one too many.
   - **What goes:**
     - the fold button and `#coach-rail-open`;
     - the `fold` and `unfold` writes to localStorage, and the `switchback:coach` key. An old saved value is simply no longer read;
     - `data-coach-default`.
   - **What the hook keeps.** The `.CoachFold` hook keeps the drawer: open, close, Escape, `inert` on `#main`, and focus. Renaming the hook is the implementer's call.
     - A `data-coach-action="unfold"` button with `data-coach-drawer` still opens the drawer below 1180 px. So `profile_components.ex` and `gap_components.ex` do not change.
   - **To reverse:** restore the fold button, the rail's open button and the localStorage key.
3. **State.**
   - CoachLive assigns `on` from `current_scope.learner.coach_on` at mount.
   - The coach is On only when `on` is true and `status != :off`.
     - With no key, the switch shows Off and the stored choice is left alone. It applies once a key is set.
   - `can_send?/1` also requires On, and `retry` gets the same guard. While the coach is Off, hand-built `send`, `reply`, `starter` and `retry` events do nothing.
   - **Turning Off during a run stops it**, as Stop does: `cancel_async`, and the turn records `:stopped`. Its notice stays in the log and shows when the coach is On again.
   - **A page's coach request turns the coach On.**
     - "Check my levels with the coach" and "Check what I can skip" are the learner asking for the coach.
     - If the learner switched the coach Off and a key is set, `check_flow/4` switches it On (stored), then begins the check.
     - With no key, `check_flow/4` keeps its "The coach is off…" note.
     - To reverse: leave the coach Off and show the note.
   - **Without a learner.** This happens only in isolation, since every page with the coach requires a learner. The switch flips for the process and stores nothing.
   - **A failed write** leaves the switch as it was, and the panel says the setting was not saved. Nothing is swallowed.
4. **The switch.** It is one element, `#coach-switch`, built in `coach_components.ex` or inline in the header.
   - **The control.** A `<button type="button" role="switch">` with `aria-checked`, at the right of the header that TASK-116 builds.
   - **Its look follows the comp:**
     - a track 32 by 18, radius 9, with a 14 px white knob;
     - the word "On" or "Off", 14 px, weight 600, in `ink-2`, 8 px after the track;
     - On: an anthracite (`shell`) track, with the knob at the right;
     - Off: a track that still reads against the coach grey at 3:1 or more (WCAG 1.4.11), with the knob at the left;
     - no signal red, no family hue, no plum.
   - **Name and state.**
     - The accessible name is "AI coach", taken from the heading with `aria-labelledby`, or set with `aria-label`.
     - The state comes only from `aria-checked`. The visible word is `aria-hidden`, so it is not read twice.
     - This departs on purpose from the comp's `aria-label="AI coach on"`: a switch's name must not change with its state. Log it.
   - **Keyboard and focus.**
     - Space and Enter toggle it.
     - It has the app's focus-visible ring.
     - It is the same DOM node in both states, never a re-created element. So focus stays on it when the panel collapses or opens.
   - **Target.** At least 24 by 24 px (WCAG 2.5.8), and 44 px tall in the drawer at narrow widths.
   - **Motion.** The knob slides in about 160 ms under `motion-safe`. Under reduced motion it does not slide.
   - **No key.**
     - The switch has `aria-checked="false"` and `aria-disabled="true"`.
     - It has no `disabled` attribute, so it stays focusable, and no `phx-click`. The server ignores the event as well.
     - Its `aria-describedby` names `#coach-switch-reason`.
     - `#coach-switch-reason` holds the short visible reason, for example "No API key". It is visible beside the switch in the drawer, and in the rail at 1180 and wider. The wording is the implementer's, logged.
     - The full failure-row-1 notice, `#coach-off`, still renders, in the panel's Off block (item 6).
   - **Status word.** The switch now says On or Off.
     - `#coach-status` shows only the states the switch does not: Working, Retrying and Key rejected. Idle On and Off show no status word.
     - The nine "AI on" and "AI off" assertions are rewritten as rule changes, against `#coach-switch[aria-checked=…]`.
5. **Off at 1180 px and wider: a rail.**
   - **The frame follows the coach.** `#coach-panel` carries `data-switch="on"` or `data-switch="off"`. `#frame` follows it through a `:has()` rule in `app.css`, or a `@custom-variant`. So the page LiveViews need no state and no JS.
     - When Off, the columns are `minmax(0,1fr) var(--rail-w)`.
     - Remove the `in-data-[coach=folded]` variants.
   - **The rail** holds the header as a column:
     - the switch at the top, its track above its word;
     - the heading, visually hidden but kept for screen readers;
     - the vertical label, in the existing rail style: "AI coach · Off", or "AI coach · No API key" with no key. With no key, that label is `#coach-switch-reason`, or `#coach-switch-reason` sits beside it.
   - `--rail-w` may grow to fit the switch, to about 64 px at most. The work area takes the rest.
   - The rail's failure dot, its open button and the `failed` assign go, if nothing else uses them. A run cannot fail while the coach is Off, because Off stops it.
6. **Off below 1180 px: the drawer stays.**
   - The header (heading, switch, close) is its normal row.
   - **The Off block.** The body shows it instead of the chat.
     - When the learner turned the coach Off: `#coach-switched-off`, with "The coach is off." and one plain line, for example "Turn it on to ask about this page. Everything works by hand."
     - With no key: the `#coach-off` notice.

     The wording is the implementer's, logged.
   - `#coach-toggle` does not change: it opens the drawer, which shows the switch and the Off block.
   - Turning the switch in the drawer keeps the drawer open, with focus on the switch.
   - At 1180 and wider, CSS hides the Off block and the rail shows. The block stays in the DOM, so `#coach-off` remains the switch's full description.
7. **Hiding the chat.**
   - The chat sits in one wrapper, `#coach-chat`: `#coach-log` (with the stream, the divider and the note) and the compose.
   - While the coach is Off, the wrapper has the `hidden` attribute. It is never removed, so turning On shows the same log.
   - The starters and replies are inside it, and their events are refused while Off (item 3).
8. **Records.** No new D number.
   - D15 (the coach knows the page) stays true. If the implementer finds a sentence in it that no longer holds, they edit it in place, as in Decision above.
   - `docs/agent-decisions.md` gets a "TASK-117" section: the owner's decision, with their words and the date, then calls 1 to 7.
9. **Owner list.** One line in `docs/owner-todo.md` with two checks:
   - hard-reload `mix dev` (port 4000, no key), and see the disabled switch and its reason at 1440 and in the drawer at 390;
   - on the keyed server: turn the coach Off and On at 1440 and at 390, change stage and reload while it is Off, and check that the work area takes the width.

## Acceptance Criteria
- [ ] **Switch.** `#coach-switch` is a `role="switch"` button in the coach header:
  - it has `aria-checked`, the visible word On or Off, and the comp's track;
  - it has a focus ring, and Space and Enter toggle it;
  - its name is "AI coach" in both states.
- [ ] **Off.**
  - The chat is hidden (`#coach-chat[hidden]`). The header and the switch stay.
  - At 1180 and wider, the coach is a rail at the frame's right edge, and the work area takes the rest.
  - Below 1180, `#coach-toggle` opens the drawer, which shows the switch and "The coach is off".
  - Focus stays on the switch.
- [ ] **On again.** The panel and its log come back as they were.
- [ ] **Remembered.** The choice is stored on the learner. It survives live navigation between stages, a reload and a new mount.
- [ ] **No key.**
  - The switch shows Off with `aria-disabled="true"` and stays focusable.
  - Pressing it does nothing.
  - `#coach-switch-reason` gives the short visible reason.
  - The `#coach-off` notice still renders.
- [ ] **No run while Off.**
  - `send`, `reply`, `starter` and `retry` events start nothing.
  - Turning Off during a run stops it.
  - A page's coach request turns the coach On, then starts its check.
- [ ] **Still works:**
  - every coach failure notice, with its action;
  - the working state and its did list;
  - the page divider;
  - the drawer's focus and Escape;
  - the skip link;
  - AI off when there is no key.
- [ ] **Tests.** Under standing rule 13, in TDD order, by element id.
  - In `coach_live_test.exs`:
    - **Off, remembered, On again.** The switch turns the coach Off: `#coach-chat[hidden]`, and the switch has `aria-checked="false"`. A fresh mount on another stage (`live(conn, ~p"/gap")`, then `find_live_child`) is still Off. On the first view, turning it On shows `#coach-chat`, with the earlier turn still in `#coach-turns`;
    - **No key.** Merge this into the rewritten "failure row 1: no key". The switch has `aria-checked="false"` and `aria-disabled="true"`, and no `disabled` attribute. It is described by `#coach-switch-reason`. A hand-built switch event changes nothing, on screen or in the learner row;
    - **No run while Off.** Hand-built `send`, `starter` and `reply` events reach no `Req.Test` stub (`refute_received :coach_request` after `render_async`). A run in flight when the switch turns Off is stopped;
    - **A page request.** With the coach Off, a `:check_levels` request turns it On, and the check starts (the stub is hit).
  - **Rule changes.** Rewrite these:
    - the old fold and rail tests: about :83, and the rail lines in rows 2 and 3 and in the crash test;
    - the "AI on" and "AI off" status assertions.
  - **E2E, one journey.** Rewrite E5 in `test/e2e/coach_test.exs`:
    1. Send a message, and see the reply.
    2. Press Space on `#coach-switch`. It is Off, `#coach-input` is not visible, and focus is still on the switch.
    3. Follow a stage tab. It is still Off.
    4. Press the switch On. The reply is still there.
    5. Turn it Off again and reload. It is still Off.
    6. Turn it On. Shift+Enter makes a newline, and Enter sends.
  - **Other E2E rule changes:**
    - `layout_test.exs`'s rail test turns the switch Off instead of folding;
    - `failure_rows_test.exs` row 1 checks the disabled switch and its reason, instead of opening the rail.

  Merge near-duplicates. No test checks CSS classes, or copy beyond the reason being present.
- [ ] **Checks.**
  - `mix precommit` passes.
  - `mix test --only e2e test/e2e/coach_test.exs test/e2e/failure_rows_test.exs test/e2e/layout_test.exs` passes.
  - The migration is reversible.
  - `coach_live.ex` stays under about 500 lines.
- [ ] **Docs.**
  - `docs/agent-decisions.md` and `docs/owner-todo.md` have their entries.
  - `.worklog/README.md` stays at 196 lines.
  - DESIGN.md is not touched; TASK-115 refreshes it.
- [ ] **Commits.** Comments are one line, and only where the why is not obvious. Commits are in the repo's style, with pushes held.

## Commits
ea35996873fba0bf951ca4dd8ea3927dfff1663d
a001551318d7e7db9e1219b88619db2590cb5ab3

## Implementation Log
- **ea35996** (code and tests). Migration `20261207152844` adds `coach_on :boolean, null: false, default: true`. Rollback and re-apply were checked on the worktree's test database. `Learner` has the field, not cast. `Learners.set_coach_on/2` is scope-first, uses `change/2`, and returns `{:error, :not_found}` for a deleted learner. CoachLive assigns `on` and `switch_note`. On = `on and status != :off`. `can_send?` and `retry` require On. The `switch` event is ignored with no key. Off stops a run (`stop_run/1`, shared with Stop, which still moves focus). `check_flow` wakes a switched-off coach (`wake/1`) and is split for credo. `failed` is gone. The render has `#coach-panel[data-switch]`, the header with `#coach-switch` (`CoachComponents.switch/1`), `#coach-switch-reason` and the rail label, `#coach-chat` with the `hidden` attribute, and the Off block (`#coach-switched-off` or `#coach-off`), hidden at 1180 px and wider. `rail/1` and the fold button are removed. `status/1` shows only Working, Retrying and Key rejected. `app.css` gets the `rail` custom variant and the `#frame:has(...)` rule. In `layouts.ex`, `data-coach-default` and the localStorage key are dropped, and the hook is renamed `.CoachDrawer`. `coach_live.ex` is 466 lines.
- **a001551** (docs). The "TASK-117" section in `docs/agent-decisions.md`, and the owner-todo line with the migration step and the checks.
- **No work-log edit.** D15 still holds, so no `Decision:` trailer was added. `.worklog/README.md` stays at 196 lines.
- **Checks.** `mix precommit`: 979 passed (17 doctests, 20 properties, 942 tests), 55 excluded. `mix test --only e2e` on coach, failure_rows and layout: 19 passed. Impeccable detect: 0 findings, from the files and from five page scans (On, learner-Off and no-key at 1440 px and 390 px) on the agent's own port 4010 server, which was stopped by its PID.

Coordinator notes:
- **Base SHA.** At claim, set it to TASK-116's merge commit on the feature branch.
- **The migration.** Run `mix ecto.gen.migration add_coach_on_to_learners`. Then add the generated file's exact path to `Files modified` with the Edit tool before editing the file, and log it. The db-reviewer is on the board.
- **New files.** For any other new file, add its exact path to `Files modified` before the first write, and log it.
- **Red runs.**
  - Every test file with a real net change needs a genuine failing run at the base. `coach_live_test.exs` fails at base through the switch tests.
  - E2E files that change need a hand capture.
  - Never pad a test to satisfy the check.
- **Comp files** live only in the main tree (gitignored). A worktree implementer reads them by their main-tree path.
- **Processes.** Stop only your own processes, by PID. Never `pkill -f` or kill by port.
- **Mockups.** This task does not wait for the screen mockups that hold TASK-112 to TASK-114: the approved comp already draws the coach.

## Coordinator's hand capture at base
- **How it was run.** In a scratch detached worktree at 08628ae, with the tip's four test files copied in, deps and `_build/playwright` linked, `MIX_BUILD_ROOT` set and `ANTHROPIC_API_KEY` unset. The worktree has since been removed. The red-run.sh entry below comes from a run with `--project-root=<task worktree>`.
- **Unit file:** `test/switchback_web/live/coach_live_test.exs` has 14 failures.
  - The switch does not exist yet:
    - mount gets its learner from the session;
    - a switch that cannot save;
    - Off persists for later mounts;
    - while Off, hand-built events start no run;
    - Off stops a run;
    - the levels check turns the coach On;
    - failure row 1.
  - Idle still shows "AI on":
    - the page moving while a run goes;
    - failure rows 2, 3, 4, 5, 11 and 12.
- **E2E, `mix test --only e2e` on the three files:** 3 failures.
  - E5: the switch turns the coach Off and On by keyboard, through a stage change and a reload.
  - Failure row 1: with no key the coach says it is off.
  - Layout: switched off, the coach is a rail at the frame's right edge.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback_web/live/coach_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 08628ae91198a7e313e7a0d124a0c422493b497c
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback_web/live/coach_live_test.exs` in a detached worktree at `08628ae91198a7e313e7a0d124a0c422493b497c`; 4 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 24s
  - captured-by: scripts/red-run.sh at 2026-12-07T15:56:08Z
<!-- red-run.sh:end -->
