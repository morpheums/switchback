# Project Classification

- **Type**: GREENFIELD
- **Confidence**: MEDIUM
- **Reasoning**: The repository holds only `phx.new` generator output (Phoenix 1.8.17, SQLite, no mailer, no gettext), the hackathon kit files, the approved design and one empty sticky coach panel (`lib/switchback_web/live/coach_live.ex`, 20 lines) kept from the spike. There is no domain logic: `lib/switchback/` has three files (`application.ex`, `repo.ex`, and the empty `Switchback` module), `priv/repo/migrations/` has no migration, and the five existing tests cover generator pages. The objective is to build the whole product from the design. Confidence is MEDIUM, not HIGH, for one reason: the strict file-count signal (fewer than 10 source files) does not hold, because the generator alone emits about 28 Elixir and HEEx files. All of them are scaffold, so the "scaffold-only, no meaningful logic" signal decides it. The objective text contains none of the refactor, migration or bugfix keywords.
- **Classified at**: 2026-12-05T13:19:07Z
- **Classified by**: Discovery Agent (automatic; the owner is away and `CLAUDE.md` says not to wait)

## The one caveat that changes how GREENFIELD is applied

The **code** is greenfield. The **product, the architecture and the look are not**: they are decided in `docs/superpowers/specs/2026-12-05-switchback-design.md` and approved by the owner. Every downstream agent treats that document as the objective and derives from it. The usual greenfield freedoms (choose a stack, choose an architecture, design a visual system, scaffold infrastructure) are all already spent:

| Usual greenfield step | Here |
|---|---|
| Pick the stack | Settled: Elixir, Phoenix LiveView, SQLite (design 4) |
| Design the architecture | Settled: modules and processes in design 6 |
| Create a design system | Settled: port `docs/design/learning-path.html` (design 5.10) |
| Scaffold infrastructure and deployment | Not wanted: deployment is a non-goal and forbidden by `CLAUDE.md` |
| Scaffold the app | Done: the generator has run |
| Write a PRD and TRD | Derive from the design, section by section; never re-decide |

## Impact on Pipeline
- **Documents to generate**: only documents derived from the design (a task plan in the priority order of design section 9; a test plan mapped to design 5.7 and 7). No independent PRD, TRD, ADR set or design system that could contradict the design. Later: README (design 8) and DESIGN.md (through the impeccable `document` step, design 6.4).
- **Agents spawned**: see `config.json` → `agents`. Reviewers: architect, code, security, qa, performance, a11y, db, dependency, frontend. Specialists: designer, frontend-dev, cicd, db-migration. Post-loop: documentation, release-manager, observability. Deliberately not generated: `devops` (see `discovery-summary.md`).
- **Template applied**: greenfield for task shape (build from nothing, test-first), constrained by the approved design.
- **Deep context required for**: the coach failure table (design 5.7) and LLM client rules (design 6.3); the pure planning core and its properties (design 5.3 to 5.5, 6.1, 7); the sticky coach and `start_async` process model (design 6.2, 6.4, 12); SQLite caveats (design 12); the approved look (design 5.10 and `docs/design/learning-path.html`); the repository rules about secrets, personal data and history (design 8, `CLAUDE.md`).
