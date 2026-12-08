---
verdict: CHANGES_REQUESTED
confidence: 82
review_token: 753fd3e13c543ebf
---
(Persisted by review-gate from the frontend-reviewer agent's returned report; the reviewer has no Write tool.)

BLOCKING (85, TASK-052): dead distance_meter/1 (and @words/@segments, @doc) left in lib/switchback_web/components/core_components.ex:~260-290 beside DistanceBadge, with different copy. Delete it; grep confirms no caller. (Verified: only the definition remains.)
BLOCKING (82, TASK-055): step-selection rule (held_level < target_level) duplicated in lib/switchback_web/controllers/api_json.ex:35; same filter in paths.ex:374 and path_live.ex:348. Move to a context function (e.g. Paths.path_steps/1) and use it from ApiJSON and PathLive. (Verified in files.)

CONCERN (70, TASK-052): effect copy now "x1.25 hours" instead of plain "about 25% more time than a stack you know"; not backed by design text.
CONCERN (72, TASK-053): Restore absent from banner "What changed" (UX-45); history inline list without "Path history" heading, not the approved popover.
CONCERN (55, TASK-053): handle_event("restore_version") has no clause for a missing "number" param (FunctionClauseError).
CONCERN (50, TASK-053): "By you." appended to the first-version note.
