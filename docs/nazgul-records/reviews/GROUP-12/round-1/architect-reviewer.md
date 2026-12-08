---
verdict: APPROVE
confidence: 86
review_token: 18c9a0225651660d
---
GROUP-12 holds the architecture rules. Engine owns the maths in Planning.SkipCredit.adjust/2 (shown min(p+15,90), partly unchanged, not_shown max(div(p,2),1)); a check never creates a credit; the three server rules for record_skip_check come from server-set opts (replied, last_shown); author is server-set (PlanVersion.build/5), never cast; tools.ex 578 lines (cap 595).

Findings (non-blocking):
- LOW, 70, learners.ex:842-848, TASK-091: unknown source returns :unknown_skill; should be :unknown_source (split the if into a with; update @spec and test).
- LOW, 65, planning/diff.ex:1244-1245, TASK-092/095: describe_credit always says "after a check" even when a check was cleared; branch on the to-basis.
