---
verdict: CHANGES_REQUESTED
confidence: 85
review_token: 1c5700e96b95bf18
---
# Frontend review GROUP-4
Reviewer's sole blocking finding (Add a skill panel never opens, gap_live.ex:403-407) was REJECTED by the review-gate after verification: Phoenix.LiveView.JS toggle_attribute with a 2-tuple {"hidden","hidden"} reaches toggleAttr with val2 undefined, so a present attribute is removed and the panel opens (js.js:534-546). The same pattern is used in goal_live.ex and profile_live.ex. Net frontend position after verification: no blocking findings.
Non-blocking (verified or plausible): schedule chart slot empty (deferred to TASK-030..032); no phx-disable-with on submits (custom-submit, search, budget); custom and budget forms use raw inputs instead of <.input>; pushback alternative discarded in request_move (path_live.ex:185-191); stale `rule` survives a plan_changed (path_live.ex:241); parse_minutes(nil) crash (path_live.ex:121-137); undo ignores result; dead level_names assign and misplaced handle_info; route_rows.ex:317,327 fully-qualified CoreComponents.button; aria-controls to unrendered ids; hooks rewriting tabindex; path steps as plain list not stream.
