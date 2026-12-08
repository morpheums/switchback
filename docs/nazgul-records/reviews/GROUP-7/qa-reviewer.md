---
verdict: APPROVE
confidence: 90
review_token: 87a676aba8f79999
---
# QA review GROUP-7 round 3
Round-2 blocker resolved. coach_history_test.exs drives the real seam: sticky CoachLive, three turns, Req.Test stubs. Turn 2 does a tool_use round trip then three 529s; turn 3's request is asserted to equal exactly [user "First", assistant, user "Third"] plus refutes of tool_use/tool_result.
Can it fail? Yes (read from code): history is assigned only at coach_live.ex:104 in the success branch. If the failed turn's messages were kept, turn 3's request would also carry user "Second", the tool_use assistant message and the tool_result, so the 3-element list pattern would not match and the refutes would trip. The implementer's mutation check (red when failed turn kept) is consistent with this.
Weak test deleted and its helper removed; row 12 now has one test that guards the behaviour. The unknown-kind test still guards the runtime clause.
Non-blocking: the stub script depends on the retry count (three 529s match the current attempt budget), so a change to retries needs the nil steps adjusted; "rows no LiveView test reaches" describe name, row-4 title and the F7-F14 carry-forwards remain.
Pre-check note: the first full-suite run showed 16 "Database busy" SQLite failures (run overlapped with other work); a clean re-run passed 663/663.
