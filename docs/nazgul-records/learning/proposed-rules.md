<!-- feat_id: FEAT-001 -->
# Proposed Learned Rules (awaiting approval)

## CANDIDATE: Keep domain rules in contexts, not LiveViews or components
- **Scope-Agents**: implementer, code-reviewer, frontend-reviewer, architect-reviewer
- **Scope-Globs**: lib/switchback_web/**
- **Confidence**: 90
- **Evidence**: TASK-027 (ProgressLive rows/strip/behind), TASK-031 (schedule_chart saved-credit maths), TASK-055 (step-selection rule copied in ApiJSON, PathLive, paths.ex), TASK-059 (hardcoded "step 1 of N")
- **Dedup**: new

Before writing a predicate, date walk, session arithmetic or step-selection rule in a LiveView or component, grep the contexts for it. Put it in one Switchback.Paths or Switchback.Planning function that returns a view-ready map, and have the web layer only assign, format and pick classes. Rationale: design section 7 forbids business logic in the web layer, and four groups were re-opened for it.

## CANDIDATE: Match every context write result; never swallow {:error, _}
- **Scope-Agents**: implementer, code-reviewer
- **Scope-Globs**: lib/switchback/**, lib/switchback_web/live/**
- **Confidence**: 88
- **Evidence**: TASK-014, TASK-015 (Learners writes unmatched), TASK-022 (undo handler), TASK-027 / progress undo_session, TASK-045 (record/4 maps errors to :outside, set_home_stack drops Repo.update), TASK-059 (discard_unstarted)
- **Dedup**: new

Every call to a Learners, Paths or Repo write must be matched on both {:ok, _} and {:error, _}. On error keep the UI state and show a put_flash(:error, ...), as path_live.ex does. Contexts must return a distinct error outcome, not reuse a "not found" or "outside" atom. Do not call Repo.update from Intake or LiveViews; add a context function. Rationale: silent failures reported as success or as a misleading reason recurred in five groups.

## CANDIDATE: Write tests that can fail; no vacuous refutes, tautologies or CSS-class greps
- **Scope-Agents**: implementer, qa-reviewer
- **Scope-Globs**: test/**
- **Confidence**: 90
- **Evidence**: TASK-013 (focus assertion cannot fail), TASK-027 (refute of an id the page never renders), TASK-026 (isolation refute with no positive control), TASK-034 / TASK-037 (tests of immutable locals and Enum.random), TASK-038 (CSS-class grep), TASK-052, TASK-056 (restating metrics/0), TASK-059 (hand-built progress messages, :sys.get_state)
- **Dedup**: new

Every refute or refute_receive must sit beside a positive assert in the same test, and must name an id the page actually renders. Assert on element ids with has_element?, never on icon or CSS classes or raw HTML. Drive real behaviour (Req.Test.expect, real producers) instead of hand-building internal messages. Delete tests that compare a value to the function that computed it. Pass an explicit timeout to render_async. Rationale: matches the owner's no-padding test rule; seven groups flagged these.

## CANDIDATE: Cast only user-supplied fields in changesets
- **Scope-Agents**: implementer, security-reviewer, db-reviewer
- **Scope-Globs**: lib/switchback/**/*.ex
- **Confidence**: 80
- **Evidence**: TASK-002 (Skill cast of learner_id, kit_id, added_by_us), TASK-009 (Learner cast of minutes/weekdays with a wider range than the budget changeset), TASK-011 (cast of source/confidence/evidence), TASK-038 (slug cast)
- **Dedup**: new

Cast lists contain only fields the user may set. Server-owned fields (learner_id, kit_id, slugs, provenance) go through struct fields or a dedicated seed/budget changeset using put_change. Rationale: mass-assignment findings recurred across schemas.

## CANDIDATE: Pair every unique index with unique_constraint and preload what callers read
- **Scope-Agents**: implementer, db-reviewer
- **Scope-Globs**: lib/switchback/**, priv/repo/migrations/**
- **Confidence**: 75
- **Evidence**: TASK-011 (ProfileSkill), TASK-012 (GoalSkill, Goal), TASK-002 / TASK-003 (skills_shared_name_index), TASK-059 skill.ex
- **Dedup**: new

When a migration adds a unique index, the schema changeset declares unique_constraint with the same fields and index name, and a test asserts the duplicate message. List functions preload the association the LiveView reads (list_profile, list_goal_skills preload :skill), so the web layer never calls get_skill! per row.

## CANDIDATE: Scope lookups by learner and parse client params without bang calls
- **Scope-Agents**: implementer, security-reviewer, code-reviewer
- **Scope-Globs**: lib/switchback/**, lib/switchback_web/live/**
- **Confidence**: 78
- **Evidence**: TASK-004 / TASK-009 (get_skill!/get_by_name unscoped), TASK-014 (get_skill! and unsafe ids from the client), TASK-022 (get_learner bare id), TASK-006 area parse_minutes(nil) in path_live (two reviewers), TASK-033 / TASK-031 follow-ups
- **Dedup**: new

New public accessors take a %Scope{} first. Client-supplied ids and numbers go through Integer.parse and non-bang lookups with a handled error branch; parse helpers accept nil. Rationale: ids and values from phx-value attributes are untrusted.

## CANDIDATE: Add phx-disable-with to submit and one-shot buttons
- **Scope-Agents**: implementer, frontend-reviewer
- **Scope-Globs**: lib/switchback_web/**
- **Confidence**: 70
- **Evidence**: TASK-022 (custom-submit, search, budget forms), TASK-027 ("Done for today" inserts two session rows), TASK-059 (attribute-only tests flagged as padding)
- **Dedup**: new

Every form submit and any button that creates a record carries phx-disable-with, preferably once in the shared button component, and the context write is idempotent for the same skill and day. Test the double-submit outcome (one row), not the attribute.

## CANDIDATE: Delete dead code in the task that orphans it
- **Scope-Agents**: implementer, code-reviewer
- **Scope-Globs**: lib/**
- **Confidence**: 80
- **Evidence**: TASK-022 (gap_path/1), TASK-032 (have_need_chart, cell, cell_class used only by tests), TASK-052 (distance_meter/1)
- **Dedup**: new

When a change replaces a helper or component, grep for remaining callers and delete the old function, its attrs, its tests and stale "later task" notes in the same task. Do not keep code that only its own tests call.

## CANDIDATE: Red-run evidence must name the failing case
- **Scope-Agents**: implementer, qa-reviewer
- **Scope-Globs**: scripts/red-run.sh, nazgul/**
- **Confidence**: 65
- **Evidence**: TASK-001..004, TASK-024..028, TASK-034..038, TASK-051..056, TASK-058..059 (reviewers noted file-level or case-less evidence in six groups)
- **Dedup**: new

Red-run evidence must quote the failing test case lines (FAIL names), run from the pre-change tree with the pinned mix, not only a file-level failure. Rationale: file-level evidence cannot show the test fails for the intended reason.
