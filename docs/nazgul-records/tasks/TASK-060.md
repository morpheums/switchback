---
status: DONE
---
# TASK-060: Final verification (design 15), README extensions, work log and owner list

## Metadata
- **ID**: TASK-060
- **Group**: 10
- **Status**: (see `status:` in the frontmatter block at the top — that is canonical)
- **Depends on**: TASK-059
- **Delegates to**: none
- **Files modified**: ["README.md", ".worklog/README.md", "docs/owner-todo.md", "docs/agent-decisions.md"]
- **Wave**: 46
- **Traces to**: AC4-AC9; design 9 'Final', 15
- **Created at**: 2026-12-05T14:11:49Z
- **Claimed at**:
- **Implemented at**:
- **Completed at**:
- **Blocked at**:
- **Retry count**: 1/3
- **Base SHA**: a2ce3602a79e8bf5a7838b7284d02c5324426690
- **UI task**: no

## Commits
be7d94b2564d4af7fa1ec5c02620c42f02394135
7a7251b55c2e839c7b1eff919ba411fe17af759c

## Red-Run Evidence

## Merge Evidence

## Description
Walk design 15 and record each item's result in the Implementation Log: `mix precommit` and CI green; failure-row tests listed in README; fresh-checkout run (clone into a folder under `.worktrees/`, run `mix setup` and the tests there, then remove it; nothing outside the project folder); `git log --grep="Decision: Dn"` lists a commit for every logged decision. Fill README's Extensions section and the work log's "Extensions built" row, keeping the log under 200 lines. Run `elixir scripts/scrub_session_logs.exs` and report the count; do not commit scrubbed logs (the owner reads them first). Bring docs/owner-todo.md up to date: live API check, keyed-server coach checks, screen looks, video, making the repo public and submitting (owner actions only).

Follow the Standing rules in nazgul/plan.md (Elixir only, library calls from current docs, one-line comments, scope first, stubbed HTTP, no keys or personal data, commit and work-log rules, owner-todo instead of waiting).

## Acceptance Criteria
- [ ] Design 15 checklist results are recorded, with every agent-checkable item passing
- [ ] README Extensions and the work log row name the five extensions; work log under 200 lines
- [ ] owner-todo lists every remaining owner action and nothing the agent could have done

## Pattern Reference
- design 15
- docs/owner-todo.md (current list)

## File Scope

**Creates**:
- none

**Modifies**:
- README.md
- .worklog/README.md
- docs/owner-todo.md

## Traceability
- **PRD Acceptance Criteria**: AC4-AC9; design 9 'Final', 15
- **TRD Component**: see nazgul/docs/trd.md (Architecture, LLM client, Data, Frontend) for the modules named above
- **ADR Reference**: ADR-001 (derive from the approved design)

## Implementation Log

### Attempt 1
Design 15 walk, at a2ce360 (feature branch tip):
- Learning path matches the reference / other pages follow 5.10: owner item (browser look, listed in owner-todo); screens smoke test passes.
- `mix precommit`: exit 0, Credo "found no issues", 797 passed (16 doctests, 18 properties, 763 tests). CI: latest run on the branch, 47605972281 on a2ce360, success (the prior run on rework 1 failed and was fixed by rework 2).
- Failure rows: README lists all 14 rows with test names; file:line table is in TASK-059's manifest ("Design 5.7 failure rows"), all passing in the 797.
- Fresh clone (.worktrees/fresh-check, feature branch a2ce360, ANTHROPIC_API_KEY unset): `mix setup` exit 0, `mix test --exit-status 1` 797 passed, no failures. Folder deleted.
- Decision trailers: D1..D12 each have a commit with `Decision: Dn` as the last line (D12 has 7). None missing.
- Keyed-server five capabilities and coach behaviour, no-key/wrong-key by hand, fault switch by hand, browser close/reopen, smoke command against the real API, video: owner items (owner-todo).
- Scrub: `elixir scripts/scrub_session_logs.exs` scrubbed 129 transcripts, "No sensitive pattern remains", exit 0. Not committed. The by-hand repo search for home path/email/key patterns is an owner item.
- Public repo and submission: owner items.
Extensions built: distance badge, path history with diff, .ics export, JSON API, coach metrics in LiveDashboard (dev only). Not built: goal from a repository, focus timer, streaming replies. README and work log row filled; work log 182 lines.
Owner list regrouped (docs/owner-todo.md). Commit be7d94b.

## Review Results

### Attempt 1
