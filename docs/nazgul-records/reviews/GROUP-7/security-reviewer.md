---
verdict: APPROVE
confidence: 88
review_token: 87a676aba8f79999
---
Security review, GROUP-7. No blocking findings. Key handling, tool scoping, untrusted model output, demo isolation, commit gate and CI pass.

Non-blocking:
1. LOW, TASK-040 lib/switchback_web/live/demo_live.ex:65-73: "Send test" with scripted off and no fault set makes one real 64-token call with the owner's key (dev only). Require scripted mode or a fault, or label it live.
2. LOW, TASK-042 .github/workflows/ci.yml:16-25: actions pinned to major tags, not SHAs.
3. LOW, loop.ex:144-153: keep :api_key out of loop opts in production paths.
