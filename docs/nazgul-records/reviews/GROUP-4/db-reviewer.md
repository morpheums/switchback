---
verdict: APPROVE
confidence: 82
review_token: 1c5700e96b95bf18
---
# DB review GROUP-4
Migration reversible and SQLite-safe (DEFAULT '[]'); order_waivers never cast; scoping, unique indexes and snapshot embeds verified; pure modules make no Repo calls.
Non-blocking: Skills.get_skill!/1 unscoped public API (skills.ex:13, MEDIUM 70); Repo calls in loops in goal/prerequisite writes (learners.ex:154-159,266-308; skills.ex:104, MEDIUM 75); Skills.graph loads whole tables (skills.ex:49-52); unbounded versions/1 per visit (paths.ex:162-168); deferred read-then-write in store_version, consider mode: :immediate (paths.ex:144-154); template skills silently dropped (learners.ex:154); level_at_add written never read; read-path writes in current_with_version.
