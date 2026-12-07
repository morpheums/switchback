# DESIGN.md: Switchback design system

Source: `docs/design/learning-path.html` and `docs/design/screens.html`, as redesigned in TASK-061 after the owner's review (work log D12), and `docs/design/states.html`, the gallery of every state and message (UX-61). Everything here is read from those three files.

- Light theme only.
- No daisyUI, no `@apply`.
- `docs/design/improvements.md` lists the UX-n items and the task that builds each.

## Clean and readable (owner's rule)

The owner, on the route rows (3.13): "This design is the way, love it, this is what I meant when I said clean and readable." Every screen follows these rules (UX-56). Each line ends with the test a reviewer applies.

1. **Fixed grids.** Lists are tables or one shared grid: equal row heights, columns aligned. Test: a ruler down any column edge touches the same edge in every row.
2. **Figures right-aligned,** Geist tabular numbers, with the unit in the cell or the column head, written the same way everywhere ("14 h", "0 → 3"). Test: the ones digits line up.
3. **No drawn lines between items.** Relationships are inline badges, chips or small bars inside a row. Charts keep their axes and gridlines. Test: no line or arrow starts on one item and ends on another.
4. **One primary action:** the plum continue field. Start has nothing to continue yet and offers a choice of three equal ways in, so it has no single primary: each option card holds one button, all three in the same plum style (3.27). Test: one plum button on a stage screen; on Start, three identical buttons, one per card.
5. **Detail on request:** folded rows, counts with "Show them", hover, focus or pin. Test: no row is taller than its neighbours until someone asks.
6. **Legends inline above** what they explain, never floating beside it. Test: the key sits in the card head, or in the column head.
7. **States by shape and fill as well as colour.** Test: in greyscale, every state still reads.
8. **Every number agrees** with the others on the screen, and totals add up. Test: sum the column and compare it with the lede.
9. **No boxes around secondary matter.** It sits on the endpaper; only the hero is a white page. Test: one card per screen (on Start, the three option cards, which together are its hero), plus popovers and state notices.
10. **Text left-aligned and short;** one line where one line will do. Test: no data cell wraps at 1440 px or 1920 px (the same layout at 2560 px, with gutters).

## 0. Direction: a technical book

Each stage is a chapter of one book about the learner:

- The shell is the cover band.
- The hero sits on a white page, laid on a warm grey endpaper; secondary matter sits on the endpaper itself.
- The AI coach has its own cool room beside them, from Skill profile on. Start has no coach.
- One saturated plum field per stage page holds the only primary action. Start, with nothing to continue yet, offers three equal ways in instead, each a white card with the same plum button.
- A bookmark ribbon marks where to continue. Start has none.

The owner's four complaints, and the rules that answer them:

| Complaint | Rule |
|---|---|
| Too much data | **Progressive disclosure.** Each screen shows its conclusion in one sentence (the lede) and its hero. Detail opens on request, one item at a time. The goal is one running-head line, not a band. |
| Every section is the same colour | **Each job has its own surface**: plum-ink shell, warm ground, white cards, sunken wells, the cool coach, and one plum continue field. They read apart before any text is read. |
| Not clear what to click next | **One continue field per stage page**, top right of the chapter head, holding the one primary button. The ribbon marks the same place in the tabs and in lists. Start has no continue field and no ribbon: it offers three equal ways in, side by side, each with its own button in one shared style (UX-58). |
| Empty area beside the text | **The width has a job.** The chapter head is two columns (lede and continue field); Start's is one reading column, with the three option cards and "How it goes" using the full width under it: Start has no coach. Cards span the work width, and wide grids give every column a job. From Skill profile on, the coach is a full-height column that folds to a 52 px rail. |

These principles settle open questions:

- one hero graphic per stage, never two side by side;
- colour is never the only signal;
- every number carries its reason;
- the AI is a colleague, not a gate (PRODUCT.md).

## 1. Tokens

### 1.1 `@theme` for `assets/css/app.css`

`--color-*: initial` removes Tailwind's stock palette, so no stock colour can leak in. The colour, radius and shadow names map 1:1 to the mocks' custom properties. The mocks write line-heights and font weights as literal values; the tokens below are what the app uses.

```css
@theme {
  --color-*: initial;
  --color-white: oklch(1 0 0);

  /* surfaces: each job has its own ground */
  --color-ground: oklch(0.948 0.005 75);
  --color-page: oklch(1 0 0);
  --color-sunken: oklch(0.965 0.02 340);
  --color-shell: oklch(0.25 0.065 340);
  --color-shell-hover: oklch(0.31 0.075 340);
  --color-on-shell: oklch(0.97 0.008 340);
  --color-on-shell-muted: oklch(0.80 0.035 340);
  --color-ribbon: oklch(0.82 0.09 340);
  --color-coach: oklch(0.935 0.018 245);
  --color-coach-line: oklch(0.86 0.02 245);

  /* ink and lines */
  --color-ink: oklch(0.21 0.02 340);
  --color-ink-2: oklch(0.32 0.02 340);
  --color-muted: oklch(0.45 0.02 340);
  --color-line: oklch(0.915 0.006 340);
  --color-line-strong: oklch(0.80 0.01 340);
  --color-line-graph: oklch(0.66 0.015 340);

  /* plum: the continue field, missing skills, the route */
  --color-primary: oklch(0.36 0.147 340);
  --color-primary-hover: oklch(0.30 0.14 340);
  --color-primary-tint: oklch(0.935 0.04 340);
  /* level-1 is 4.2:1 on white, 3.8:1 on sunken, 3.4:1 on primary-tint; the rest are darker */
  --color-level-1: oklch(0.60 0.12 340);
  --color-level-2: oklch(0.565 0.128 340);
  --color-level-3: oklch(0.49 0.137 340);
  --color-level-4: oklch(0.425 0.143 340);
  --color-level-5: oklch(0.36 0.147 340);
  --color-primary-soft: oklch(0.88 0.06 340);
  --color-on-primary-muted: oklch(0.90 0.035 340);

  /* data states */
  --color-known: oklch(0.38 0.02 340);
  --color-target: oklch(0.47 0.11 165);
  --color-target-ink: oklch(0.40 0.10 165);
  --color-target-tint: oklch(0.965 0.03 165);
  --color-partial: oklch(0.72 0.15 78);
  --color-partial-tint: oklch(0.955 0.06 88);
  --color-partial-edge: oklch(0.55 0.13 70);
  --color-partial-ink: oklch(0.40 0.09 70);
  --color-transfer: oklch(0.50 0.15 258);
  --color-transfer-tint: oklch(0.965 0.02 258);
  --color-danger: oklch(0.45 0.16 25);
  --color-tip-em: oklch(0.88 0.05 340);
  --color-tip-text: oklch(0.93 0.01 340);
  --color-tip-small: oklch(0.82 0.01 340);

  --font-sans: "Geist", "Geist Variable", ui-sans-serif, system-ui, -apple-system, "Segoe UI", "Helvetica Neue", Arial, sans-serif;

  --text-tick: 11px;
  --text-caption: 12px;
  --text-small: 13px;
  --text-base: 14px;
  --text-base--line-height: 1.5;
  --text-title: 16px;
  --text-lead: 17px;
  --text-lead--line-height: 1.5;
  --text-page: 34px;
  --text-page--line-height: 1.1;

  --font-weight-normal: 400;
  --font-weight-medium: 500;
  --font-weight-label: 550;
  --font-weight-semibold: 600;
  --font-weight-heavy: 650;

  --radius-xs: 4px;
  --radius-sm: 6px;
  --radius-md: 8px;
  --radius-lg: 12px;
  --radius-full: 999px;

  --shadow-card: 0 1px 2px oklch(0.2 0.04 340 / 0.06), 0 2px 8px -4px oklch(0.2 0.04 340 / 0.08);
  --shadow-continue: 0 14px 28px -16px oklch(0.36 0.147 340 / 0.7);
  --shadow-pop: 0 8px 24px -6px oklch(0.2 0.05 340 / 0.22), 0 2px 4px oklch(0.2 0.05 340 / 0.10);
  --shadow-raised: 0 1px 3px oklch(0.2 0.05 340 / 0.16), 0 0 0 1px oklch(0.80 0.01 340);
  --shadow-bar: 0 2px 5px -1px oklch(0.36 0.147 340 / 0.4);
  --shadow-input-focus: 0 0 0 3px oklch(0.21 0.02 340 / 0.10);

  --ease-out: cubic-bezier(0.25, 1, 0.5, 1);
}
```

Spacing keeps Tailwind's `--spacing: 0.25rem`. The reference uses 2 to 64 px in 4 px steps, plus 6, 10, 14 and 18 (`p-1.5`, `p-2.5`, `p-3.5`, `p-4.5`).

### 1.2 Plain `:root` variables

```css
:root {
  --pad: 32px;        /* page gutter; 18px under 760px */
  --shell-h: 56px;
  --coach-w: 360px;   /* 336px at 1366px and below; drawer under 1180px */
  --rail-w: 52px;
  --frame-max: 1600px;  /* the one box the shell contents, work area and coach sit in */
  --z-sticky: 10; --z-shell: 20; --z-tip: 30; --z-drawer: 35; --z-pop: 40;
}
```

### 1.3 Old names to new

TASK-007 shipped the TASK-006 tokens. Rename them in the restyle (UX-40):

| Old | New |
|---|---|
| `--color-bg` | `--color-page` |
| `--color-surface` | `--color-sunken` for wells and hover; `--color-ground` for the body |
| `--color-primary-on-lvl` | `--color-on-primary-muted` |
| `--text-badge`, `--text-note`, `--text-meta`, `--text-prose`, `--text-button-lg`, `--text-section`, `--text-display` | Removed. Use `tick`, `caption`, `small`, `base`, `title` and `page`. The 15 px primary button and the 13.5 px coach prose stay literal values. |
| `--radius-hair` to `--radius-family` (12 names) | `xs` 4, `sm` 6, `md` 8, `lg` 12, `full`. Graph shapes keep their literal radii in SVG. |
| `--shadow-primary`, `--shadow-primary-hover` | `--shadow-continue` on the field. The white button carries its own small shadow. |
| `--coach-w: 348px` | `360px` |

New tokens:

- `ground`, `page`, `sunken`
- `shell`, `shell-hover`, `on-shell`, `on-shell-muted`
- `ribbon`
- `coach`, `coach-line`
- `shadow-card`
- `--shell-h`, `--rail-w`

### 1.4 Type

- Geist for everything, self-hosted as the variable woff2 (`priv/static/fonts/GeistVF.woff2`, `font-display: swap`). The reference pages load the same file by relative path.
- `tabular-nums` on `body`.
- Body text is 14/1.5.
- Headings use `text-wrap: balance`; paragraphs use `pretty`.

| Role | Spec |
|---|---|
| Page heading `h1` (the stage name, or the Start question) | `page` 34 / 650 / -0.025em |
| Lede (the stage's conclusion) | `lead` 17 / 400, ink-2, max 54ch. Only the key figure is bold (ink 600); savings in transfer 500. |
| Continue field heading `h2` | `lead` 17 / 600 / -0.012em |
| Card heading `h2` | `title` 16 / 600 |
| Step title `h3` | `title` 16 / 600 |
| UI text, buttons | `small` 13 / 550 |
| Running head, meta, captions | `small` or `caption`, muted. Names in ink 600. |
| Axis ticks, badges, levels | `tick` 11 / 600 to 650 |

No eyebrow or kicker text above headings.

### 1.5 Colour meaning (fixed)

| Token | Means | Never used for |
|---|---|---|
| shell | the cover band (brand, stage tabs, account) | anything inside the work area |
| ribbon | "continue here": the bookmark on a tab, on the continue field and on the current step | decoration, counts |
| primary (plum) | the continue field, Start's three option buttons, missing skills, step badges, the route | navigation, chips, borders, links |
| coach | the AI coach's room (from Skill profile on), and the rule-check box that speaks in its words | page content |
| known (graphite) | a skill you have | |
| target (green) | at target, done, AI on | decoration, success toasts |
| partial (amber) | a part-way skill. Amber never carries text itself. | warnings |
| transfer (blue) | time saved by what you know | links |
| danger | the outline of the one destructive button (Start over), a field error and its 2 px border, an action failure in its card, the error summary's border, the folded rail's failure dot and label, the icon of an app-wide failure bar, and the icon for a rejected key or a crash (3.29) | missing skills, fills, toasts |

### 1.6 Contrast

These ratios are approximate: they come from OKLCH lightness cubed, measured against the ground named.

**Text:**

- ink on page: 17.8
- ink-2: 12.8
- muted: 7.5 on page, 6.4 on ground, 6.7 on sunken (plum wash), 6.1 on primary-tint, 6.1 on coach
- ink-2 on coach: 10.5
- on-shell on shell: 14.6
- on-shell-muted on shell: 8.5
- white on primary: 10.9
- on-primary-muted on primary: 8.1
- primary on the white button: 10.9 (9.8 on its tint hover)
- target-ink: 8.6
- transfer: 6.1
- danger: 8.1

**Graphics:**

- ribbon on shell: 9.2; ribbon on primary: 6.2
- line-graph: 3.1
- transfer bar fill on page: 6.1 (the percentage beside it carries the value as text)
- partial-edge: 5.0 (it carries the 3:1 for amber shapes)

**Dimming** (connected views, 3.14) is by colour, never by opacity:

- plum fills fall back to `primary-soft` with ink-2 text (8.7), and amber to `partial-tint` with ink (15.6);
- transfer text and bars fall back to muted (6.8 on the transfer tint) and line-graph;
- dimmed shapes keep a line-graph ring (3.1), so they stay visible;
- names in dimmed rows go to ink-2; keys and column heads never dim.

Recheck the shipped pages with a real contrast tool (see owner-todo).

### 1.7 Motion

- **One authored moment.** Schedule spans draw in left to right: 620 ms, with a 110 ms stagger.
- **Everything else is state feedback.** 140 to 240 ms with `--ease-out`: chevrons rotate, the coach folds (the grid column animates in 240 ms), the drawer slides, the tip fades.
- **Errors arrive once.** An action failure fades and slides 3 px into place in 150 ms. Nothing shakes.
- **Reduced motion.** `prefers-reduced-motion: reduce` stops all animation and makes transitions instant.

## 2. Layout

- **Body.** On `ground`. The shell is sticky at the top. Its fill and bottom rule run the full window width. Its contents sit in a capped inner box (`#shell-inner`), the same width and position as the frame.
- **Frame.** One box, `max-width: var(--frame-max)` (1600 px), centred with `margin-inline: auto`, holding the work area and the coach. Grid `minmax(0,1fr) var(--coach-w)`; folded, `minmax(0,1fr) var(--rail-w)`. The cap sits on the container, so the fold animation is unaffected. The coach column stretches the full page height in `coach`, with its left rule. Its inner box is sticky under the shell, at viewport height. No ancestor of the frame may set `overflow`. Wider than the cap, the gutters stay `ground`. The toast anchors at the frame's bottom-left. The drawer stays at the window's right edge. On Start the frame is one column in the same box: no coach, no rail, no drawer toggle.
- **Main.**
  - Padding `18px var(--pad) 56px`; a flex column with a 20 px gap.
  - Order: running head, optional banner, chapter head, hero card, secondary cards.
- **Chapter head.**
  - Grid `minmax(0,1fr) minmax(360px,440px)`, gap 40.
  - At 1280 the right column narrows to 340 to 400. Under 900 it is one column.
  - Left: the `h1` and the lede, plus any small context the stage has, such as the week strip.
  - Right: the continue field.
- **Start.** No running head, no continue field and no coach: the work area takes the full width under the shell. Top-aligned: the main area's top padding is 64 px, so the `h1` sits where it sits on the stage pages (18 px padding, the running head and the 20 px gap). The `h1` and the lede keep a reading column of at most 640 px. The three option cards (3.27) follow 28 px below the lede, on a three-column grid across the work width with a 20 px gap. "How it goes" follows 20 px below on the endpaper, then the footnote. Nothing is centred vertically. Under 960 px the cards stack in one column at most 640 wide, 16 px apart. Under 760 px the top padding is 28 px and the card buttons go full width.
- **Under 1180 px.** On every page but Start, the coach becomes a right drawer (`min(380px,100vw)`, `--z-drawer`, `shadow-pop`), opened by "AI coach" in the shell.
- **Under 760 px.** Things stack. The shell wraps its tabs to a second row. The schedule scrolls inside its card.

## 3. Components

Each component lists, where they apply: markup, tokens, states, the non-colour signal, keyboard and ARIA.

### 3.1 Shell (cover band)

- **Bar.** A 56 px `<header>` with `shell` fill, gap 28, padding `0 var(--pad)`.
- **Brand link.** The switchback mark in `ribbon`, then "Switchback" at 16/650 in on-shell.
- **Stages.** `<nav aria-label="Stages">` of four `<.link navigate>`: Skill profile, Gap analysis, Learning path, Progress check.
- **Right side.** The drawer toggle (under 1180, and never on Start) and the account button (a 28 px avatar on a 14% on-shell disc).
- **Tab.** A 20 px index circle and a label; padding `0 14px`, full height.
  - Done: a tick on a 14% on-shell disc, with sr ", done".
  - Current: an on-shell filled circle with a shell-coloured number, the label at 600 in on-shell, a 3 px on-shell underline, and `aria-current="page"`.
  - Upcoming: an outlined circle and an on-shell-muted label.
  - Hover: `shell-hover` fill; the label turns on-shell.
  - Focus: a 2 px on-shell ring, inset 4.
  - Never disabled (UX-2).
- **Ribbon.** On the tab that holds the place to continue (3.2), with sr ", continue here".
- **Account popover.** "Copy resume link" (a toast confirms: "Resume link copied. Open it in another browser to pick up here."), and "Start over", which opens the one dialog (3.29). Esc closes it and returns focus.

### 3.2 Bookmark ribbon

- **Shape.** 12 x 18 px in `ribbon`, with `clip-path: polygon(0 0,100% 0,100% 100%,50% 74%,0 100%)` and `aria-hidden`.
- **Placement.** It hangs from a top edge: the stage tab (over its number, left 18 px), the continue field (right 22 px), or the current step row (left -10 px).
- **Which tab.** Exactly one tab carries it, so there is one answer to "where do I continue":
  - on a page whose continue field holds today's session (Learning path, Progress check), the current tab;
  - on any other page once a path exists, Progress check;
  - before a path exists, the next stage to complete.
- **Not on Start.** Nothing exists to continue there, so no tab and no field carries it.
- **Never the only signal.** The tab says ", continue here" to screen readers, and the field and the step say "Today".

### 3.3 Running head

- One line at 13 px muted, with `flex-wrap` and gap `4px 18px`.
- It reads "**Ana**, from **TypeScript (Node.js)** to **Backend developer, Elixir**".
- Then the distance meter: three 14 x 6 segments (filled ink-2 against line-strong), the word in ink 600, and its effect.
- Then a quiet "Change goal" link (UX-3).
- Variants:
  - before a goal: "No goal yet" and "Set a goal";
  - on the Goal screen itself: a link back to Skill profile.

### 3.4 Chapter head and lede

- The `h1` is the stage name (UX-1).
- The lede states the stage's conclusion, with its numbers, in one or two sentences. Only the key figure is bold. For example: "Six steps to the role. You finish on **Fri 13 Aug 2027**: 36 weeks at 20 minutes a day, Mon to Fri. What you already know skips three skills and saves 49 h." (49 h in transfer).
- The lede replaces the old finish summary, the credit pill and the goal band. Each number appears once.

### 3.5 Continue field

- **Container.** `<section aria-labelledby>` with `primary` fill, radius lg, padding `18px 20px`, `shadow-continue`, and the ribbon top right.
- **Content.**
  - heading: `lead` 17/600 white;
  - meta line: 13, on-primary-muted;
  - optional focus line: 13, white;
  - action row: min-height 44, with `aria-live="polite"` where its state changes.
- **Primary button `.btn-go`.**
  - 44 px, padding `0 18px 0 16px`, radius md;
  - white fill, primary text at 15/650, a small plum shadow;
  - hover: `primary-tint` fill and a 1 px lift;
  - focus: a 2 px white ring, offset 3.
- **Secondary action.** A white underlined link, or `.btn-ghost` (36 px, with a 45% white border).
- **One per stage page.** Section 4 gives each screen's content. Start has none: it offers three equal ways in (3.27).
- **States of today's session** (Learning path and Progress check):
  - default: "Done for today" and "Done early with Elixir";
  - logged: a tick, "Logged: Elixir, session 1 of 84", "Next session Tue 8 Dec." and Undo;
  - confirm early: an effect sentence, "Mark Elixir done" and Cancel;
  - planned time used: "Done, or need more?", "You have done the 84 sessions planned for Elixir.", with "Done with Elixir" and "Need more time" (UX-29);
  - confirm early, in full: "Mark Elixir done now? Its 81 remaining sessions drop out and Phoenix starts today. Your profile gets Elixir at level 3.";
  - step completed: one line, "Elixir is now level 3 in your Skill profile" (UX-30);
  - loading: the button keeps its width and shows a spinner, with `aria-busy`;
  - error: a white line with an icon, "Could not save. Nothing changed.", and "Try again";
  - finished: "All steps done. Finished Fri 13 Aug." and "6 steps, 60 h, from Mon 7 Dec 2026.", with no button.

### 3.6 Card

- A white page on the ground: `page` fill, a 1 px `line` border, radius lg, `shadow-card`.
- **Head row.** Padding `14px 20px 12px`. It holds the `h2` (16/600), a key or a status, and tools pushed right (`margin-left: auto`).
- **Body.** Padding `0 20px 18px`.
- **One white page per screen.** The hero is the card. On Start the hero is the three option cards (3.27), which work as one set. Secondary matter (the steps list, have against need, the next-step line, the "Change goal" strip) sits on the endpaper with no card chrome (`.card--plain`), separated by line-strong hairlines.
- **No nesting.** Cards never nest. Inside a card, grouping uses a `sunken` well (the budget drawer) or rows with hairlines. Popovers float above and are not cards.

### 3.7 Buttons on page surfaces

| Variant | Spec |
|---|---|
| Default `.btn` | 32 px, padding 0 12, radius md, page fill, line-strong border, ink 13/550. Hover: sunken fill and a muted border. With `aria-expanded="true"` it keeps the sunken fill with an ink-2 border, and its chevron turns. |
| Small | 26 px, padding 0 9, 12 px |
| Quiet | no border, ink-2, an underline in line-strong at offset 3; hover sunken |
| Danger | the default with danger text |
| Icon | 32 x 32, radius sm, transparent; hover 6% ink |
| Send | 34 x 34, radius md, ink fill, a white arrow; disabled line-strong |

- No plum button exists outside the continue field, except the three option buttons on Start (3.27), which share one style.
- Disabled controls use `disabled` and show `not-allowed`. Their reason is always nearby.
- Focus: a 2 px ink ring, offset 2.
- Every target is at least 24 x 24.

### 3.8 Disclosure

- Detail opens on request, and only one item at a time in a list.
- The trigger is a default or icon button with a chevron and `aria-expanded`. The panel follows it in the DOM.
- Used for:
  - the budget drawer;
  - step rows and skill rows;
  - "What changed" in the banner;
  - "Show them" and "Add a skill" under and over the route rows on Gap;
  - "Change goal" on Goal.

### 3.9 Budget drawer

- **Trigger.** A default button in the schedule card head reads the current budget: "20 min a day · Mon to Fri", with a chevron.
- **Open.** A `sunken` well (radius md, padding `14px 16px`) under the head holds:
  - minutes a day: a `fieldset` segmented control of 20, 30, 40 and Other, on a page track, with the checked option in ink and white text. Other shows a 36 px "Minutes" field for any value from 10 to 240, the range the coach can also set;
  - study days: a `role="toolbar"` of seven 32 x 28 toggles with `aria-pressed`, off days struck through, one tab stop and arrow keys;
  - a note: "At 40 minutes a day you would finish on **Fri 9 Apr 2027**.";
  - the calendar export, as a quiet small button (UX-27).
- **Ghost marker.** The 40-minute marker shows on the chart only while the drawer is open.
- **Guard.** Turning off the last study day is refused: the day stays on, and a polite line with an info icon says "Keep at least one study day."
- **Error.** Minutes outside 10 to 240 get the field error (3.29): "Enter 10 to 240 minutes." The schedule keeps the last good budget until it is fixed.

### 3.10 Schedule chart (hero of Learning path)

- **Grid.**
  - A sticky 150 px label column, and the plot (min 540, scrolling inside its frame).
  - Rows: a flag band (30), the month axis (22), one 40 px track per step, then a bottom band. The band is 34 when the ghost or the "weeks you get back" caption shows, else 10.
  - The label column carries badge and name only; hours live in the step rows.
  - There is no week-number row. Week columns are a 1 px repeating line.
- **Label row.**
  - step badge, 20 px:
    - primary with a white number;
    - partial: amber with an ink number and a partial-edge ring;
    - done: target with a tick;
  - the skill icon (16 px, 3.28), then the name at 13/550. Under 760 px the label column drops the icon so the names stay whole.
- **Bar.** A button: top 8, height 24, radius 5.
  - The fill is the real length: primary with `shadow-bar`. The date label ("7 Dec → 1 Apr", 12/550) sits inside when it fits.
  - When knowledge saves time, a dashed `transfer` segment continues the bar to its no-credit length. Its label ("−9 h · Express.js", falling back to "−9 h", UX-6) shows on hover, focus and pin.
  - Partial bars are amber with ink text.
  - Today's session is a white 16 px disc with a plum "1", at the start of the first bar.
- **Labels outside a bar.** When a label does not fit inside, it sits outside on a page-coloured halo and never crosses the finish line (UX-8). It appears only on hover, focus or pin.
- **Markers.**
  - today and finish: 2 px ink lines with ink flags ("Today · Mon 7 Dec", "Finish Fri 13 Aug 2027");
  - the ghost: dashed muted, with an outlined flag, shown only while the drawer is open;
  - "weeks you get back": a 12% plum hatch with its caption (UX-7).
- **Card head.** The key, inline above the chart: study time, saved by what you know, part-way (the same word as the route rows). History opens from a "v2 History" button beside the budget button.
- **Keyboard and ARIA.** Unchanged from the previous look:
  - the plot is one tab stop, a `role="group"` with a sentence label;
  - arrows, Home and End move between bars; Enter or Space pins; Esc clears;
  - each bar's `aria-label` is the full sentence, and `aria-pressed` reflects the pin.
- **Fit.** Label fit is decided on the server against a 728 px reference plot width (UX-32).

### 3.11 Work card: Steps (Learning path)

- **Head.** "Steps 6" as an `h2` (16/600, the count in muted 500). There is no tab: the skill map was removed after the owner's review (D12), and its "needs first" and "helped by" facts live in each open step (3.12). The schedule stays the one hero.
- **Column heads and total.** A head row ("Step", "Level", "Dates", "Time", 12/550 muted, a line-strong rule under it, `aria-hidden` because each row names its own cells) and a footer line, "In all 60 h", which sums the steps not yet done and matches the Gap analysis total.
- **Pin line.** "Pinned: Phoenix · Clear" sits beside the heading while a step is pinned.
- **Surface.** The work card is plain: the steps sit on the endpaper.

### 3.12 Step rows: a contents page

- **List.** `<ol class="toc">` with one tab stop. Rows are separated by hairlines inset 8 px.
- **Row.** One grid for the head, every row and the total: `26px minmax(0,1fr) 64px 112px 52px 32px`, min-height 48:
  - the badge;
  - the skill icon (18 px, 3.28) and the `h3` name, then the "Moved by the AI coach" chip when the current version moved it (icon only under 760 px, its words kept for screen readers);
  - the level change at 13 ink-2 ("0 → 3");
  - dates on a `44px 20px 46px` sub-grid, start right-aligned, the arrow centred, end left-aligned: "**Today** → 1 Apr", with Today in primary 650, or "2 Apr → 31 May";
  - hours at 13/600, right-aligned;
  - a chevron button.
- No leader dots: the fixed columns carry the eye across.
- **Current step.** It carries the ribbon on its left edge and "Today" in its dates. All rows start folded; the continue field already shows today's focus, so the current row never repeats it.
- **Opening.** Opening another row closes the open one: one open at a time.
- **Open row.** It becomes a white page (`page` fill, `shadow-card`), and its detail sits inside without a box of its own:
  - the route facts, a `<dl>` of two lines with 12 muted terms: **Needs first** (small step badges with icons and names, or "Nothing") and **Helped by** (the known skill's icon, name and level, its family as a quiet label, a 72 px transfer bar and the percentage; "You're at level 2 already" for a partial step; or "Nothing you know");
  - the math, now without the reason the facts already give ("23 h base − 9 h = 14 h", the saving in transfer 600);
  - the why, max 62ch;
  - "Move up" and "Move down" as default buttons. The moved chip lives in the row, not here, and a done step says so in its badge and dates.
- **Rule check after a move.** A box in the coach's colours (`coach` fill, `coach-line` border) titled "Same rule as the AI coach", giving the refusal or push-back in the coach's words. A refusal names the chain under it, "Chain: Phoenix needs Elixir", with step badges and icons, and offers OK, which returns focus to the Move button. Recommended rules offer "Move anyway" and "Keep the order". Esc dismisses. Focus goes to the step after a keyboard move, and to the box's first button after a pressed Move button.
- **States.**
  - hover and focus: the step lights everywhere (3.14);
  - hover: `sunken`;
  - pinned: `primary-tint`;
  - done: a target badge with a tick, "Done early · marked today", no math.
- **Keyboard.**
  - Up and Down move; Enter or Space opens and pins; Alt with an arrow moves the step; Esc clears.
  - The hint line shows only while the list has focus (UX-25).
  - A status line with Undo announces each saved move.

### 3.13 Route rows (hero of Gap analysis)

The skill map was replaced by route rows at the owner's request after the review of 5 Dec (D12, UX-55). The map placed things differently per family, hung labels on borders, looped arrows and drew lines nobody explained. Route rows put the same facts in one fixed grid.

- **Element.** A real `<table>` inside a section card titled "Your route", with a visually hidden `<caption>` that names the columns and the keys. Column heads are `<th scope="col">`; each step's first cell is `<th scope="row">`.
- **It is also the have-against-need chart** (design 5.10, artboard 4). The separate list under it was merged in by the principles pass (UX-56), because it repeated every row's hours, reason and prerequisite.
- **Columns** (`table-layout: fixed`, min-width 900, Geist with tabular figures, 13 px):

| Column | Width | Content |
|---|---|---|
| Step | 19% | The step badge, the skill icon (18 px, 3.28) and the name at 16/600, inside one button (the row's handle) |
| Have → need | 132 px | The 0 to 5 level meter (3.17): held cells filled in the level colour (3.17), cells still to learn outlined 1.5 px in primary (partial-edge for a part-way step), the rest empty with a line-strong ring; then "0 → 3" at 13 ink-2. Screen readers hear "level 0 of target 3". |
| Needs first | 13% | A 20 px step badge, the icon and the name, at 13/550 ink-2, for each hard prerequisite. No arrows. |
| Helped by what you know | the rest | An inner grid, at most 400 px, `minmax(7.5rem,1fr) minmax(0,96px) 52px`: the known skill's icon, then its name and level on one line (13/550 ink, the level in muted 600) and its family under them as a quiet 12 muted label ("JavaScript family"), never a box. The 7.5rem floor keeps a name like "PostgreSQL" whole at 1280 and 1440 with the coach open; a longer name ellipsizes and carries its full name as a tooltip. Then a transfer bar up to 96 x 6 (page fill, line-strong ring, transfer fill at the percentage), dropped when the cell is under 15rem, since it repeats the number; then the percentage in transfer 600. A checked credit adds a 14 px `check-badge` icon after the percentage, named and titled "checked" or "reported by your coding agent"; a generic estimate is visually hidden text. Learning path keeps the credit as inline text. |
| Saves | 84 px, right | "−9 h" in transfer 600 |
| Time | 72 px, right | "14 h" in ink 600 |
| (Remove) | 48 px | A 32 px icon button, "Remove Phoenix from the goal". It is outside the row's pin handle; clicking it never pins. |

- **Rows.** Route order. Every row is 52 px tall with a hairline under it; text never wraps (it ellipsizes), so rows never change height.
- **States**, never by colour alone:
  - new: plum badge with its number, level from 0, and ", new" for screen readers;
  - part-way: amber badge with the partial-edge ring, a level from above 0, "You're at level 2 already" in place of a known skill, and ", part-way";
  - at target: not a row. One footer line: a green badge with a tick, "Already at target, skipped: **PostgreSQL** 3 · **REST API** 4 · **GitHub Actions** 3", each with its icon, saving −26 h;
  - nothing helps or nothing is needed first: an em dash, with "Nothing you know" or "Nothing" for screen readers.
- **Footer.** The skipped line, then "In all" (600, a line-strong rule above) with the total saving and the total time. The figures must add up: on the sample, 7 + 9 + 5 + 2 + 26 = 49 h saved (the lede's figure) and 28 + 14 + 6 + 5 + 3 + 4 = 60 h (the continue field's).
- **Known skills that help no step** are not rows. A 12 muted line under the table counts them ("4 more skills you know shorten no step.") with a quiet "Show them" (`aria-expanded`), which lists them inline.
- **Card head.** The title, a key (a "New" badge, a "Part-way" badge, a filled cell "Have", an outlined cell "To learn", the transfer bar as "Share of the step you skip"), and, at the right, the hint "Point at or focus a step. Click to pin, Esc to clear." or the pin line "Pinned: Phoenix · Clear", then "Add a skill".
- **Add a skill.** A default button in the card tools, as on Goal. It opens a search combobox under the card head; its last option adds a custom skill through an inline form (UX-14, 3.16). Prerequisites a new skill needs join as rows by themselves. A custom skill joins last with its own hours and a "Custom" chip; nothing you know shortens it, so its cells are dashes. A toast confirms it: "Added Gleam, a custom skill: 30 h." with Undo.
- **Remove.** At once, with no question: the rows renumber, the totals drop, and a toast says "Removed Docker from the goal. 57 h in all now." with Undo.
- **Interaction.**
  - Pointing at a row, or focusing its button, lights the step (3.14). Clicking anywhere on the row, or Enter or Space on its button, pins it; `aria-pressed` reflects the pin. Esc or Clear unpins.
  - Hover: `sunken`. Active (pointed, focused or pinned): `primary-tint`. Prerequisite rows of the active step: `sunken`. Other rows dim by colour (1.6): their badges go to the soft tints, their meters, bars and savings to neutral, their names to ink-2. The known skill in the active row gets a `transfer-tint` fill with a transfer ring.
  - No free lines: nothing is drawn between cells.
- **Keyboard.** One tab stop for the rows (roving `tabindex` on the row buttons); the current row's remove button is the next tab stop. Up and Down move, Home and End jump. The focus ring is the standard 2 px ink outline on the row button.
- **Narrow screens.** The table keeps a 900 px minimum and scrolls sideways inside its card (`overflow-x: auto`, a focusable `role="region"` named by the card title), so the page itself never scrolls sideways. The scroll wrapper is `position: relative`, so visually hidden text inside it cannot widen the page. Checked at 390 px.
- **Empty states.**
  - No goal: the card is replaced by "No goal yet. Set one to see what you need." The continue field reads "Next: choose a goal", "Gap analysis compares a goal with your 11 skills." and "Set a goal".
  - Nothing to learn: no rows; the footer's skipped line stays, and the card says "You already meet the goal: nothing to learn."
  - Nothing you know helps: every "Helped by" cell is a dash, the Saves column shows dashes, and the line under the table reads "None of the skills you know shortens a step."

### 3.14 Connected views

- Pointing at, focusing or pinning a step lights it wherever it appears: its step row, its schedule bar and its route row. Its prerequisites light as `sunken` rows, and the known skill that shortens it gets the `transfer-tint` fill (in the route row, in the open step's facts) while the bar shows its saving label.
- Everything else dims by colour, not opacity (1.6): plum bars and badges go to `primary-soft` with ink-2 text and a line-graph ring, amber to `partial-tint`, the dashed saving to line-graph and muted. Every label keeps at least 6.8:1.
- Pinning opens that step's row.
- The pin lives in the URL (`?step=2`, UX-26).

### 3.15 Banner

- **Shape.** One line until opened. A grid of icon, text and actions; padding `10px 12px 10px 14px`; `page` fill, line-strong border, radius lg, 13 px. The title is inline at 14/600, then the line in ink-2. It says what changed, not what the lede already says.
- **Path changed.**
  - Line: "**Your path changed.** Version 2 by the AI coach: Docker moved to step 5, GraphQL to step 6. The finish stays Fri 13 Aug 2027."
  - "What changed" opens the why, the counts "Kept 4 · Moved 2 · Added 0 · Removed 0" (the names are already in the line), and "Restore v1".
  - A quiet "Dismiss", remembered per version (UX-21).
- **Coming back.** "**Since Wednesday.** You missed Thursday and Friday. Nothing is lost: the finish moved 2 study days.", with "OK" (UX-22, UX-23). The new finish date is in the lede, once.
- **One banner at a time.** The diff joins as a second line.
- `role="status"`.

### 3.16 Skill table (Skill profile)

- **Element.** One `<table>` (the route rows' grammar, 3.13), with a visually hidden caption. Families are `<tbody>` row groups in the skill graph's family order (UX-16), each headed by a `<th scope="rowgroup">` row: "JavaScript family 6" at 13/600 ink-2 over a line-strong rule.
- **Columns** (`table-layout: fixed`, rows 48 px, text never wraps):

| Column | Width | Content |
|---|---|---|
| Skill | 24% | The skill icon (16 px, 3.28) and the name at 14/600, as `<th scope="row">` |
| Source | 18% | The source chip (UX-31) |
| Level | the rest | The level meter (3.17), its word ("4 · Strong") at 13 ink-2, and an "Estimate" tag with a dashed border while unconfirmed. An estimate comes from an import, a CV or the coach; a level set or changed by hand is saved confirmed. |
| Years | 72 px, right | "5" at 600; the unit is in the head |
| Last used | 104 px, right | "Dec 2026" |
| (Details) | 48 px | A chevron button |

- **Open row.** One at a time. The row takes the `sunken` plum wash, the same surface as the detail well under it, so the two read as one unit. The well holds the evidence sentence, the level as a control (3.17), a years input, and Confirm and Remove.
- **Card head.** "Your skills 11", the import line (3.20), "+ Add a skill" and "Confirm all 4 inferred". Confirm all ends with a toast, "Confirmed 2 inferred skills.", with Undo.
- **Errors** (3.29). Years outside 0 to 80: "Not saved: enter 0 to 80 years.", and the row keeps its saved value. No level: "Choose a level from 1 to 5." Both from one Confirm: the summary "2 things to fix" leads the card. A save that does not reach the database puts the row back to its saved values and says so in the well, as an alert: "Could not save Express.js. It is back to level 3, 3 years: make the change again."
- **Empty.** "No skills yet. Add the ones you know, or go back to Start to read GitHub or a CV."
- **Add a skill.** A search combobox in a `sunken` well under the card head, placeholder "Search skills, for example Elixir". Options show the icon, the name and the category; a skill you already have shows "In your profile · 3" and cannot be picked. A picked skill opens a level meter and "Add Elixir"; Add without a level gives "Choose a level from 1 to 5." under the meter. No match: "No skill in the graph matches "Gleam".", and the last option, always there, is 'Add "Gleam" as a custom skill'.
- **Custom skill form.** "New custom skill": Name, Kind (a select: language, framework, tool, practice, platform), and "Hours to learn it" with the help "From zero to a working level.". Errors: "Choose what kind of skill it is." and "Enter the hours to learn it, from 1 to 500."

### 3.17 Level meter

- Five 14 x 8 cells, radius 2, gap 2, held cells filled in the colour of the meter's own level (`level-1` light to `level-5` deep plum, one sequential scale; `level-1` is 4.2:1 on white, 3.8:1 on `sunken` and 3.4:1 on `primary-tint`, so every step holds 3:1 on all three), the rest `line`. A 4 · Strong meter is all `level-4`. The segment count and the word still carry the level, so colour is never the only cue.
- Estimate levels (from an import, a CV or the coach) draw hatched cells in the same level colour (ring and stripes), plus the "Estimate" tag. A level set by hand is confirmed and draws solid cells.
- As a control it is a `radiogroup` (for example "Elixir target level") of five `role="radio"` cells named "3, Working", with one tab stop. Arrows change it, and the value is spoken with its level word: Novice, Beginner, Working, Strong, Expert. Control cells are 20 x 8 with a 4 px gap, and each has a 24 x 24 hit area. Unchecked control cells take the page fill with a 1 px line-graph ring, so they keep 3:1 against any surface (WCAG 1.4.11). With an error the group gets `aria-invalid` and a 2 px danger outline, and "No level" replaces the word.
- On Gap analysis the same meter shows have against need: held cells filled, cells still to learn outlined (3.13).

### 3.18 Goal skill table

- **Element.** One `<table>` with a hidden caption; columns Skill (30%), You have (22%), Target (the rest) and a 48 px remove column. Rows are 48 px.
  - Skill: the skill icon (16 px, 3.28) and the name at 14/600. Only a custom skill carries a chip, "New custom skill". The lede says the rest are in the graph, so a chip that would say "In the graph" on every row is not drawn.
  - You have: "2 · Beginner", or an em dash with "New to you" for screen readers.
  - Target: the meter as a radiogroup (3.17) and its word, "3 · Working".
  - Remove: a 32 px icon button.
- **Card head.** "Goal skills 9" and "+ Add a skill". The goal's source is in the lede, not repeated as a chip.
- **Change goal.** Below, on the endpaper: "**Change goal.** Pick a role or stack template, describe a project, or paste a job ad to the coach." with a "Change goal" disclosure.
- **Stack step.** Picking a role opens "{Role} in which stack?" in a sunken well, with only the stacks that fit that role (`stacks` in `priv/data/goal_templates.json`). Its recommended stack comes first as a default button marked "Recommended", and focus moves to it. The role's other stacks sit behind a small "Other stacks" disclosure (`aria-expanded`, `aria-controls`), hidden until asked (rule 5, UX-52). Under them, "Any stack" is a quiet button described by its consequence: "keeps the role's skills only, with no language or framework added." A stack that does not fit the role is refused with "That stack could not be used." Frontend and Full-stack offer React, Vue, Angular and Svelte.
- **No goal yet.** The chooser is open as the hero, and its "Use this goal" sits in the continue field, under "First: choose a goal" and "Picking a template sets it straight away. Or describe it, then use it."
- **Template.** Pressing one sets the goal at once, presses its button, fills the table, and confirms with a toast: "Goal set: Backend engineer, 9 skills." with Undo. If the template cannot be used, the line under the templates says: "That template could not be used. Pick another, or describe the goal yourself."
- **A goal skill added again.** The search shows it as "In your goal · target 3". Picking it changes nothing, and a polite line says: "Docker is already in your goal, with target 3. Change the target in its row."

### 3.19 Have against need (Gap analysis)

Merged into the route rows (3.13) by the principles pass (UX-56). Each step's row shows the level held against the level needed in its "Have → need" column; part-way and new are the badges; the skills already at target are the footer line, with the hours they save; add and remove are the card's "Add a skill" and each row's remove button. Pointing at a row lights it as before. The separate list, its "Already there" fold and its search box are gone.

### 3.20 Import line

- The GitHub mark (16 px), then "Read 9 of 10 repos · 1 skipped: timed out", with a 120 x 4 px track (line, with an ink-2 fill to 90%). The import reads the 10 newest public repos; the lede ("Read from 9 public repos") and the coach use the same 9.
- While the import runs, the repo list fills in under it.
- The live region announces only the summary (UX-15).

### 3.21 Week strip and milestone (Progress check)

- **Days.** Seven 26 px circles, each with its weekday letter under it:
  - done: target fill with a white tick;
  - missed: plum hatch at 18% with a line-graph ring;
  - off: grey hatch with a muted numeral;
  - today: a 2 px ink ring.
- **Screen readers.** Each day has an sr-only label such as "10 Dec: missed".
- **Beside it.** "Last week **3 of 5** sessions" and "Next milestone **Elixir done Mon 5 Apr**".
- **Placement.** In the chapter head's left column, under the lede (this supersedes UX-4).

### 3.22 Done-against-planned chart (Progress check hero)

- **Element.** A `<table>` with a caption that states the result in words. It stays a chart: the bars share one sessions scale, so their lengths compare.
- **Columns** (rows 48 px):

| Column | Width | Content |
|---|---|---|
| Step | 170 px | The 20 px step badge, the skill icon (16 px) and the name at 13/550 |
| Sessions, on one scale | the rest | The bar, 14 px high: planned as a line-strong outline (radius 5), done as a primary fill, missed since "planned by today" as a plum hatch, and the planned-by-today tick as a 2 px ink line |
| Done | 84 px, right | "3" at 600 |
| Planned | 84 px, right | "84" |
| Behind | 84 px, right | "2", or an em dash with "none" for screen readers |

- **Key.** In the card head, inline above the chart: Done, Planned, Missed, Planned by today. Each differs in shape and fill, not colour alone.
- **Next step.** One line on the endpaper below the chart: "After Elixir: **Phoenix**, from Tue 6 Apr, 42 sessions." with "See the whole path".

### 3.23 Coach panel

- **Not on Start (UX-59).** Start has no coach column, no rail and no drawer toggle. The coach first appears on Skill profile, after the person has given their info:
  - The CV is read on Start, not here. Design §6 rules out a process to hold the file between pages, and the file is never stored. Start's CV card reads the file under its Reading… button and shows one progress line per stage in the card: "Read ana-cv-2026.pdf: 2 pages", "Found 12 skills", then "Checking them against the skill graph…". Only the saved skills cross to this page. The person arrives here with the skill table filled, each skill with the CV source chip, and the success toast "Added 11 skills from ana-cv-2026.pdf" with Undo, plus a line for any skill outside the graph. The coach then opens with the interview, as after GitHub. The live region announces only the summary;
  - from the GitHub card it arrives open with the interview once the import line finishes (a run the person started);
  - from "Choose skills" it keeps the remembered fold state and shows its empty-state message.
- **Its own room.**
  - `coach` fill and a `coach-line` left border, at full page height. The inner box is sticky under the shell, at viewport height.
  - Head, 54 px: a chat-bubble icon in ink-2, "AI coach" at 17/700, the status, and the fold button (a panel-with-arrow icon labelled "Fold the AI coach to the side").
  - Log: `role="log"`, polite; padding `16px 20px`, 16 px gap.
  - Compose: pinned at the bottom.
- **Folded.**
  - A 52 px rail holds the chat-bubble icon as a button ("Open the AI coach. AI on."), the status dot, and a vertical "AI coach" label.
  - A failure turns the dot to danger and writes the problem on the rail, in danger: "AI coach · Key rejected", or "AI coach · Did not finish" for any other failure. The mark button says it too: "Open the AI coach. Key rejected: the last request failed." The coach does not unfold for a failure.
  - The fold state is remembered per browser.
  - The coach unfolds by itself only when it asks a question or finishes a run the person started.
- **Drawer (under 1180).** Opened by the shell's "AI coach" button, which carries the status dot and names the state ("AI coach, AI on"). Close sits in the head. While it is open the page behind it is `inert`. Esc closes the drawer and returns focus.
- **Rail label.** The vertical "AI coach" is a plain `aria-hidden` span; the icon button above it is the control.
- **Status.** The word is always present:
  - "AI on": ink, with a filled ink dot;
  - "Working" and "Retrying": ink-2, with an ink-2 dot in a soft ink halo that pulses (the halo stays when motion is reduced);
  - "AI off", "Key rejected" and "Stopped": muted, with a hollow ring.
  - No state colour: the dot's shape and the word carry the state.
- **Messages.**
  - The coach's: an "AI coach" label, then a white bubble at full width (radius `4 12 12 12`, padding 13 by 15, `shadow-msg`), text 15/1.5 in ink. The empty-state message uses the same bubble.
  - Yours: a "You" label, then a right-aligned bubble in `coach-you`, a flat grey a step darker than the panel, with no border or shadow (radius `12 4 12 12`, max 88%), text 15/1.5 in ink. The sides differ by alignment, corner, label and elevation, not by colour alone.
  - The model's `**bold**` shows as bold. A heading's leading `#`s and an unpaired `**` are dropped; list markers stay as text. Every part is escaped by HEEx, never passed through `raw`. Display only: the history sent to the API keeps the model's text.
- **Action list.**
  - A page-filled box (coach-line border, radius 10). Lines are 13 px with a 16 px circled tick in target.
  - The last line, "Saved as path version 2", has a quiet Undo.
  - A running line shows a spinning arc.
  - "Not done: ..." lines are muted, with a hollow dashed circle (UX-19).
- **Reply buttons.** Full-width buttons stacked one per row with a 7 px gap, in a `role="group"` labelled by the question (markers removed). Each is at least 40 px tall, radius 8, white with a coach-line border, text left-aligned at 14.5 px; hover gives an ink border and a soft offset shadow, press moves it 1 px down. Answer replies and the page's starters use the same button.
  - A years question shows the rubric's five replies, lowest first, each from `level_rubric.json` ("2-4 years, shipped real work") with its level tag at the right, "3 · Working", muted at 13.5 px with a tabular number. The accessible name reads "2-4 years, shipped real work, level 3, Working". A click sends the reply text alone.
  - A run that showed code adds "I don't know" as the last button, except on a years question, which keeps its five.
  - After a choice: "You chose **Not since 2021**" with a tick (UX-18).
- **Compose.**
  - One line to start: a 46 px field (radius 10, coach-line border, inset shadow, 15 px text) that grows with what is typed or pasted, up to 160 px. Placeholder "Ask the coach or paste a job ad". Focus gives an ink border and a soft ring.
  - Send is a 34 px anthracite square inside the field at the bottom right, with a paper-plane icon.
  - Running: the textarea is disabled ("Wait for the AI coach, or stop it"), Send becomes Stop (the same square with a stop icon, named "Stop"), and the hint reads "One run at a time. Stop cancels it and keeps nothing half-done."
  - AI off: the textarea is disabled ("The AI coach is off. Everything else on this page works.").
  - A disabled textarea points at its reason with `aria-describedby`: the hint line, or the failure notice.
- **Empty.** One coach message suited to the page.

### 3.24 Notice, toast, app bar

- **Notice.**
  - A grid of icon and text; padding `12px 14px`; page fill; radius 10; 13 px.
  - Border: coach-line inside the coach, line on page surfaces.
  - A bold first sentence, an ink-2 second sentence, and at most one small button.
- **Toast (success and Undo only).** Bottom left of the work area: page fill, line-strong border, radius 10, `shadow-pop`, padding `8px 8px 8px 12px`, 13 px. A 16 px tick in target, the sentence, a small "Undo" and a close button. `role="status"`. It stays at least 8 s, and its timer stops while it is hovered or holds focus (WCAG 2.2.1). One at a time; a new one replaces the old. Never for an error. It replaces the green status line after an edit.
- **App bar (replaces the flash, UX-35).** A full-width bar right under the shell: page fill, a line-strong rule under it, padding `11px var(--pad)`, 14 px, an icon, a bold first sentence and a plain second. It stays until the problem is gone, never on a timer.
  - Reconnecting: a circular-arrow icon, still, and `role="status"`: "**Reconnecting to Switchback.** Everything saved so far is safe; what you do now saves once the connection is back." It goes by itself once the socket is back.
  - Server error: a danger exclamation icon and `role="alert"`: "**Switchback hit a problem on its side.** Reconnecting now. Everything saved so far is safe."
  - Resume link not valid: on Start, `role="alert"`, with a close button: "**That resume link is no longer valid.** Resume links last 180 days. You can start a new path here."
  - These two replace the generated `client-error` and `server-error` flashes in `Layouts`. Their spinning icon goes: no spinners outside buttons.

### 3.25 Tip, popovers, chips, form fields

- **Tip.**
  - One at a time: ink fill, white text, 248 wide, padding `11px 13px`, radius 10, `shadow-pop`.
  - Title at 13.5/600, a state line in tip-em, and the hint "Click to pin. Esc to close."
  - `aria-hidden`, because the target's label carries the sentence.
- **Popovers (history, account).**
  - A native `popover` anchored to its button: 320 wide (account 280), padding 6, line-strong border, radius 10, `shadow-pop`.
  - History rows: "**v2 · current**" (sunken), what changed and who, and Restore on older rows. Restore saves a new version (UX-28), which says what it did: "**v3 · current** Restored v1. By you."
- **Chips.**
  - A 22 px pill at 12/550: ink-2 on page, an inset line-strong ring, a 12 px icon.
  - Variants: moved (by you, by the AI coach), shown in the step row; done (target-tint); added; source (GitHub with the GitHub mark, CV with the `document-text` glyph, Your answer, AI coach, By hand, New custom skill).
  - A chip is drawn only where it tells rows apart. A chip that would say the same thing on every row is left out, and the fact goes in the lede.
  - No amber or plum chips.
- **Inputs.**
  - 36 px (the Start field is 44, 3.27), radius md, line-strong border. Focus: an ink-2 border with `shadow-input-focus`.
  - Label above and help below, both 12 muted.
  - Error (UX-34, 3.29): a 16 px exclamation icon and danger text at 14/500 under the field, with `aria-invalid` and `aria-describedby`. The border becomes 2 px danger.
  - Inside the continue field the input is white, with a white focus ring.

### 3.26 Skip links

- "Skip to [hero]" and "Skip to AI coach". Start has no coach, so it has only the first, "Skip to the ways in".
- Hidden until focused; ink fill, white 600 text (UX-37).

### 3.27 Start options (UX-58)

Start offers three equal ways in, in one format, side by side under the lede. They are equally valid, so none is the primary: the three buttons share one style. Start has no continue field, no ribbon and no coach.

- **Grid.** Three columns, `repeat(3, minmax(0,1fr))`, gap 20, across the work width. Each card is a subgrid over five shared rows (head, line, body, action, help), so the titles, the lines, the buttons and the help lines line up across the three whatever each body holds. Under 960 px the cards stack, at most 640 wide, 16 px apart; at 390 px each takes the full width.
- **Card.** A `<section aria-labelledby>`: page fill, 1 px line border, radius lg, `shadow-card`, padding `18px 20px`. In order:
  - head: a 36 px `sunken` tile (radius md) holding the 20 px icon in ink, `aria-hidden`, then the `h2` title at 16/600;
  - line: one line of what it does, 13 ink-2, 8 px below;
  - body: the card's input, 16 px below, stretched to the row's height (70 px at least);
  - action: the button, 14 px below;
  - help: one line on limits or privacy, 13 muted, 10 px below, tied to the control with `aria-describedby`.
- **One button style in all three, `.btn-go--solid`.** 44 px, at least 172 wide, padding 0 20, radius md, `primary` fill, white 15/650, a small plum shadow (`0 8px 16px -10px`, primary at 80%). Hover: `primary-hover` and a 1 px lift. Focus: a 2 px ink ring, offset 3. Disabled: `sunken` fill, muted text, a line-strong ring, no lift. Under 760 px it takes the card's width.
- **Why the same solid plum button, not an outlined one.** The owner said the CV and by-hand doors read "like simple links or informational instead of real options", and that the three "are equally valid". Outlined buttons in all three would leave Start with no filled action, which is how the quiet doors failed; mixed weights would rank the doors again. Plum marks the action that moves you forward, and each of the three does. Start has no continue field, so three plum buttons cannot be mistaken for "continue here". Rule 4 reads: one primary per stage screen; on Start, one button per card, all alike.
- **Start from your GitHub.** The GitHub mark.
  - Line: "Reads your public repos for languages, frameworks and tools."
  - Body: a `<form>` named by the title; the visible `<label>` "GitHub username" (13/550, ink-2); a 44 px field (page fill, line-strong border, radius md, 16 px text, padding 0 14, `autocomplete="username"`, `spellcheck="false"`). Hover: a muted border. Focus: an ink-2 border with `shadow-input-focus`.
  - Button: "Read my GitHub", the form's submit.
  - Help: "Public repos only, no token: about 12 of GitHub's 60 requests an hour. Only the skills are kept."
  - Empty: Read my GitHub with no username says under the field: "Type a GitHub username first."
  - Error (UX-34, 3.29): between the field and the button: an icon and danger text at 14/500 naming the problem and the recovery, such as: No GitHub user "ana-sampel". Check the spelling and try again. The field gets `aria-invalid` and a 2 px danger border, and `aria-describedby` lists the error, then the help. The message is `role="alert"`; focus stays in the field, which keeps the text.
  - When GitHub fails, not the username, the same message shows but the field is not marked: "GitHub did not answer (rate limited until 14:05). Try again after 14:05, or pick skills by hand." or "GitHub did not answer. Check your connection and try again, or pick skills by hand."
  - No public repos is not an error: a neutral line with an info icon, `role="status"`: "ana-sample has no public repos to read. Upload your CV or pick skills by hand."
  - A partial read is the import line on Skill profile: "Read 9 of 10 repos · 1 skipped: timed out" (3.20).
  - Reading: the button keeps its width and shows a spinner with "Reading…" and `aria-busy`; the field is read-only on a ground fill. The repo list fills in on Skill profile (3.20).
- **Upload your CV.** Heroicons `document-arrow-up`.
  - Line: "Lists the skills, levels and years your CV shows."
  - Body: the drop zone. The whole zone is the `<label>` of the visually hidden file input and the drop target: a `ground` well, a 1.5 px dashed line-strong edge, radius md, padding `12px 14px`, the `arrow-up-tray` glyph in muted, "Drop your CV here" at 13/550 ink and "PDF, DOCX or TXT, up to 5 MB" at 12 muted. Hover: a muted edge. A file dragged over it: `primary-tint` fill and a primary edge. The input accepts `.pdf`, `.docx` and `.txt` and their MIME types.
  - Button: "Choose a file" opens the file picker. It points at the types line and the help.
  - Help: "Read by the AI coach; only the skills are kept."
  - File chosen: a file row takes the zone's place at the same height: the `document-text` glyph, the file name (13/600, ellipsized), "PDF · 212 KB" (12 muted), and a quiet "Remove" with an × whose label names the file. "Read my CV" takes the place of "Choose a file". Dropping another file replaces the chosen one.
  - Reading: the button keeps its width and shows a spinner with "Reading…" and `aria-busy`; Remove is disabled. The card shows the progress lines in a `role="status"` list under the button: "Read ana-cv-2026.pdf", "Found 12 skills", then "Checking them against the skill graph…" (3.23). Once the read ends, Skill profile opens with the skills saved.
  - Error (3.29): type and size are checked in the browser and again on the server, before anything is read. Focus moves to the zone. Under the zone, which takes a 2 px solid danger edge, as an alert: an icon and danger text naming the file, the problem and the recovery: "ana-cv-scan.pdf is 7.4 MB. Choose a file up to 5 MB." or "ana-cv.pages is not a PDF, DOCX or TXT file. Export it as PDF and choose it again." The button stays "Choose a file" and points at the error.
  - AI coach off (UX-10): the card stays, so the three keep their places. The zone goes flat (`sunken`, a solid line-strong edge, muted text, `aria-disabled`), the input and "Choose a file" are disabled, and the help line becomes the reason, in ink-2: "Needs the AI coach, which is off. Start from GitHub or pick skills by hand." The button points at it.
  - Nothing to read: a file with no text, a locked file or one that names no skills is reported in the card on Start, which keeps the person there (3.29), such as "No skills found in ana-cv-scan.pdf. Try another file, or pick skills by hand."
  - What the coach is sent: a PDF goes to the Claude API as a `document` block (base64 source, `application/pdf`); a TXT file as a plain-text `document` block. The API takes no DOCX, so a DOCX file becomes plain text on the server first. The file is not stored: only the skills it yields are.
- **Pick skills by hand.** Heroicons `list-bullet`.
  - Line: "Search the skill graph and set a level for each skill."
  - Body: a `ground` well (radius md) naming what the graph holds, two by two, each with its category glyph (3.28): Languages, Frameworks, Tools, Concepts. A plain list, not controls.
  - Button: "Choose skills", a link to Skill profile with the add-skill search open and focused.
  - Help: "Works without GitHub or the AI coach."
- **Focus order.** Card by card, left to right: the GitHub field and "Read my GitHub"; "Choose a file" (or Remove and "Read my CV" once a file is chosen); "Choose skills".
- **Below.** "How it goes" 20 px under the cards, on the endpaper with no card chrome, then the footnote.

### 3.28 Icons (UX-60)

- **Two sets.**
  - Skill and brand icons: Simple Icons (simpleicons.org), monochrome filled marks on a 24 px grid.
  - UI icons: Heroicons, through `<.icon>`. Beside skill icons, and for the category glyphs, use the 20 px solid ("mini") style, so the weights match the filled marks.
- **Colour.** `currentColor`: ink, or the colour of the name beside it (ink-2 in a dimmed row, muted in a chip). Never brand colours: one palette.
- **Sizes.** 16 px before 13 and 14 px names; 18 px before the 16 px names of route rows and step rows; 20 px in the Start card tiles; 12 px in chips.
- **Slot.** The icon sits in a fixed slot before the name, gap 8, in every row, so the names still start on one edge (rule 1). No row leaves the slot empty: a skill with no Simple Icon takes its category glyph.
- **Fallback: category glyphs** (Heroicons mini, in muted so a generic glyph never passes for a brand): language `code-bracket`, framework `cube`, tool `wrench-screwdriver`, concept `light-bulb`. Every skill in the graph has a category. A custom skill takes the concept glyph.
- **Accessibility.** Every icon is `aria-hidden`: the name is always there as text. No icon is the only label of a control.
- **Where.** Before every skill or tool name in a row or a label: the route rows (step, needs first, helped by, the skipped line, "Show them"); the skill table on Profile; the goal table; the steps and the schedule labels on Learning path, and the open step's facts; done against planned; the path-changed rows. Brand marks: the GitHub card, the import line and the GitHub source chip. Prose keeps words only: the lede, the running head, the continue field and the coach's messages. Under 760 px the schedule labels drop their icons so the names stay whole.
- **Slug map** (skill: Simple Icons slug). Elixir `elixir`, Phoenix `phoenixframework`, TypeScript `typescript`, JavaScript `javascript`, Node.js `nodedotjs`, Express.js `express`, React.js `react`, Jest `jest`, PostgreSQL `postgresql`, RabbitMQ `rabbitmq`, Docker `docker`, GraphQL `graphql`, GitHub Actions `githubactions`, GitHub `github`, Kubernetes `kubernetes`. No Simple Icon: OTP (framework glyph), REST API (concept glyph).
- **Licence.** Simple Icons is CC0 1.0. The brand marks are trademarks of their owners, used only to name the technology; no endorsement is implied. Heroicons is MIT.
- **In the mocks and the app.** The mocks define each path once, in a `<symbol>` sprite, and draw it with `<use>`. The app does the same: each skill in the graph carries an `icon` slug (or none) and a `category`; a `skill_icon` component draws `<svg aria-hidden="true"><use href="#si-…"/></svg>` against one sprite of the vendored Simple Icons paths, rendered once in the layout.

### 3.29 Error hierarchy (UX-61)

Errors stay inline, where the person acted, and are made hard to miss. A modal would hide the field to fix, demand a dismissal first, and leave the person to remember the error while they fix it. Inline errors at the point of action, with focus management and live regions, are the current standard in GOV.UK, Stripe, GitHub, Linear and Material 3. `docs/design/states.html` draws every case.

1. **Field errors.**
   - Directly under the field: a 16 px exclamation icon and danger text at 14/500 naming the problem and the fix ("Not saved: enter 0 to 80 years.").
   - The field gets a 2 px danger border, `aria-invalid="true"` and `aria-describedby` pointing at the message, then the help.
   - On submit, focus moves to the first invalid field.
   - **Error summary.** When one submit finds two or more problems, a box leads the form or the card: page fill, a 2 px danger border, radius md, the icon and "2 things to fix" at 14/600, then one line per problem as a danger link that moves focus to its field. It is `role="alert"`, takes focus (`tabindex="-1"`), and the field messages stay too. Drawn for the Profile row and the custom-skill form.
2. **Action failures** (reading GitHub, reading a CV).
   - Inside the card that started the action, between the input and the button, as `role="alert"`.
   - The button comes back from "Reading…" to its label, ready to try again.
   - Focus stays in the field (GitHub) or moves to the drop zone (CV).
   - It arrives once: a 150 ms fade and 3 px slide, none under reduced motion. No shaking.
3. **Coach failures** stay in the coach's log with the status word (section 5). Folded, the rail shows a danger dot and the problem in words (3.23).
4. **App-wide problems** (connection lost, server error, a dead resume link): a bar under the shell until it is resolved (3.24). `role="status"` while reconnecting, `role="alert"` for a failure. Never a toast. A page that cannot render at all shows an error page on the endpaper, under the shell band alone:
   - 404: "Page not found", "There is nothing at this address. Your path and progress are safe.", "Go to Switchback".
   - 500: "Something went wrong", "Switchback hit an error and could not show this page. Your saved work is safe.", "Reload the page" and "Go to Switchback".
5. **Success and Undo:** a toast (3.24), at least 8 s, kept while hovered or focused. Never a toast for an error (WCAG 2.2.1, 4.1.3).
6. **Modals only for what nothing can undo.** Today that is one: Start over. Everywhere else, the change happens at once and offers Undo.
   - A native `<dialog>` opened with `showModal()`, so focus is trapped and the page behind is inert. Esc cancels.
   - Page fill, radius lg, `shadow-pop`, max 440 wide, padding `20px 22px`, over a shell-coloured scrim at 42%.
   - "Start over?" at 17/600, then "This browser forgets your profile, goal, path and progress. Only your resume link can bring them back."
   - "Cancel", a default button, has focus when it opens; "Start over" is a default button with a danger outline and danger text, the only one in the app. Focus returns to the account button.

**Keyboard focus.** Every control shows the 2 px ring: ink on page surfaces with offset 2, on-shell in the band (3.1), white in the continue field (3.5), and inset on table rows so the ring is not clipped.

## 4. Screens: one hero, one continue action

| Screen | `h1` | The lede states | Continue field (the one primary) | Hero | Below, on request |
|---|---|---|---|---|---|
| Start | "Where are you starting from?" | what Switchback does, and that the next screen fixes mistakes | None, and no ribbon: nothing to continue yet. No single primary either: each of the three option cards has the same plum button, "Read my GitHub", "Choose a file" and "Choose skills" (3.27) | The three option cards, side by side: Start from your GitHub, Upload your CV, Pick skills by hand | "How it goes" on the endpaper: the four stages on a four-column grid, each with its badge, name and one line; the replan loop is a chip in Learning path. No connecting line. No AI coach on Start. |
| Skill profile | Skill profile | repos read, skills found, home stack, how many are inferred | "Next: set your goal", button "Continue to Goal" until a path exists (see the note under this table) | The skill table, families as row groups (3.16) | Evidence, years and Confirm per row; the import line; the coach's interview |
| Goal | Goal | the goal, its source, how many skills, and the distance meter | "Next: see what you can skip", button "See the gap" until a path exists (see the note under this table) | The goal skill table, with target meters (3.18) | The "Change goal" chooser (open, as the hero, when there is no goal) |
| Gap analysis | Gap analysis | have, part-way, new, and hours saved | "Next: your learning path", button "Open Learning path" (the ribbon is on that tab) until a path exists (see the note under this table) | Route rows, which are also the have-against-need chart: each step, its level against the need, what it needs first, what you know that shortens it, the hours saved | The known skills that shorten nothing, behind "Show them"; the add search, behind "Add a skill" |
| Learning path | Learning path | steps, finish date, weeks, budget, and hours saved | "Today: Elixir, session 1 of 84", button "Done for today" | Schedule chart | Budget drawer; the steps on one grid with an "In all" total, one open, with its needs-first and helped-by facts |
| Progress check (and coming back) | Progress check | sessions done, behind or ahead, and the finish | "Today: Elixir, session 4 of 84", button "Done for today" | Done-against-planned chart | Week strip and milestone beside the lede; the since-your-last-visit banner; the next-step line |
| Path changed | (a state) | | unchanged | unchanged | A one-line banner. "What changed" opens the diff. Changed steps carry chips. |
| When the AI fails | (a state) | | unchanged | unchanged | The coach shows one notice. The workspace is never disabled. |
| Extensions | (in place) | | | | The history popover from the schedule card; the calendar export in the budget drawer; the distance meter in the running head; coach metrics in LiveDashboard (dev only) |

**Once a path exists** the ribbon is on Progress check, and the continue field of Skill profile, Goal and Gap analysis follows it: it names today's session ("Today: Elixir, session 4 of 84") with the button "Open Progress check" (or "Done, or need more?" when today's work is done). Learning path and Progress check share one session field with "Done for today". On a day off, or before the start date, the field reads "Day off today. Next session <date>" and "Study anyway" is the secondary action. On Goal the Skill profile tab carries a trail mark and the running head says "You are on Goal", since no stage tab is current there.

## 5. Coach failure states (design 5.7)

- **One notice per failure,** in the log: an icon, a bold first sentence, a plain second sentence, and at most one action.
- **Status word and compose** change as the table lists.
- **Action list first.** After a run that had acted, a "done / not done" list comes before the notice.
- **Danger colour** appears only on the icon for a rejected key or a crash, and on the folded rail (3.23). Never red fills.
- **Drawn** in `docs/design/states.html`, one coach per row, with the working, question and folded states.
- **The workspace** beside the coach never changes and is never disabled.

| Failure | Notice (bold, then plain) | Action | Status / compose |
|---|---|---|---|
| No key | "AI coach is off: ANTHROPIC_API_KEY is not set. Everything else works." / "Open a step to move it under the same rules, and set your minutes and study days from the schedule." | none | AI off / disabled |
| Key rejected (401, 403) | "The API key was rejected." / "Nothing was changed. The coach stays off until you try again." | Try again | Key rejected / disabled |
| Bad request (400, 404 model, 413) | "The request was refused: [what is wrong, e.g. unknown model in COACH_MODEL]." / "Nothing was changed." | none | AI on / enabled |
| Rate limit (429) | "Retrying (2 of 3)" / "The API is busy. Nothing has changed yet." | Stop | Retrying / Stop |
| Server error (500 to 529) | "Retrying (2 of 3)", then "The API did not answer after 3 tries." / "Nothing was changed." | Try again | Retrying, then AI on |
| Timeout | "Timed out after one retry." / what was saved and what was not, e.g. "RabbitMQ moved and was saved as version 3. The minutes did not change." | Try again | AI on |
| Malformed reply | "The coach's reply could not be read, so nothing was run." | Try again | AI on |
| Refusal or truncated | "The coach could not finish that request. Nothing was run from it." | none | AI on |
| Loop cap or deadline | "Stopped: this took too long." / the done and not-done list | none | AI on |
| Crash | "Coach stopped unexpectedly. Your data is safe." | Try again | AI on |
| Stop pressed | "Stopped." / "Nothing was changed: still 20 minutes a day." | none | AI on / enabled, focus to the textarea |
| GitHub unreachable or limited | "GitHub did not answer (rate limited until 14:05)." / "You can add skills by hand." | Try again | unchanged |
| CV yields nothing (no text, locked, or no skills) | "Could not read skills from ana-cv-2026.pdf." / "Nothing was added. Try another file, or add skills by hand." | none | AI on |

Icons:

- info circle, in ink-2: no key, bad request, malformed reply, refusal or truncated, loop cap, stop pressed, CV yields nothing;
- circular arrow, in ink-2: rate limit, server error, timeout, GitHub unreachable or limited;
- exclamation circle, in danger: key rejected, crash.

Words the table leaves open, as drawn: a bad request reads "The request was refused: unknown model in COACH_MODEL." The CV row's action list holds what was read and what was not, such as "Read ana-cv-2026.pdf: 2 pages" and "Not done: no skills found".

## 6. Empty, loading and errors

**Empty.** One sentence names what is missing, and the one action that fills it sits in place. When that action moves the person forward, it goes in the continue field.

- Gap analysis without a goal: "No goal yet. Set one to see what you need.", then "Set a goal".
- Learning path with nothing to learn: "Nothing to learn yet: you already meet the goal."
- Progress check before a path exists: "Your first session appears here once you have a path.", then "Open Learning path" under "Next: your learning path" and "6 steps, 60 h, from your gap analysis."
- Skill profile with no skills: "No skills yet. Add the ones you know, or go back to Start to read GitHub or a CV."
- Goal with no goal: the chooser, with "Use this goal" in the continue field (3.18).

**Loading.**

- No page spinners or skeletons.
- A pressed button keeps its width and shows a spinner, with `aria-busy` (UX-36).
- The GitHub import (3.20) and the CV read (its progress lines in the coach, 3.23) are the only progressive loads.

**Errors.** Where each kind goes, and how it is announced, is the error hierarchy (3.29). The wording, by screen:

- Start: GitHub and CV (3.27).
- Skill profile: years, level, save failed, add skill and custom skill (3.16).
- Goal: template failed, a goal skill added again (3.18).
- Learning path: the rule check and its chain (3.12), the budget (3.9).
- Progress check: "Could not save. Nothing changed." with "Try again" (3.5).
- AI coach: section 5.
- App-wide: the bars and the error pages (3.24, 3.29).
