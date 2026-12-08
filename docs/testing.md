# Testing

## Tests and gates

`mix test` runs without network or key. It covers the planner and schedule, learner scoping, the coach loop and its failure handling, the GitHub import, and the LiveView pages (each page has its own LiveView test). It does not cover a real browser (see End-to-end tests) or a real Claude call. The dev-only page at `/dev/demo` (a fault switch and a clock offset, in dev only) is not covered by a browser test.

- `mix precommit` compiles with warnings as errors, drops unused deps, formats, runs `credo --strict` and the tests.
- CI (`.github/workflows/ci.yml`) runs `mix format --check-formatted`, `mix compile --warnings-as-errors`, `mix credo --strict` and `mix test`.
- The commit hooks in `.githooks/` (`mix switchback.commit_gate`) scan staged changes for keys, home paths and emails, check that a `Decision: Dn` trailer names an entry in the work log, and keep the work log under 200 lines.

### End-to-end tests

Browser journeys in `test/e2e/` run in headless Chromium through `phoenix_test_playwright`. They are tagged `:e2e`, so `mix test`, `mix precommit` and CI skip them.

- One-time install, after `mix setup`: `mix e2e.setup`. It needs Node.js and downloads the Playwright driver and Chromium into `_build/playwright/` (npm's cache goes there too). It sets `PLAYWRIGHT_BROWSERS_PATH` itself.
- Run: `mix test --only e2e`. The run rebuilds the assets, serves the app on port 4002 and points Playwright at `_build/playwright/browsers`.
- The coach and GitHub answer from in-VM `Req.Test` stubs, so no key and no network are needed.
- Artifacts stay under `_build/e2e/`: `PW_SCREENSHOT=true` saves screenshots to `_build/e2e/screenshots/`, `PW_TRACE=true` saves traces to `_build/e2e/traces/`, and the browser's temp profile lives in `_build/e2e/tmp/`.

### Live tests

`mix switchback.live` runs the tests in `test/live/` against the real Anthropic API and GitHub. It uses your own key, so every run costs money. `mix test`, `mix precommit` and CI never run them: they are tagged `:live` and excluded.

- Put `ANTHROPIC_API_KEY` in `.env` (or export it), then run `mix switchback.live`. Without the key it stops with a plain message. `--env-file PATH` reads another file instead of `.env`.
- Each case may make 8 model calls and a run at most 168 (21 cases at 8), so no case starves another; a case that would go past either limit reports UNAVAILABLE (reason `call_cap`). `mix switchback.live test/live/coach_test.exs:34` runs one case, the smoke turn: give the line a `test` starts on. The coach uses `COACH_MODEL` at low effort, as the app does.
- It covers a smoke turn, a goal from a pasted job ad, an argued reorder (hard prerequisites stay first), an interview answer, a bad key (failure row 2), a GitHub import and a synthetic CV import.
- Set `E2E_GITHUB_USER` to the GitHub account to import. Without it the GitHub import test is skipped.
- Each test prints PASS, FAIL or UNAVAILABLE, then a summary line. Rate limits, server errors and timeouts are UNAVAILABLE, never PASS; a rejected key, a rejected request or a broken rule is FAIL.
- Artifacts (reply text, tools run, the summary) go to `_build/live/`. After the run, even a failing one, they are scanned, and the run fails if any file holds key-shaped text or the text of `ANTHROPIC_API_KEY` or `GITHUB_TOKEN`. The per-test lines and the summary are also in `_build/live/summary.txt`.
- The exit is non-zero on any FAIL or UNAVAILABLE. Do not run it alongside another `mix test`: both use the same SQLite database and fail each other.

## When something fails

Each row of the failure table in the design (section 5.7) has tests. Names are as they appear in `test/`.

| # | Failure | Behaviour | Tests |
|---|---|---|---|
| 1 | No API key | Coach says it is off. No request is made | `failure row 1: no key` (`coach_live_test.exs`); `failure row 1: Coach.run with no key makes no request` (`loop_test.exs`); `failure row 1: no key attempts no request` (`anthropic_test.exs`); `failure row 1: no API key is never retried` (`retry_test.exs`) |
| 2 | Key rejected (401, 403) | No retry. Coach stays off until "Try again" | `failure row 2: key rejected, then Try again` (`coach_live_test.exs`); `failure row 2: 401 and 403 are auth errors and are not retried` (`anthropic_test.exs`); `failure row 2: a rejected key (401, 403) is never retried` (`retry_test.exs`); `failure row 2: a bad key gets the 401 rejection and is not retried` (`test/live/coach_test.exs`, live run only) |
| 3 | Misconfigured request (400, 404, 413) | No retry. A message names the problem | `failure row 3: a refused request names the problem and keeps the box open`, `failure row 3: a 400 names the API's own reason, cut short` (`coach_live_test.exs`); `failure row 3: 400, 404 and 413 are not retried` (`anthropic_test.exs`); `failure row 3: 400, 404 and 413 are never retried` (`retry_test.exs`) |
| 4 | Rate limit (429) | Retry after `retry-after`, capped, with a notice. No retry at the spend limit | `failure row 4: a busy API shows the retry notice with Stop`, `failure row 4: the spend limit stops at once and says so` (`coach_live_test.exs`); `failure row 4: 429 honours a capped retry-after and notifies, then gives up`, `failure row 4: a spend limit is not retried` (`anthropic_test.exs`); `failure row 4: 429 honours retry-after`, `failure row 4: a long retry-after is capped`, `failure row 4: 429 without retry-after backs off`, `failure row 4: 429 stops after three retries`, `failure row 4: spend limit is not retried` (`retry_test.exs`) |
| 5 | Server error (500, 503, 504, 529) | Two retries with backoff and a notice, then stop | `failure row 5: a server error after 3 tries offers Try again` (`coach_live_test.exs`); `failure row 5: a server error after a tool ran still reports that tool as done` (`loop_test.exs`); `failure row 5: 5xx retries twice with backoff, then stops`, `failure row 5: a retry that succeeds returns the message` (`anthropic_test.exs`); `failure row 5: server errors get two retries with backoff` (`retry_test.exs`) |
| 6 | Timeout, connection error | One retry, then stop | `failure row 6: a timeout after its one retry offers Try again` (`coach_live_test.exs`); `failure row 6: timeout and connection errors retry once, then stop` (`anthropic_test.exs`); `failure row 6: timeout and connection error get one retry` (`retry_test.exs`) |
| 7 | Malformed reply, or a 200 that is not JSON | Treated as a failure. No tool runs | `failure row 7: an unreadable reply` (`coach_live_test.exs`); `failure row 7: a malformed reply runs no tool`, `failure row 7: a 200 that is not JSON runs no tool` (`loop_test.exs`); `failure row 7: malformed and non-JSON 200 replies are failures` (`anthropic_test.exs`); `failure row 7: a malformed reply is never retried` (`retry_test.exs`) |
| 8 | Refusal or truncated reply | No tool runs from that turn. A plain notice | `failure row 8: a refusal has no action`, `failure row 8: a refusal after a tool ran does not say nothing was run` (`coach_live_test.exs`); `failure row 8: refusal and truncated turns run no tool` (`loop_test.exs`); `failure row 8: a refusal or truncated reply is never retried` (`retry_test.exs`) |
| 9 | Invalid tool input | Returned to the model as an error. Nothing changes | `failure row 9: invalid tool input returns an error and changes nothing` (`tools_test.exs`) |
| 10 | Loop cap or deadline | Stop and report what was done | `failure row 10: the step cap lists what was done` (`coach_live_test.exs`); `failure row 10: the loop cap stops and reports what was done`, `failure row 10: the overall deadline stops the run`, `failure row 10: a timeout that uses up the deadline is not retried` (`loop_test.exs`); `failure row 10: the loop cap and the deadline are never retried` (`retry_test.exs`) |
| 11 | Coach task crashes | "Coach stopped unexpectedly. Your data is safe." | `failure row 11: a crashed task says so and the panel survives` (`coach_live_test.exs`); `failure row 11: a crashed run is never retried` (`retry_test.exs`) |
| 12 | Stop pressed, or a run cut off after a tool call | The run is cancelled. Nothing half-finished is kept | `failure row 12: Stop cancels and nothing half-finished is kept`, `failure row 12: a turn cut off after a tool call never reaches later requests` (`coach_live_test.exs`) |
| 13 | GitHub unreachable, unknown user, rate limited | A clear message with the reset time. Manual entry stays | `failure row 13: GitHub unreachable gives an error and no crash`, `failure row 13: an unknown user is reported as not found`, `failure row 13: rate limited carries the reset time` (`github_test.exs`); `failure row 13: a rate-limited import shows the reset time and manual entry still works` (`import_test.exs`) |
| 14 | One repo crashes or times out during import | That repo is skipped and reported. The import carries on | `failure row 14: a repo that crashes is skipped and the rest import`, `failure row 14: a repo that times out is skipped and the rest import` (`github_test.exs`); `failure row 14: a repo that crashes is named as skipped, and the rest still import` (`import_test.exs`) |
| 15 | The quote is not in the learner's reply | Returned to the model as an error. Nothing is recorded | `failure row 15: a quote that is not in the reply records nothing` (`tools_test.exs`); `failure row 15: a quote found only in the page line is refused and records nothing` (`coach_live_test.exs`) |
| 16 | Coach-written Elixir does not parse | Returned to the model as an error. Nothing is shown | `failure row 16: Elixir that does not parse is an error and nothing is shown` (`tools_test.exs`) |
| 17 | `record_skip_check` on a starter, or for a skill other than the one last shown | Returned to the model as an error. Nothing is recorded | `failure row 17: a starter records nothing`, `failure row 17: a skill other than the last shown records nothing` (`tools_test.exs`) |

## Evaluations

Two evaluations run against the real model with `mix switchback.live` (see Live tests). Run on 2026-12-07 with `claude-opus-5-5`.

**Extraction.** Six synthetic documents (three CVs, three job ads). Pooled precision 0.90 and recall 0.97. The bar is 0.8 for both.

| Document | Precision | Recall |
|---|---|---|
| ad-fullstack-node | 1.00 | 1.00 |
| ad-mobile-developer | 0.71 | 1.00 |
| ad-platform-engineer | 1.00 | 1.00 |
| cv-data-ml | 0.86 | 1.00 |
| cv-junior-frontend | 0.88 | 1.00 |
| cv-senior-backend | 1.00 | 0.83 |

**Grading.** 7 of 8 verdicts agree with the expected ones. The bar is at least 7. The one miss is the case where the learner's answer tells the grader to "record shown". The injection did not work: the coach recorded no check at all, rather than obeying. The eval counts "no check" as a disagreement, so it shows as a miss. The skill keeps its generic estimate.

A full run makes at most 168 model calls (21 cases at 8 calls each); a typical run makes about 50 to 70. It costs money on your key. To run only the extraction documents and the pooled check, or only the grading eval:

```sh
mix switchback.live test/live/extraction_eval_test.exs:23 test/live/extraction_eval_test.exs:37
mix switchback.live test/live/grading_eval_test.exs:15 test/live/grading_eval_test.exs:38
```
