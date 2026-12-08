---
verdict: APPROVE
confidence: 74
review_token: 1c5700e96b95bf18
---
# QA review GROUP-4
Required tests exist (planner prerequisite and determinism properties, schedule properties, estimate reference cases, tiers, gap properties); real producers and SQL sandbox; async rules respected; no Process.sleep.
Non-blocking: red-run entries name no failing case and the mix runner is unpinned (all manifests, MEDIUM 70); Learners.set_order validation untested (MEDIUM 65); gap_live_test.exs:333-350 name contradicts glyph asserted; padding tests (estimate_test.exs:76-78, 149-157; gap_test.exs:37); duplicate determinism tests in gap_test.exs; copy-pinned assertion path_live_test.exs:346-350; redundant/misnamed assertions path_live_test.exs:416,362-374; changeset test in LiveView file (path_live_test.exs:631-639).
Out-of-scope: design 5.3 skip-credit sources taxonomy and stack tiers not read by Planning.with_credit/3.
