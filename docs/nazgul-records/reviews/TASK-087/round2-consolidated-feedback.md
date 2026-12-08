# TASK-087 consolidated feedback (CHANGES_REQUESTED)
Adversarial cross-check skipped: the required change is a coordinator decision, not a borderline reviewer call.

## Required (blocking)
1. coach_live.ex: remove levels_pending (mount assign, starter clear, check_levels set). Typed message and reply button pass replied: true; divider starters and the levels-check starter do not. Keep Loop.run default false. [architect 90, qa 92]
2. test/support/live_case.ex coach!: Keyword.put_new(opts, :replied, true). Rerun live L4/L7. [qa 85]
3. coach_live_test.exs ~792-813: remove typed-"Hi" test. Tests: starter's own run does not confirm; typed reply confirms as :answer. [qa 95]
4. Docs: .worklog/README.md D18 and docs/agent-decisions.md TASK-087 + Round 2 line: any typed message counts as a reply, model can confirm on an unrelated message, server proves only that a person spoke in that run; why the narrower gate was dropped (spec 131/203, live L4); how to reverse. [qa 90, code 90, security 85]
5. Red-run evidence: per-test captured-by entries for remaining new tests. [qa 75]

## Non-blocking
- coach_components.ex:134-144 :for over List.wrap with fixed id (code 70, frontend 60, qa 50).
- tools_test.exs:113 refute Map.has_key? restates rename (qa 55).
- interview_test run/4: Keyword.merge instead of ++ (code 60).
- Process: Decision: D18 trailer must be LAST, after Co-Authored-By, in the next commit.

# Round 2 (CHANGES_REQUESTED)
Verdicts: architect APPROVE 91, security APPROVE 90, db APPROVE 92, frontend APPROVE 88, code APPROVE 80, qa CHANGES_REQUESTED 80.
Blocking: qa HIGH 80 red-run evidence not attributed per case by red-run.sh (adversarial refute 72 < 80, stays blocking; runner re-captured in round 2 and still named no case, so possibly unfixable mechanically; coordinator may accept the hand captures).
Non-blocking: code MEDIUM 75 docs cite "live L4 failed" as reason to drop narrow gate but L4 uses coach! (harness miss), not CoachLive; LOW 85 agent-decisions ~1122 "TASK-087 narrows this" contradicts ~1195; LOW 70 reverse path vague; frontend LOW 60 read_overview description (tools.ex:38) should name open_sessions_*; qa LOW: literal value in open-totals test (55), reply-button confirm untested (55), acceptance criterion for typed-Hi not amended (75), live L4/L7 rerun not recorded in manifest (60).
