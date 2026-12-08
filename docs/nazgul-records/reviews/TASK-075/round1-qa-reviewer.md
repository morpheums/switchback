---
verdict: CHANGES_REQUESTED
confidence: 82
review_token: 54e023c8da2adebd
---
QA review of TASK-075 (as returned; review-gate verification notes are in consolidated-feedback.md).

PASS: seam entry through real producer (Req.Test via GitHub.fetch, real LiveView import); own listing + query params asserted (github_test.exs:555-577, raw host refuted for the private path); case-insensitive login (String.upcase); other-token and no-token tests guard the new branch (pass at base by design, acceptable); cache both ways discriminating (own.cached? == false; public refute hidden-svc); evidence sentence test; thin rule covers count branch, all-level-1 branch and rich-hides; async: false; invented fixtures.

Findings
1. REJECT, 85: Red-run block (manifest lines 67-94) names only the placeholder "(no FAIL: line reported for this file)" for each file and attributes no new test; the script says exit 1 with no FAIL line for profile_live_test while the hand capture names a failure. Hand captures (manifest 52-57) are specific and plausible. Fix: re-run scripts/red-run.sh with per-test attribution; record enumerated N/A for the two base-passing tests.
2. REJECT, 80: github_test.exs:575 and test/support/fixtures/github.ex:493-494. The contents route answers any request regardless of authorization/accept headers; the own-import test asserts only %{"package.json" => _} = hidden["manifests"]. Dropping the bearer or the application/vnd.github.raw+json accept on the contents request would still pass. Fix: make the contents route 404 unless Bearer + raw accept, or send {:auth,...}/{:accept,...} and assert.
3. CONCERN, 70: GET /user failure fallback (401 with token) untested.
4. CONCERN, 55: token on cross-host redirect neither tested nor argued (Req default drops it; security/code reviewers verified in deps/req).
5. CONCERN, 70: thin-notice test does not assert the sb:focus push to #levels-<id> (assert_push_event pattern at profile_live_test.exs:473).
6. LOW, 60: `refute stored =~ @token` near-trivial.
7. LOW, 60: signals_test private?: false churn; no direct private?: true collect case.
8. LOW, 50: no GitHub-path log-absence test for the token.
