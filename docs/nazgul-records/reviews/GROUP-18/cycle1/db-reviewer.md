---
verdict: APPROVE
confidence: 85
review_token: 2719563adb83217f
---
Scope: coach_on migration, learner.ex, learners.ex, paths.ex, study_days.ex, layout.ex, gap.ex, skills.ex, seed.ex, template_rank.ex, rubric.ex, level_rubric.json, skill_overlay.json, seed_test.exs, skills_test.exs.

PASS
- Migration 20261207152844_add_coach_on_to_learners.exs: change/0, `add :coach_on, :boolean, null: false, default: true`; valid single-statement ADD COLUMN on SQLite, reversible, sorts last, no backfill mixed in.
- Schema matches; coach_on not cast in Learner.changeset/2; set_coach_on/2 writes with Ecto.Changeset.change/2.
- set_coach_on/2, revert_profile_skill/2, change_goal_skill/1 keyed on scope learner id or an existing scoped row.
- replace_goal/write_goal moved to Repo.transact/2; rollback surfaces as {:error, reason}; no network call inside a transaction.
- apply_restore, store_version, store_if_changed use Repo.transact with mode: :immediate; error paths return tuples. compare_and_store no longer raises.
- Seed idempotent (get_by upserts); acyclicity test at seed_test.exs:52-64; unresolved_template_skills() == [] asserted.
- Overlay additions respect unique_index(:prerequisites, [:skill_id, :requires_id]); new edges are `recommended`; graph acyclic; level_rubric min_years monotonic and Rubric.level_for_years/1 safe.
- Known item 2 from the data side: title lives in goals and is not in PlanVersion.comparable/1, so a rename persists and creates no version; only the broadcast is missing. Not a blocker.

Non-blocking
- learners.ex resolve_rows/3: skill_visible?/2 does one Repo.exists? per goal row (N+1); predates this group (65).
- Paths.load/2 and current_with_version/2 can write a plan version on a Progress read; load/2 now does it on every mount (60).
- Paths.prune_waivers/3 rescues Exqlite.Error and only logs (55).
- Seed.run!/2 ignores the Repo.transact return and returns a hard-coded {:ok, :done} (50).
- Skills.stack_groups/1 decodes the overlay JSON on every call (45).
- skills_test.exs hard-codes map_size == 111 (50).
- set_coach_on/2 uses Repo.get where other writers use refresh_learner/1 (40, style).

No REJECT-grade findings.
