---
verdict: CHANGES_REQUESTED
confidence: 82
review_token: 753fd3e13c543ebf
---
(Persisted by review-gate from the code-reviewer agent's returned report; the reviewer has no Write tool.)

BLOCKING (HIGH, 80, TASK-053): Paths.apply_restore calls Learners.set_order(scope, ids, []), which writes order_waivers unconditionally and wipes the learner's current waivers. Pass the current (pruned) waivers through; add a test with one waiver surviving restore; correct the decision entry.
CONCERN (75, TASK-052): dead distance_meter in core_components.ex:267.
CONCERN (60, TASK-055): api_controller gap/2, path/2 catch-all _ -> maps any error to empty goal; match {:error, :no_goal} explicitly.
CONCERN (40, TASK-055): api_json estimates[step.skill_id].total no fallback.
CONCERN (85 on fact, LOW, TASK-051): empty "## Extensions" heading in README.
CONCERN (50, TASK-053): list_versions Enum.at pairing; redundant recent_pair clause.
CONCERN (60, TASK-052): distance_badge_test "stated multiplier is the one the estimate applies" compares Tiers.factor with itself (rule 12).
CONCERN (45, TASK-054): Calendar take/3 has no invalid-UTF-8 clause; chunks/3 could loop forever (latent).
PASS: RFC 5545 CRLF, escaping, 75-octet folding, stable UIDs; restore no-change; API token; telemetry.
