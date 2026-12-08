---
verdict: APPROVE
confidence: 90
review_token: 47218ad625b11445
---
No migration required: template_key and target_stack are existing string columns; the 80-char cap is in Goal.changeset/2 and the combined key (~45 chars) fits; unique index on learner_id unchanged; learner id from scope in every clause; replace-goal write is one transaction with no network I/O; get_template/2 refuses a stack as role and unknown slugs.

Non-blocking (confidence 40): get_template/2 decodes the template JSON per call; template_goal/2 does one get_by_name read per skill (pre-existing pattern); template_key is not checked against a known template (consistent with existing design).
