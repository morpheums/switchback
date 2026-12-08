---
verdict: CHANGES_REQUESTED
confidence: 84
review_token: 2719563adb83217f
---
GROUP-18 code review. Read: the live/*.ex hunks, page_context, stages, params, path_budget, profile_editor, progress_view, skill_search, path/profile/gap components, level_line, core_components, session_components (partial), layouts hunks. Not read in full: goal_chooser, goal_components, route_rows, schedule_chart, coach_components, skill_editor, charts, distance_badge, and the context files beyond function heads.

REQUIRED FIXES (both CONFIRMED by the orchestrator against HEAD)
1. lib/switchback_web/live/coach_live.ex:79 (handle_event "starter"), MEDIUM, 85. `(page && can_send?(socket)) and text in ...` raises BadBooleanError when `starter_page/1` returns nil (divider nil, turn_count > 0). The earlier `when page != nil` guard was removed. Fix: `page != nil and can_send?(socket) and text in CoachPage.starters(page)`.
2. lib/switchback_web/live/progress_live.ex:86-91 (handle_event "ask_early"), MEDIUM, 80. `{:error, _reason} -> nil` assigns `early_finish: nil`; the template only renders the confirm when `@confirm? && @early_finish` (progress_live.ex:293), so a failed preview shows nothing and the learner sees no error. Fix: on {:error, _} keep confirm?: false and call ActionError.fail with a visible message, as `complete_step` does.

NON-BLOCKING
1. profile_editor.ex split_month/1: `Integer.parse(m) |> elem(0)` yields :error on a crafted month via pick_last_used/2; forged event only (70). Match `{n, ""}` with a fallback.
2. profile_editor.ex pick_last_used/2 calls Date.utc_today() in a module documented as pure; pass today in (60).
3. goal_live.ex apply_level catch-all hides three causes behind one message (60).
4. profile_live.ex apply catch-all reports "not held" for any non-changeset error (55).
5. .Tween hook writes textContent without phx-update="ignore" (60); state the exception in the @doc or read a data-value.
6. tween/1 String.replace(" ", " "): orchestrator verified the bytes are a non-breaking-space replacement, not a no-op; writing the escape would make it visible (low).
7. path_components steps_section `last_kind` is hard to read (40). PageContext.assign/2 shares a name with Phoenix.Component.assign/2 (35).
Known items 1 and 5 visible and not re-flagged; 2 outside slices.

PASS
- Silent-failure hunt: other with/else, `_ ->`, {:error, _} branches flash, ActionError or no-op on stale events. No `rescue _`. Coach put_on surfaces "Not saved".
- Nil safety: session_field guarded; ProgressView.card/7 and confirm_text nil-clause guarded.
- No stale references to removed helpers. AGENTS rules respected (no else-if, no struct access, <.icon>, ~p, :key, cond). Comments are one line and state a why. No home path, email or token.
