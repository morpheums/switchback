# TASK-075 consolidated review feedback

Verdicts: architect APPROVE 88, security APPROVE 88, code APPROVE 84, db APPROVE 88, frontend APPROVE 82, qa CHANGES_REQUESTED 82.

## Blocking (QA, verified)
- QA 2 (VERIFIED, real): test/support/fixtures/github.ex:493-494 contents route ignores authorization/accept headers; github_test.exs:575 asserts only that the manifest arrived. Nothing pins that the bearer goes to the API host with accept application/vnd.github.raw+json for a private manifest. Fix is test-only: fixture sends {:auth, host, header} / {:accept, header} (or 404s without them) and the own-import test asserts them. Security reviewer verified the code does this correctly (authorize/3 covers :contents; accept/2).

## Dropped / disputed (reported to coordinator, verdict not changed)
- QA 1 (red-run block attributes no test): NOT a TASK-075 defect. The same generic "(no FAIL: line reported for this file)" entries appear in TASK-073 (2) and TASK-074 (5), which the DONE gate accepted; it is a red-run.sh limitation. Hand captures in the manifest are specific and credible. Treated as non-blocking; QA's verdict stands as returned.

## Non-blocking concerns
- Security: documented limit (keyed server serves owner's private repos to anyone importing the owner's name) judged acceptable for a local-only app; optional opt-in env hardening (LOW 60). Redirect credential stripping verified in deps/req steps.ex:1582-1593.
- QA 3: add test for /user 401 fallback with token. QA 5: assert sb:focus push in thin-notice test. QA 6-8 optional.
- Code/DB: own_account? swallows /user failure silently (owner's import silently falls back to public); cond binds inside condition; Map.get(:private?) default; @thin_repos mid-module; first_inferred List.first(for).
- Architect: one extra GET /user per import when a token is set (documented in D14).
- Frontend (stale copy, noted): profile_live.ex:750-752 "Public repos only, no token" and "cached for an hour"; "Reading public repos..." at profile_live.ex:332, start_live.ex:309,312; start_live.ex:207,488,553 public-only wording. Notice not inside role=status #import-summary; no thin notice on Start.
