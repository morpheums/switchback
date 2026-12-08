# GROUP-17 consolidated feedback

Verdict: all seven reviewers APPROVE. No required fixes. No finding at confidence >= 80, so the adversarial cross-check had nothing to examine.

## Non-blocking follow-ups
1. lib/switchback_web/live/goal_live.ex:58 (+ goal_components.ex:292-301): `[recommended | _] = ...` crashes on a role with no stacks; use case + ActionError. (architect, security, code, frontend)
2. lib/switchback/coach/tools.ex:396-412: non-role template with a stack is forwarded unchecked, losing the named-stacks message; add clause and a tools_test case. (code, qa, architect)
3. lib/switchback/skills.ex:164-176: role_stacks/1 readability. (code)
4. lib/switchback/coach/tools.ex:358: shorten history clause in comment. (code)
5. lib/switchback_web/components/gap_components.ex:8-30: add one test pinning the checked credit title / data-basis hooks (gap_live_test.exs:466-476, 515, 545). (qa)
6. test/switchback/skills_test.exs ~175: pin literal 111. (qa)
7. Manifests' mechanical red-run.sh entries name no case; hand captures are the evidence; note it or re-run with deps variables. Process: scripts/red-run.sh should refuse no-case entries. (qa, code)
8. coach_components.ex:429-434: "I don't know" can add a sixth button to years replies. (frontend)
9. Seed.goal_templates!/0 decodes JSON per call. (db)
10. a11y: title-only tooltips for truncated helper name and checked icon (route_rows.ex:292-336, gap_components.ex:8-40); no status announcement on by-hand save (profile_live.ex:263,292). Owner-eyes checks: keyboard "Other stacks" with coach open, screen-reader read of checked credit, Gap cell at 1280.
