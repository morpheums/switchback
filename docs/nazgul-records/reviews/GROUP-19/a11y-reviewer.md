---
verdict: APPROVE
confidence: 80
review_token: 6028484b3acb0d83
---
No confirmed WCAG 2.2 AA failure at >=80. Passing: TASK-126 next-stop line and distance badge (state by word and bars, contrast est. 5.3-9:1); TASK-131 link name/behaviour; TASK-129 dialog semantics, masked token, status announcements; TASK-125 failure path (role=alert).
MEDIUM (conf 60, TASK-129/131): layouts.ex:499 dialog close always focuses #account, not the opener (known follow-up). Fix: store document.activeElement before showModal() at layouts.ex:496, restore on close with account fallback.
LOW (conf 55, TASK-125/129): layouts.ex ~437 copyReply sets button.disabled while focused, dropping focus. Fix: aria-disabled and ignore clicks.
LOW (conf 50, dev-only): dev_support/switchback_web/live/demo_live.ex:477-512 display:contents buttons.
Owner-eyes candidates: vscode:// handoff, focus by keyboard in Chrome/Safari, reflow at 390/760px, week-strip ring contrast (outside diff), "saves 0 h" wording.
