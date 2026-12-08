# ADR-001: Derive all documents and the plan from the approved design

Status: accepted (by owner direction in `CLAUDE.md`)

## Context
The product, stack, architecture and look were approved before the build (design 0, 4, 5.10). The owner is away and the build runs unattended under Nazgul.

## Decision
The design is the objective. Nazgul documents and tasks cite design sections and never re-decide stack, architecture or look. The design's own decision table (design 4) is the decision record for D1 to D10; the hackathon work log (`.worklog/README.md`) stays the only decision log judges read, and Nazgul records do not replace it.

## Alternatives rejected
- Independent PRD/TRD/ADR set: could contradict the design and waste a short schedule.
- Re-opening stack or look: forbidden by `CLAUDE.md`.

## Consequences
Gaps in the design are reported or resolved by the simpler option, with a work log entry if it matters (`CLAUDE.md`, "Working unattended"). New real decisions get ADR-002 onward and a `Decision: Dn` trailer.
