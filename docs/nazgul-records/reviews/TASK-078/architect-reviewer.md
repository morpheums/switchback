---
verdict: APPROVE
confidence: 84
review_token: e0541976463b884d
---
Architecture review of TASK-078: APPROVE. Nothing under lib/switchback or lib/switchback_web changed; module direction (test support reads numbers from the mix task) is clean; LiveGate counters/persistent_term are test-harness state, not product state.

1. LOW (conf 80), PASS: the 64-call ceiling is a real hard stop enforced in the Req adapter before the network (allow? needs both run ceiling and per-case budget; coach! clamps max_turns to remaining/0). A runaway case is bounded twice (8 per case, 64 per run). 64 = 8 cases x 8, so with eight cases the ceiling never binds before the budgets; it matters only if cases are added. A second go_live in one test would reset the case budget; the ceiling still bounds.
2. LOW (conf 82), PASS: begin_case is read-then-write, safe only if live cases run serially (async false to be confirmed).
3. LOW (conf 78), CONCERN: verdict!/1 parses free-text counts by regex (fails closed on missing summary); ecto.create/migrate rely on the task running in :test env (mix.exs maps it to :test). Change formatter and regex together.
