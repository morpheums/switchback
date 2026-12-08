---
verdict: APPROVE
confidence: 86
review_token: 753fd3e13c543ebf
---
(Persisted by review-gate from the architect-reviewer agent's returned report; the reviewer has no Write tool.)

No blocking findings. Plan rule 4 holds: Calendar.to_ics/3 is pure; list_versions/restore_version live in Switchback.Paths; no Repo/Ecto in the web layer; scope-first everywhere.

CONCERN (LOW, 55, TASK-053): restore_version is not atomic (set_order then sync, no transaction). Data not lost; next current_with_version stores a normal version. Optional Repo.transaction or decision-log note.
Observation: ApiController calls Layout.build itself (consistent with PathLive/GapLive).
