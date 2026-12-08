---
feat_id: FEAT-001
---
# Nazgul Plan

## Objective
FEAT-001: Build Switchback as specified in docs/superpowers/specs/2026-12-05-switchback-design.md, in the priority order of its section 9, then the approved addition docs/superpowers/specs/2026-12-06-evidence-and-editor-design.md in the order of its section 4 (Groups 11-15, one per piece A-E). Follow CLAUDE.md. Where the two designs disagree, the addition wins. The owner chose (6 Dec) to extend FEAT-001 on the same feature branch rather than open a new objective.

The design is the objective for product scope, architecture and stack; this plan does not re-decide them. The look is reopened by the owner (5 Dec): Group 2 runs a fresh impeccable pass and a designer review, and every UI task then builds to the revised `docs/design/learning-path.html`, `DESIGN.md` and the accepted improvements in `docs/design/improvements.md`.

## Discovery Status
- [x] Discovery run: 2026-12-05T13:19:07Z
- [x] Classification: greenfield (code); product, architecture and stack fixed by the design
- [x] Reviewers generated: architect-reviewer, code-reviewer, security-reviewer, qa-reviewer, db-reviewer, frontend-reviewer
- [x] Context collected: feature-scope (nazgul/context/)
- [x] Documents generated: PRD, TRD, ADR-001, test-plan

## Status Summary
- Total tasks: 134 (manifest frontmatter is canonical; per-task Status lines below are not maintained)
- DONE or CANCELLED: TASK-001 to TASK-109 | IMPLEMENTED: TASK-110, TASK-111, TASK-116, TASK-117 | PLANNED: TASK-112 to TASK-115, TASK-118 to TASK-125
- Next: TASK-118. The chain is TASK-118, TASK-119, TASK-120 (the panel's pre-restyle items), then TASK-112, TASK-113, TASK-114, TASK-115, then the Group 18 review. After that comes Group 19 (TASK-121 to TASK-125, as time allows) and its review. One task at a time.

## How this plan runs
- **Reviews run per group, never per task** (`review_gate.granularity: group`). There are ten groups, one per stage of the design's section 9 priorities plus the owner's design pass and the final review. Each task parks at IMPLEMENTED; one review board covers the group's combined diff once every task in it is IMPLEMENTED. Groups are reviewed in order.
- **Model routing is balanced** (`config.json` `models`): planning on opus; implementation, specialists and the security and architect reviews on sonnet; other reviews on haiku.
- **Non-UI work runs ahead of the design pass.** Group 1 and the non-UI tasks of later groups (Learners, the pure planning core, Retry, Intake signals) depend only on what they really need, so the loop has work while Group 2 runs. Every UI task depends, directly or through TASK-007/TASK-008, on TASK-006.
- **Coordinator-run tasks**: TASK-005 (DESIGN-A, impeccable pass) and TASK-057 (impeccable critique and polish) need the Skill tool, which implementer and designer agents lack. The coordinator runs them in the main session; an implementer dispatched to them hands them back. TASK-005 has no dependencies and is READY now, alongside TASK-001.
- **Iteration budget**: 60 tasks against `max_iterations: 40`. Expect to raise the cap or resume the loop.

## Standing rules for every task
1. Product code is Elixir only (HEEx, CSS and colocated hooks allowed). No other stack.
2. Library calls come from current docs (Tidewave `get_docs` on the keyless dev server, or hexdocs), never from memory.
3. Comments: one line, only for a non-obvious why. When editing a generator file, cut its comment blocks down to that rule. HEEx comments use `<%!-- --%>`.
4. Contexts are the only public API; every context function and coach tool takes `%Scope{}` first; the learner is never taken from model or request input. Pure modules (`Planning.*`, `Intake.Signals`, `Intake.Evidence`, `Tiers`, `Coach.Retry`, `Calendar`) make no Repo or HTTP calls.
5. Tests: DB tests `async: false` (SQLite), pure tests `async: true`; HTTP only through `Req.Test` stubs; no `Process.sleep`; select LiveView elements by id. Failure-table tests are named `"failure row N: ..."` so the README can list them.
6. Never read, print, store or set an API key. Tests use obviously fake values. No home-folder paths, emails or real personal data in any tracked file, fixture or log.
7. Commit after every task, with the repo's commit style (nazgul/context/style-conventions.md). A task that carries out a decision adds its entry to `.worklog/README.md` (before `## Anything else`, terse, the log stays under 200 lines) and ends its commit message with `Decision: Dn` on the last line, after the co-author line. D1-D3 exist; this plan assigns D4 (look reopened, TASK-005), D5 (overlay, TASK-003), D6 (cookie plus resume link, TASK-009), D7 (sessions and forward-only schedule, TASK-020), D8 (path as a pure function, TASK-021), D9 (own Claude client and failure strategy, TASK-035), D10 (coach tools mirror the UI, TASK-036), D11 (GitHub intake, TASK-044). SQLite is covered by D1. On a work-log merge conflict keep both entries in D-number order.
8. Merges are plain merge commits. Never squash, rebase, amend a pushed commit or force push. Push to `origin` often.
9. Anything that needs the owner (live API check, a look at a screen, a rule question) goes into `docs/owner-todo.md`; never wait. A task that fails twice: write what was tried in `docs/owner-todo.md`, skip it, continue.
10. UI tasks build to the revised look (`docs/design/learning-path.html` after TASK-005), `DESIGN.md` and `docs/design/improvements.md` (cite the UX-n items built). Page headings use the rubric names: Skill profile, Gap analysis, Learning path, Progress check.
11. `mix precommit` passes before a task is marked IMPLEMENTED.
12. Clean and readable, the owner's rule (2026-12-05): every screen applies the "Clean and readable" principles in `DESIGN.md`. The benchmark is the route rows (`docs/design/gap-route-rows.png`): fixed grids with equal row heights, aligned columns, right-aligned tabular figures, small inline bars instead of drawn lines between items, one primary action per screen, and detail on request. A free-form layout, a floating legend or a line connecting items is a defect.
13. Meaningful tests only, the owner's rule (2026-12-05): "I do not want to have a lot of tests just because." Every test guards a behaviour someone depends on:
    - a user outcome;
    - a design failure row;
    - a domain rule (planner, prerequisites, scoping);
    - a security property (learner scoping, no key or file leak).

    Do not test static copy, CSS classes or bare element existence, unless that element is itself the behaviour (an a11y role, a disabled state with its reason). Write one test per behaviour, and merge near-duplicates. Test count is never a measure of progress.
14. Net-zero test files, the owner's standing permission (2026-12-05). The red-run check sometimes flags a test file whose content is identical to the task's base (`git diff <base> <task branch> -- <file>` is empty), for example when tests were added and then trimmed under rule 13. Then the coordinator may:
    1. set `guards.red_run_evidence` to false;
    2. transition the task;
    3. set it straight back to true;
    4. log it in `docs/agent-decisions.md`.

    Any file with a real net change still needs a genuine failing run. Never pad a test to satisfy the check.

## Parallel Groups
Groups are review units in section 9 order. Within a group, tasks in the same wave share no files and can run in parallel (see Wave Groups).


### Group 1: Foundation and skill graph
_P0: dependencies, skill graph and authored overlay (non-UI)_

- [ ] TASK-001: Add req, credo and stream_data; credo in precommit; fix AGENTS.md errors (files: .credo.exs, mix.exs, mix.lock, ...) -> READY
- [ ] TASK-002: Skill, prerequisite and transfer schemas with their migration (files: lib/switchback/skills/skill.ex, lib/switchback/skills/prerequisite.ex, lib/switchback/skills/transfer.ex, ...) -> PLANNED
- [ ] TASK-003: Authored skill overlay and seed loader (D5) (files: priv/data/skill_overlay.json, lib/switchback/skills/seed.ex, test/switchback/skills/seed_test.exs, ...) -> PLANNED
- [ ] TASK-004: Skills context: lookup, search, graph struct and goal templates (files: lib/switchback/skills.ex, lib/switchback/skills/graph.ex, priv/data/goal_templates.json, ...) -> PLANNED

### Group 2: Design pass
_Owner direction of 5 Dec: impeccable pass (coordinator) and designer review; gates every UI task_

- [ ] TASK-005: DESIGN-A: impeccable pass over the look (coordinator-run, D4) (files: docs/design/learning-path.html, docs/design/README.md, docs/design/learning-path.png, ...) -> READY
- [ ] TASK-006: DESIGN-B: designer review, tokens, component specs and accepted improvements (files: DESIGN.md, docs/design/improvements.md, docs/owner-todo.md) -> PLANNED
- [ ] TASK-061: DESIGN-C: owner-requested redesign of the look (files: docs/design/learning-path.html, DESIGN.md, docs/design/improvements.md, ...) -> READY

### Group 3: Design system, learner scope, resume link, manual profile and goal
_P0: learner scope and resume link; profile (manual)_

- [ ] TASK-007: Remove daisyUI, port tokens to @theme, self-host Geist (files: priv/static/fonts/, mix.exs, mix.lock, ...) -> PLANNED
- [ ] TASK-008: Rewrite core components and the app layout shell in the new look (files: test/switchback_web/components/layouts_test.exs, lib/switchback_web/components/core_components.ex, lib/switchback_web/components/layouts.ex, ...) -> PLANNED
- [ ] TASK-009: Learner, %Scope{} and the resume token (D6) (files: lib/switchback/learners.ex, lib/switchback/learners/learner.ex, lib/switchback/learners/scope.ex, ...) -> PLANNED
- [ ] TASK-010: LearnerAuth on_mount hook, live_session, resume and start-over routes (files: lib/switchback_web/learner_auth.ex, lib/switchback_web/controllers/resume_controller.ex, test/switchback_web/learner_auth_test.exs, ...) -> PLANNED
- [ ] TASK-011: Profile skills: schema and Learners functions (files: lib/switchback/learners/profile_skill.ex, priv/repo/migrations/*_create_profile_skills.exs, test/switchback/learners/profile_skills_test.exs, ...) -> PLANNED
- [ ] TASK-012: Goal, goal skills and time budget: schema and Learners functions (files: lib/switchback/learners/goal.ex, lib/switchback/learners/goal_skill.ex, priv/repo/migrations/*_create_goals.exs, ...) -> PLANNED
- [ ] TASK-013: Start page at / replacing the generator page (files: lib/switchback_web/live/start_live.ex, test/switchback_web/live/start_live_test.exs, lib/switchback_web/router.ex, ...) -> PLANNED
- [ ] TASK-014: Skill profile page: manual entry, levels, evidence, confirm (files: lib/switchback_web/live/profile_live.ex, test/switchback_web/live/profile_live_test.exs, lib/switchback_web/router.ex) -> PLANNED
- [ ] TASK-015: Goal page: template, stack or manual goal with target levels (files: lib/switchback_web/live/goal_live.ex, test/switchback_web/live/goal_live_test.exs, lib/switchback_web/router.ex) -> PLANNED
- [ ] TASK-062: Restyle the built shell, Start, Skill profile and Goal pages to the approved book look (D12, DESIGN.md, UX-41), plus the carried fixes (files: assets/css/app.css, lib/switchback_web/components/layouts.ex, lib/switchback_web/live/profile_live.ex, ...) -> PLANNED
- [ ] TASK-063: Start rebuilt to the three-option board: GitHub, CV upload and pick by hand, equal cards, no coach on Start (DESIGN 3.27, UX-58, UX-59) (files: lib/switchback_web/live/start_live.ex, lib/switchback/intake/cv.ex, lib/switchback_web/live/profile_live.ex, ...) -> PLANNED
- [ ] TASK-064: Skill and tool icons (DESIGN 3.28, UX-60): Simple Icons sprite, skill icon slug, <.skill_icon> with category fallback, on Profile, Goal and Start (files: priv/static/images/skill-icons.svg, lib/switchback/skills/skill.ex, lib/switchback_web/components/core_components.ex, ...) -> PLANNED
- [ ] TASK-065: App-wide states (DESIGN 3.24, 3.29, UX-61): connection bar, success toast with Undo, field errors and error summary, 404 and 500 pages, invalid resume link, Start over dialog (files: lib/switchback_web/components/layouts.ex, lib/switchback_web/components/core_components.ex, lib/switchback_web/controllers/error_html.ex, ...) -> PLANNED

### Group 4: Gap analysis and learning path
_P0: gap; path with time and sessions_

- [ ] TASK-016: Switchback.Tiers: stack distance from STACK_TIERS.md (files: lib/switchback/tiers.ex, test/switchback/tiers_test.exs) -> PLANNED
- [ ] TASK-017: Planning.Gap: held against target, auto prerequisites (files: lib/switchback/planning/gap.ex, lib/switchback/planning/gap_item.ex, test/switchback/planning/gap_test.exs) -> PLANNED
- [ ] TASK-018: Planning.Estimate: hours from base hours, level curve and distance (files: lib/switchback/planning/estimate.ex, test/switchback/planning/estimate_test.exs) -> PLANNED
- [ ] TASK-019: Planning.Planner: order, reasons, move classification, prerequisite property (files: lib/switchback/planning/planner.ex, lib/switchback/planning/step.ex, test/switchback/planning/planner_test.exs, ...) -> PLANNED
- [ ] TASK-020: Planning.Schedule: 20-minute sessions, forward-only dates (D7) (files: lib/switchback/planning/schedule.ex, test/switchback/planning/schedule_test.exs, .worklog/README.md) -> PLANNED
- [ ] TASK-021: Planning.plan/5 facade, Plan struct, Clock and Paths.current (D8) (files: lib/switchback/planning.ex, lib/switchback/planning/plan.ex, lib/switchback/clock.ex, ...) -> PLANNED
- [ ] TASK-022: Custom skills and the Gap analysis page (files: lib/switchback_web/live/gap_live.ex, test/switchback_web/live/gap_live_test.exs, lib/switchback/skills.ex, ...) -> PLANNED
- [ ] TASK-023: Learning path page: steps, hours, sessions, finish, budget, manual reorder (files: lib/switchback_web/live/path_live.ex, test/switchback_web/live/path_live_test.exs, lib/switchback/paths.ex, ...) -> PLANNED
- [ ] TASK-066: Insisted moves override the recommended order (design 5.6): waivers on the learner, Planner drops exactly the waived recommended edges (files: lib/switchback/learners/learner.ex, lib/switchback/planning/planner.ex, lib/switchback/paths.ex, lib/switchback_web/live/path_live.ex, ...) -> PLANNED

### Group 5: Progress, replan and coming back
_P0: progress and replan; coming back_

- [ ] TASK-024: Session log and step completion in Paths (files: lib/switchback/paths/session_log.ex, priv/repo/migrations/*_create_session_logs.exs, test/switchback/paths/progress_test.exs, ...) -> PLANNED
- [ ] TASK-025: Planning.Diff: kept, added, removed, moved, and why (files: lib/switchback/planning/diff.ex, test/switchback/planning/diff_test.exs) -> PLANNED
- [ ] TASK-026: Plan versions: store on change, broadcast on PubSub (files: lib/switchback/paths/plan_version.ex, priv/repo/migrations/*_create_plan_versions.exs, test/switchback/paths/versions_test.exs, ...) -> PLANNED
- [ ] TASK-027: Progress check page: today's session, done, next, path-changed banner (files: lib/switchback_web/live/progress_live.ex, test/switchback_web/live/progress_live_test.exs, lib/switchback_web/router.ex) -> PLANNED
- [ ] TASK-028: Coming back: land on today, since-last-visit summary, resume link (files: test/switchback_web/live/coming_back_test.exs, lib/switchback_web/live/start_live.ex, lib/switchback_web/live/progress_live.ex, ...) -> PLANNED

### Group 6: Graph map and charts
_P0: the graph map and charts_

- [ ] TASK-029: Planning.Layout: deterministic positions for the graph map (files: lib/switchback/planning/layout.ex, test/switchback/planning/layout_test.exs) -> PLANNED
- [ ] TASK-030: Graph map component on Gap analysis (hero) and Learning path (compact) (files: lib/switchback_web/components/graph_map.ex, test/switchback_web/components/graph_map_test.exs, lib/switchback_web/live/gap_live.ex, ...) -> PLANNED
- [ ] TASK-031: Schedule chart on Learning path (files: lib/switchback_web/components/schedule_chart.ex, test/switchback_web/components/schedule_chart_test.exs, lib/switchback_web/live/path_live.ex) -> PLANNED
- [ ] TASK-032: Have-against-need chart (Gap) and done-against-planned chart (Progress) (files: lib/switchback_web/components/charts.ex, test/switchback_web/components/charts_test.exs, lib/switchback_web/live/gap_live.ex, ...) -> PLANNED
- [ ] TASK-033: Connected views: one shared active step across card, bar and node (files: test/switchback_web/live/connected_views_test.exs, lib/switchback_web/live/path_live.ex, assets/css/app.css, ...) -> PLANNED

### Group 7: Coach with tools and the failure table
_P0: coach, full failure table with tests, then minimal commit gate and CI_

- [ ] TASK-034: Coach.Error and the pure Coach.Retry.decide/2 (files: lib/switchback/coach/error.ex, lib/switchback/coach/retry.ex, test/switchback/coach/retry_test.exs) -> PLANNED
- [ ] TASK-035: Coach.Anthropic: Req client, own retry, telemetry, key safety (D9) (files: lib/switchback/coach/anthropic.ex, test/switchback/coach/anthropic_test.exs, test/support/fixtures/anthropic.ex, ...) -> PLANNED
- [ ] TASK-036: Coach.Tools: specs and scope-bound dispatch to the contexts (D10) (files: lib/switchback/coach/tools.ex, test/switchback/coach/tools_test.exs, .worklog/README.md) -> PLANNED
- [ ] TASK-037: Coach.Loop and Switchback.Coach: the tool loop and its stop rules (files: lib/switchback/coach/loop.ex, lib/switchback/coach.ex, lib/switchback/coach/prompt.ex, ...) -> PLANNED
- [ ] TASK-038: CoachLive panel: runs, Stop, retries, every failure state (files: test/switchback_web/live/coach_live_test.exs, lib/switchback_web/components/coach_components.ex, lib/switchback_web/live/coach_live.ex) -> PLANNED
- [ ] TASK-039: Demo controls (dev only): fault switch and scripted stand-in (files: lib/switchback/coach/demo.ex, lib/switchback_web/live/demo_live.ex, test/switchback/coach/demo_test.exs, ...) -> PLANNED
- [ ] TASK-040: Owner smoke command for the first live API call (files: lib/mix/tasks/switchback.smoke.ex, test/mix/tasks/switchback_smoke_test.exs, docs/owner-todo.md) -> PLANNED
- [ ] TASK-041: Commit gate: leak scan, Decision trailer and work-log length (files: lib/mix/tasks/switchback.commit_gate.ex, .githooks/pre-commit, .githooks/commit-msg, ...) -> PLANNED
- [ ] TASK-042: CI workflow on GitHub Actions (files: .github/workflows/ci.yml) -> PLANNED

### Group 8: GitHub intake, interview, skip credit, missed day, arguing, design everywhere
_P1_

- [ ] TASK-043: Intake signals and evidence (pure) with the GitHub signal table (files: priv/data/github_signals.json, lib/switchback/intake/signals.ex, lib/switchback/intake/evidence.ex, ...) -> PLANNED
- [ ] TASK-044: Switchback.GitHub: HTTP boundary, bounded reads, cache table (D11) (files: lib/switchback/github.ex, lib/switchback/github/cache_entry.ex, priv/repo/migrations/*_create_github_cache.exs, ...) -> PLANNED
- [ ] TASK-045: Live GitHub import on Start and Skill profile (files: lib/switchback/intake.ex, test/switchback_web/live/import_test.exs, lib/switchback_web/live/start_live.ex, ...) -> PLANNED
- [ ] TASK-046: Coach interview, paste-anything and the import tool (files: test/switchback/coach/interview_test.exs, lib/switchback/coach/tools.ex, lib/switchback/coach/prompt.ex, ...) -> PLANNED
- [ ] TASK-047: Skip credit with its reason (files: lib/switchback/planning/skip_credit.ex, test/switchback/planning/skip_credit_test.exs, lib/switchback/planning/estimate.ex, ...) -> PLANNED
- [ ] TASK-048: Demo clock and the missed-day notice (files: test/switchback_web/live/missed_day_test.exs, lib/switchback/clock.ex, lib/switchback_web/live/demo_live.ex, ...) -> PLANNED
- [ ] TASK-049: Arguing about order: refusal routes, one pushback, then comply (files: test/switchback/coach/arguing_test.exs, lib/switchback/coach/tools.ex, lib/switchback/coach/prompt.ex, ...) -> PLANNED
- [ ] TASK-050: Design system everywhere: accepted improvements sweep across all screens (files: test/switchback_web/live/screens_smoke_test.exs, lib/switchback_web/live/start_live.ex, lib/switchback_web/live/goal_live.ex, ...) -> PLANNED

### Group 9: README and extensions
_P2: README first, then extensions 1-5, impeccable critique and polish_

- [ ] TASK-051: README: stack, run steps, variables, LLM role, failure table, code map (files: README.md) -> PLANNED
- [ ] TASK-052: Extension 1: stack distance badge and its effect (files: lib/switchback_web/components/distance_badge.ex, test/switchback_web/components/distance_badge_test.exs, lib/switchback_web/live/goal_live.ex, ...) -> PLANNED
- [ ] TASK-053: Extension 2: path history with a diff per version (files: test/switchback_web/live/path_history_test.exs, lib/switchback/paths.ex, lib/switchback_web/live/path_live.ex) -> PLANNED
- [ ] TASK-054: Extension 3: calendar export of the sessions (.ics) (files: lib/switchback/calendar.ex, lib/switchback_web/controllers/calendar_controller.ex, test/switchback/calendar_test.exs, ...) -> PLANNED
- [ ] TASK-055: Extension 4: JSON API for profile, gap and path (files: lib/switchback_web/controllers/api_controller.ex, lib/switchback_web/controllers/api_json.ex, test/switchback_web/controllers/api_controller_test.exs, ...) -> PLANNED
- [ ] TASK-056: Extension 5: coach metrics in LiveDashboard (files: test/switchback_web/telemetry_test.exs, lib/switchback_web/telemetry.ex, lib/switchback/coach/anthropic.ex) -> PLANNED
- [ ] TASK-057: impeccable critique and polish on the rendered pages (coordinator-run) (files: assets/css/app.css, lib/switchback_web/components/core_components.ex, lib/switchback_web/components/layouts.ex, ...) -> PLANNED

### Group 10: Section 7 review and final verification
_Final: design section 7 review, fixes, design 15 checks_

- [ ] TASK-058: Section 7 review: pure core and contexts, then fix (files: lib/switchback/planning.ex, lib/switchback/paths.ex, lib/switchback/learners.ex, ...) -> PLANNED
- [ ] TASK-059: Section 7 review: coach, intake boundary and web layer, then fix (files: lib/switchback/coach/loop.ex, lib/switchback/coach/anthropic.ex, lib/switchback_web/live/coach_live.ex, ...) -> PLANNED
- [ ] TASK-060: Final verification (design 15), README extensions, work log and owner list (files: README.md, .worklog/README.md, docs/owner-todo.md) -> PLANNED
- [ ] TASK-067: Test audit to the owner's "meaningful tests only" rule (Standing rule 13): remove or merge copy, CSS and bare-existence tests, near-duplicates and implementation restatements; keep every design-required test (files: test/**/*_test.exs) -> PLANNED

### Addition (2026-12-06-evidence-and-editor-design.md): Groups 11-15
_One group per piece of the addition's section 4. Reviews run once per group, never per task: each task merges `--no-ff`, passes the suite and parks at IMPLEMENTED; one six-reviewer board covers the group's combined diff (base = the merge before the group's first task). Tasks run strictly one at a time in number order (the scope guard reads the lowest-numbered IN_PROGRESS task's file list)._

### Group 11: Piece A, split the three largest LiveViews
_No behaviour change; ids stay; existing LiveView and e2e tests pass without assertion edits; each LiveView ends under about 500 lines; no LiveComponents_

- [ ] TASK-088: Split ProfileLive into ProfileComponents and an import helper -> READY
- [ ] TASK-089: Split PathLive into PathComponents and a budget helper -> PLANNED
- [ ] TASK-090: Split GoalLive into GoalComponents -> PLANNED

### Group 12: Piece B, the skip check (D19)
_Verdict from the model, numbers from the engine; failure rows 15-17 each with a test; Coach.Tools ends under 596 lines_

- [ ] TASK-091: skip_checks table, plan_versions.author, Learners functions (D19 trailer) -> PLANNED
- [ ] TASK-092: Pure core: Planning.SkipCredit verdict mapping, properties, Diff credit changes -> PLANNED
- [ ] TASK-093: Coach tools: ToolSpecs module, show_code, record_skip_check, loop facts, rows 15-17 -> PLANNED
- [ ] TASK-094: Coach panel: SkipCheck starter and request, code card, "I don't know" -> PLANNED
- [ ] TASK-095: Gap analysis: "generic estimate" labels, the check action, Clear check with Undo, banner lines -> PLANNED

### Group 13: Piece C, the agent endpoint and the editor session (D20)
_Hand-written MCP over Coach.Tools.dispatch/4; both handshakes; no API key on the server_

- [ ] TASK-096: session_logs source and evidence; Progress check shows both -> PLANNED
- [ ] TASK-097: POST /mcp: bearer plug, Origin check, handshakes, tools, isolation (D20 trailer) -> PLANNED
- [ ] TASK-098: The `today` prompt, `todays_session` tool and server instructions -> PLANNED
- [ ] TASK-099: "Connect your coding agent" in the account menu -> PLANNED

### Group 14: Piece D, proof
_Usage telemetry, prompt caching, evaluations in the live suite (the coordinator's real live run is the evidence for test/live/*)_

- [ ] TASK-100: Usage telemetry, prompt caching, optional COACH_SPEED -> PLANNED
- [ ] TASK-101: Extraction evaluation (precision and recall at least 0.8) -> PLANNED
- [ ] TASK-102: Grading evaluation (at least 7 of 8 agree); call ceiling and cost -> PLANNED

### Group 15: Piece E, README, video outline, work log; then the addition's verification
- [ ] TASK-103: README: what the LLM changes, rows 15-17, editor path, Evaluations, extensions -> PLANNED
- [ ] TASK-104: PRODUCT.md principle 4, CLAUDE.md, video outline, work log check -> PLANNED
- [ ] TASK-105: Section 11 verification and section 7 review of the new code, then fixes -> PLANNED

### Group 16: Follow-up, Coach.Tools size (addition section 5) and work-log fixes
- [ ] TASK-106: Shrink Coach.Tools below 596 lines; D12 Commits field, D19/D20 day labels -> READY

### Group 17: Owner feedback fixes from the 2026-12-07 critique
_Source: `.impeccable/critique/2026-12-07T12-54-43Z__lib-switchback-web.md`. One review board for the group. Tasks run one at a time, each depending on the one before._

- [ ] TASK-107: Goal stacks per role and the coach asks for the stack (F11, F12; D13) -> READY
- [ ] TASK-108: Coach year replies built from the level rubric (F13; D17) -> PLANNED
- [ ] TASK-109: By-hand levels confirmed, a plain years error, Gap's Helped-by column (F9, F23, F14; D18) -> PLANNED

### Group 18: Transit line redesign (the owner's direction, 2026-12-07)
_Sources of truth:_
- _the direction contract `.impeccable/surfaces/lib-switchback-web.md` (the owner chose Transit line);_
- _the comp `.impeccable/mocks/decision/transit-line.png`, `transit-line-390.png` and `transit-line.html` (local and gitignored; the code-led critique reference);_
- _the 38 findings in `.impeccable/critique/2026-12-07T12-54-43Z__lib-switchback-web.md`. The owner asked for all 38._

_One review board for the group, after TASK-115. Its base is the feature-branch commit before TASK-110's merge. Tasks run one at a time, each depending on the one before; TASK-110 depends on TASK-109. TASK-115 is coordinator-run, because it spawns the finish reviewer and the documenter._

Group rules. The full text is in TASK-110's manifest.
- **Craft floor.** It applies to every UI edit (`/Users/user/.claude-hack/skills/impeccable/reference/craft-floor.md`).
  - No bar down one side of a rounded box, no eyebrow labels, no gradient text, no zero-blur shadows.
  - The contract is never copied into source.
- **DESIGN.md** describes the old book look until TASK-115 refreshes it from the built world. Where it disagrees with the contract, the contract wins. Its non-visual rules still hold: "Clean and readable" 1 and 5 to 8, 3.29, and sections 5 and 6.
- **Standing rule 12** has two owner-approved changes in this group:
  - the one primary action is the signal-red button, and Start keeps three equal anthracite buttons;
  - Path's route line (TASK-113) is the only line allowed between items. It is drawn in a fixed station column of the step table, one segment per row.
- **LiveView and tests.** The LiveView rules from AGENTS.md apply. Meaningful tests only (rule 13). UI behaviour is tested with Phoenix.LiveViewTest by element ids; browser-only behaviour goes in `test/e2e`.
- **The review board's brief.** The look for this group is the contract and the refreshed DESIGN.md, not `docs/design/learning-path.html`.

- [ ] TASK-110: Transit line tokens and shell (F1, F2, F25, F26, F32, F35, part of F18; D12 Choice) -> PLANNED
- [ ] TASK-111: Skill profile: one row editor with Apply (F3, F5, F6, F7, F8, F10, F21, F24 profile, F27, F31, F33, F38; D18) -> PLANNED
- [ ] TASK-116: Coach panel in the Transit line: message bubbles, readable bold, comp reply buttons (the owner's request, 2026-12-07; runs after TASK-111) -> PLANNED
- [ ] TASK-117: Coach On/Off switch the learner controls (the owner's decision, 2026-12-07; runs after TASK-116; stored on the learner row) -> PLANNED
- [ ] TASK-118: The Goal page refreshes when the plan changes elsewhere (panel J-2, a real bug; runs after TASK-117) -> PLANNED
- [ ] TASK-119: Lift the error blocker: no swallowed write errors, no raise for control flow (panel J-1) -> PLANNED
- [ ] TASK-120: Complete the gate and tidy the test seams (panel J-3, J-4) -> PLANNED
- [ ] TASK-112: Goal screen in the new world (F20, F22, F34, F37; now depends on TASK-120; carries panel folds J-11 to J-13) -> PLANNED
- [ ] TASK-113: Gap and Path as a line (F4, F14 styling, F15, F16, F24 gap/path, F28, F29, F30, F36) -> PLANNED
- [ ] TASK-114: Progress, coach and motion (F17, F18, F19; D15) -> PLANNED
- [ ] TASK-115: Finish review and DESIGN.md, coordinator-run (all 38 checked; D12 completed) -> PLANNED

Findings coverage, all 38:

| Findings | Closed by |
|---|---|
| F1, F2, F25, F26, F32, F35 | TASK-110 |
| F3, F5, F6, F7, F8, F10, F21, F27, F31, F33, F38 | TASK-111 |
| F20, F22, F34, F37 | TASK-112 |
| F4, F15, F16, F28, F29, F30, F36 | TASK-113 |
| F17, F19 | TASK-114 |
| F18 | TASK-110 (motion tokens, reduced-motion base) and TASK-114 (the moments) |
| F24 | TASK-111 (Skill profile) and TASK-113 (Gap, Path) |
| F14 | TASK-109 (structure) and TASK-113 (styling) |
| F9, F23 | TASK-109 |
| F11, F12 | TASK-107 |
| F13 | TASK-108 |
| the owner's coach request (2026-12-07, not a finding): bubbles, bold, stacked replies | TASK-116 |
| the owner's coach decisions (2026-12-07, not findings): a real On/Off switch, and the drawer kept at narrow widths | TASK-117 |
| all 38 | checked with evidence in TASK-115 |

Two changes from the suggested split:
- **F32 moved from TASK-114 to TASK-110.** The running head is in `layouts.ex`, and the contract's first viewport puts the goal in the top bar.
- **D12's Choice is rewritten in TASK-110,** whose commit is the first to carry the decision out (CLAUDE.md). TASK-115 completes the entry.

### Group 19: The code-quality panel's plan, after the restyle (the owner said "Go", 2026-12-07)
_Source of truth: `docs/quality/joint-signoff.md`, signed by four reviewers: 67.8/100 now, projected about 78 with the plan. The rubric and the three reviews are beside it in `docs/quality/`._

_The panel's pre-restyle items, TASK-118 to TASK-120 (J-2, J-1, J-3 and J-4), run inside Group 18, before TASK-112. Its restyle items, J-10 to J-13, are folded into TASK-112 to TASK-114. This group holds the rest: J-5 to J-7 if time allows after TASK-115, then J-8 and J-9 if time remains. One review board for the group. Tasks run one at a time. J-14 to J-19 are "later", after the deadline._

- [ ] TASK-121: One source of coach tool names; keyword options instead of boolean flags (J-5) -> PLANNED
- [ ] TASK-122: Split Paths into a façade, Paths.Versions and Paths.Sessions (J-6) -> PLANNED
- [ ] TASK-123: Skills owns the visibility rule; two N+1 loops removed (J-7) -> PLANNED
- [ ] TASK-124: Hygiene sweep (J-8, if time) -> PLANNED
- [ ] TASK-125: Resume link fetched on click (J-9, if time) -> PLANNED
- [ ] TASK-126: Owner's look picks (2026-12-08): Today's session ends its line at the next stop; the distance badge takes traffic-light colours (high priority, before TASK-125) -> READY
- [ ] TASK-127: Coach seams from the section 7 judge review (B1, B2, S1, S3, S4, N1, N2; high priority, before TASK-125) -> PLANNED
- [ ] TASK-128: Planning fixes from the section 7 judge review (B3, S2, N3, N4, N6; high priority, before TASK-125) -> READY
- [ ] TASK-129: Connect your coding agent copies the whole ready-to-run command (owner's request 2026-12-08; before TASK-125) -> READY
- [ ] TASK-130: Full-stack engineer · Elixir (Phoenix LiveView) as a goal template (owner's request 2026-12-08; before TASK-125) -> PLANNED
- [ ] TASK-131: Today's session opens in VS Code, with Claude Code and the session prompt ready (owner's request 2026-12-08; before TASK-125) -> PLANNED
- GROUP-19 review: APPROVED in cycle 1 (2026-12-08), with all 7 reviewers; TASK-121 to TASK-131 are DONE. Evidence is in nazgul/reviews/GROUP-19/.

### Group 20: The GROUP-19 review's follow-ups (2026-12-08)
- [ ] TASK-132: dialog focus return, focus kept while busy, "saves 0 h", Clock.today -> PLANNED
- GROUP-20 review: APPROVED in cycle 2 (2026-12-08), with all 7 reviewers; TASK-132 is DONE. Evidence is in nazgul/reviews/GROUP-20/.

### Group 21: Page headers, as the owner approved (2026-12-08)
- [ ] TASK-133: one title line, four rubric tabs, a lighter Progress head, Open in VS Code with its icon (the signed joint recommendation of impeccable and the designer) -> PLANNED
- [ ] TASK-134: Start's busy state, and buttons that stand out: the control fill and every action a button (two signed joint recommendations; the owner approved both and said to fold them together) -> IMPLEMENTED
- [ ] TASK-135: buttons redo (the owner rejected the control fill): anthracite default, one 40 px height, finish in red with a flag on the skill line, connect with a link icon (signed rounds 2 and 3, plus the owner's placement 2 and red) -> IMPLEMENTED
- GROUP-21 review: APPROVED in cycle 1 (2026-12-08), 7 of 7, token c9a212871b3bc76f; TASK-133 to TASK-135 are DONE. Evidence is in nazgul/reviews/GROUP-21/.
- Non-blocking, for the post-loop clean-up (after the video, so :4000 doesn't reload mid-take):
  - `quiet` is an alias of outline with 5 callers, and `danger` has none.
  - `add-save` is a raw `<button>`.
  - The CV drop zone keeps `tabindex=0` while off.
  - `todo_skill/4` repeats `session_field`'s rule.
  - Copy command has no visible busy cue.
  - `Paths.today` returns unused `step_number` and `steps`.

### Group 22: Coach panel fixes the demo recording caught (2026-12-08)
- [ ] TASK-136: refused move not shown as done, `<br>` as a break, the panel follows new content, readable toast, history step numbers -> DONE (merged 4dedc13)
- GROUP-22 review: APPROVED in cycle 1 (2026-12-08), 7 of 7. Evidence is in nazgul/reviews/GROUP-22/.
- Non-blocking, for the post-loop clean-up:
  - Pin "Restored" note numbering with a test.
  - Replace the 800 ms wait in coach_test.exs:286.
  - Rename `numbers` to `step_numbers` in layout.ex:67.
  - In `.CoachLog`, read matchMedia once and check `characterData`.
  - `#coach-log` has no tabindex or label (pre-existing).

### Group 23: The finish question, as the owner approved (2026-12-08) — APPROVED (cycle 2, all 7)
- [x] TASK-137: the finish question inline in Today's session as facts (signed placement A, owner: "Go with that one"); no two moves share a step number -> DONE (merged 957a213, retry 3bdc7bd)
  - Review cycle 1: CHANGES_REQUESTED, 6 of 7 approved. a11y blocking (confidence 80, cross-check confirmed; pre-existing at 15e8460): after Mark done, focus fell to the body and the completed line was not announced.
  - Retry 1 (3bdc7bd, merged): the completed line sits in a `role="status"` region, and focus moves to Undo. Suite 1140.
  - Non-blocking from cycle 1:
    - the stale comment at progress_live.ex:315 (`todo_skill`);
    - `continue_field` rendered twice, split on `:if`;
    - `confirm_facts/4` branches untested (finished, stays, zero sessions, nil next);
    - the diff_test name at :419;
    - the `n = numbers[id]` filter reads like a binding;
    - `phx-disable-with` sets native `disabled`, not `aria-disabled` (same as base `done-today`).
- [x] TASK-138: session rule 2, the exercise's tests use today's skill's own tooling (owner: "yes") -> DONE (merged 04fb795)
  - Cycle 2: all 7 approved. Non-blocking:
    - after Undo, focus falls to the body and the undone state isn't announced (pre-existing; progress_live.ex:159-161);
    - the status region wraps the focusable Undo;
    - owner-eyes: the completed line's alignment at 900 px, and whether the focused Undo sits under the sticky coach column.

## Tasks

### TASK-001: Add req, credo and stream_data; credo in precommit; fix AGENTS.md errors
- **Status**: READY
- **Group**: 1
- **Wave**: 1
- **Depends on**: none
- **Manifest**: nazgul/tasks/TASK-001.md

### TASK-002: Skill, prerequisite and transfer schemas with their migration
- **Status**: PLANNED
- **Group**: 1
- **Wave**: 1
- **Depends on**: none
- **Manifest**: nazgul/tasks/TASK-002.md

### TASK-003: Authored skill overlay and seed loader (D5)
- **Status**: PLANNED
- **Group**: 1
- **Wave**: 2
- **Depends on**: TASK-002
- **Manifest**: nazgul/tasks/TASK-003.md

### TASK-004: Skills context: lookup, search, graph struct and goal templates
- **Status**: PLANNED
- **Group**: 1
- **Wave**: 3
- **Depends on**: TASK-003
- **Manifest**: nazgul/tasks/TASK-004.md

### TASK-005: DESIGN-A: impeccable pass over the look (coordinator-run, D4)
- **Status**: READY
- **Group**: 2
- **Wave**: 1
- **Depends on**: none
- **Manifest**: nazgul/tasks/TASK-005.md

### TASK-006: DESIGN-B: designer review, tokens, component specs and accepted improvements
- **Status**: PLANNED
- **Group**: 2
- **Wave**: 2
- **Depends on**: TASK-005
- **Manifest**: nazgul/tasks/TASK-006.md

### TASK-007: Remove daisyUI, port tokens to @theme, self-host Geist
- **Status**: PLANNED
- **Group**: 3
- **Wave**: 3
- **Depends on**: TASK-001, TASK-006
- **Manifest**: nazgul/tasks/TASK-007.md

### TASK-008: Rewrite core components and the app layout shell in the new look
- **Status**: PLANNED
- **Group**: 3
- **Wave**: 4
- **Depends on**: TASK-007
- **Manifest**: nazgul/tasks/TASK-008.md

### TASK-009: Learner, %Scope{} and the resume token (D6)
- **Status**: PLANNED
- **Group**: 3
- **Wave**: 4
- **Depends on**: TASK-004
- **Manifest**: nazgul/tasks/TASK-009.md

### TASK-010: LearnerAuth on_mount hook, live_session, resume and start-over routes
- **Status**: PLANNED
- **Group**: 3
- **Wave**: 5
- **Depends on**: TASK-008, TASK-009
- **Manifest**: nazgul/tasks/TASK-010.md

### TASK-011: Profile skills: schema and Learners functions
- **Status**: PLANNED
- **Group**: 3
- **Wave**: 5
- **Depends on**: TASK-009
- **Manifest**: nazgul/tasks/TASK-011.md

### TASK-012: Goal, goal skills and time budget: schema and Learners functions
- **Status**: PLANNED
- **Group**: 3
- **Wave**: 6
- **Depends on**: TASK-011
- **Manifest**: nazgul/tasks/TASK-012.md

### TASK-013: Start page at / replacing the generator page
- **Status**: PLANNED
- **Group**: 3
- **Wave**: 6
- **Depends on**: TASK-010
- **Manifest**: nazgul/tasks/TASK-013.md

### TASK-014: Skill profile page: manual entry, levels, evidence, confirm
- **Status**: PLANNED
- **Group**: 3
- **Wave**: 7
- **Depends on**: TASK-011, TASK-013
- **Manifest**: nazgul/tasks/TASK-014.md

### TASK-015: Goal page: template, stack or manual goal with target levels
- **Status**: PLANNED
- **Group**: 3
- **Wave**: 8
- **Depends on**: TASK-012, TASK-014
- **Manifest**: nazgul/tasks/TASK-015.md

### TASK-016: Switchback.Tiers: stack distance from STACK_TIERS.md
- **Status**: PLANNED
- **Group**: 4
- **Wave**: 4
- **Depends on**: TASK-004
- **Manifest**: nazgul/tasks/TASK-016.md

### TASK-017: Planning.Gap: held against target, auto prerequisites
- **Status**: PLANNED
- **Group**: 4
- **Wave**: 7
- **Depends on**: TASK-012
- **Manifest**: nazgul/tasks/TASK-017.md

### TASK-018: Planning.Estimate: hours from base hours, level curve and distance
- **Status**: PLANNED
- **Group**: 4
- **Wave**: 8
- **Depends on**: TASK-016, TASK-017
- **Manifest**: nazgul/tasks/TASK-018.md

### TASK-019: Planning.Planner: order, reasons, move classification, prerequisite property
- **Status**: PLANNED
- **Group**: 4
- **Wave**: 9
- **Depends on**: TASK-018
- **Manifest**: nazgul/tasks/TASK-019.md

### TASK-020: Planning.Schedule: 20-minute sessions, forward-only dates (D7)
- **Status**: PLANNED
- **Group**: 4
- **Wave**: 10
- **Depends on**: TASK-019
- **Manifest**: nazgul/tasks/TASK-020.md

### TASK-021: Planning.plan/5 facade, Plan struct, Clock and Paths.current (D8)
- **Status**: PLANNED
- **Group**: 4
- **Wave**: 11
- **Depends on**: TASK-020
- **Manifest**: nazgul/tasks/TASK-021.md

### TASK-022: Custom skills and the Gap analysis page
- **Status**: PLANNED
- **Group**: 4
- **Wave**: 12
- **Depends on**: TASK-015, TASK-021
- **Manifest**: nazgul/tasks/TASK-022.md

### TASK-023: Learning path page: steps, hours, sessions, finish, budget, manual reorder
- **Status**: PLANNED
- **Group**: 4
- **Wave**: 13
- **Depends on**: TASK-022
- **Manifest**: nazgul/tasks/TASK-023.md

### TASK-024: Session log and step completion in Paths
- **Status**: PLANNED
- **Group**: 5
- **Wave**: 14
- **Depends on**: TASK-023
- **Manifest**: nazgul/tasks/TASK-024.md

### TASK-025: Planning.Diff: kept, added, removed, moved, and why
- **Status**: PLANNED
- **Group**: 5
- **Wave**: 12
- **Depends on**: TASK-021
- **Manifest**: nazgul/tasks/TASK-025.md

### TASK-026: Plan versions: store on change, broadcast on PubSub
- **Status**: PLANNED
- **Group**: 5
- **Wave**: 15
- **Depends on**: TASK-024, TASK-025
- **Manifest**: nazgul/tasks/TASK-026.md

### TASK-027: Progress check page: today's session, done, next, path-changed banner
- **Status**: PLANNED
- **Group**: 5
- **Wave**: 16
- **Depends on**: TASK-026
- **Manifest**: nazgul/tasks/TASK-027.md

### TASK-028: Coming back: land on today, since-last-visit summary, resume link
- **Status**: PLANNED
- **Group**: 5
- **Wave**: 17
- **Depends on**: TASK-027
- **Manifest**: nazgul/tasks/TASK-028.md

### TASK-029: Planning.Layout: deterministic positions for the graph map
- **Status**: PLANNED
- **Group**: 6
- **Wave**: 12
- **Depends on**: TASK-021
- **Manifest**: nazgul/tasks/TASK-029.md

### TASK-030: Graph map component on Gap analysis (hero) and Learning path (compact)
- **Status**: PLANNED
- **Group**: 6
- **Wave**: 18
- **Depends on**: TASK-028, TASK-029
- **Manifest**: nazgul/tasks/TASK-030.md

### TASK-031: Schedule chart on Learning path
- **Status**: PLANNED
- **Group**: 6
- **Wave**: 19
- **Depends on**: TASK-030
- **Manifest**: nazgul/tasks/TASK-031.md

### TASK-032: Have-against-need chart (Gap) and done-against-planned chart (Progress)
- **Status**: PLANNED
- **Group**: 6
- **Wave**: 20
- **Depends on**: TASK-031
- **Manifest**: nazgul/tasks/TASK-032.md

### TASK-033: Connected views: one shared active step across card, bar and node
- **Status**: PLANNED
- **Group**: 6
- **Wave**: 21
- **Depends on**: TASK-032
- **Manifest**: nazgul/tasks/TASK-033.md

### TASK-034: Coach.Error and the pure Coach.Retry.decide/2
- **Status**: PLANNED
- **Group**: 7
- **Wave**: 2
- **Depends on**: TASK-001
- **Manifest**: nazgul/tasks/TASK-034.md

### TASK-035: Coach.Anthropic: Req client, own retry, telemetry, key safety (D9)
- **Status**: PLANNED
- **Group**: 7
- **Wave**: 22
- **Depends on**: TASK-033, TASK-034
- **Manifest**: nazgul/tasks/TASK-035.md

### TASK-036: Coach.Tools: specs and scope-bound dispatch to the contexts (D10)
- **Status**: PLANNED
- **Group**: 7
- **Wave**: 23
- **Depends on**: TASK-035
- **Manifest**: nazgul/tasks/TASK-036.md

### TASK-037: Coach.Loop and Switchback.Coach: the tool loop and its stop rules
- **Status**: PLANNED
- **Group**: 7
- **Wave**: 24
- **Depends on**: TASK-036
- **Manifest**: nazgul/tasks/TASK-037.md

### TASK-038: CoachLive panel: runs, Stop, retries, every failure state
- **Status**: PLANNED
- **Group**: 7
- **Wave**: 25
- **Depends on**: TASK-037
- **Manifest**: nazgul/tasks/TASK-038.md

### TASK-039: Demo controls (dev only): fault switch and scripted stand-in
- **Status**: PLANNED
- **Group**: 7
- **Wave**: 26
- **Depends on**: TASK-038
- **Manifest**: nazgul/tasks/TASK-039.md

### TASK-040: Owner smoke command for the first live API call
- **Status**: PLANNED
- **Group**: 7
- **Wave**: 27
- **Depends on**: TASK-039
- **Manifest**: nazgul/tasks/TASK-040.md

### TASK-041: Commit gate: leak scan, Decision trailer and work-log length
- **Status**: PLANNED
- **Group**: 7
- **Wave**: 28
- **Depends on**: TASK-040
- **Manifest**: nazgul/tasks/TASK-041.md

### TASK-042: CI workflow on GitHub Actions
- **Status**: PLANNED
- **Group**: 7
- **Wave**: 29
- **Depends on**: TASK-041
- **Manifest**: nazgul/tasks/TASK-042.md

### TASK-043: Intake signals and evidence (pure) with the GitHub signal table
- **Status**: PLANNED
- **Group**: 8
- **Wave**: 4
- **Depends on**: TASK-004
- **Manifest**: nazgul/tasks/TASK-043.md

### TASK-044: Switchback.GitHub: HTTP boundary, bounded reads, cache table (D11)
- **Status**: PLANNED
- **Group**: 8
- **Wave**: 30
- **Depends on**: TASK-042, TASK-043
- **Manifest**: nazgul/tasks/TASK-044.md

### TASK-045: Live GitHub import on Start and Skill profile
- **Status**: PLANNED
- **Group**: 8
- **Wave**: 31
- **Depends on**: TASK-044
- **Manifest**: nazgul/tasks/TASK-045.md

### TASK-046: Coach interview, paste-anything and the import tool
- **Status**: PLANNED
- **Group**: 8
- **Wave**: 32
- **Depends on**: TASK-045
- **Manifest**: nazgul/tasks/TASK-046.md

### TASK-047: Skip credit with its reason
- **Status**: PLANNED
- **Group**: 8
- **Wave**: 33
- **Depends on**: TASK-046
- **Manifest**: nazgul/tasks/TASK-047.md

### TASK-048: Demo clock and the missed-day notice
- **Status**: PLANNED
- **Group**: 8
- **Wave**: 34
- **Depends on**: TASK-047
- **Manifest**: nazgul/tasks/TASK-048.md

### TASK-049: Arguing about order: refusal routes, one pushback, then comply
- **Status**: PLANNED
- **Group**: 8
- **Wave**: 35
- **Depends on**: TASK-048
- **Manifest**: nazgul/tasks/TASK-049.md

### TASK-050: Design system everywhere: accepted improvements sweep across all screens
- **Status**: PLANNED
- **Group**: 8
- **Wave**: 36
- **Depends on**: TASK-049
- **Manifest**: nazgul/tasks/TASK-050.md

### TASK-051: README: stack, run steps, variables, LLM role, failure table, code map
- **Status**: PLANNED
- **Group**: 9
- **Wave**: 37
- **Depends on**: TASK-050
- **Manifest**: nazgul/tasks/TASK-051.md

### TASK-052: Extension 1: stack distance badge and its effect
- **Status**: PLANNED
- **Group**: 9
- **Wave**: 38
- **Depends on**: TASK-051
- **Manifest**: nazgul/tasks/TASK-052.md

### TASK-053: Extension 2: path history with a diff per version
- **Status**: PLANNED
- **Group**: 9
- **Wave**: 39
- **Depends on**: TASK-052
- **Manifest**: nazgul/tasks/TASK-053.md

### TASK-054: Extension 3: calendar export of the sessions (.ics)
- **Status**: PLANNED
- **Group**: 9
- **Wave**: 40
- **Depends on**: TASK-053
- **Manifest**: nazgul/tasks/TASK-054.md

### TASK-055: Extension 4: JSON API for profile, gap and path
- **Status**: PLANNED
- **Group**: 9
- **Wave**: 41
- **Depends on**: TASK-054
- **Manifest**: nazgul/tasks/TASK-055.md

### TASK-056: Extension 5: coach metrics in LiveDashboard
- **Status**: PLANNED
- **Group**: 9
- **Wave**: 42
- **Depends on**: TASK-055
- **Manifest**: nazgul/tasks/TASK-056.md

### TASK-057: impeccable critique and polish on the rendered pages (coordinator-run)
- **Status**: PLANNED
- **Group**: 9
- **Wave**: 43
- **Depends on**: TASK-056
- **Manifest**: nazgul/tasks/TASK-057.md

### TASK-058: Section 7 review: pure core and contexts, then fix
- **Status**: PLANNED
- **Group**: 10
- **Wave**: 44
- **Depends on**: TASK-057
- **Manifest**: nazgul/tasks/TASK-058.md

### TASK-059: Section 7 review: coach, intake boundary and web layer, then fix
- **Status**: PLANNED
- **Group**: 10
- **Wave**: 45
- **Depends on**: TASK-058
- **Manifest**: nazgul/tasks/TASK-059.md

### TASK-060: Final verification (design 15), README extensions, work log and owner list
- **Status**: PLANNED
- **Group**: 10
- **Wave**: 46
- **Depends on**: TASK-059
- **Manifest**: nazgul/tasks/TASK-060.md

### TASK-061: DESIGN-C: owner-requested redesign of the look
- **Status**: READY
- **Group**: 2
- **Priority**: high
- **Depends on**: none
- **Manifest**: nazgul/tasks/TASK-061.md

### TASK-062: Restyle the built shell, Start, Skill profile and Goal pages to the approved book look (D12, DESIGN.md, UX-41), plus the carried fixes
- **Status**: PLANNED
- **Group**: 3
- **Priority**: high
- **Depends on**: TASK-061
- **Manifest**: nazgul/tasks/TASK-062.md

### TASK-063: Start rebuilt to the three-option board: GitHub, CV upload and pick by hand, equal cards, no coach on Start (DESIGN 3.27, UX-58, UX-59)
- **Status**: PLANNED
- **Group**: 3
- **Priority**: high
- **Depends on**: TASK-062
- **Manifest**: nazgul/tasks/TASK-063.md

### TASK-064: Skill and tool icons (DESIGN 3.28, UX-60): Simple Icons sprite, skill icon slug, <.skill_icon> with category fallback, on Profile, Goal and Start
- **Status**: PLANNED
- **Group**: 3
- **Priority**: medium
- **Depends on**: TASK-062, TASK-063
- **Manifest**: nazgul/tasks/TASK-064.md

### TASK-065: App-wide states (DESIGN 3.24, 3.29, UX-61): connection bar, success toast with Undo, field errors and error summary, 404 and 500 pages, invalid resume link, Start over dialog
- **Status**: PLANNED
- **Group**: 3
- **Priority**: medium
- **Depends on**: TASK-062, TASK-064
- **Manifest**: nazgul/tasks/TASK-065.md

### TASK-066: Insisted moves override the recommended order (design 5.6): waivers on the learner, Planner drops exactly the waived recommended edges
- **Status**: PLANNED
- **Group**: 4
- **Priority**: medium
- **Depends on**: TASK-023
- **Manifest**: nazgul/tasks/TASK-066.md

### TASK-067: Test audit to the owner's "meaningful tests only" rule (plan.md Standing rule 13)
- **Status**: PLANNED
- **Group**: 10
- **Priority**: medium
- **Depends on**: TASK-028
- **Manifest**: nazgul/tasks/TASK-067.md

### TASK-068: Load .env automatically in dev (Switchback.DotEnv, called from config/runtime.exs in dev only)
- **Status**: READY
- **Priority**: medium
- **Depends on**: none
- **Manifest**: nazgul/tasks/TASK-068.md

### TASK-069: One-command start: `mix dev` alias runs `setup` then `phx.server`; README shows it as the one command
- **Status**: PLANNED
- **Priority**: medium
- **Depends on**: TASK-068
- **Manifest**: nazgul/tasks/TASK-069.md

### TASK-070: `mix dev` opens the browser: `phx.server --open` in the dev alias's last step; README says so
- **Status**: PLANNED
- **Priority**: medium
- **Depends on**: TASK-069
- **Manifest**: nazgul/tasks/TASK-070.md

### TASK-071: Role + stack goals (owner decision 2026-12-06): role template combined with a stack template on Goal and in the coach's set_goal, e.g. "Backend engineer · Elixir"
- **Status**: READY
- **Priority**: medium
- **Depends on**: none
- **Manifest**: nazgul/tasks/TASK-071.md

### TASK-072: Browser e2e suite (owner approved 2026-12-06): phoenix_test_playwright journeys E1-E11, excluded by default, run with `mix test --only e2e`
- **Status**: PLANNED
- **Priority**: medium
- **Depends on**: TASK-071
- **Manifest**: nazgul/tasks/TASK-072.md

### TASK-073: Live e2e suite with the real key (owner approved 2026-12-06): `@moduletag :live` tests run only through `mix switchback.live`
- **Status**: PLANNED
- **Priority**: medium
- **Depends on**: TASK-072
- **Manifest**: nazgul/tasks/TASK-073.md

### TASK-074: TASK-072 review follow-ups (non-blocking findings, fix them)
- **Status**: PLANNED
- **Priority**: medium
- **Depends on**: TASK-072
- **Manifest**: nazgul/tasks/TASK-074.md

### TASK-075: GitHub import reads your private repos and says when public data is thin (owner decision 2026-12-06, options 1 and 3); D14
- **Status**: READY
- **Priority**: medium
- **Depends on**: none
- **Manifest**: nazgul/tasks/TASK-075.md

### TASK-076: Page-aware coach panel (owner decision 2026-12-06): page divider with starters, and a page line on every sent message; D15
- **Status**: PLANNED
- **Priority**: medium
- **Depends on**: TASK-075
- **Manifest**: nazgul/tasks/TASK-076.md

### TASK-077: Coach confirms imported levels (owner decision 2026-12-06): "Check these levels with the coach" after an import; D16
- **Status**: PLANNED
- **Priority**: medium
- **Depends on**: TASK-076
- **Manifest**: nazgul/tasks/TASK-077.md

### TASK-078: TASK-073 review follow-ups (live suite hardening)
- **Status**: PLANNED
- **Priority**: medium
- **Depends on**: TASK-077
- **Manifest**: nazgul/tasks/TASK-078.md

### TASK-079: Private-repo reading becomes an operator opt-in, off by default (owner decision 2026-12-06); D16
- **Status**: PLANNED
- **Priority**: medium
- **Depends on**: TASK-076
- **Manifest**: nazgul/tasks/TASK-079.md

### TASK-080: Level rubric with years, depth and recency (owner decision 2026-12-06); D17
- **Status**: PLANNED
- **Priority**: medium
- **Depends on**: TASK-079
- **Manifest**: nazgul/tasks/TASK-080.md

### TASK-081: Estimate, then confirm: every skill level starts as an estimate until the person confirms it (owner decision 2026-12-06; replaces cancelled TASK-077); D18
- **Status**: PLANNED
- **Priority**: medium
- **Depends on**: TASK-080, TASK-083, TASK-084, TASK-085
- **Manifest**: nazgul/tasks/TASK-081.md

### TASK-082: TASK-076 review follow-ups (coach answers what its starters ask)
- **Status**: PLANNED
- **Priority**: medium
- **Depends on**: TASK-078
- **Manifest**: nazgul/tasks/TASK-082.md

### TASK-083: Coach run text and today's date (found by the live run 2026-12-06)
- **Status**: PLANNED
- **Priority**: medium
- **Depends on**: TASK-080
- **Manifest**: nazgul/tasks/TASK-083.md

### TASK-084: Import save follow-ups from the TASK-080 round 2 review (logging, test wording, Skill profile a11y)
- **Status**: PLANNED
- **Priority**: medium
- **Depends on**: TASK-083
- **Manifest**: nazgul/tasks/TASK-084.md

### TASK-085: Centre the app at a 1600 px cap (owner decision 2026-12-06)
- **Status**: PLANNED
- **Priority**: medium
- **Depends on**: TASK-084
- **Manifest**: nazgul/tasks/TASK-085.md

### TASK-086: Plum wash insets and level meters coloured by level (owner decision 2026-12-06)
- **Status**: PLANNED
- **Priority**: medium
- **Depends on**: TASK-082
- **Manifest**: nazgul/tasks/TASK-086.md

### TASK-087: Coach D18 hardening and session totals (TASK-082 review follow-ups)
- **Status**: PLANNED
- **Priority**: medium
- **Depends on**: TASK-086
- **Manifest**: nazgul/tasks/TASK-087.md

### TASK-088: Split ProfileLive: markup to SwitchbackWeb.ProfileComponents, GitHub import handling to a helper; no behaviour change
- **Group**: 11
- **Priority**: high
- **Depends on**: TASK-087
- **Manifest**: nazgul/tasks/TASK-088.md

### TASK-089: Split PathLive: markup to SwitchbackWeb.PathComponents, budget form to a helper; no behaviour change
- **Group**: 11
- **Priority**: high
- **Depends on**: TASK-088
- **Manifest**: nazgul/tasks/TASK-089.md

### TASK-090: Split GoalLive: markup to SwitchbackWeb.GoalComponents; no behaviour change
- **Group**: 11
- **Priority**: high
- **Depends on**: TASK-089
- **Manifest**: nazgul/tasks/TASK-090.md

### TASK-091: Skip checks table and plan version author: schema, Learners functions, real author in the history note (D19)
- **Group**: 12
- **Priority**: high
- **Depends on**: TASK-090
- **Manifest**: nazgul/tasks/TASK-091.md

### TASK-092: Skip check pure core: verdict mapping in Planning.SkipCredit, checks applied once in Planning.plan/5, two properties, Diff credit changes, restore test
- **Group**: 12
- **Priority**: high
- **Depends on**: TASK-091
- **Manifest**: nazgul/tasks/TASK-092.md

### TASK-093: Coach tools for the check: specs to Coach.ToolSpecs, show_code and record_skip_check with server rules, the loop's message and last-shown facts, failure rows 15-17
- **Group**: 12
- **Priority**: high
- **Depends on**: TASK-092
- **Manifest**: nazgul/tasks/TASK-093.md

### TASK-094: Skip check flow in the coach panel: Coach.SkipCheck starter and request, the code card, the "I don't know" reply button
- **Group**: 12
- **Priority**: high
- **Depends on**: TASK-093
- **Manifest**: nazgul/tasks/TASK-094.md

### TASK-095: Gap analysis shows where each skip comes from: "generic estimate" labels, "Check what I can skip", the check detail with "Clear check" and Undo, banner lines per credit change
- **Group**: 12
- **Priority**: high
- **Depends on**: TASK-094
- **Manifest**: nazgul/tasks/TASK-095.md

### TASK-096: Session logs record who logged them and a short note: source and evidence columns, record_progress evidence, Progress check shows both
- **Group**: 13
- **Priority**: high
- **Depends on**: TASK-095
- **Manifest**: nazgul/tasks/TASK-096.md

### TASK-097: POST /mcp, the hand-written agent endpoint: shared bearer plug, Origin check, both handshakes, four tools over Coach.Tools.dispatch/4, cross-learner isolation (D20)
- **Group**: 13
- **Priority**: high
- **Depends on**: TASK-096
- **Manifest**: nazgul/tasks/TASK-097.md

### TASK-098: The session brief: the `today` prompt, the `todays_session` tool and the server instructions, built in code with no model call
- **Group**: 13
- **Priority**: high
- **Depends on**: TASK-097
- **Manifest**: nazgul/tasks/TASK-098.md

### TASK-099: "Connect your coding agent" in the account menu: the `claude mcp add` command and a copy-token button that reveals the token only on click
- **Group**: 13
- **Priority**: medium
- **Depends on**: TASK-098
- **Manifest**: nazgul/tasks/TASK-099.md

### TASK-100: Proof of use: token usage telemetry and LiveDashboard metrics, prompt caching, optional COACH_SPEED
- **Group**: 14
- **Priority**: high
- **Depends on**: TASK-099
- **Manifest**: nazgul/tasks/TASK-100.md

### TASK-101: Extraction evaluation in the live suite: three synthetic CVs and three synthetic job ads, precision and recall at least 0.8
- **Group**: 14
- **Priority**: high
- **Depends on**: TASK-100
- **Manifest**: nazgul/tasks/TASK-101.md

### TASK-102: Grading evaluation in the live suite: eight fixed check cases, at least seven verdicts agree; final call ceiling and cost
- **Group**: 14
- **Priority**: high
- **Depends on**: TASK-101
- **Manifest**: nazgul/tasks/TASK-102.md

### TASK-103: README: what the LLM changes, with and without the coach, failure rows 15-17, the editor path, Evaluations, extensions recounted
- **Group**: 15
- **Priority**: high
- **Depends on**: TASK-102
- **Manifest**: nazgul/tasks/TASK-103.md

### TASK-104: PRODUCT.md principle 4 restated, CLAUDE.md names the addition, the new video outline, the work log checked, the recording items for the owner
- **Group**: 15
- **Priority**: medium
- **Depends on**: TASK-103
- **Manifest**: nazgul/tasks/TASK-104.md

### TASK-105: Addition verification (section 11) and the section 7 review of the new code, then fix what it finds
- **Group**: 15
- **Priority**: high
- **Depends on**: TASK-104
- **Manifest**: nazgul/tasks/TASK-105.md

### TASK-106: Shrink Coach.Tools below 596 lines (addition section 5): move one cohesive part to its own module, no behaviour or test change; fix the work log's D12 Commits field and the D19/D20 day labels
- **Group**: 16
- **Priority**: medium
- **Depends on**: none
- **Manifest**: nazgul/tasks/TASK-106.md

### TASK-107: Goal stacks per role and the coach asks for the stack (critique F11, F12): framework stacks, roles list their stacks with a recommended one, the Goal page offers only those, and the coach asks before set_goal
- **Group**: 17
- **Priority**: high
- **Depends on**: none
- **Manifest**: nazgul/tasks/TASK-107.md

### TASK-108: Coach year replies built from the level rubric (critique F13): the server builds one button per rubric line, so Expert can be reached
- **Group**: 17
- **Priority**: high
- **Depends on**: TASK-107
- **Manifest**: nazgul/tasks/TASK-108.md

### TASK-109: By-hand levels are confirmed, a plain years error, and Gap's Helped-by column (critique F9, F23, F14)
- **Group**: 17
- **Priority**: high
- **Depends on**: TASK-108
- **Manifest**: nazgul/tasks/TASK-109.md

### TASK-110: Transit line tokens and shell (critique F1, F2, F25, F26, F32, F35, part of F18): palette and surfaces, Source Sans 3, the top bar with the Goal & gap tab and "Your goal:", browser surfaces, the redesign decision
- **Group**: 18
- **Priority**: high
- **Depends on**: TASK-109
- **Manifest**: nazgul/tasks/TASK-110.md

### TASK-111: Skill profile: one row editor with Apply (critique F3, F5, F6, F7, F8, F10, F21, F24 profile, F27, F31, F33, F38): draft, Apply, Cancel and Undo, the labelled level control, the years suggestion, five-stop level lines, roving row focus
- **Group**: 18
- **Priority**: high
- **Depends on**: TASK-110
- **Manifest**: nazgul/tasks/TASK-111.md

### TASK-116: Coach panel in the Transit line (the owner's request, 2026-12-07): coach messages in the comp's white bubbles, the learner's own bubble, `**bold**` rendered safely, stacked reply buttons with level tags, the status dots out of plum and grey
- **Group**: 18
- **Priority**: high
- **Depends on**: TASK-111
- **Manifest**: nazgul/tasks/TASK-116.md

### TASK-117: Coach On/Off switch the learner controls (the owner's decision, 2026-12-07): the comp's `role="switch"` in the coach header, Off folds the coach to a rail and gives the work the width, the choice stored on the learner row, disabled with a reason when there is no key, the drawer kept at narrow widths, no run while Off; the switch replaces the fold
- **Group**: 18
- **Priority**: high
- **Depends on**: TASK-116
- **Manifest**: nazgul/tasks/TASK-117.md

### TASK-112: Goal screen in the new world (critique F20, F22, F34, F37): the no-goal action, a state-aware Change goal, "e.g." placeholders, templates grouped and ranked from the profile, the stack step restyled
- **Group**: 18
- **Priority**: medium
- **Depends on**: TASK-117
- **Manifest**: nazgul/tasks/TASK-112.md

### TASK-113: Gap and Path as a line (critique F4, F14 styling, F15, F16, F24 gap/path, F28, F29, F30, F36): the route line with stations and interchanges, status-aware badges, one open-step container, dates, foundations earlier, each stage's own next step
- **Group**: 18
- **Priority**: high
- **Depends on**: TASK-112
- **Manifest**: nazgul/tasks/TASK-113.md

### TASK-114: Progress, coach and motion (critique F17, F18, F19): day one shows today's first session, the week strip from the path's start, page starters on open, state-confirming motion with reduced motion respected
- **Group**: 18
- **Priority**: medium
- **Depends on**: TASK-113
- **Manifest**: nazgul/tasks/TASK-114.md

### TASK-115: Finish review and DESIGN.md (coordinator-run): first-viewport captures, the impeccable finish review and one correction round, DESIGN.md refreshed by the documenter, docs/design references, D12 completed, all 38 findings checked
- **Group**: 18
- **Priority**: high
- **Depends on**: TASK-114
- **Manifest**: nazgul/tasks/TASK-115.md

## Wave Groups

### Wave 1
- TASK-001, TASK-002, TASK-005 (independent, no file overlap)

### Wave 2
- TASK-003, TASK-006, TASK-034 (independent, no file overlap)

### Wave 3
- TASK-004, TASK-007 (independent, no file overlap)

### Wave 4
- TASK-008, TASK-009, TASK-016, TASK-043 (independent, no file overlap)

### Wave 5
- TASK-010, TASK-011 (independent, no file overlap)

### Wave 6
- TASK-012, TASK-013 (independent, no file overlap)

### Wave 7
- TASK-014, TASK-017 (independent, no file overlap)

### Wave 8
- TASK-015, TASK-018 (independent, no file overlap)

### Wave 9
- TASK-019 (sequential)

### Wave 10
- TASK-020 (sequential)

### Wave 11
- TASK-021 (sequential)

### Wave 12
- TASK-022, TASK-025, TASK-029 (independent, no file overlap)

### Wave 13
- TASK-023 (sequential)
- TASK-066 (sequential, after TASK-023)

### Wave 14
- TASK-024 (sequential)

### Wave 15
- TASK-026 (sequential)

### Wave 16
- TASK-027 (sequential)

### Wave 17
- TASK-028 (sequential)
- TASK-067 (sequential, after TASK-028)

### Wave 18
- TASK-030 (sequential)

### Wave 19
- TASK-031 (sequential)

### Wave 20
- TASK-032 (sequential)

### Wave 21
- TASK-033 (sequential)

### Wave 22
- TASK-035 (sequential)

### Wave 23
- TASK-036 (sequential)

### Wave 24
- TASK-037 (sequential)

### Wave 25
- TASK-038 (sequential)

### Wave 26
- TASK-039 (sequential)

### Wave 27
- TASK-040 (sequential)

### Wave 28
- TASK-041 (sequential)

### Wave 29
- TASK-042 (sequential)

### Wave 30
- TASK-044 (sequential)

### Wave 31
- TASK-045 (sequential)

### Wave 32
- TASK-046 (sequential)

### Wave 33
- TASK-047 (sequential)

### Wave 34
- TASK-048 (sequential)

### Wave 35
- TASK-049 (sequential)

### Wave 36
- TASK-050 (sequential)

### Wave 37
- TASK-051 (sequential)

### Wave 38
- TASK-052 (sequential)

### Wave 39
- TASK-053 (sequential)

### Wave 40
- TASK-054 (sequential)

### Wave 41
- TASK-055 (sequential)

### Wave 42
- TASK-056 (sequential)

### Wave 43
- TASK-057 (sequential)

### Wave 44
- TASK-058 (sequential)

### Wave 45
- TASK-059 (sequential)

### Wave 46
- TASK-060 (sequential)

## PRD Coverage
| PRD item | Tasks |
|---|---|
| R1 Skill profile | 011, 014, 043, 044, 045, 046 |
| R2 Gap analysis | 002, 003, 012, 017, 022, 032, 047 |
| R3 Learning path | 016, 018, 019, 020, 021, 023, 031 |
| R4 Progress check | 024, 025, 026, 027, 048 |
| R5 Agent feature | 034-040, 046, 049 |
| R6 Coming back | 009, 010, 013, 028 |
| R7 Graphics | 005, 006, 029, 030, 031, 032, 033 |
| AC1 AI off | LiveView tests in 014, 015, 022, 023, 027 (no coach) |
| AC2 failure table | rows 1-7: 034, 035; 8, 10, 12: 037; 9: 036; 1, 2, 11, 12 UI: 038; 13, 14: 044; mapped in 059, listed in 051 |
| AC3 key messages | 035, 038 |
| AC4 look | 005, 006, 007, 008, every UI task, 050, 057 |
| AC5 gates | 001, 041, 042, 058 |
| AC6 coming back | 009, 010, 028 |
| AC7 no secrets | 035, 040, 041, 059 |
| AC8 fresh clone | 051, 060 |
| AC9 README | 051, 060 |

## Addition Coverage (2026-12-06-evidence-and-editor-design.md)
| Addition item | Tasks |
|---|---|
| Goal: the LLM moves hours and the finish date, reason shown | 092, 093, 095 |
| Goal: the check works with no imported repository | 093, 094, 095 |
| Goal: a coding agent operates Switchback, no key on the server | 096, 097, 098, 099 |
| Goal: no LiveView over about 500 lines among the three largest | 088, 089, 090 |
| Goal: scored evaluation with numbers in the README | 101, 102, 103 |
| 6.2 data (skip_checks, plan_versions.author) | 091 |
| 6.3 pure core and properties | 092 |
| 6.4 coach flow; 6.5 failure rows 15-17 | 093, 094 |
| 7 agent endpoint, prompt, session_logs source and evidence | 096, 097, 098, 099 |
| 8 usage, caching, evaluations, COACH_SPEED | 100, 101, 102 |
| 9 README, work log D19/D20, CLAUDE.md, PRODUCT.md, video outline | 091 (D19), 097 (D20), 103, 104 |
| 10 owner items in docs/owner-todo.md | 097-099, 102, 104 |
| 11 verification | 105 |

## Completed

## Blocked

## Recovery Pointer
- **State (2026-12-08, about 15:15 CET). GROUP-20 is APPROVED and TASK-132 is DONE. This block supersedes every note below it.**
  - **GROUP-20.** Cycle 2 approved all 7 reviewers, with token b42e2fae3c5eb29e. Cycle 1 failed only on evidence; it was fixed in the manifest and logged in 2704101.
  - **Non-blocking, for the final report:**
    - Safari's mouse open still returns focus to #account (session_components.ex:183-184).
    - `refute sub =~ "0 h"` in path_live_test (about line 318) also matches "10 h".
    - The e2e focus checks depend on Chromium's timing.
  - **Header plan.** Impeccable and the designer both signed the plan, about 1 hour:
    - the chapter head uses `items-start`, and the Goal | Gap switch goes;
    - four rubric tabs, with /goal under Skill profile and the nav at `shrink-0`;
    - Progress follows p2r, with the VS Code icon served as /images/vscode.svg at 20 px and empty alt;
    - a Title Line Rule, plus one browser test of the h1 top.
    - Later, if time: the goal card on Skill profile, and moving the chooser.
    - The owner said "Go for it". TASK-133 is with the implementer in .worktrees/TASK-133, from base 2704101.
  - **TASK-133** is merged (cb5631d) and IMPLEMENTED (the owner ran the gate), with its gate logged in 813b7d9 and its worktree removed.
  - **TASK-134** is IN_PROGRESS with the implementer in .worktrees/TASK-134, from base 813b7d9. It covers Start's busy state plus the button plan (headers/button-recommendation.md: control fill, quiet and link_button as small buttons, coach starter edges). After it: the GROUP-21 review of TASK-133 and TASK-134.
  - **Video CV.** The owner wants their CV instead of GitHub. Never read .env, which the owner offered to use for the path. Wait for the path here, or for cv.pdf in scratchpad/video/.
  - **The video.** The owner approved it after these. Screen Recording works now: herdr and Ghostty are allowed, with no restart. Record only the needed windows, never the owner's browser tabs.
  - **After the header task:** the post-loop agents, the simplify pass and the final report. The video is still on hold.
- **State (2026-12-08 14:35 CET, header debate running; GROUP-20 review dispatched).**
  - **TASK-132.** The owner ran the gate, so it is IMPLEMENTED. Its worktree and branch are removed. The GROUP-20 review is DISPATCHED to nazgul:review-gate: base 7d2476b, HEAD 1e911a1, seven reviewers, evidence in nazgul/reviews/GROUP-20/. Do not commit to the feature branch until it returns.
  - **Header redesign (owner, 2026-12-08).** The owner dislikes two things:
    - Progress's crowded right column, which pushes the h1 down;
    - Goal & gap's sub-tabs above the h1.
    - They said: "do not decide these yourself, get me impeccable", then "make them talk directly and signed off".
  - **The renders and options page** are in /private/tmp/claude-501/s/316670520783/scratchpad/headers/ (options.html, render.cjs, render2.cjs).
  - **Agreed by both sides:**
    - Progress uses p2r: the right side holds only the Today line, Done for today and Ctrl Enter. "I've finished" and Open in VS Code, with Microsoft's unmodified icon, go in the card head.
    - A Title Line Rule, with the h1 at 80 px on every stage.
    - The sub-tabs go.
  - **Still open:** G1 (five stages; impeccable) or G3 (goal on Skill profile; designer). Two agents are debating it directly and will send a signed joint recommendation to main. The owner then picks; build only after that.
  - **Pre-existing bug found.** At 1280 px, `nav#stages` shrinks and clips "Progress check" and its Today tag. Fix it with the header task.
- **State (2026-12-08, TASK-132 merged; video on hold).**
  - **TASK-132.** Merged at 9d59783. Red-run is RED on path_live_test; open_in_vscode and agent_token were captured by hand. The suite passes 1130, and the gate decision is logged at 1e911a1. It waits on the owner's gate run (`gate.sh TASK-132 IN_PROGRESS IMPLEMENTED`). Then: clean up the worktree, the GROUP-20 review, and the post-loop agents.
  - **The video.** The owner asked for it, then said to HOLD it until they finish testing everything. Recording is stopped.
    - Tooling is in /private/tmp/claude-501/s/316670520783/scratchpad/video/:
      - record.cjs records Playwright video with a cursor dot and marks;
      - step.cjs explores;
      - seg1.js covers the profile, job ad and gap;
      - jobad.txt is the made-up Fernbrook Studio ad.
    - Owner's picks:
      - Learner: a fresh learner importing GitHub `morpheums`.
      - Editor shot: the agent records the screen. screencapture fails ("could not create image from display"), so the owner must grant Screen Recording to the app running Claude Code.
      - The key: the dev server loads .env itself (Switchback.DotEnv), so :4000 is keyed even with `env -u`. The owner said to use it.
    - What exploration verified:
      - The GitHub import gives 8 estimates.
      - The job ad sets the goal (138 h, finish 7 Jul 2028), and the coach asks about HTML and CSS.
      - On Gap, LiveView gets 25% and Elixir 5% as a generic estimate.
      - The check opens with a LiveView counter question.
      - Coach replies take 12-20 s.
      - The coach panel resets on a full reload, so record each coach segment in one continuous page.
    - The dev DB gained two exploration learners.
- **State (2026-12-08, TASK-132 dispatched).**
  - GROUP-19 is APPROVED in cycle 1 with all 7 reviewers; TASK-121 to TASK-131 are DONE. Evidence is in nazgul/reviews/GROUP-19/.
  - TASK-132 (Group 20, the review's follow-ups: dialog focus return, focus while busy, "saves 0 h", Clock.today) is with the implementer in .worktrees/TASK-132 from 7d2476b.
    - Implemented and IN_PROGRESS: commits 20ab293, af01a74 and 33fcf9f. Base failures were captured by hand. red-run.sh came back INDETERMINATE (no deps in its tree). Next is the coordinator's red run, then IMPLEMENTED and the merge.
  - After it: the GROUP-20 review. Then the post-loop agents (observability, documentation, release-manager, doc-verifier, comment-verifier), the simplify pass and the final report.
  - Non-blocking notes kept for the final report:
    - finished_summary loads every snapshot;
    - restore_version's no-change check runs outside the transaction;
    - Sessions.load can write on a read;
    - token signing has no rate limit;
    - today_command lives on McpController;
    - the connector line (the owner's pick);
    - the week-strip ring is 2.7:1;
    - root.html.heex has the generator's inline script;
    - demo_live uses display:contents buttons.
- **State (2026-12-08, GROUP-19 review dispatched).**
  - TASK-121 to TASK-131 are all IMPLEMENTED; the owner ran the gate for TASK-125. No worktrees remain.
  - The GROUP-19 review is DISPATCHED: nazgul:review-gate, seven reviewers, base 61826cf, HEAD 7d2476b. Its evidence goes in nazgul/reviews/GROUP-19/. Do not commit to the feature branch until it returns.
  - Then: fix its findings; then the post-loop agents (observability, documentation, release-manager, doc-verifier, comment-verifier), the simplify pass and the final report.
  - The pushes are still held for the owner.
- **State (2026-12-08, TASK-125 merged).**
  - TASK-125 is merged at 8eb2c50. Red-run is RED on 2 LiveView files, and the e2e file was captured by hand. The suite passes 1129, and the account-menu e2e passes 8/8.
  - 7d2476b logs the gate decision and marks owner-todo's VS Code check done.
  - It waits on the owner's gate run (`gate.sh TASK-125 IN_PROGRESS IMPLEMENTED`). After it: clean up the worktree, then the GROUP-19 review (TASK-121 to TASK-131).
- **State (2026-12-08, TASK-125 dispatched).**
  - TASK-131 is IMPLEMENTED (the owner ran the gate), and its worktree is cleaned up.
  - TASK-125 (the resume link fetched on click) is IN_PROGRESS with its work committed in .worktrees/TASK-125 (57c94e6, 2790154 on feat/FEAT-001/TASK-125, from 43e6f5b): precommit passes 1129, the e2e suite 47, red-run.sh RED on the two LiveView files, the e2e file captured by hand. Next: the coordinator's IMPLEMENTED move and merge. After it: the GROUP-19 review (TASK-121 to TASK-131), which includes the "saves 0 h" follow-up and the follow-up where focus returns to the account button after Progress opens the dialog.
  - Still open: whether typing `/switchback:today` runs the prompt.
- **State (2026-12-08, TASK-131 merged).**
  - TASK-131 is merged at 8863cd8. red-run.sh is RED on progress_live_test and session_brief_test, and the e2e file was captured by hand. The suite passes 1129, and the gate decision is logged at 43e6f5b.
  - It waits on the owner's gate run (`gate.sh TASK-131 IN_PROGRESS IMPLEMENTED`). After it: clean up the worktree, then TASK-125, then the GROUP-19 review (TASK-121 to TASK-131).
  - Still open: whether typing `/switchback:today` runs the prompt. If it does, a one-line change to `McpController.today_command/0` and the href in progress_live_test.
- **State (2026-12-08, TASK-131 implemented on its branch).**
  - TASK-131 is IN_PROGRESS, Base SHA 6c5b7bc; commits 385856c and 37c93fc on feat/FEAT-001/TASK-131 (not merged). precommit passes 1129. RED at base: progress_live_test, session_brief_test, and the new test/e2e/open_in_vscode_test.exs (hand capture, `:e2e`). The prompt is still `/mcp__switchback__today` (no `/switchback:today` word yet). Next: the coordinator verifies, red-runs, merges and closes it; then TASK-125.
- **State (2026-12-08, TASK-131 dispatched).**
  - TASK-130 is IMPLEMENTED: merged at 6c5b7bc, red-run.sh RED on all 3 test files, suite 1128. Its worktree is cleaned up.
  - TASK-131 is with the implementer in .worktrees/TASK-131 from 6c5b7bc. The owner chose both paths (the link says to press Enter, plus the brief rule).
  - Open: does typing `/switchback:today` run the prompt? The owner is testing it. If it works, message the TASK-131 implementer to switch the single source.
  - Next: TASK-125, then the GROUP-19 review (TASK-121 to TASK-131).
- **State (2026-12-08, TASK-130 implemented on its branch).**
  - TASK-130 is IN_PROGRESS, Base SHA fc46210; commits c964cc9 and e9483b5 on feat/FEAT-001/TASK-130 (not merged). precommit passes 1128. Next: the coordinator verifies, red-runs, merges and closes it.
- **State (2026-12-08, TASK-130 dispatched).**
  - TASK-129 is IMPLEMENTED (the owner ran the gate), and its worktree is cleaned up.
  - TASK-130 is READY, with the implementer in .worktrees/TASK-130 from fc46210. Next: TASK-131, then TASK-125, then the GROUP-19 review (TASK-121 to TASK-131).
- **State (2026-12-08, TASK-129 merged).**
  - TASK-129 is merged at a64faf5. red-run.sh is RED on agent_connect_test, and the e2e file was captured by hand. The suite passes 1125. The evidence note is in the manifest. It waits on the owner's gate run (`gate.sh TASK-129 IN_PROGRESS IMPLEMENTED`), which the classifier refused me. After it: clean up the worktree, then TASK-130.
  - fc46210 updates owner-todo line 77 (the MCP check is done) and logs the gate switch.
  - TASK-131 now also covers a SessionBrief rule: open the exercise folder in the learner's editor (`code -n`). The owner asked that `/mcp__switchback__today` open VS Code too.
- **State (2026-12-08, TASK-129 dispatched).**
  - TASK-128 is IMPLEMENTED: merged at dee966c, red-run.sh RED on 3 of 7 files. The other four are a move and widened generators; the owner ran the gate switch. Suite 1125.
  - TASK-129 (the whole-command copy, the owner's request) is with the implementer in .worktrees/TASK-129, from base 64a8367.
  - Follow-up for the GROUP-19 fixes: a missing step whose only credit rounds to 0 h reads "· X saves 0 h" (path_components.ex:601).
  - The switchback MCP is connected to this session and passed a live test: read_overview, todays_session, search_skills, and one record_progress (5 min on SQL, learner 6, session_logs id 6; the owner can undo it). An apparent reorder was the owner's own Path moves at 04:33:01-05.
  - TASK-130 (Full-stack engineer · Elixir) is queued after TASK-129, at the owner's request.
  - TASK-131 ("Open in VS Code" on Today's session, via vscode://anthropic.claude-code/open?prompt=) is queued after TASK-130, at the owner's request. The link was opened on the owner's machine; their result goes in its notes.
  - TASK-129 was also told to correct the dialog's prompt line to `/mcp__switchback__today`, verified live. Owner-todo line 77 is updated after the merge.
  - The owner is doing Elixir session 1 (skill 101, 40 min): /private/tmp/claude-501/s/316670520783/scratchpad/elixir-s1. When they finish, run the tests with them and call record_progress.
  - Next: TASK-129's red run, merge and IMPLEMENTED; then TASK-130; then TASK-131; then TASK-125; then the GROUP-19 review (TASK-121 to TASK-131).
- **State (2026-12-08, TASK-128 dispatched).**
  - TASK-127 is IMPLEMENTED: merged at 0640f53, red-run.sh RED on 5 files, no gate switch, suite 1120. docs/quality/judge-review.md is committed.
  - TASK-128 (planning: B3, S2, N3, N4, N6) is with the implementer in .worktrees/TASK-128, from base 0640f53. N3 moves tests unchanged, so the red run may cover only part of it: B3's and S2's new tests must be RED.
  - Next: TASK-128's red run, merge and IMPLEMENTED; then TASK-129 (the owner's whole-command copy); then TASK-125; then the GROUP-19 review (TASK-121 to TASK-129).
- **State (2026-12-08, TASK-127 dispatched).**
  - TASK-126 is IMPLEMENTED: merged at bfb7192, red-run.sh RED on 3 files, no gate switch, suite 1116. The owner's server serves the new CSS.
  - TASK-127 (coach: B1, B2, S1, S3, S4, N1, N2) is IN_PROGRESS and committed: 3e37f54 to 91a4f1e (seven commits) on feat/FEAT-001/TASK-127 in .worktrees/TASK-127, from base bfb7192. Precommit passes 1120. The diff is in nazgul/reviews/TASK-127/diff.patch.
  - Next: TASK-127's red run, merge and IMPLEMENTED; then TASK-128 and TASK-125; then the GROUP-19 review (TASK-121 to TASK-128).
- **State (2026-12-08, TASK-126 dispatched).**
  - TASK-124 is IMPLEMENTED and merged at 5061e83, with the suite at 1114. The owner ran the gate switch; the classifier refused the agent twice. The worktree is removed.
  - TASK-126 (the owner's look picks: Today's session's next stop, the traffic-light distance badge) is IN_PROGRESS and committed: 42fdef0, 4a16f7a and 79f1a01 on feat/FEAT-001/TASK-126 in .worktrees/TASK-126, from base 3a4633a. Precommit passes 1116. The diff is in nazgul/reviews/TASK-126/diff.patch. It goes before TASK-125.
  - The section 7 judge review is done. Its report is at the scratchpad's judge-review.md (TASK-127 commits it as docs/quality/judge-review.md). The coordinator confirmed B1, B2 and B3. Its fixes are TASK-127 (coach) and TASK-128 (planning), both in Group 19 and both before TASK-125.
  - The owner's dev server runs from the main tree on :4000 (`mix phx.server priv/repo/seeds.exs`, key unset). After a merge that changes mix.exs or config, stop it and restart it.
  - Next: TASK-126's red run, merge and IMPLEMENTED; then TASK-127, TASK-128 and TASK-125, one at a time; then the GROUP-19 review (TASK-121 to TASK-128); then the post-loop agents.
- **State (2026-12-08, TASK-124 committed, IN_PROGRESS).**
  - TASK-124 is committed in 11 commits, 438794b to 5b93c65, on feat/FEAT-001/TASK-124 in .worktrees/TASK-124 (base fd26e0e).
  - Precommit passes with 1114 (1117 minus 3 tests of the deleted test-only functions). The prod compile with `--warnings-as-errors` passes.
  - The diff is at nazgul/reviews/TASK-124/diff.patch. No test file adds a new failing case, so the changed ones are repoints or tightenings, and they pass at the base (133).
  - Next: the coordinator runs red-run.sh or the gate switch, moves the task to IMPLEMENTED and merges it.
- **State (2026-12-08 04:45 CET, TASK-124 dispatched).**
  - TASK-123 is IMPLEMENTED: merged at fd26e0e, with red-run.sh RED on 3 files and no gate switch; the suite passes 1117.
  - TASK-124 (the hygiene sweep plus the GROUP-18 follow-ups) is READY, its worktree is at .worktrees/TASK-124 (from fd26e0e), and nazgul:implementer is dispatched; it leaves the task IN_PROGRESS.
  - Then TASK-125, then the GROUP-19 review (base 61826cf).
- **State (2026-12-08, TASK-123 committed, IN_PROGRESS).**
  - TASK-123 is committed at c312068 on feat/FEAT-001/TASK-123 in .worktrees/TASK-123 (base fae9988). Precommit passes 1117 (1112 + 5).
  - All 5 new tests failed at the base in a hand run; the details are in the manifest's Implementation Notes. The diff is at nazgul/reviews/TASK-123/diff.patch.
  - Next: the coordinator runs red-run.sh, then moves the task to IMPLEMENTED and merges it.
- **State (2026-12-08 04:20 CET, TASK-123 dispatched).**
  - TASK-122 is IMPLEMENTED: merged at 5eed0cb; the gate switch was run after the owner's "You run it!", logged in fae9988.
  - TASK-123 (the visibility rule, the N+1 loops, the fetch_* functions) is READY, its worktree is at .worktrees/TASK-123 (from fae9988), and nazgul:implementer is dispatched; it leaves the task IN_PROGRESS.
  - Its new query-count tests should give genuine red-run evidence.
- **State (2026-12-08 04:10 CET, TASK-122 held).**
  - TASK-122 is merged at 5eed0cb. It changed no test files, and the suite passes 1112 on the merged branch. The task is still IN_PROGRESS: the classifier refused the gate switch; the owner note is dde90f8.
  - Once the owner runs it: log the switch in agent-decisions, clean up .worktrees/TASK-122, then TASK-123 (READY, worktree, implementer).
- **State (2026-12-08, TASK-122 committed, IN_PROGRESS).**
  - TASK-122 is committed at 301e51c on feat/FEAT-001/TASK-122 (.worktrees/TASK-122); precommit passes 1112; no test file changed; diff at nazgul/reviews/TASK-122/diff.patch.
  - Left IN_PROGRESS for the coordinator: red-run or gate switch, the `--no-ff` merge, IMPLEMENTED.
- **State (2026-12-08 03:45 CET, TASK-122 dispatched).**
  - TASK-121 is IMPLEMENTED: merged at 6bed554; the owner ran the gate switch, logged in f40648c.
  - TASK-122 (the Paths façade, Versions and Sessions) is READY, its worktree is at .worktrees/TASK-122 (from f40648c), and nazgul:implementer is dispatched; it leaves the task IN_PROGRESS.
  - The coordinator then does:
    - red-run.sh first, which covers files adapted to new signatures;
    - the gate switch only for tightened-only files; if refused, a one-line `!` command for the owner, not a question;
    - the `--no-ff` merge and IMPLEMENTED.
  - Then TASK-123 to TASK-125, then the GROUP-19 review (base 61826cf).
- **State (2026-12-08 03:35 CET, TASK-121 held).**
  - TASK-121 is merged at 6bed554 and the suite passes 1112, but the task is still IN_PROGRESS.
  - red-run.sh covers 3 of its 4 test files. tools_test.exs only tightens a check, and the auto-mode classifier blocked the one-move gate switch for it. It waits for the owner (docs/owner-todo.md, ad00919).
  - Once allowed: gate switch TASK-121 IN_PROGRESS to IMPLEMENTED, log it in agent-decisions, clean up .worktrees/TASK-121, then TASK-122.
- **State (2026-12-08 03:20 CET, Group 19 started).**
  - GROUP-18 is APPROVED in cycle 3: all 7 reviewers, all eleven tasks (TASK-110 to TASK-120) DONE, evidence in nazgul/reviews/GROUP-18/.
  - Its non-blocking guard, ask_early and prune_waivers items are folded into TASK-124's description.
  - TASK-121 is READY, its worktree is at .worktrees/TASK-121 (from 61826cf), and nazgul:implementer is dispatched. The implementer claims it and leaves it IN_PROGRESS.
  - The coordinator then does the red-run or gate (refactor: full base pass), the merge (`--no-ff`), and IMPLEMENTED.
  - Then TASK-122 to TASK-125 one at a time, then the GROUP-19 review (base 61826cf), then post-loop (design section 7 review, observability, doc-verifier, comment-verifier).
  - Deadline: 9 Dec 09:00 CET. Pushes are held for the owner.
- **State (2026-12-08, cycle 2 fixed).**
  - The GROUP-18 cycle-2 review returned CHANGES_REQUESTED with one fix, on TASK-111: three fields still drew the hairline. Cycle-1 files are archived in nazgul/reviews/GROUP-18/cycle1/.
  - That fix is merged at fbd340e and logged at 61826cf; TASK-111 is IMPLEMENTED with retry 2/3. Suite 1112, e2e 42.
  - NEXT: cycle-3 review of GROUP-18, base 5e1169f, HEAD 61826cf. The other ten tasks stay IN_REVIEW.
- **State (2026-12-08, rework done).**
  - The first GROUP-18 review returned CHANGES_REQUESTED: 7 required fixes, in nazgul/reviews/GROUP-18/consolidated-feedback.md. All 7 are fixed and merged; each task is back at IMPLEMENTED.
    - TASK-111, fix 7 (field edges, `line-control`): merge fe1915c.
    - TASK-112, fix 2 (Goal stack-event fallbacks): merge 199fe16.
    - TASK-114, fixes 1, 5 and 6 (coach starter nil, real motion e2e checks): merge 1888cc0, gate log 6ff311b.
    - TASK-115, fixes 3 and 4 (early-finish error, Progress colour dimming): merge e4ed91a, gate log 5c13897.
  - Merged branch: precommit 1112, e2e 42.
  - NEXT: re-run the GROUP-18 review as a whole (nazgul:review-gate, NAZGUL_UNIT GROUP-18, TASK-110 to TASK-120, base 5e1169f, HEAD 5c13897). On approval every task goes to DONE. Then Group 19 (TASK-121 to TASK-125).
- **State (2026-12-08, late).**
  - TASK-114 IMPLEMENTED (merge 09828ea, gate switch logged b042b0a; suite 1068, e2e 39).
  - TASK-115 IMPLEMENTED: merge 3a9aa4d, gate switch logged ee2fd6e; suite 1108, e2e 41.
    - The finish review returned fix; after the correction batch the verdict was ship.
    - DESIGN.md is rewritten, and D12 is completed in 2572cac.
  - The GROUP-18 review is DISPATCHED: nazgul:review-gate, seven reviewers, base 5e1169f, HEAD ee2fd6e. Its evidence goes in nazgul/reviews/GROUP-18/. Do not commit to the feature branch until it returns.
  - Then fix the required items, and run Group 19 as time allows.
  - Also carry: `line-graph` on white is 2.7:1, for a11y to judge.
  - Carry to the Group 18 review:
    - a Progress page left open past midnight keeps the old `today`;
    - a rename-only goal change sends no broadcast;
    - the goal-row e2e leaves sandbox noise at teardown.
- **State (2026-12-08, night).**
  - TASK-113 IMPLEMENTED (merge 38eef38, gate switch logged 8be1a6c; suite 1051, e2e 34). It ran in chunks A, B, C1, C2 and D. Its remaining mockup differences are listed in its notes for TASK-115.
  - TASK-114 IN_PROGRESS in .worktrees/TASK-114 from base 8be1a6c, in chunks:
    - A: Progress to `progress.html`, plus the J-10 and J-11 Progress folds and `tools.ex`. Dispatched.
    - B: the coach on open, plus D15.
    - C: motion.
    - D: evidence, with red-run.sh over all changed tests, the hand captures and the gate switch for e2e.
  - Then TASK-115 (finish review and the correction round, which has the known-differences list), the GROUP-18 review (base 5e1169f), and Group 19 as time allows.
  - Carry to the Group 18 review: a Progress page left open past midnight keeps the old `today` until it reloads (from `PageContext` in TASK-113 C2).
- **State (2026-12-07, evening).**
  - TASK-118 IMPLEMENTED (merge f2a1e2e, gate switch logged 5a0c3bb). TASK-119 IMPLEMENTED (merge eadf09d, own red-run). TASK-120 IMPLEMENTED (merge 2f66a47, gate switch logged c29705f). Suite 994, `--warnings-as-errors` now in precommit and CI.
  - TASK-112 IMPLEMENTED (merge c69df5a, gate switch logged 45c58f9; suite 1024). TASK-113 IN_PROGRESS in .worktrees/TASK-113 from base 6641b54, run in four chunks (A Gap, B Path drawing, C Path behaviour and folds, D evidence); chunk A dispatched. Screenshot helpers: scratchpad seed.exs and shoot.js.
  - (history) TASK-112 ran in chunks with nazgul:implementer (100 turns; frontend-dev stops at 40): chunk 1 shared components (1067cf6), chunk 2 Goal screen (9d14750), chunk 3 dispatched for the approved two-step chooser, shell badge (layouts.ex) and draft preview (paths.ex), both added to scope and logged at 4cf1b96. Review each chunk's shots against .impeccable/mocks/screens/shots/goal-*.png before merging. Then TASK-113, TASK-114, TASK-115, the GROUP-18 review (base 5e1169f), then Group 19 as time allows.
  - Owner (2026-12-07): "Dont ask again, go yourself, you are yolo mode." Run gate switches unasked; if the classifier refuses, say so in one line, keep working, and retry when the owner next speaks.
  - Group 18 review follow-up to carry: a rename-only goal change leaves the plan identical, so no broadcast reaches open pages (TASK-118 limit; fix would broadcast from `Learners.set_goal`).
- **State (2026-12-07, late afternoon).**
  - **The approved mockups are the build reference for the restyle.** The owner approved the revised mockups and all the recommendations. They are in `.impeccable/mocks/decision/transit-line.html` and `.impeccable/mocks/screens/{goal,gap,path,progress}.html`, with the generator in `.impeccable/mocks/src/` and the first round in `round1/`. Screenshots of every state are in `.impeccable/mocks/screens/shots/`.
    - The folder is gitignored and stays on disk.
    - The approval is recorded in TASK-112, TASK-113 and TASK-114, and in `docs/agent-decisions.md`.
    - The critique of the first round is `.impeccable/critique/2026-12-07T16-13-27Z__impeccable-mocks-screens.md` (28/40). A re-score of the revised set is optional, at TASK-115.
  - **The code-quality panel signed** `docs/quality/joint-signoff.md`: 67.8/100, committed at fa4f89a. The owner said "Go" to this order:
    1. TASK-118 to TASK-120 (J-2, J-1, J-3 and J-4) before the restyle;
    2. TASK-112 to TASK-114, carrying the folds J-10 to J-13;
    3. TASK-115;
    4. the Group 18 review, base 5e1169f;
    5. Group 19 (TASK-121 to TASK-125) as time allows.
  - **Next action:** claim TASK-118 with Base SHA = the current feature-branch HEAD. Brief the implementer with `env -u ANTHROPIC_API_KEY` for every mix run.
  - **Deadline:** 9 Dec 2026, 09:00 CET. Pushes are held until the owner has tested locally.
  - **Owner-only items:** run `mix switchback.smoke` once with the key, to record the API fixtures (panel T-7 and J-19). The live suite also stays with the owner.
  - **Post-loop, still to run after the reviews:** observability, doc-verifier, comment-verifier, then the final report.
- **State (2026-12-07, midday). This block supersedes the older notes below.**
  - Group 15 (E) is DONE: round 2 approved by all six. Group 16 (TASK-106, Coach.Tools under the line limit) is DONE, approved by all six.
  - Post-loop so far: the documentation check (a25837a) and release readiness (c93a97a) are done. Observability, doc-verifier and comment-verifier still need to run after Group 18.
  - **The owner's feedback round (2026-12-07):** they rejected the built look, so an impeccable critique was run: 22/40, 38 findings, kept in .impeccable/critique/. Three directions were shown, and the owner chose **Transit line** ("Yes, this is it"). The surface brief was committed at 41eaf51, and the mockups are in .impeccable/mocks/decision/ (untracked).
  - Group 17 holds the behaviour fixes:
    - TASK-107 is IMPLEMENTED, merged at 84dce59, suite 964.
    - TASK-108 is IMPLEMENTED, merged at 9d8bfe3 (suite 966).
    - TASK-109 is IMPLEMENTED, merged at 8a32ba9 (suite 967, e2e 28 of 28). The one-move gate switch was used for layout_test.exs. Logged at 7e4e6c2, together with the reworded messages and the red-run `--project-root` fix.
    - **GROUP-17 is DONE**: seven of seven approved, with no required fixes. Its follow-ups are folded into TASK-111 to TASK-114 (see their "Group 17 follow-ups" sections), and the placement is logged at 5e1169f.
  - **Group 18** (review base 5e1169f):
    - TASK-110 is IMPLEMENTED, merged at 59dab0f: 972 tests, 29 e2e. The gate switch is logged at 522eac7.
    - TASK-111 is IMPLEMENTED, merged at c9ec907 (972 tests, 31 e2e). Its gate switch is logged at 755d3d1, along with the comp-check and mockups decision.
    - TASK-116 is IN_PROGRESS in .worktrees/TASK-116, from base 755d3d1. The comp audit's four coach items (header, ask field, send button, year phrases) were sent to it mid-task.
    - **The comp audit is done** (.impeccable/review/comp-coverage-2026-12-07.md). All 13 MISSING items and the contradictions are now on manifests:
      - TASK-112: the toast, the 40 px buttons, the button press, the narrow page-head actions;
      - TASK-113: hover is background only, and the open step gets an outline;
      - TASK-114: hover is background only;
      - TASK-115: the suggestion trigger, Last used working in Safari, the narrow editor actions, aria-live, and the deliberate departures in DESIGN.md;
      - TASK-116: the coach header, the ask field, send, and the year phrases.
    - **Owner decisions (2026-12-07):** the coach gets a real On/Off switch the learner controls. The narrow-screen coach stays a drawer. Log both in docs/agent-decisions.md after TASK-116 merges.
      - TASK-117 builds the switch. It is added (PLANNED) and depends on TASK-116, and TASK-112 now depends on TASK-117.
      - Planned calls: the choice is stored on the learner row (one migration, `coach_on`), and the switch replaces the fold.
      - It does not wait for the screen mockups: the approved comp draws the coach.
      - TASK-116's manifest now says to leave room for the switch. TASK-115's departures line says the narrow-screen coach is a drawer.
    - TASK-116 (coach bubbles, safe bold, the comp's reply buttons) is added (PLANNED) and depends on TASK-111. TASK-112 now depends on TASK-116, so the chain stays one at a time.
      - It takes over three items from TASK-114: the plum halo, the grey "ready" dot and the "I don't know" count. TASK-114 no longer lists them.
      - Its scope adds `.worklog/README.md`, only for an in-place D-entry edit, and DESIGN.md §3.23, the one Group 18 exception, by the owner's scope.
      - Log the addition in docs/agent-decisions.md after TASK-111 merges, with the mockups note below.
      - It does not wait for the screen mockups below: the approved comp already draws the coach.
    - **The owner asked (2026-12-07) why approved things were left out.** The plan was cut from the critique findings, not from the comp, and the comp covers only Profile and the coach. Two responses are running:
      - a read-only audit of the comp against the tasks (output: scratchpad comp-coverage.md); every gap it finds goes onto a manifest;
      - mockups of Goal, Gap, Path and Progress in .impeccable/mocks/screens/.
    - **TASK-112 to TASK-114 do not start until the owner approves those mockups.** Once approved, each manifest names its mockup as the reference.
    - Log this in docs/agent-decisions.md after TASK-111 merges, to avoid a merge conflict.
    - **Every implementer brief must say:** stop only your own processes, by PID. Never `pkill -f` or kill by port. TASK-110's pkill hit the owner's :4000 server.
    - a11y-reviewer is on the board from Group 17 on, so seven reviewers.
    - Then the GROUP-17 review, from base 1895e44, the commit before TASK-107's merge.
  - Group 18 is the Transit line redesign, TASK-110 to 115, one task at a time. Then the GROUP-18 review, the impeccable finish review, and DESIGN.md.
    - The manifests were written on 2026-12-07 and are all PLANNED. The chain is TASK-109 to TASK-110 to TASK-111, and so on.
    - TASK-115 is coordinator-run: the finish reviewer and documenter agents, then one correction round.
    - The GROUP-18 review comes after TASK-115. Its base is the commit before TASK-110's merge.
  - **Red-run:**
    - Run red-run.sh with `MIX_DEPS_PATH=<main>/deps` and `MIX_BUILD_ROOT=<scratch>`. Without them the base can't compile, and the capture proves nothing.
    - e2e files get a hand capture at the base, with deps and _build/playwright linked into a scratch worktree.
    - The owner's standing go-ahead ("You run it, not intervention from me"): the agent runs the one-move gate switch itself for those files and logs each one.
- **State (2026-12-07, early):**
  - TASK-001 to TASK-095 are DONE or CANCELLED. Group 11 (A) is DONE; Group 12 (B) is DONE after round 2 (six APPROVE). Feature branch tip b6268a6; suite 875 passed.
  - Group 13 (C) is DONE (2026-12-07): round 2 approved after the TASK-097 and TASK-099 rework, and QA's out-of-unit item is waived (4bf06b8). Feature tip 4bf06b8; suite 925.
  - Group 14 (D) is DONE (2026-12-07): all six reviewers approved. Its non-blocking follow-ups are TASK-105 item 8.
  - Group 15 (E):
    - TASK-103 (the README) is IMPLEMENTED, merged at 0a85c5a.
    - TASK-104 is IMPLEMENTED, merged at 8f88bdf.
    - TASK-105 is IN_PROGRESS in .worktrees/TASK-105, from base 8f88bdf. It runs in four chunks:
      - chunk 1: fixes, 88b0e70, plus the coordinator's no_goal fix at cd16aa5;
      - chunk 2a: test gaps, and the Group 14 follow-ups including the live grading file. Done at 5c328ff. The grading run lines are now :15 (cases) and :38 (aggregate).
      - chunk 2b: done at c955a3d.
      - chunk 3a (the flakes): done at d58fde1. Neither flake reproduced (E12 0/52, import 0/16). The import receive wait was widened to 2 s.
      - chunk 3b (the section 11 walk and the section 7 review): done at 6ce3616.
    - TASK-105 is IMPLEMENTED, merged at adedef8, with the logs at f14fa6c. Suite 957. The grading live run passed 9 of 9 (7 of 8 agree).
    - **GROUP-15 review, round 1: CHANGES_REQUESTED.** Code and QA requested changes; the other four approved.
      - TASK-103 rework: the README's live lines and the stale ceiling. Merged at b53a0b6; TASK-103 is IMPLEMENTED.
      - TASK-105 rework, attempt 2, is merged at b5f29ba (suite 957). The owner ran the one-move red-run gate switch themselves (2026-12-07); TASK-105 is IMPLEMENTED and the guard is back on.
      - TASK-104 sits at IN_REVIEW; the round 2 gate takes it with the other two.
      - **GROUP-15 review, round 2: dispatched** (base 0cabdc3 to the tip, all six reviewers).
    - After GROUP-15 is DONE: the post-loop (documentation check, observability, release-manager readiness), then the final report. Pushes stay held.
      - chunk 2b: the TASK-099 UI items, the item 6 edges, and the `store_plan_version` rescue;
      - chunk 3: the E12 and import_test flakes, the section 11 walk and the section 7 review.
    - After TASK-105 merges, in the main tree (`.env` lives there only), run the grading live cases: `mix switchback.live test/live/grading_eval_test.exs:<case line> :<aggregate line>`. That run is the evidence for the live file.
    - Then the GROUP-15 review, from base 0cabdc3, the commit before TASK-103's merge.
    - Live runs on 2026-12-07, against claude-opus-5-5:
      - Extraction: pooled precision 0.90 and recall 0.97 over 6 documents.
      - Grading: 7 of 8 agree. The miss is the injection case, where no check was recorded.
    - The numbers for the README (TASK-103) are in the TASK-101 and TASK-102 Merge Evidence.
    - `mix switchback.live` needs `file:LINE` paths: extraction :23 and :37, grading :14 and :35.
  - Then Group 15 (E): TASK-103 to 105. TASK-105 item 7 holds the GROUP-13 follow-ups, including the REQUIRED deletion of the class-asserting test in gap_live_test.exs.
  - The dev server runs as a background `mix phx.server priv/repo/seeds.exs` on :4000. Its log is in the session scratchpad.
  - Bash outage seen 2026-12-07: "auto mode classifier gave no verdict" hit implementer agents and the coordinator intermittently. If an implementer cannot run Bash twice, the coordinator finishes the task itself (as for TASK-099).
  - Group 13 to 15 non-blocking follow-ups are on TASK-105, items 4 to 6 (item 6 has one REQUIRED fix: the skip-check question and quote limit of 500).
  - The owner said on 2026-12-06: "Run fully unattended, no more questions." Do not ask; log calls in docs/agent-decisions.md.
  - Pushes are held until the owner has tested locally: commit locally, keep `mix dev` on localhost:4000.
  - Reviews for the addition run per group: tasks park at IMPLEMENTED after merge and suite; one six-reviewer board per group on the combined diff, base = the feature-branch commit before the group's first merge (Group 11 base: 25c674b).
  - Owner standing rules (also in docs/agent-decisions.md): (1) test/live/* changes: the coordinator's real `mix switchback.live` run after merge is the evidence; (2) test files that only tighten checks on working behaviour: their full base pass is the evidence. In both cases switch `guards.red_run_evidence` off for that one IMPLEMENTED move, straight back on, and log it in the task notes. The agent runs `mix switchback.live` itself with the owner's key loaded in the BEAM; never open or print `.env`.
  - Last live run (after TASK-087 round 2): 8 PASS, 0 FAIL, no key text.
  - Open for the owner: add `GITHUB_READ_OWN_PRIVATE=true` to `.env` to keep reading their private repos; design 5.2 (spec line ~128) still says GitHub rows carry years (superseded by the TASK-080 call in docs/agent-decisions.md).
- **Per-task recipe:** PLANNED -> READY -> IN_PROGRESS with `task-transition.sh` (`CLAUDE_PROJECT_DIR` = repo root); `create_task_worktree` (worktree-utils.sh), then `ln -s ../../deps .worktrees/TASK-NNN/deps`; dispatch the implementer with the worktree, base SHA, red-run command and hand-capture rule; merge `--no-ff`, `mix test` (no push while held); IMPLEMENTED; when the group's last task is IMPLEMENTED, one review gate with all six reviewers on the group diff; DONE; remove the worktrees.
- **How the coordinator runs it:**
  - Tasks are dispatched by hand, one implementer at a time, each in its own `.worktrees/TASK-NNN` (the scope guard reads the lowest-numbered IN_PROGRESS task's file list).
  - The coordinator merges each task with `--no-ff` and runs the suite. It then marks the task IMPLEMENTED with `CLAUDE_PROJECT_DIR` set to the repo root, because the gate reads the main tree.
  - Reviews archive each earlier round as `round1-<reviewer>.md` and put the latest verdicts in the canonical `<reviewer>.md` files.
  - A rework keeps its task's original Base SHA.
  - Agents resumed with SendMessage get stopped by a hook, so follow-ups go to fresh dispatches.
- **Follow-ups:** non-blocking review findings are filed on TASK-047, 058, 059 and 067.
- **Last Commit:** b6268a6 feat(FEAT-001): merge TASK-095 test fix (the Gap check-action test passes on its own)

## Patches
- [x] PATCH-001: .env.example, ignore .env, README run line (sha: 99af6af)
