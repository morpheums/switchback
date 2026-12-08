---
verdict: CHANGES_REQUESTED
confidence: 82
review_token: 7009639c212ea0be
---
Frontend review GROUP-5. REJECT (HIGH 85, verified): ProgressLive (progress_live.ex:142-249, 276, 539-574) does session arithmetic, schedule rows, missed-day counts, week strip and next-session date; design section 7 forbids business logic in LiveViews. Fix: move into a Paths function that returns a view-ready map (model: Paths.since_last_visit/2).
REJECT (MED 80, dropped by gate): forms with for={%{}} instead of to_form/2 - the StartLive GitHub/CV forms are not changed by this group's diff and the Start over form has no fields; kept as a non-blocking style note.
Concerns: (72) bar widths computed in template; (72) .Account hook without phx-update="ignore"; (75) double click on Done for today logs two sessions, add phx-disable-with; (70) assigns passed into helpers in template; (65) hard-coded oklch hatch colour at progress_live.ex:9; (60) copy resume link has no failure state; (50) undo result ignored; (55) Start CV read maps every coach error to one message; (60) goal loaded twice; GapLive handle_info after defp.
Passes: Layouts.app shell, single flash_group, live_session membership, per-learner PubSub guarded by connected?, nil and empty states, popover/dialog keyboard and focus, invalid-link bar, since banner, table semantics, no inline script.
