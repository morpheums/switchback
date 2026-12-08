# GROUP-7 round 1: consolidated feedback

Blocking, verified in the files. Fix only these; run mix precommit.

## TASK-038 (coach panel)
1. coach_components.ex:34,50: :spend_limit maps to :unreachable with detail "2 tries" ("The API did not answer after 2 tries"), but Retry.decide stops spend limit at once (design 5.7 row 4). Add a :spend_limit row with its own bold line ("The spend limit was reached.") plus unchanged(done); drop it from row_for's :unreachable list and from detail_for. Add one LiveView behaviour test for it.
2. coach_live.ex:47-54 and coach_components.ex:376-392: reply buttons stay on older turns (chosen nil) and "reply" marks the newest turn as chosen. Render replies only when @turn.current, and send phx-value-turn so handle_event("reply") answers only the turn that offered it. Add a test: type a message instead of clicking a reply, then confirm the old turn's buttons are gone.
3. coach_live_test.exs:334 is the loop-cap row: rename to "failure row 10: the step cap lists what was done".
4. coach_live_test.exs: pass an explicit timeout to every render_async call (module attribute @await 2_000, one-line comment). This also resolves the known flaky "failure row 9".
5. coach_live_test.exs:364-412 (plan rule 13): delete "the danger colour is only on the key and crash icons" (CSS class grep). Reduce "every row has its words, icon and action" to rows with no LiveView test (retrying, timeout, unfinished, too_long, stopped), asserting by element id, not icon classes; move :github and :cv to the import task.

## TASK-034 (Coach.Error / Retry)
6. retry_test.exs:73-80 "every kind gets a decision" cannot fail: delete it. Replace Enum.random([:bogus]) in the new/2 test with :bogus (or delete the test).

## TASK-037 (Coach.Loop)
7. loop_test.exs:184 `assert history == [...]` cannot fail (immutable local). Delete it, or call Loop.run again with the same history and assert the request messages are only the earlier message plus the new one.

## Not blocking, worth later tasks
Retry-label basis differs by kind and budgets duplicated in the web layer (coach_live.ex:189-191); demo page: layout: false and nested <main id="main"> (demo_live.ex), Send test uses the real key when scripted off and no fault; clock-offset demo control absent (5.7); record_progress tool always errors; deadline overshoot via retry sleeps; Coach.Tools calls Repo.transaction directly; Skills.search ignores learner's custom skills; slug cast vs put_change; empty COACH_MODEL sent as model; set_fault(nil) returns false; :unfinished copy says "Nothing was run" despite ticks; Send silent without learner; loop_test deadline assertion weakened (pin == ["search_skills"], 1 request); Agent.start_link -> start_supervised!; commit gate silent on success; owner-todo overclaims demo test; red-run entries name no case (coordinator, rule 14).
