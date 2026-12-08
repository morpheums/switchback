---
verdict: APPROVE
confidence: 80
review_token: 7009639c212ea0be
---
DB review GROUP-5. No blocking findings (all CONCERN). Migrations are change/0, reversible, SQLite-valid; FKs on_delete delete_all; unique index (learner_id, number) with matching unique_constraint; learner scoping on every query; embedded snapshot round trip OK; broadcast after commit; no N+1. Concerns: (MED 65) store_version read-then-write in deferred txn, use mode: :immediate; (MED 70) double click on Done for today inserts two session rows; (LOW 60) previous_visit stored as a date so since-last-visit compares against midnight; (LOW 65) recent_versions/1 loads and decodes every version; (LOW 55) plan rebuilt about 3x per load; (LOW 50) no changesets on SessionLog/PlanVersion; (LOW 40) prune_waivers ignores set_order result.
