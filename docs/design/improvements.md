# Accepted improvements

These items come from the designer review (TASK-006), the redesign after the owner's review (TASK-061, D12), the owner's review of that redesign (UX-55), the principles pass that followed (UX-56), and the owner's review of Start (UX-57).

- None of them adds a feature or changes scope, architecture or stack. Each one changes how existing content is ranked, placed, worded or reached.
- `DESIGN.md` holds the full specs.
- TASK-050 marks each item built (with its task) or deferred (with a reason).

Status values:

- **Kept**: still applies as written.
- **Changed**: still applies, with the amendment noted.
- **Superseded**: replaced by the item named; do not build it.
- **Ref**: already done in `docs/design/learning-path.html`.

## From the designer review (UX-1 to UX-37)

| ID | What | Status | Screen | Built by |
|---|---|---|---|---|
| UX-1 | The stage name is each page's `h1`. The goal title is no longer a heading on every page. | Changed: the `h1` is 34 px, and the goal title moved into the one-line running head (UX-38). Ref. | All four stages | TASK-008, TASK-014, TASK-022, TASK-023, TASK-027 |
| UX-2 | Stage tabs show done, current and upcoming, and are never disabled. A stage without data opens on its empty state. | Kept. The tabs now sit in the dark shell (UX-40). Ref. | Shell | TASK-008, TASK-050 |
| UX-3 | A quiet "Change goal" link; before a goal, "No goal yet" with "Set a goal". | Changed: it lives in the running head (UX-38). Ref. | Shell, Goal | TASK-008, TASK-015 |
| UX-4 | "This week" and the next milestone under the goal, on three stages. | Superseded by UX-49: the week strip lives on Progress check only, beside the lede. | | |
| UX-5 | On Progress check today's session is not repeated in a band. | Changed: on every stage, today's session appears only in the continue field (UX-39). | Progress check | TASK-027 |
| UX-6 | The saving label falls back from "−7 h · TypeScript" to "−7 h", then to nothing. | Kept. The label now shows on hover, focus and pin (UX-43). Ref. | Learning path | TASK-031 |
| UX-7 | A quiet "weeks you get back" hatch with an in-place caption. | Kept: it shows only while the budget drawer is open (UX-42). Ref. | Learning path | TASK-031 |
| UX-8 | Outside date labels never cross the finish line, and sit on a halo. | Kept: they show only on hover, focus or pin (UX-43). Ref. | Learning path | TASK-031 |
| UX-9 | Dimming: text-bearing items to 0.8, lines to 0.35, never the legend. | Changed by UX-56: dimming is by colour, not opacity, so labels keep their contrast (DESIGN 1.6). Ref. | Learning path, Gap | TASK-033 |
| UX-10 | Start: one primary door, two quiet doors, and the CV door disabled with a reason when the AI is off. | Changed by UX-57: the GitHub door is an inline form under the question with the screen's one plum button, and the quiet doors are one line under it ("Or: paste a CV to the AI coach · pick skills by hand"). The CV door is still disabled with its reason beside it when the AI is off. | Start | TASK-013, TASK-045 |
| UX-11 | Goal skill rows say "In the graph" or "New custom skill", with an editable target meter and the distance meter. | Changed by UX-56: only a custom skill carries a chip; the lede says the rest are in the graph. The distance meter sits under the lede (UX-52). | Goal | TASK-015, TASK-052 |
| UX-12 | The have-against-need chart is the gap list, below the map, never beside it. | Superseded by UX-56: it is the route rows' "Have → need" column. | Gap analysis | TASK-032, TASK-022 |
| UX-13 | Pointing at a gap row lights its node in the map. Deferrable. | Superseded by UX-55 and UX-56: the gap row is the route row. Ref. | Gap analysis | TASK-050 |
| UX-14 | Remove with inline Undo; add through a search whose last option adds a custom skill. | Changed by UX-56: remove is each route row's icon button; the search opens from "Add a skill" in the card head. | Gap analysis | TASK-022 |
| UX-15 | One import line with a thin bar and a repo list; the live region announces only the summary. | Kept: the line sits in the skills card head (UX-51). | Skill profile | TASK-045 |
| UX-16 | The profile groups skills by the map's families, in the map's order. | Changed by UX-56: families are row groups of one table. | Skill profile | TASK-014 |
| UX-17 | Inferred levels are drawn differently, with an "Inferred" tag; "Confirm" per row and "Confirm all"; the meter is a radiogroup. | Changed: inferred cells are hatched, not dashed (DESIGN 3.17). | Skill profile | TASK-014, TASK-045 |
| UX-18 | Reply buttons under the coach's question, collapsing to "You chose X". | Kept. | Coach | TASK-038, TASK-046 |
| UX-19 | Every coach failure is one notice; done and not-done lines after a run that acted. | Kept. | Coach | TASK-038 |
| UX-20 | Status words "Retrying", "Key rejected" and "Stopped", with dot shapes. | Kept. | Coach | TASK-038 |
| UX-21 | The diff banner says why; changed steps carry chips; dismissal is remembered per version. | Changed: the banner is one line, and "What changed" opens the diff and the why (UX-45). | Path changed | TASK-027 |
| UX-22 | Coming back shows one banner, with the diff as its second line. | Kept. | Coming back | TASK-028 |
| UX-23 | Neutral missed-day wording; no red, no streaks. | Kept. | Progress check | TASK-048 |
| UX-24 | The done-against-planned chart, directly under today's session. | Changed: it is the hero card under the chapter head; today's session is in the continue field. UX-56 makes it a table with Done, Planned and Behind columns. | Progress check | TASK-032, TASK-027 |
| UX-25 | The step list's keyboard hint shows while the list has focus. | Kept. Ref. | Learning path | TASK-023 |
| UX-26 | The pinned step lives in the URL as `?step=2`. | Kept: pinning also opens that step's row. | Learning path | TASK-033 |
| UX-27 | The calendar export is a quiet small button under the finish reason. | Changed: it sits in the budget drawer (UX-42), since the finish summary became the lede. | Learning path | TASK-054 |
| UX-28 | History rows say what changed and who; Restore saves a new version. | Kept. | Extensions | TASK-053 |
| UX-29 | Planned time used: "Done, or need more?" in the primary action's slot. | Kept: the slot is the continue field. | Progress check | TASK-027 |
| UX-30 | Completing a step shows one line, "Elixir is now level 3 in your Skill profile". | Kept. | Progress check | TASK-027 |
| UX-31 | Source tags as chips, each with its own icon. | Kept. | Profile, Goal, Gap, Path | TASK-014, TASK-045, TASK-046 |
| UX-32 | Label fit is decided on the server against a 728 px reference plot. | Kept. | Learning path | TASK-031, TASK-029 |
| UX-33 | One-sentence empty states with the one action that fills them. | Changed: when the action moves the person forward, it goes in the continue field. | All | TASK-050 |
| UX-34 | Form errors under the field, with an icon and a thicker border. | Kept. | Start, Profile, Goal, Gap | TASK-008 |
| UX-35 | The flash is a calm top-right notice that never auto-dismisses. | Kept. | Shell | TASK-008 |
| UX-36 | Loading is local to the pressed button; no page spinners or skeletons. | Kept. | All | TASK-008 |
| UX-37 | Skip links on every page. | Kept. Ref. | All | TASK-008 |

## From the redesign (UX-38 onwards)

Each item answers one of the owner's four complaints: (1) too much data, (2) the same colour everywhere, (3) no clear next step, (4) empty width.

| ID | What | Answers | Screen | Built by |
|---|---|---|---|---|
| UX-38 | The goal band becomes a one-line running head: who, from, to, the distance meter and "Change goal". The goal title is no longer a display-size line. Ref. | 1 | All stages | TASK-008 (restyle under UX-41), TASK-052 |
| UX-39 | One continue field per screen. It is the only saturated region: a plum field, top right of the chapter head, holding the screen's one primary button (white with plum text). There is no other plum button. Ref. Changed by UX-57: Start has no continue field; its one plum button is the inline "Read my GitHub". | 3, 4 | All | TASK-013, TASK-014, TASK-015 (restyle under UX-41), TASK-022, TASK-023, TASK-027 |
| UX-40 | Surfaces by job: a dark plum shell band, a warm grey endpaper, one white page per screen for the hero (secondary matter sits on the endpaper), sunken wells, and a cool slate coach column. These are new tokens (DESIGN 1.1), and the old names map to them (DESIGN 1.3). Ref. | 2 | All | TASK-050 (tokens), and UX-41 for the built pages |
| UX-41 | **Restyle the built shell, Start, Skill profile and Goal to this look.** TASK-007, TASK-008, TASK-013, TASK-014 and TASK-015 shipped the earlier look. Change these: the tokens (DESIGN 1.3 renames); `Layouts.app` (the dark shell, the ribbon on the right tab, the running head in place of `goal_band`, and the coach column with its fold-to-rail); Start, Profile and Goal (the chapter head with a lede and a continue field, one-line skill and goal rows with one-at-a-time disclosure, and "Change goal" folded). The page tests keep their element ids. The boards in `screens.html` are the target. | 1, 2, 3, 4 | Shell, Start, Skill profile, Goal | TASK-050, or a follow-up task cut before it |
| UX-42 | The time budget folds behind a button that states it ("20 min a day · Mon to Fri"). The 40-minute ghost and "weeks you get back" show only while it is open. The calendar export lives inside it. Ref. | 1 | Learning path | TASK-023, TASK-031, TASK-054 |
| UX-43 | The schedule loses its week-number row. Outside date labels and saving labels show on hover, focus or pin. The lede carries the finish, the weeks and the hours saved, replacing the finish summary and the credit pill. Ref. | 1, 4 | Learning path | TASK-023, TASK-031 |
| UX-44 | Steps become a contents page on the endpaper: one line per step with leader dots (removed by UX-56: fixed columns instead), dates and hours. All rows start folded; the current step carries the ribbon and "Today", and never repeats the focus shown in the continue field. One row open at a time, as a white page. The Gantt label column drops its hours. The compact graph moves to a "Skill graph" tab beside "Steps" (changed by UX-55: the tab is gone, and each open step carries its needs-first and helped-by facts). Ref. | 1, 3 | Learning path | TASK-023, TASK-030 |
| UX-45 | The path-changed banner is one line; "What changed" opens the diff, the why and Restore. Ref. | 1 | Path changed | TASK-027, TASK-053 |
| UX-46 | The coach is a full-height column in its own colour, with content sticky in view. It folds to a 52 px rail (mark, status dot, new-message dot), remembered per browser, and unfolds by itself only for a question or a finished run the person started. Under 1180 px it is a drawer opened from the shell. Ref. | 2, 4 | All | TASK-038, and UX-41 for the layout |
| UX-47 | The bookmark ribbon marks "continue here" on exactly one stage tab (the current tab when its continue field holds today's session, else Progress check once a path exists, else the next stage), on the continue field, and on the current step, with ", continue here" for screen readers. Ref. Changed by UX-57: Start carries no ribbon. | 3 | Shell, Learning path, Progress check | TASK-008 (restyle under UX-41), TASK-023, TASK-027 |
| UX-48 | Superseded by UX-55. The graph and its legend sit at a set width, centred in the card (the map at most 640 px on Gap and 680 px in the tab, the legend a 260 px column), so the card does not stretch the map or leave a hole. Ref. | 4 | Gap analysis, Learning path | TASK-030 |
| UX-49 | Progress check: the week strip and the next milestone sit in the chapter head under the lede. "After Elixir: Phoenix, from Tue 6 Apr" is a one-line card with "See the whole path". | 1, 4 | Progress check | TASK-027, TASK-028 |
| UX-50 | Start: the question and its lede on the left; the GitHub door in the continue field on the right; the quiet doors beside the question; the flow map (artboard 0; a four-column grid since UX-56) under them, using the width; the whole group centred in the first viewport. Changed by UX-57: top-aligned, no vertical centring; the GitHub form is inline under the lede, not in a continue field; the quiet doors are one line under the form. The four-column "How it goes" stays. | 3, 4 | Start | TASK-013 (restyle under UX-41), TASK-045 |
| UX-51 | Skill profile: one line per skill (name, source chip, "Inferred" tag, years and last used, meter and level word). Evidence, years and Confirm open one row at a time. Families in two columns (changed by UX-56: one table, families as row groups). The import line sits in the card head. The continue field is "Continue to Goal". | 1, 4 | Skill profile | TASK-014 (restyle under UX-41), TASK-045 |
| UX-52 | Goal: the goal skills are the hero; templates and the manual form fold into "Change goal", which is open as the hero when there is no goal yet. The continue field is "See the gap". | 1, 3 | Goal | TASK-015 (restyle under UX-41) |
| UX-53 | Gap analysis: the lede states have, part-way, new and the hours saved. "Already there" folds to one line (since UX-55, the route rows' footer line). Before a path exists, the continue field is "Open Learning path" and the ribbon sits on that tab. | 1, 3 | Gap analysis | TASK-022, TASK-032 |
| UX-54 | The rule check after a manual move appears in the coach's colours inside the step, so it reads as the coach's voice. Ref. | 2 | Learning path | TASK-023 |
| UX-55 | **The skill map is superseded by route rows, at the owner's request on 2026-12-05.** The owner approved the book look but not the map: "it does not click 100%, it's very unstable on where it shows things, not standard". On Gap analysis the hero is now a real table with one fixed grid: each step in route order, what it needs first (step badges, no arrows), what you know that shortens it (skill, level, a quiet family label, a transfer bar and %), the hours saved and the time. A footer lists the skills already at target and the total. Known skills that help nothing are counted under the table, with "Show them". On Learning path the "Skill graph" tab is removed: each open step shows the same two facts. Pointing, focusing or pinning lights the step in every view. This supersedes the map parts of UX-44, UX-48 and UX-13 (DESIGN 3.13). It overrides the "skill graph as a map" wording in design 5.1, 5.8 and 5.10, and leaves the map positions in `Planning.Layout` (design 6.1) with no screen to serve. Ref. | 1, 3 | Gap analysis, Learning path | TASK-030 (route rows in place of the map), TASK-033 (linking), TASK-022 |
| UX-56 | **The clean and readable rule on every screen, at the owner's request on 2026-12-05.** On the route rows the owner said "this is what I meant when I said clean and readable" and asked that everything apply the same principles. DESIGN.md now opens with ten rules, each with a reviewer's test: fixed grids, right-aligned figures with consistent units, no lines between items, one primary action, detail on request, inline legends, states by shape and fill, numbers that agree, no boxes around secondary matter, short left-aligned text. Applied: Start's flow map becomes a four-column grid with the replan loop as a chip; Skill profile and Goal become tables (Goal drops the chip repeated on every row); the have-against-need list merges into the route rows as a "Have → need" column with per-row remove and "Add a skill" in the card head; the step list gets column heads, a fixed grid, aligned dates and an "In all" total, with no leader dots; done against planned gets Done, Planned and Behind columns; banners say only what changed; dimming is by colour, not opacity. Supersedes UX-12 and UX-13; changes UX-9, UX-11, UX-14, UX-16, UX-24, UX-44, UX-50, UX-51 and UX-53. Ref. | 1, 3, 4 | All | TASK-014, TASK-015 and TASK-013 (under UX-41), TASK-022, TASK-023, TASK-027, TASK-032, TASK-033 |
| UX-57 | **Start: GitHub inline as the default path, top-aligned, at the owner's request on 2026-12-05.** The owner on the Start board: "too much padding in the top after the header, why? Second, the start from GitHub does not look like the default way: it seems like informational there, with the bookmark thing and the position." The centring (UX-50) left an empty band under the shell, and the continue field's plum card, top right with the ribbon, means "pick up where you left off", so on Start it read as a side note. Now Start is top-aligned with its `h1` where the stage pages have theirs; directly under the lede sits the GitHub form, like a search box: the "GitHub username" label, a 48 px field, the plum "Read my GitHub" (the screen's only plum button) and one help line. No continue field and no ribbon on Start. The other doors are one quiet line under it; "How it goes" stays below. Error directly under the field, also when the button stacks under 760 px (DESIGN 3.27). Changes UX-10, UX-39, UX-47 and UX-50. | 3 | Start | TASK-013 (restyle under UX-41), TASK-045 |

## Not accepted

- **Showing the saving label at rest inside every dashed outline.** It adds labels to the hero, and the lede already states the total.
- **A burn-up line chart for Progress check.** It introduces a second chart grammar; the per-step rows reuse the schedule's.
- **Keeping the compact graph beside the steps on Learning path.** It halved both, and was the main source of the crowding.
- **Compact route rows in a Learning path tab (UX-55).** The step list already is the route, in the same order with the same hours; a second copy of it behind a tab repeats six rows to add two facts. Those facts go inside each open step instead.
