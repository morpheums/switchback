---
verdict: APPROVE
confidence: 84
review_token: 1c5700e96b95bf18
---
# Architect review GROUP-4
Pure core verified (no Repo/Req/Application/utc_now in Planning.*, Tiers); web layer has no Repo or changesets; D7 (Schedule.build takes today, forward-only) and D8 (Planning.plan/5, Clock.today only date source, Paths.current derives plan, far-stack only for :language) as decided; scope-first on contexts; PubSub from Paths.
Non-blocking:
- LOW (60) Learners.get_learner/1 takes a bare id (learners.ex:18; paths.ex:51,180,233; path_live.ex:172). Id always from scope; add a scope-first accessor.
- LOW (55) Paths.current_with_version/1 writes (version, waiver prune) on a render path (paths.ex:29-43). Idempotent, documented.
