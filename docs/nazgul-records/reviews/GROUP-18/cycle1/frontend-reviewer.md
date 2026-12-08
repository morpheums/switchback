---
verdict: CHANGES_REQUESTED
confidence: 85
review_token: 2719563adb83217f
---
GROUP-18 frontend review. Read: coach_live, goal_live, gap_live, path_live, profile_live, progress_live, start_live, progress_view, coach/core/goal/profile component hunks, hook and CSS hunks. layouts, level_line, path_components, route_rows, session_components, skill_editor were checked by grep only.

REQUIRED FIXES (both CONFIRMED by the orchestrator against HEAD)
1. lib/switchback_web/live/coach_live.ex:79 (handle_event "starter"), MEDIUM, confidence 85. `if (page && can_send?(socket)) and text in ...` uses `and` with a left side that is nil when `starter_page/1` returns nil (divider nil and turn_count > 0, via the second clause). `nil and _` raises BadBooleanError, so a stale starter click after the first message crashes the LiveView. Fix: `if page != nil and can_send?(socket) and text in CoachPage.starters(page)`.
2. lib/switchback_web/live/goal_live.ex:95 and :110 (handle_event "change_stack" and "set_stack_role"), MEDIUM, confidence 85. Both require a non-nil `stack` and have no fallback clause (pick_stack and confirm_template do). A double click on change-stack (goal_chooser.ex:374) or a late set_stack_role after cancel (goal_chooser.ex:502) raises FunctionClauseError. Fix: add a no-op fallback clause for these two events.

NON-BLOCKING
- Known item 5: assets/css/app.css `#skills-table tr[data-open] + tr[data-detail] > td::after` top offset `calc(var(--spacing) * -12)` is tied to profile_components.ex `h-12` by hand, same pattern in `#steps-table tbody[data-open]::after`. Fragile only on change; one `--row-h` token would fix both (60).
- progress_view.ex `time_text/3` adds `estimate.total + estimate.logged` in the view model; have Paths return the combined total (60).
- core_components.ex `.Tween` hook sets textContent of its own element without a hook-owned child under phx-update="ignore"; a server re-render mid-count is reverted by morphdom (50).
- The tween/1 `String.replace(&1, " ", " ")` is a space to non-breaking-space replacement (orchestrator verified the bytes); not a no-op. Dismissed.
- assets/js/app.js topbar colours hard-coded outside @theme (low). profile_live.ex `apply` error fallback reports "not in your profile" for any unexpected error (low, wording).
- Known items: 1 and 2 accepted as known limits; 3 not assessed; 4 is a11y's call.

PASS
- Async: start_async(:run) has an {:exit, _} path, stop_run uses cancel_async, stale runs ignored by run_ref.
- Coach switch: role="switch", aria-checked, aria-labelledby, aria-disabled when locked, phx-click omitted when locked; off, no-key and switched-off notices render.
- Streams: goal_skills uses stream_configure(dom_id), phx-update="stream". Forms via to_form with phx-disable-with. PubSub subscribed inside connected?/1.
