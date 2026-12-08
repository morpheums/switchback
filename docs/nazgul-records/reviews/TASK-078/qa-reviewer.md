---
verdict: APPROVE
confidence: 80
review_token: e0541976463b884d
---
QA review of TASK-078: APPROVE. New unit tests (unknown switch, parse!/selection args, check_summary! on FAIL/UNAVAILABLE/missing, literal-secret scan, per-case budget, call_cap classification) each guard real behaviour and fail on base; no key or network. L3/L4/L6/L7 assertions are non-vacuous; L7 is nil-safe.

1. MEDIUM (conf 65): red-run block entries for test/live/coach_test.exs and test/support/live_case.ex are misattributed (capture ran switchback_live_test.exs; live files are exempt, live_case.ex is harness code). Should be removed or annotated as exempt. Real entries for switchback_live_test.exs and live_harness_test.exs plus the hand capture are acceptable.
2. LOW (conf 70): test named "the run exits non-zero..." exercises check_summary!/1 only; run/1 wiring untested (covered by the live run). Rename.
3. LOW (conf 35): summary regex takes the first "N FAIL" anywhere, not anchored to the summary line.
4. LOW (conf 40): reason_for/1 in live_harness_test.exs rescues every exception.
