---
verdict: APPROVE
confidence: 72
review_token: 23b9af38300ae1f3
---
No blocking findings; nothing reaches the 80-confidence bar for REJECT.

Non-blocking concerns:
1. Coach narrow-screen toggle lost its only test (removed from layouts_test.exs: button#coach-toggle[aria-controls=coach], #frame[phx-hook]). No test now references #coach-toggle (start_live_test.exs:89 only refutes it on Start). aria-controls (lib/switchback_web/components/layouts.ex:198-200) is an a11y attribute. Fix: restore one assertion for role and aria-controls="coach". MEDIUM, confidence 65.
2. Per-page h1 checks removed with no replacement (goal_live, gap_live, path_live, progress_live, profile_live, start_live, and the deleted screens_smoke_test). Only error_html_test.exs:28 asserts an h1. Fix: one table-driven test over the routes asserting exactly one h1. MEDIUM, confidence 60.
3. Unused import test/support/import_helpers.ex:4 (`only: [get: 2]`, never called). LOW, confidence 75. Cosmetic: `mix compile --force` emits no warning.
4. Level-radio 24 px target test removed (label.size-6 class check); the class check was right to drop, but nothing records the target-size behaviour as out of scope. LOW, confidence 50.
5. Kind fallback glyphs: the notes overclaim; skill_icon_test.exs:93 asserts only the framework glyph. Acceptable under rule 13. Note only.
6. CV-never-stored test depends on Plug internals (Plug.Upload.Path ETS, partition lookup at deps/plug/lib/plug/upload.ex:207). Out of domain; noted.

Checks passed: no render_async without an explicit timeout (start, import, coach use @await 2_000). Coach 5.7 states still covered in coach_live_test.exs (rows 2-8, 10-12 incl. the new row 6 and the cut-off turn); the "notice rows drawn alone" component test was removed but every copy string is reached by a LiveView test. Disabled states with reasons kept (coach input aria-describedby :197/:292, start-cv-choose aria-describedby start_live_test:184, start-cv-read and remove disabled during a run :318-319). Focus pushes kept or tightened (goal_live_test:173, 388, 392; gap_live_test:330, 350; profile_live_test:431-439). a11y roles kept (aria-current layouts_test:42, goal_live_test:46-48, profile_live_test:280; aria-invalid/aria-describedby; role=alert/status). New assertions select by id; text-regex assertions are on [data-level], [data-dates], year. Removed class-based tests are rule-13 removals; daisyUI absence stays in design_system_test. #flash-info, #path-action-error and Req.Test.transport_error/2 verified to exist.
