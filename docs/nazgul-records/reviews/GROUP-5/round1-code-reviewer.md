---
verdict: CHANGES_REQUESTED
confidence: 80
review_token: 7009639c212ea0be
---
Code review GROUP-5. Reviewer's one REJECT: (MED 80) the account popover in layouts.ex re-implements a toast and its timer/hover/focus hold in the .Account hook, duplicating CoreComponents.toast/1. Gate decision: verified as real duplication, but the copy confirmation is client-only, so reuse needs a client-to-server round trip; recorded as non-blocking, worth a later task.
Concerns: (MED 72) study-day rules (between, study_day?, behind, strip, week_sum, next_session) live in ProgressLive and partly duplicate Paths.missed_days/4 - the gate verified this and treats it as BLOCKING (design section 7: no business logic in LiveViews); (70) undo_session result discarded; (70) complete_step no-session clause is a silent no-op; (65) .Account hook owns DOM without phx-update="ignore"; (60) previous_visit kept as a date; (60) recent_versions loads full history; (60) max(target, held) repeated in three places; (55) clipboard failure silent; (55) touch_last_seen result ignored; (50) get_learner(id).field nil edge, use scope.learner; (50) comment restates code. Style: nested if for ribbon, elem/2 in HEEx, unused = _assigns, for={%{}} on Start over form.
