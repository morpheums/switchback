---
status: DONE
---
# TASK-116: Coach panel in the Transit line: message bubbles, readable bold, comp reply buttons

## Metadata
- **ID**: TASK-116
- **Group**: 18
- **Status**: (see `status:` in the frontmatter block above — that is canonical)
- **Priority**: high
- **Depends on**: TASK-111
- **Delegates to**: frontend-dev
- **Files modified**: ["priv/data/level_rubric.json", "lib/switchback_web/components/coach_components.ex", "lib/switchback_web/live/coach_live.ex", "lib/switchback/coach/prompt.ex", "lib/switchback/skills/rubric.ex", "assets/css/app.css", "DESIGN.md", ".worklog/README.md", "docs/agent-decisions.md", "docs/owner-todo.md", "test/switchback_web/live/coach_live_test.exs", "test/switchback_web/components/*_test.exs", "test/switchback/coach/*_test.exs", "test/e2e/*_test.exs"]
- **Wave**: 70, after TASK-111 (the `Depends on` chain sets the order: TASK-111, TASK-116, TASK-117, TASK-112)
- **Traces to**:
  - the owner, testing on 2026-12-07: "can we add a bubble to the ai coach too? its easy to lose what he said". Their screenshot shows three problems:
    - the coach's replies are bare text on the grey panel, and only the learner's message has a bubble;
    - the coach wrote "**level 3, Working**", and the panel shows the asterisks;
    - the reply buttons are chips that wrap.
  - the comp `.impeccable/mocks/decision/transit-line.html`: CSS `.msg`, `.replies`, `.reply` and `.reply-l` (about lines 289 to 301), and the coach markup (about lines 575 to 589);
  - the direction contract `.impeccable/surfaces/lib-switchback-web.md`;
  - moved here from TASK-114: its two "TASK-110 leftovers" for `coach_components.ex`, and the Group 17 follow-up on "I don't know" (`nazgul/reviews/GROUP-17/consolidated-feedback.md` item 8).
- **Retry count**: 0/3
- **Created at**: 2026-12-07T14:59:18Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Base SHA**: 755d3d194b3920b9ce0deea3378cc398de3f5ce3
- **Decision**: none expected. If a coach D-entry is no longer true (D15 is the coach's; D17 holds the year replies), edit it in place. The log stays at 196 lines, and that commit ends with `Decision: Dn`. `.worklog/README.md` is in scope only for that.
- **UI task**: yes (the coach column; Group 18 rules in TASK-110's manifest apply)
- **Source**: manual (via /nazgul:task add), the owner's request on 2026-12-07

## Description
The coach column in the Transit line world, so what the coach said cannot be lost:
- the coach's messages sit in the comp's white bubbles;
- the learner's messages keep their own distinct bubble at the right;
- the model's `**bold**` renders safely as bold, and the prompt asks for bold only on a level name;
- reply buttons are the comp's full-width stacked buttons, and year replies carry their level tag ("3 · Working");
- the coach's status dots leave plum and grey behind.

Follow the Group 18 rules in TASK-110's manifest.

## Facts (as of 522eac7; TASK-111 lands first and does not touch the coach files, but it adds `min_years` and `level_for_years/1` to `rubric.ex`)
- **Messages** (`coach_components.ex` `turn/1`, about lines 361 to 426).
  - The coach's reply is a `data-role="coach"` div holding an "AI coach" label and `<p class="max-w-[40ch] whitespace-pre-line">{@turn.text}</p>`, straight on the coach grey. The text has no id.
  - The learner's message is `data-role="you"`: right-aligned, `rounded-[12px_12px_3px_12px]`, `border-coach-line`, `bg-page`, with a "You" label.
  - `#coach-empty` (`coach_live.ex` about line 360) is styled as a coach message with the "AI coach" label. TASK-114 later changes its text per page.
- **Model text reaches the panel in two places.**
  - `turn.text` arrives whole when a run ends (`handle_async(:run, ...)`, `coach_live.ex` about line 137). There is no token streaming. While a run goes, the did list shows its running line. The log is a LiveView stream (`#coach-turns`, `phx-update="stream"`).
  - The replies group's `aria-label={@turn.text}` (about line 402) uses the same text.
  - HEEx escapes `{@turn.text}` today, and nothing calls `raw/1` on it.
- **Replies.**
  - `offer_replies` hands the turn a plain list of strings (`loop.ex` `offered/3`, about line 144). The kind is not carried.
  - With kind `years`, `tools.ex` (about line 174) returns `Rubric.year_replies()`: "Under 1 year", "1 to 2 years", "2 to 4 years", "4 to 7 years", "7 years or more". They are lowest first and match `Rubric.levels()` by position.
  - The buttons are `<.button>` chips in `flex flex-wrap gap-1.5`, inside `#coach-replies[role=group]`, which is labelled by the question. Ids are `coach-reply-<n>`, with `phx-click="reply"`, `phx-value-text` and `phx-value-turn`. `handle_event("reply", ...)` sends `text` as the person's message.
- **"I don't know".** `offered/1` (about lines 428 to 434) appends `SkipCheck.dont_know()` when the run showed code and the model offered none. So a years question in such a run shows six buttons.
- **Starters.** `page_divider/1` (about line 447) renders the page's starters as the same wrapping chips (`#coach-starter-<n>`, `phx-click="starter"`). E12 clicks one. TASK-114 later shows them on open, with the same buttons.
- **Status dot** (`status_dot/1`, about lines 109 to 114).
  - Ready is `bg-target` with a hue-165 halo.
  - Busy and retrying are `bg-primary` with the plum halo `oklch(0.36_0.147_340/0.16)` and `motion-safe:animate-pulse`.
  - The other states show a hollow ring.
  - TASK-110 made `target` and `primary` neutral, so "ready" now reads grey. The word is always shown (`status_word/1`).
  - `mark/1`'s doc still says "plum".
- **Guards that bound the colour choices.**
  - `design_system_test.exs` allows `signal` utilities only in `core_components.ex` and `layouts.ex`, and fails on any hue-340 value in `app.css`. The halo is in a `.ex` file, so the guard does not see it.
  - TASK-110's decision 1: each hue appears once, so no family hue marks a state.
- **Prompt** (`prompt.ex`). "Keep replies short and plain." says nothing about Markdown. `prompt_test.exs` checks the rubric lines and the level rules.
- **Tests on the old rules** (`coach_live_test.exs`):
  - "a reply from the model shows as an AI coach message" (about :94);
  - "a question shows its replies, and a click sends that answer" (about :127);
  - "a years question shows one reply per rubric line, and Expert's years can be sent" (about :161);
  - the "I don't know" tests (about :976, :989 and :1051).
- **E2E.** `test/e2e/coach_test.exs` (E5, E12 and E7), `failure_rows_test.exs` and `layout_test.exs` select `#coach-*` elements, `#coach-turn [data-role=coach]` and `#coach-page-divider`.
- **DESIGN.md §3.23 Coach panel** (about lines 599 to 640) still describes the plum mark, the green and plum status dots, the coach's prose without a bubble, and replies as "default buttons".
- **Line counts.** `coach_components.ex` is 614 lines. `coach_live.ex` is 403 and stays under about 500.

## Decided at planning
The implementer records each call in `docs/agent-decisions.md`, with its reason and how to reverse it.

1. **Bubbles.**
   - Every coach message sits in the comp's `.msg` bubble: each turn's reply and `#coach-empty`.
     - The bubble is white (`page`), with radius `4px 12px 12px 12px` and the comp's two-layer soft shadow (offset and blur, craft floor).
     - Padding is about 13 by 15 px; the text is 15/1.5 in ink.
     - The "AI coach" label stays, above the bubble.
   - The learner's message stays right-aligned, with the mirrored radius `12px 4px 12px 12px` and its "You" label.
     - Its fill is distinct from the coach's white-with-shadow, in the Transit world: never signal red, a family hue or plum.
     - The fill is the implementer's call, logged. Text on it is at least 4.5:1.
   - The two sides differ by alignment, corner and label, not by colour alone.
   - `data-role="you"` and `data-role="coach"` stay. The coach's text gets `id={dom(@turn, "text")}`, so the newest turn's is `#coach-text`.
   - The did list, code cards and failure notices keep their own containers, outside the bubble.
2. **Safe bold.**
   - A small formatter in `coach_components.ex` splits the model text on non-greedy `**…**` pairs. HEEx renders each plain part as escaped text and each bold part inside `<strong>`, also escaped. Then no `raw/1` is needed. If `raw/1` is used anyway, it receives only `Phoenix.HTML.html_escape/1` output.
   - Stray markers:
     - a heading's leading `#`s at the start of a line are dropped;
     - a `**` with no partner is dropped;
     - list markers at the start of a line (`- `, `1. `) stay as text.

     Nothing else is rewritten.
   - Line breaks still show (`whitespace-pre-line`).
   - The replies group's `aria-label` uses the same text with the markers removed, so a screen reader never reads asterisks.
   - Formatting is for display only. `history` and what goes to the API are untouched.
3. **Prompt.** One line beside "Keep replies short and plain": plain sentences, with no Markdown headings or lists; bold, written `**…**`, only for a level name, as in **level 3, Working**.
   - The prompt stays fixed text.
   - No test checks the wording (rule 13). The renderer tests guard the outcome.
4. **Stacked replies.**
   - `#coach-replies` keeps `role="group"`, labelled by the question.
   - Its buttons become the comp's `.reply`:
     - full width, one per row, with a 7 px gap;
     - min-height 40 px, radius 8, a white fill and a 1 px border;
     - text left-aligned at 14.5 px;
     - on hover, an ink border and a soft offset shadow; on press, 1 px down.
   - **Year replies** carry the level tag at the right, "1 · Novice" to "5 · Expert": muted, 13.5 px, the number in tabular figures.
     - A reply is tagged when it is one of `Rubric.year_replies()`, matched to `Rubric.levels()` by position.
     - `Loop` and `Tools` do not change; they are out of scope.
     - `rubric.ex` changes only if a helper reads clearer there, and it stays pure.
   - **Answer replies** use the same buttons, without a tag.
   - **Order and name.**
     - The tag sits inside the button, after the reply text, in DOM order, so tab order stays lowest level first.
     - The button's accessible name starts with the reply text and names the level, for example "2 to 4 years, level 3, Working". The wording is the implementer's, logged.
   - `phx-value-text` stays the reply text alone. The tag is never sent.
   - The starters in `page_divider/1` use the same stacked buttons, so the panel has one kind of reply button. Their event and ids do not change, and E12 must still pass.
5. **Status dots** (moved from TASK-114's "TASK-110 leftovers").
   - **Busy and retrying.** Re-value the plum halo `oklch(0.36_0.147_340/0.16)` to the Transit line tokens. The pulse stays under `motion-safe`.
   - **Ready.** Give it a state colour the contract allows, with a non-colour cue as well.
     - The contract has no success colour.
     - Signal red is kept to the go button and the current tab.
     - Each hue appears once.

     One compliant answer: a filled ink dot for ready, a pulsing dot for working and a hollow ring for off, with the word always present. The implementer's call, logged.
   - `mark/1`'s doc loses the word "plum".
6. **"I don't know" on a years question** (moved from TASK-114's Group 17 follow-ups).
   - When the run showed code, the panel's own "I don't know" makes six buttons on a years question.
   - Decide whether a years question keeps "I don't know" (the rubric has no line for it), and make the count deliberate.
   - If it stays, it is the last button, with no tag.
   - Log the call, and test the count by element id.
7. **DESIGN.md**, §3.23 Coach panel only.
   - The owner's scope for this task makes it the one exception to the Group 18 rule against editing DESIGN.md.
   - Rewrite these bullets to what this task builds: Status, Messages and Reply buttons, and the "plum mark" and "plum dot" words in the head and rail bullets.
   - Nothing else in DESIGN.md changes. TASK-115 refreshes the rest.
8. **Records.** No new D number.
   - The calls above go in `docs/agent-decisions.md` under a "TASK-116" section, with the owner's words and the date.
   - The work log stays at 196 lines (see Decision above).
9. **Owner list.** One line in `docs/owner-todo.md`: hard-reload `mix dev`, ask the coach to check a level, and look at the bubbles, the bold level name and the stacked year replies at 1440 and in the drawer at 390.

## Comp audit items (2026-12-07; sent to the implementer mid-task)
Comp references are lines in `.impeccable/mocks/decision/transit-line.html`.
- [ ] **Coach header** (comp 282-284, 577): 54 px tall, with a chat-bubble icon and "AI coach" at 17 px bold.
- [ ] **Ask field** (comp 303-309):
  - one line, 46 px tall, radius 10, inset shadow, 15 px text;
  - it may grow on input when a job ad is pasted;
  - placeholder: "Ask the coach or paste a job ad".
- [ ] **Send button** (comp 310-314, 594): 34 px, anthracite, inside the field, with a paper-plane icon.
- [ ] **Year reply wording** (comp 583-587):
  - "Under 1 year, tutorials only", "1-2 years, side projects", "2-4 years, shipped real work", "4-7 years, owned a system" and "7+ years, others rely on me";
  - the level tag sits at the right;
  - each phrase is stored once, in `priv/data/level_rubric.json`, which is added to this task's scope.
- [ ] **The comp's "On" switch** (comp 285-287, 578). The owner decided on 2026-12-07: a real switch the learner controls. TASK-117 builds it after this task, and it replaces the fold. Here, leave room for it at the right of the header, and keep the status as planned.

## Acceptance Criteria
- [ ] **Bubbles.**
  - Each coach reply and `#coach-empty` sits in a white bubble, with the comp's radius and soft shadow.
  - The learner's message is a distinct bubble at the right.
  - Each side has its label, "You" or "AI coach".
  - The `data-role` attributes are unchanged.
- [ ] **Bold.**
  - `**level 3, Working**` renders as bold "level 3, Working", with no asterisks.
  - Heading `#`s and unpaired `**` do not show.
  - Model text is never rendered unescaped: no `raw/1` on unescaped model text in `coach_components.ex`.
  - The replies group's accessible name holds no asterisks.
- [ ] **Prompt.** It asks for plain sentences, with bold only on a level name.
- [ ] **Replies.**
  - A years question shows five stacked, full-width buttons, lowest first, each with its tag "n · Name" at the right. A click sends the reply text alone.
  - Answer replies and the starters use the same buttons, without a tag.
  - Tab order follows the visual order, and no reply wraps as a chip.
- [ ] **"I don't know".** The count on a years question is deliberate, logged and tested by id.
- [ ] **Status.**
  - No hue-340 value is left in `coach_components.ex`.
  - Ready, working and off differ by more than colour, and the word is always shown.
  - No `signal` utility appears in the coach files, and the `design_system_test.exs` guard passes.
- [ ] **Still works.** All of these behave as before:
  - the working state, with the did list and its running line;
  - the log stream;
  - every coach failure notice, with its Try again;
  - AI off;
  - the drawer and the sticky panel.

  `coach_live.ex` stays under about 500 lines.
- [ ] **Tests.** Under standing rule 13, in TDD order, by element id, in `coach_live_test.exs`:
  - a scripted reply with `**level 3, Working**` renders `#coach-text strong` with that text, and `#coach-text` holds no `**`;
  - a reply with `<script>` shows the literal text in `#coach-text`, and there is no `#coach-text script` element. This test passes at base, because HEEx escapes today; it guards the new formatter, and the implementation notes say so;
  - the years test (about :161) is rewritten as a rule change:
    - five buttons, `#coach-reply-0` to `#coach-reply-4`, and none at 5;
    - each with its tag: "3 · Working" on `#coach-reply-2`, "5 · Expert" on `#coach-reply-4`;
    - a click sends its reply text alone;
  - the "I don't know" count on a years question in a run that showed code, by id.

  Merge near-duplicates. No test checks CSS classes or copy.
- [ ] **Checks.**
  - `mix precommit` passes.
  - `mix test --only e2e test/e2e/coach_test.exs test/e2e/failure_rows_test.exs test/e2e/layout_test.exs` passes.
- [ ] **Docs.**
  - DESIGN.md changes in §3.23 only.
  - `docs/agent-decisions.md` and `docs/owner-todo.md` have their entries.
  - `.worklog/README.md` stays at 196 lines.
- [ ] **Commits.** Comments are one line, and only where the why is not obvious. Commits are in the repo's style, with pushes held.

## Implementation Notes
### Implementation Log (implementer, 2026-12-07)
- **Bubbles.** `CoachComponents.message/1` renders the "AI coach" label and a white bubble: radius 4/12/12/12, padding 13x15, 15/1.5 ink, and the new `shadow-msg` token (two soft offset layers). Each turn's reply and `#coach-empty` use it. The learner's message is a `coach-you` bubble (new token, oklch 0.875, flat), radius 12/4/12/12, at the right with "You" above it. `data-role` is unchanged, and the text id is `dom(@turn, "text")`.
- **Bold.** `parts/1` drops a heading's `#`s (only before a space or the line end), splits on non-greedy `**…**` and drops unpaired `**`. HEEx renders each part (`<strong>` or text), escaped. There is no `raw`, and `phx-no-format` keeps the `pre-line` paragraph free of whitespace. The replies group's `aria-label` is `plain/1`, which has no markers.
- **Prompt.** One line: plain sentences, with no headings or lists, and bold only for a level name. The years line now says a reply is "a rubric line's years and depth in brief".
- **Replies.** `reply_button/1` is a full-width stacked button: min-h 40, radius 8, white with a coach-line border, 14.5 px, an ink border and soft shadow on hover, 1 px down on press, and a disabled state. A year reply carries "n · Name" (muted, 13.5 px, tabular number) and the accessible name "<reply>, level n, Name". Starters use the same button with the same ids and event.
- **Year wording** (comp audit). Each level in `priv/data/level_rubric.json` has a `reply` key with the comp's phrase, and `Rubric.year_replies/0` reads it. The panel matches the tag against `Rubric.levels()` `reply`.
- **"I don't know".** `offered/1` keeps exactly the five replies when they are `Rubric.year_replies()`, even in a run that showed code.
- **Status.** Ready is a filled ink dot. Busy and retrying are an ink-2 dot with an ink 14% halo and `motion-safe:animate-pulse`. Off is a hollow ring. No hue 340 and no `signal` remain in the coach files. `mark/1` is deleted: the header and the rail use `hero-chat-bubble-oval-left-ellipsis`.
- **Header** (comp audit). 54 px; the icon (18 px, ink-2) and "AI coach" at 17/700; the status, fold and close are unchanged. The right side is left for TASK-117's switch.
- **Ask field and Send** (comp audit). A one-line textarea: 46 px, radius 10, coach-line border, inset shadow, 15 px, an ink border and ring on focus. The `.CoachCompose` hook grows it on input up to 160 px. Send is a 34 px `shell` square with `hero-paper-airplane`, inside the field at the bottom right. Stop takes the same square with `hero-stop-solid` and a visually hidden "Stop". The placeholder is "Ask the coach or paste a job ad".
- **DESIGN.md** changed only in §3.23: Head, Folded, Rail label, Status, Messages, Reply buttons and Compose.
- **Tests** (`coach_live_test.exs`; all failed at base 755d3d1, run before implementing):
  - NEW "the coach's bold shows as bold…": no `#coach-text strong` at base.
  - NEW "the coach's text is escaped inside and outside bold": at base it fails only because `#coach-text` and the bold split are new. The escaping it guards already held at base (HEEx).
  - REWRITTEN years test (rule change): at base there is no "1 · Novice" tag, and the reply was "7 years or more".
  - NEW "a years question in a run that showed code offers the five rubric replies, without I don't know": at base there is no "5 · Expert" tag, and `#coach-reply-5` held "I don't know".
  - `test/switchback/coach/tools_test.exs`: the years list is updated to the comp's phrases (TASK-108's pin). At base it fails because the old wording was returned.
  - No e2e file is changed.
- **Checks.** `mix precommit`: 975 passed (17 doctests, 20 properties, 938 tests), 55 excluded. E2E `coach_test`, `failure_rows_test` and `layout_test`: 19 passed. Full `mix test --only e2e`: 31 passed. One untouched test ("a busy API during a skip check…", a 100 ms `assert_receive`) failed once in the first focused run, right after a full compile, and passed in every run after.
- **Detector.** `impeccable detect` on the three changed UI files (regex mode): 0 findings. The URL scan on a :4010 dev server (PID 8195, stopped by PID) reached only Start, which has no coach: 0 findings, which says nothing about the coach.
- **Screenshots**, taken with the e2e harness and a scripted coach at 1440x900 and 390x844 (drawer): the bubbles, the bold level name, the five stacked year replies with tags, the empty bubble, the field growing to three lines, the busy state (Stop square, pulsing halo, the placeholder on one line) and the stacked starters. They match the comp's coach column. The temporary shot tests were restored with `git checkout`.

## Commits
4329fcb6e2488e9d82328203cbc88b3eead18050
b3c6f87739d34748f161c3fa276af7eff6c777ec

## Coordinator's hand capture at base
- The capture ran in a scratch detached worktree at 755d3d1, with the tip's two test files copied in, `MIX_DEPS_PATH` and a separate `MIX_BUILD_ROOT`. That worktree has since been removed. The red-run.sh entries come from a run with `--project-root=<task worktree>`.
- `mix test --exit-status 1` on the two files gave 5 failures (110 of 115 passed):
  - coach_live_test:
    - "the coach's text is escaped inside and outside bold": a guard. The escaping already held at base; the test fails there only because `#coach-text` and the bold split are new.
    - "the coach's bold shows as bold, with no Markdown markers…"
    - "a years question in a run that showed code offers the five rubric replies, without I don't know"
    - "a years question shows one reply per rubric line with its level, and sends the reply alone"
  - tools_test:
    - "offer_replies kind years sends one reply per rubric line, whatever the model wrote": the TASK-108 pin of the labels, now the comp's phrases.

## Merge Evidence
- The coordinator checked:
  - every file is in scope;
  - the author email;
  - the blank line after each subject;
  - there is no `raw(` in coach_components.ex;
  - no e2e file changed;
  - the work log is untouched.
- Worktree results: `mix precommit` 975 passed (17 doctests, 20 properties, 938 tests), 55 excluded; `mix test --only e2e` 31 passed.
- One known flake was seen once and passed on every rerun: "a busy API during a skip check…", with its 100 ms `assert_receive`.

Coordinator notes:
- **Base SHA.** At claim, set it to TASK-111's merge commit on the feature branch.
- **New files.** If one is needed, add its exact path to `Files modified` before the first write, and log it.
- **Red runs.**
  - Every test file with a real net change needs a genuine failing run at the base. `coach_live_test.exs` fails at base through the bold and years tests. The escape test passing at base is expected.
  - E2E files that change need a hand capture.
  - Never pad a test to satisfy the check.
- **Comp files** live only in the main tree (gitignored). A worktree implementer reads them by their main-tree path.
- **Processes.** Stop only your own processes, by PID. Never `pkill -f` or kill by port.
- **TASK-114** no longer carries the coach dots or the "I don't know" count. They are here.

## Red-Run Evidence
<!-- red-run.sh:begin — generated block; a capture MERGES by test file: it replaces the entry for every file it names and leaves every other file's entry standing -->
- red-run: test/switchback/coach/tools_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 755d3d194b3920b9ce0deea3378cc398de3f5ce3
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/tools_test.exs test/switchback_web/live/coach_live_test.exs` in a detached worktree at `755d3d194b3920b9ce0deea3378cc398de3f5ce3`; 2 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 8s
  - captured-by: scripts/red-run.sh at 2026-12-07T15:26:33Z
- red-run: test/switchback_web/live/coach_live_test.exs :: case "(no FAIL: line reported for this file)"
  - pre-change-ref: 755d3d194b3920b9ce0deea3378cc398de3f5ce3
  - result: FAILED (exit 1) — the file exited non-zero without naming a case
  - attribution: per-file section absent; the runner named no case for this file
  - run-context: the run printed no FAIL: line at all, so there was no case to borrow
  - capture: `mix test --exit-status 1 test/switchback/coach/tools_test.exs test/switchback_web/live/coach_live_test.exs` in a detached worktree at `755d3d194b3920b9ce0deea3378cc398de3f5ce3`; 2 changed test file(s) copied in; runner resolved OUTSIDE the pre-change tree: PATH resolved 'mix' to /opt/homebrew/bin/mix — a shared runner no commit of this repository pins, run as configured; runner exit 1 in 8s
  - captured-by: scripts/red-run.sh at 2026-12-07T15:26:33Z
<!-- red-run.sh:end -->
