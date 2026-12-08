---
verdict: CHANGES_REQUESTED
confidence: 80
review_token: 87a676aba8f79999
---
# Code review GROUP-7 round 2
Round-1 blockers 1-3 resolved: danger-colour test deleted and the copy test reduced; vacuous retry test removed and :bogus used directly; :spend_limit has its own row and copy (no "tries", no action). The reply handler is correct (current turn only, id matched, catch-all ignores stale or malformed).
Blocking (new, LOW, conf 80): TASK-034. Deleting the "every kind gets a decision" test left Error.kinds/0 (lib/switchback/coach/error.ex:65-66, with its @spec) with no caller in lib/ or test/ (verified by grep). Delete the @spec and def; @kinds still backs the guard in new/2.
Non-blocking: catch-all reply clause could carry a one-line comment; the "rows no LiveView test reaches" test still asserts bold copy strings (rule 13); retry_test.exs:67 grouped name "rows 8, 10, 11, 12".
