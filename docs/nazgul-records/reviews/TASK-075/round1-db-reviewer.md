---
verdict: APPROVE
confidence: 88
review_token: 54e023c8da2adebd
---
DB review of TASK-075. All checklist items PASS.

- No schema/migration change; github_cache table, unique username key, one-hour rules unchanged.
- Own-token import neither reads nor writes the cache (github.ex:60-68; write only when listing == :public, ~line 132); test asserts no hidden-svc/token in stored rows.
- Public imports unchanged; GET /users/{name}/repos returns public repos only, so no private: true can be cached. `private` in @repo_fields (github.ex:29) is false/absent for public; old cache rows still read fine.
- Learner scoping and Intake.save rows unchanged; thin? computed in memory; no raw SQL; no transaction around HTTP.

Concerns (LOW, non-blocking):
1. 60: github.ex:60-78 a transient GET /user failure makes the owner's import silently fall back to the public cache/listing (not a leak). Accept and keep D14 note, or surface it.
2. 45: github.ex:62-67 binding payload inside cond is style only.
3. 90 (PASS): one extra GET /user per import while a token is set; D14 records the cost.
