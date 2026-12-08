# GROUP-18 consolidated feedback

Verdict: CHANGES_REQUESTED. Architect, security and db APPROVE. Code, qa, frontend and a11y request changes. Every item below was checked by the review-gate against HEAD and confirmed. No finding was in the adversarial borderline band with HIGH severity needing a downgrade (QA's red-run finding at 80 was downgraded by the gate on the documented evidence rule, below).

## Required fixes
1. lib/switchback_web/live/coach_live.ex:79 `handle_event("starter")`: `(page && can_send?(socket)) and text in ...` raises BadBooleanError when `starter_page/1` returns nil (divider nil, turn_count > 0). Use `page != nil and can_send?(socket) and text in CoachPage.starters(page)`. Owner: TASK-114. Raised by: code, frontend.
2. lib/switchback_web/live/goal_live.ex:95 and :110 `change_stack` / `set_stack_role`: no fallback clause, so a double click or late event with stack nil raises FunctionClauseError. Add a no-op fallback for both events. Owner: TASK-112. Raised by: frontend.
3. lib/switchback_web/live/progress_live.ex:86-91 `ask_early`: `{:error, _} -> nil` leaves the confirm unrendered (line 293 needs `@early_finish`), so the failure is invisible. Show it through ActionError / error state as `complete_step` does. Owner: TASK-115. Raised by: code.
4. lib/switchback_web/components/charts.ex:71: `data-[lit=off]:opacity-55` dims text to about 3.7:1 and contradicts DESIGN.md line 258. Dim by colour instead. Owner: TASK-115 (the DESIGN.md contract; the class predates the group). Raised by: a11y.
5. test/e2e/motion_and_theme_test.exs (reduced-motion E8 test): `assert computed(conn, @watch_animate) >= 0` cannot fail; make it a real check or delete it. Owner: TASK-114. Raised by: qa.
6. test/e2e/motion_and_theme_test.exs (E8 "...and the rows of the first render do not"): name claims an unasserted behaviour; assert first-render row ids are absent from `window.animated`, or rename. Owner: TASK-114. Raised by: qa.
7. Text input boundaries at about 1.4:1 (skill_editor.ex, profile_components.ex, goal_chooser.ex `#ways-q`, coach_components.ex textarea): WCAG 1.4.11. Give text inputs a 3:1 edge. This touches the approved hairline look, so the coordinator may log it in docs/owner-todo.md as an owner decision instead. Owner: TASK-111 (skill editor, profile inputs); chooser and coach inputs TASK-112 / TASK-114. Raised by: a11y.

## Downgraded by the gate
- QA's "no red run for the gap and progress elsewhere tests" (TASK-118): the manifest records the base pass (55 of 55) as evidence under the tightened/working-behaviour rule, with the gate switch logged in docs/agent-decisions.md. Non-blocking.

## Known items, judged
1. Progress open past midnight keeps old `today`: accepted limit, no data effect (architect, security, frontend, qa, a11y agree). Optional recompute per event. Non-blocking.
2. Rename-only goal change sends no broadcast: accepted limit (architect: broadcasting from Learners.set_goal would couple Learners to Paths' topics; db: title not in comparable snapshot). Non-blocking.
3. Goal-row e2e teardown noise: plausibly the undo's plan-changed reload still in flight at sandbox exit (qa, 60). End the test on a DOM state set after the reload. Non-blocking.
4. line-graph 2.7:1: acceptable exemption (a11y); keep the DESIGN.md note.
5. td::after offset tied to h-12: no a11y impact; fragile on change only; one `--row-h` token would fix it and the steps-table twin (frontend, architect). Non-blocking.

## Non-blocking follow-ups
- profile_editor.ex split_month/1 crashes on a forged month (`Integer.parse |> elem(0)` yields :error); match `{n, ""}` with fallback. pick_last_used/2 reads Date.utc_today() in a "pure" module; pass today in. (code)
- Skills.stack_groups/1 re-decodes the overlay per call; cache at compile time. skills_test.exs hard-codes 111. (architect, db)
- Paths.preview_completion mirrors complete_step's profile edit; share a helper and test them against each other. Pin StudyDays first-week boundary (diff 6 and 7). (architect)
- learners.ex resolve_rows/3 N+1 skill_visible?/2; Paths.load/2 may write a plan version on read; prune_waivers swallows to a warning; Seed.run!/2 hard-codes {:ok, :done}. (db)
- progress_view.ex time_text/3 sums hours in the web layer. .Tween writes textContent without phx-update="ignore". tween/1 NBSP replace: write the escape so it is visible. apply_level and profile apply catch-alls hide causes. (frontend, code)
- QA: profile CV-line test asserts only #coach-starter-0; progress test expectation drawn from Rubric.levels(); th nth-child selector; CoachPage.empty inequality; three near-duplicate layout_test boxes; design_system_test pins file names. Process: scripts/red-run.sh names no case for mix.
- a11y owner-eyes: Safari check of role="status" on display: contents; "Change stack" target size; keyboard Confirm in Profile is tabindex -1 (Apply covers it).
