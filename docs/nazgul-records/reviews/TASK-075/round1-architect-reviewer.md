---
verdict: APPROVE
confidence: 88
review_token: 54e023c8da2adebd
---
Architecture review of TASK-075 against design 6.1-6.3. No blocking findings, two low-severity notes.

Boundaries (PASS): Switchback.GitHub stays the only HTTP boundary; /user, /user/repos and contents calls go through request/4 and client/1. Raw host never gets the token (authorize covers :api and :contents only). Token read from the module's config(). Failed GET /user falls back to public. Skipping the cache both ways for an own import is simple and recorded in docs/agent-decisions.md with a reverse path.

Purity (PASS): Signals.collect and Evidence still pure. private? flows GitHub "private" field -> @repo_fields -> Signals.collect (OR per skill) -> Evidence sentence, only for skills a private repo gave.

Intake.thin? (PASS): computed in Intake.save/3 (context layer), reuses GitHub.scanned?/1; LiveView only renders and opens a row.

Findings
1. LOW, 60: lib/switchback/github.ex:62-64 own_account?/1 spends one extra GET /user per import when a token is set, before the cache check. Documented cost in D14.
2. LOW, 55: lib/switchback_web/live/profile_live.ex:462-469 first_inferred derived in the LiveView load from @kinds ordering; presentation ordering, acceptable.

Out-of-scope candidate: none.
