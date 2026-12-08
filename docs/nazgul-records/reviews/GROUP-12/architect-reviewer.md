---
verdict: APPROVE
confidence: 84
review_token: 0ba70f1c7cb80967
---
Round 2. Read paths.ex 40-99 only (not the whole diff). Clear/restore delegate through Paths; one Repo.transact with sync, rollback on any error tuple, broadcast after commit only when version.number > before. No blockers.
Non-blocking: latest_number/1 is read before the transaction (duplicate idempotent :plan_changed possible); duplicates the version store's max-number query (TASK-105).
