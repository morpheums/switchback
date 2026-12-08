---
verdict: CHANGES_REQUESTED
confidence: 85
review_token: 881dc48a48f400f1
---
Frontend review GROUP-3 round 3. Blocking: ProfileLive first_invalid pushes sb:focus to #levels-<id>, which is a div role=radiogroup without tabindex, so focus does not move (profile_live.ex:540). Add tabindex=-1 or target the checked radio, and test that the target is focusable. Non-blocking: Start CV card drops {:retrying,...} progress and uses generic failure copy; hard-coded oklch shadow and text-[13.5px]/[15px] in core_components and coach_live; coach panel run states not in this diff; GitHub button says Reading... though it only posts. (The reviewer also reported four skipped tests in start_live_test.exs; the file holds no skip tags, so that point is not carried.)
