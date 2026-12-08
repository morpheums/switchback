---
verdict: CHANGES_REQUESTED
confidence: 82
review_token: 6f5103743c28c983
---
Finding (MEDIUM, confidence 82, REJECT): TASK-002 lib/switchback/skills/skill.ex:537-547, used by TASK-003 seed.ex. Skill.changeset/2 casts :learner_id, :kit_id, :added_by_us (programmatic fields). AGENTS.md Ecto rule and design 5.6/5.9: set on the struct, not cast. Latent: once the custom-skill path / coach tools reuse this changeset, params could choose ownership or pass a custom skill off as shared. Fix: remove :learner_id, :kit_id, :added_by_us, :parent_id from the user-facing cast; add a seed changeset or set fields on the struct; set learner_id from %Scope{} in the later custom-skill function.
CONCERN (60) TASK-004 skills.ex:262-263 get_skill!/1 unscoped. CONCERN (40) TASK-002 Prerequisite/Transfer cast id fields; seed-only, keep off user/tool paths. Passes: no secrets, no API key reads, bound-parameter search, deps scoped correctly.
