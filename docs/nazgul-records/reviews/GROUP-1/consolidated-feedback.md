# GROUP-1 consolidated feedback (TASK-001..004)

Verdict: CHANGES_REQUESTED. Board: architect APPROVE, code APPROVE, qa APPROVE, db APPROVE, frontend APPROVE, security CHANGES_REQUESTED. One blocking finding.

## Blocking (owner: TASK-002, with TASK-003 caller change)
- AUTO-FIX. lib/switchback/skills/skill.ex cast list: remove :learner_id, :kit_id, :added_by_us (and :parent_id) from Skill.changeset/2 cast. Keep user-supplied fields only (name, kind, base_hours, category, slug). Add a seed-only path (seed_changeset/2 using put_change, or set fields on the struct before casting) and switch lib/switchback/skills/seed.ex (TASK-003) to it. Update tests/schemas_test.exs accordingly. Adversarial cross-check CONFIRMED (70); not downgraded.

## Non-blocking, cheap, worth doing in the same pass (AUTO-FIX)
- TASK-004 skills.ex escape_like: use String.replace(text, ["\\","%","_"], &("\\" <> &1)); add discriminating search test (skill name containing "_" / "%"). (qa 75, db 55, code 35)
- TASK-002 prerequisite.ex/transfer.ex validate_not_self: skip when either id is nil. (code 85, db 75)
- Tests: compare Prerequisite/Transfer counts to overlay lengths; duplicate-pair tests assert the uniqueness message. (qa 70)
- TASK-002 migration comment: SQLite cannot ALTER ADD FK; correct it to say TASK-009 rebuilds the table. (db 80)

## Concerns for later tasks / docs/owner-todo.md
- get_skill!/1 and get_by_name/1 are not learner-scoped; scope them with %Scope{} in TASK-009 (architect, security, db).
- Templates/overlay re-read per call; embed at compile time like the kit (code 80, db, architect).
- Consider DB CHECK constraints for percent/strength/kind (db 60); unique shared name index (code 55).
- Red-run evidence lacks FAIL case lines; TASK-003 captured via scratch shim (qa 70). Owner-call: decide whether to re-capture.
- stream_data unused so far; Credo Readability.Specs disabled (owner call); worklog D4/D5 Commits fields blank.
- Credo SpecWithStruct concern from db reviewer is false: mix credo --strict reports no issues.
