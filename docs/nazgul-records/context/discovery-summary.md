# Discovery Summary

- **Run at**: 2026-12-05T13:19:07Z
- **Mode**: sequential (61 files, far below the 500-file threshold for parallel scanners)
- **Files scanned**: 61 (everything outside `nazgul/`, `.claude/`, `.git/`, `deps/`, `_build/`), of which 29 are Elixir or HEEx sources under `lib/`, `test/`, `config/` and `priv/repo/` (1,345 lines under `lib/`)
- **Classification**: GREENFIELD, confidence MEDIUM (scaffold-only code; the design, architecture and look are already settled)

## Key Findings
- The project is a fresh Phoenix 1.8.17 / LiveView 1.2.15 app on Elixir 1.20.5 and OTP 29 with SQLite (`ecto_sqlite3` 0.27.0). Only generator output exists, plus an empty sticky coach panel. The spike proved the sticky-coach mechanism and is recorded as decision D2. No contexts, schemas, migrations or product tests exist.
- `docs/superpowers/specs/2026-12-05-switchback-design.md` is the objective and the source of truth. It fixes the module map, the process model, the LLM client behaviour, a 14-row failure table with one test per row, the quality bar and the look. Discovery described it and re-decided nothing.
- Dependencies the design relies on are not installed yet: `req` 0.7.5, `credo` 1.7.19, `stream_data` 1.4.0, `tidewave` 0.9.2. `AGENTS.md:6` wrongly says `:req` is already included. daisyUI is installed and is to be removed.
- All gates pass today: `mix test` (5 tests), `mix format --check-formatted`, `mix compile --warnings-as-errors`. Coverage is 29.28% of generator code, which means nothing yet.
- The main risk is a leak, not an attack: a key, an email address, a home path or real personal data reaching git or the logs, where history cannot be rewritten. The reviewers treat that as blocking.

## Existing Documentation
- 11 docs found, quality: PARTIAL. The design documentation is thorough; as-built documentation is minimal (the README is the generator stub, the work log has D1 and D2).

## Reviewer Agents Generated (9)
All rendered from the plugin's `agents/templates/reviewer-base.md`; read-only (Read, Glob, Grep), `maxTurns: 30`.

| Reviewer | Model | Why |
|---|---|---|
| `architect-reviewer` | sonnet | More than 10 source files. Checks design 6: boundaries, pure core, scope first, no custom processes, derived plan |
| `code-reviewer` | haiku | More than 10 source files. Checks design 7's idiomatic checklist, `AGENTS.md`, swallowed errors, nil safety, lean comments |
| `security-reviewer` | sonnet | More than 10 source files. Checks key exposure, learner scoping, untrusted model and GitHub input, leaks into the repo |
| `qa-reviewer` | haiku | ExUnit detected. Checks seams, the design's required tests (one per failure row), red-run evidence |
| `performance-reviewer` | haiku | Database detected. Checks blocking LiveView callbacks, bounded retries and concurrency, N+1 on SQLite |
| `a11y-reviewer` | haiku | HTML frontend (HEEx) detected; `PRODUCT.md` sets WCAG 2.2 AA |
| `db-reviewer` | haiku | Ecto with SQLite detected. Checks reversibility and the SQLite caveats in design 12 |
| `dependency-reviewer` | haiku | Mix detected and more than 20 source files. Checks changes against the design's dependency list |
| `frontend-reviewer` | haiku | LiveView is the UI framework. Checks LiveView 1.2 idioms, every async and coach failure state, look fidelity |

Models follow `models.review` (haiku) with the `models.review_by_reviewer` overrides (security and architect on sonnet).

Not generated: `api-reviewer` (no API routes; the JSON API is extension 4), `type-reviewer` (no TypeScript, Flow or mypy; `assets/tsconfig.json` is editor-only), `infra-reviewer` (no Docker, Kubernetes, Terraform or cloud config), `mobile-reviewer`, `data-reviewer`.

## Specialist Agents Generated (4)
| Specialist | Why | Constraint written into it |
|---|---|---|
| `designer` | Frontend detected and greenfield | Ports the approved look; the "greenfield means creative freedom" rule is switched off |
| `frontend-dev` | LiveView is the UI framework | Phoenix LiveView and HEEx only; no JS framework |
| `cicd` | Greenfield; CI is planned in design 7 | One CI workflow and the commit gate; no deploy or release pipeline |
| `db-migration` | Ecto migrations directory detected | SQLite caveats; no expand-contract phasing (no production data) |

**Not generated: `devops`.** The roster rule would spawn it for a greenfield project, but deployment is an explicit non-goal (design 3) and `CLAUDE.md` forbids deploying or publishing. A Docker and IaC agent would have nothing legitimate to do and could only re-decide the design. Add it to `agents.specialists` by hand if the owner ever wants it.

## Post-Loop Agents Generated (3)
| Agent | Why | Constraint written into it |
|---|---|---|
| `documentation` | Not a bugfix | README contents fixed by design 8; no CHANGELOG (the work log is the record) |
| `release-manager` | Version control present, not a bugfix | Rewritten as a submission-readiness check against design 15: no tags, no GitHub Release, no version bump, no visibility change |
| `observability` | Logger and telemetry detected | Telemetry spans, LiveDashboard metrics and a log-leak audit; no new tooling |

## Total Agents Generated
16 (9 reviewers + 4 specialists + 3 post-loop), in `.claude/agents/generated/`.

## Warnings and Gaps
- **Review cost.** Nine reviewers with `require_all_approve` on a four-day build is heavy. If reviews slow the loop, the cheapest ones to move into `agents.disabled` are `dependency-reviewer` (only matters when `mix.exs` changes), `performance-reviewer` and `a11y-reviewer` (only matters when templates change). `review_gate.conditional_dispatch` is currently `false`.
- **Lean-comments guard against generator files.** `guards.lean_comments` is on with at most 2 consecutive comment lines. Generator files carry long comment blocks (`config/runtime.exs:3-18`, `mix.exs:76-81`, `config/dev.exs:29-50`, `lib/switchback_web/controllers/error_html.ex:9-20`). Editing those files may trip the guard until the blocks are trimmed.
- **Red-run scoping.** `project.test_roots` was the template default `["tests"]`; this project uses `test/`. It is now `["test"]`, and `project.test_filter_template` is `{filter}` because `mix test` scopes by file path.
- **Credo is not installed**, so `project.lint_command` is `mix format --check-formatted` for now. Change it to include `mix credo --strict` in the task that installs Credo.
- **`iac_tool` stays `"terraform"`** in `config.json` only because it is the template default discovery must not drop. Nothing here wants Terraform.
- **The repository moved during discovery.** Two commits landed while the scan ran (the spike recorded as D2 with its throwaway pages removed, and the Nazgul setup). The context files describe the tree after those commits; a few `file:line` citations were re-checked against it.
- **No example of `start_async` is left in the code.** The spike's example went with its pages, so the pattern is cited from design 6.2 and 12 until the coach is built.
- **No CI yet** and no commit gate yet; both are planned (design 7) and deliberately late (design 9).
- **No auth by design.** Identity is a signed cookie plus a signed resume link; this is a decision, not a gap.
- **Coach test fixtures depend on the owner**: the key-free request and response bodies come from the owner's smoke command (design 6.3). Until then fixtures are hand-written from the API reference.
- **`mix test --cover` exits non-zero** (default 90% threshold, no coverage config). No coverage gate is planned; do not use `--cover` as a gate.
