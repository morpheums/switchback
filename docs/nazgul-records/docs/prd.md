# PRD: Switchback (FEAT-001)

Source of truth: `docs/superpowers/specs/2026-12-05-switchback-design.md` ("the design"). This PRD points into it and decides nothing new. Classification: GREENFIELD code, fixed product (see `nazgul/context/project-classification.md`).

## Problem and goal
Hackathon "Go beyond your stack" (design 1): a service that takes a developer's skills and a goal and returns a personal learning path with durations. Solo build, Elixir (Far tier). Judged by video and code, nobody runs the app (design 2).

## Users
A working developer moving to an unfamiliar stack, role or project (`PRODUCT.md`). No accounts or passwords (design 3, 5.9).

## Requirements
The five capabilities, under the rubric's own page names (design 2, 5.1, 11):

| # | Capability | Behaviour | Design |
|---|---|---|---|
| R1 | Skill profile | Skills, level, years, source, confidence, evidence, goal; GitHub import and manual entry | 5.2 |
| R2 | Gap analysis | Missing/partial/held per goal skill, skip credit with reason, add/remove, custom skills, auto prerequisites | 5.3 |
| R3 | Learning path | Ordered steps, hours, 20-minute sessions, finish date, reason per step, reorder | 5.4 |
| R4 | Progress check | Session done, next step, forward-only missed-day handling, versioned replan with diff | 5.5 |
| R5 | Agent feature | Coach calling tools; argues about order; every failure mode handled | 5.6, 5.7 |
| R6 | Coming back | Signed cookie and resume link, "since your last visit" | 5.9 |
| R7 | Graphics | Skill graph map, have/need chart, schedule chart, done/planned chart, one shared active step | 5.1, 5.10 |

## Acceptance criteria (measurable)
- AC1: every capability works with the AI off (design 3 anti-goals). Verified by tests that never touch the coach.
- AC2: one passing test per row of the failure table (design 5.7), names listed in the README (design 15).
- AC3: a missing or failing key shows the designed message and never crashes (design 2, 5.7).
- AC4: the Learning path page matches `docs/design/learning-path.html`; other pages follow design 5.10 (design 15).
- AC5: `mix precommit` and CI are green: format, warnings as errors, `credo --strict`, tests (design 7).
- AC6: closing and reopening the browser lands on today's session for the same learner; the resume link works in a private window (design 15).
- AC7: no key, home path or email in the repo, logs or fixtures (design 3, 8; `CLAUDE.md`).
- AC8: a fresh clone runs with only the README: `mix setup`, `mix phx.server` (design 15).
- AC9: README names `ANTHROPIC_API_KEY`, optional `COACH_MODEL` and `GITHUB_TOKEN`, what the LLM is for, and the no-key behaviour (design 2, 8).

## Priorities (design 9; cut order in 9)
- P0: capabilities R1 to R4, R6, R7 by hand, then the coach with the full failure table and tests. Never cut: five capabilities, coming back, failure table and tests, work log.
- P1: GitHub intake with live UI and coach interview, skip credit, demo clock, arguing polish, design system everywhere.
- P2: README and review, then extensions in order (design 10), impeccable critique and polish, log scrub.
- Extensions (design 10): stack distance badge, path history with diff, `.ics` calendar export, JSON API, coach metrics in LiveDashboard. Only if all else done: goal from a repository, focus timer, streaming replies.
- Final steps (video, form text, making the repo public, submit) are owner actions; `CLAUDE.md` forbids the agent from publishing.

## Out of scope
Accounts, deployment, private GitHub data, mobile polish, translation (design 3). A separate TypeScript frontend (anti-goal).

## Prior documentation
Design; `CLAUDE.md`; `AGENTS.md` (known errors in design 8: stream prepend is `at: 0`, `validate_number/3`; `:req` must be added); `PRODUCT.md`; `docs/design/`; `docs/challenge.md`.
