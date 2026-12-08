---
verdict: APPROVE
confidence: 86
review_token: d1953248afb7f5dc
---
TASK-084 frontend review. PASS group-data-no-years/skills and no-last-used/skills variants resolve (group/skills + data attrs on the table, profile_live.ex:815-817; no app.css change needed). PASS layout per DESIGN.md 3.16 (24%/18%/auto/w-18/w-26/48px). PASS no id clash (years-cell-/last-used-cell- once; years-<id> is detail input). PASS dash/1 with attr, nil/0 handling. CONCERN LOW (35) profile_live.ex:826-827: display:none on <col> verified only in Chromium; Firefox/WebKit unchecked; fallback visibility:collapse. LOW doc drift: docs/agent-decisions.md:728 still describes old width-0 fold. Out-of-scope candidate: none.
