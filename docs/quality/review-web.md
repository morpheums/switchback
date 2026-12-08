# Web layer review: `lib/switchback_web/**`

Reviewer: web architect (read-only). Date: 7 Dec 2026. Scope: LiveViews, function components, layouts, plugs, controllers, the MCP endpoint, router and endpoint. Already measured, so not repeated here: `credo --strict` is clean, there are no compile cycles, and the file sizes are known.

The restyle note on each finding refers to TASK-112 to TASK-114. That work rewrites the Goal, Gap, Path and Progress screens: `goal_live`, `gap_live`, `path_live`, `progress_live` and their `*_components`. The Start, Profile, coach, shell and MCP code are not part of it.

## Scores

| # | Area | Score | Justification |
|---|---|---|---|
| 1 | Thin shell | 6 | Every write goes through a scoped context, and no LiveView calls Repo or HTTP directly (DemoLive, which is dev-only, is the one exception).<br>But the LiveViews still build the page view models (`GapLive.load/1`, `PathLive.build_rows/2`), and three component modules run queries or read the clock. |
| 2 | SOLID | 6 | Good extractions: `Undo`, `ActionError`, `PathBudget`, `ProfileEditor`, `CoachPage`, `Mcp.Protocol`. The coach is reached only through the `Coach.run`/`Coach.status` facade.<br>Against that, the skill-search feature is copied three times, the GitHub import is built twice, the LiveViews have 12 to 23 `handle_event` clauses, and attrs are loosely typed. |
| 3 | LiveView practice | 7.5 | Strong async work: `start_async` with a ref filter, `cancel_async`, an `{:exit, _}` clause on every async, streams, `to_form`, deep links through `handle_params`, and events checked against the scope.<br>Against that: GoalLive has no PubSub, so it goes stale after the coach acts; the resume token is signed during render; and constants are assigned at render time. |
| 4 | Component design | 6 | Accessibility is part of the component APIs (describedby, roles, skip links, `aria-checked` switch) and the DOM ids are unique and stable.<br>Against that: the search panel is triplicated, the toast is duplicated in the account menu, 120 lines of generator components are dead, and `:any` attrs and the whole `@streams` map are passed down. |
| 5 | Readability | 7 | Comments are one line and explain why, the moduledocs are clear, naming is consistent, and there are no TODOs or debug leftovers.<br>Against that: date and plural formatting is spread over about 12 places, retry counts are written in by hand, and StartLive has about 320 lines of inline HEEx. |
| 6 | Phoenix 1.8 idioms | 8 | `current_scope` comes from both the plug and `on_mount`. There is one `live_session` with an `on_mount` chain, a sticky coach, `Layouts.app` on every page, `~p` everywhere but one place, custom error views, and the MCP endpoint is a plain controller plus plugs.<br>Minor nits: a redundant `layout: false` 8 times, and CoachLive calls `on_mount` by hand. |

### Mapping to the rubric (`docs/quality/rubric.md`), web slice only

| Rubric category (weight) | Web score | Basis |
|---|---|---|
| 1 Architecture and boundaries (14) | 6.5 | **A1 holds:** a grep finds no `Repo`, `Ecto.Query` or `import Ecto` under `lib/switchback_web`, so all data goes through the contexts.<br>**A2 and A3 leaks:** component modules query and read the clock (W-6); view models sit in LiveViews (W-7); DemoLive calls the HTTP client (W-10). |
| 2 SOLID (10) | 6 | **S2 breaks:** the search feature ×3 (W-5), the import ×2 (W-14), and the retry counts (W-3).<br>**S6 credit:** there are no speculative behaviours or LiveComponents in the web layer. |
| 3 Idioms (12) | 7 | **Good:** assertive heads, `with`, no `String.to_atom` (`goal_live.ex:15`).<br>**I5 catch-all `else`:** `gap_live.ex:110`, `goal_live.ex:133`, `path_live.ex:121`.<br>**I1:** `socket.assigns[:current_scope]` on a key that is always set (`agent_token.ex:19`, `learner_auth.ex:29`).<br>**Other:** `\|\| {:invalid, name}` inside `with` (`start_live.ex:257`), and the turn as a raw map (I3, W-15).<br>Lowered from 7.5 after the chair's challenge. |
| 4 Phoenix and LiveView (12) | 7 | This folds together LiveView practice, component design, the Phoenix 1.8 idioms and P8 (thin shell).<br>**Misses anchor 8, "a page updates when the data changes elsewhere":** GoalLive does not (W-1).<br>**P7:** assigns are passed wholesale (W-16). Forms are not built from changesets (W-17).<br>**P2:** one `live_session` holds both public and private pages. That is justified, because the sticky coach requires it, and every private page declares `require_scope`. |
| 5 Data and Ecto (8) | n/a | There is no Ecto in the web layer. W-17's validation duplicated in the UI touches D1/D2 only indirectly. |
| 6 Errors and resilience (10) | 8 | **Every failure state renders:** `ActionError` (`action_error.ex:8-19`), the `load_error` bar (`plan_components.ex:14-21`), one coach notice per failure row (`coach_components.ex:128-306`), and every `handle_async` has an `{:exit, _}` clause.<br>**Logs carry the error kind only** (`start_live.ex:236-239`).<br>Minor: `{:ok, learner} = Learners.create_learner()` (`start_controller.ex:41`) ends in a 500 if the write fails. |
| 7 Readability (10) | 7 | Same as my area 5. |
| 8 Types and specs (6) | 6.5 | **Specs on the web helpers:** `Params`, `Undo`, `CoachPage`, `ActionError`, `PlanComponents`.<br>**Against:** about 40 `:any` attrs (W-13) and the untyped turn map (W-15). |
| 9 Testing, 10 Tooling | n/a | Owned by the test architect. Coverage gap from this review: only Path has an "updated elsewhere" test (W-1). |

**Blocker caps:** none in the web layer.
- **Scope:** every route is either guarded (`BearerAuth` on the API and MCP, the `nil` clause in `CalendarController`, `require_scope` on the pages) or deliberately public (Start and the error pages).
- **Atoms:** none are made from input.
- **Logs:** no secret is logged.
- **Writes:** no write-path error is swallowed. `StartLive.discard/1` logs a warning, and `CoachLive.store_on/2` shows "Not saved".

**Over-engineering check:** none of my fixes adds a LiveComponent, a stream for a short list, a behaviour with one implementation, or a macro. The one hook I propose (`PageSync`) is marked "later" and needs an explicit `@callback`.

## Strengths worth keeping

- **Router and `live_session`.** `router.ex:54-66` puts every page in one `live_session`, and its `on_mount` chain (scope, coach page, agent token) is what lets the sticky coach work (spec 6.4). Each page adds its own `on_mount {LearnerAuth, :require_scope}` (e.g. `gap_live.ex:38`), which is the right tool when one session holds both public and private pages.
- **Login.** `learner_auth.ex:36-40` renews the session id at log-in to stop session fixation. The previous visit rides in the session, so the LiveView can read it after the plug has written it (`:45-61`).
- **Coach process model, exactly as spec 6.2.**
  - `start_async` runs under `Switchback.TaskSupervisor` (`coach_live.ex:290-303`).
  - Messages from a stale run are dropped by ref (`:114-118`, `:137`).
  - Stop uses `cancel_async` (`:237-244`), and a crash maps to `Error.new(:crashed)` (`:159-160`).
  - StartLive's CV read and GitHub import follow the same pattern (`start_live.ex:101-140`).
- **Cross-cutting concerns live in `attach_hook`, not copied into each LiveView.**
  - `ActionError` clears the inline error on the next event (`action_error.ex:8-15`).
  - `AgentToken` answers with `{:halt, reply, socket}` (`agent_token.ex:12-30`).
  - `CoachPage` announces the page from a `:handle_params` hook over a PubSub topic per transport (`coach_page.ex:65-82`).
- **Params are never trusted.**
  - `Params.parse_id/1` (`params.ex:5-15`) is used for every id.
  - `take_route` indexes routes the server holds rather than accepting a route from the client (`path_live.ex:110-123`).
  - A starter's text must be one of the page's starters (`coach_live.ex:78`).
  - `toggle_day` checks the range `1..7` (`path_live.ex:200`).
  - No `String.to_atom`: `GoalLive` maps `kind` through `@kinds` (`goal_live.ex:15,92`).
- **Pure view-model modules with typed APIs:**
  - `Undo` has a closed `@type action` union (`undo.ex:9-14`);
  - `PathBudget` returns `{:preview | :save | :ignore}` (`path_budget.ex:24-33`);
  - `ProfileEditor`.
- **Deep links through `handle_params` and `push_patch`.** The `?step=` links with their "No step N" state are at `gap_live.ex:73-76` and `path_live.ex:48-53`.
- **Streams are configured with explicit `dom_id`s** for search results, goal skills and the profile families (`profile_live.ex:50-59`, `goal_live.ex:28-30`).
  - Profile rows are re-inserted one at a time with `load(only: ids)` (`profile_live.ex:364-397`).
- **The MCP endpoint is layered:**
  - a pure `Mcp.Protocol` (`mcp/protocol.ex`) holds the revisions and header rules;
  - `Mcp.BodyParser` runs before `Plug.Parsers` and answers a bad body with a JSON-RPC parse error, not a raise (`mcp/body_parser.ex:19-35`);
  - `OriginCheck` (against DNS rebinding) and `BearerAuth` are separate plugs in their own pipeline (`router.ex:20-24`).
- **Hooks are colocated and clean up after themselves** in `destroyed()` (`core_components.ex:152-179`, `layouts.ex:268-311`). JS only comes in as colocated hooks, as spec 6.4 requires.
- **The CV upload uses `allow_upload`** with `accept`, `max_file_size` and `max_entries` (`start_live.ex:51-55`). The file is consumed in memory and never stored.

## Findings (ordered by value for effort)

### W-1 (high): GoalLive never refreshes after the coach or an agent changes the goal

- **Category:** LiveView practice, PubSub.
- **Evidence:**
  - `goal_live.ex:22-49` subscribes to nothing, and the module has no `handle_info`.
  - The Goal page's first starter is "Set my goal from a job ad" (`coach_page.ex:24`), and the coach tool `run("set_goal", …)` exists (`lib/switchback/coach/tools.ex:112`).
  - GapLive, PathLive and ProgressLive all subscribe (`gap_live.ex:43-46`, `path_live.ex:22`, `progress_live.ex:22`).
  - No test in `test/switchback_web/live/goal_live_test.exs` covers this.
- **Why it matters:** after the coach sets or edits the goal, the goal table and the shell's running head stay stale until the page is navigated. LiveView's guide, "PubSub for real-time updates", says every view of shared data subscribes.
- **Enhancement, before the deadline:** the minimum fix, agreed with the domain architect.
  - In `GoalLive.mount`: `if connected?(socket), do: (Paths.subscribe(scope); Walkthrough.subscribe(transport_pid(socket)))`.
  - Add `handle_info({:plan_changed, _}, s)` and `handle_info(:coach_run_ended, s)`, both calling `load/1`.
  - Add one "a change made elsewhere updates the open page" test per data page (Goal, Gap, Progress, Profile). Today only Path has one (`path_live_test.exs:740`).
- **Enhancement, later:** a shared `SwitchbackWeb.PageSync` `on_mount` hook (subscribe, then `attach_hook(:handle_info)`) to replace the four subscribe blocks. It must declare an explicit `@callback reload(Socket.t()) :: Socket.t()` that the pages `@impl`, not an implicit `s.view.reload(s)`. It must also keep each page's own reload. Profile uses `load(socket, reset: true)` (`profile_live.ex:274`), while Gap uses `load/1` (`gap_live.ex:293-294`). (Test architect.)
- **Effort:** S (minimum fix). **Risk:** low.
- **Restyle:** GoalLive is restyled, but do this now: it is a behaviour fix with a test.

### W-2 (low): about 120 lines of dead generator components

- **Category:** readability, dead code (spec 7: "no dead or commented-out code").
- **Evidence:** these components are never used. A grep finds no call outside their own `@doc` examples.
  - `header/1` (`core_components.ex:648-667`)
  - `table/1` (`:669-732`)
  - `list/1` (`:734-757`)
  - `show/2` (`:818-828`)
- **Why it matters:** this is the first file a reviewer opens. Generator leftovers read as unfinished work.
- **Enhancement:** delete them. Keep `hide/2`, which the flash uses.
- **Effort:** S. **Risk:** none. **Restyle:** no.

### W-3 (low): retry counts typed in by hand in the UI

- **Category:** OCP and DRY.
- **Evidence:** `coach_components.ex:53-55` hard-codes `"3 tries"`, `"4 tries"` and `"2 tries"`. These copy `@server_retries 2`, `@rate_limit_retries 3` and `@transient_retries 1` (`lib/switchback/coach/retry.ex:8-17`), and `Retry.label/2` already derives its text from `max_retries/1`.
- **Why it matters:** a change to the policy silently makes the notice wrong. The design keeps the retry rule in one pure place.
- **Enhancement:** `def detail_for(%Error{kind: k}) when k in [:server, :rate_limited, :connection], do: "#{Retry.max_retries(k) + 1} tries"`.
- **Effort:** S. **Risk:** none. **Restyle:** no.

### W-4 (medium): the resume token is rendered on every page and re-signed on every render

- **Category:** security consistency, and a side effect in render.
- **Evidence:**
  - `layouts.ex:321-324`: `url(~p"/resume?token=#{Switchback.Learners.sign_resume_token(assigns.scope, SwitchbackWeb.Endpoint)}")`. That URL is written into `data-url` and an `<input value>` (`:351`, `:366`).
  - It is the same token the API and MCP accept as a bearer (`plugs/bearer_auth.ex:16-17`).
  - Yet `AgentToken` (`agent_token.ex:2-4`) and `AgentConnect` (`agent_connect.ex:10-11`) take care to send that token only on click and never render it.
  - The test "the dialog holds no token before the click" (`agent_connect_test.exs:32-41`) reads the live token out of `#copy-resume-link[data-url]` on the same page (`:13-15`), and refutes it only inside the dialog.
- **Why it matters:**
  - The two halves of one design contradict each other.
  - A domain call and crypto signing run inside a function component on every `Layouts.app` render.
  - `Phoenix.Token` stamps the signing time, so the value changes every time and is diffed out even though `phx-update="ignore"` stops the DOM patch.
  - Phoenix guide, "Function components should be pure": no side effects in render.
- **Enhancement:** add a `"resume_link"` clause to the `AgentToken` hook that replies `%{url: url(~p"/resume?token=…")}`. The `.Account` hook already does the same `pushEvent` round trip for Copy token (`layouts.ex:491-499`). Then drop `resume_url` from `account/1`.
- **Tests that must change with it** (test architect):
  - `coming_back_test.exs:95-118` reads `#copy-resume-link[data-url]` and `#resume-url-field[value]`.
  - `e2e/resume_link_test.exs:18-30` reads `dataset.url`. It runs by hand only, so a break would go unseen, and changing it needs a hand-captured red run.
  - Rewrite both to the `pushEvent` round trip that `agent_connect_test.exs:60` already uses.
  - Flip `agent_connect_test.exs:32-41` to "the page holds no token before a click".
- **Effort:** M. **Risk:** medium (one JS path plus an e2e test that runs by hand only).
- **Restyle:** no (shell).

### W-5 (medium): the skill-search "add" feature is copied three times

- **Category:** DRY, and SRP for the LiveViews.
- **Evidence:**
  - **Markup:** `goal_components.ex:109-157`, `gap_components.ex:130-170` and `profile_components.ex:308-360` share the same `phx-change="search"` form, `search-results` stream list and `add_result` buttons. The input class is pasted inline at `goal_components.ex:130`, while Gap uses `input_class()`.
  - **Handlers:** `"search"` and `"add_result"`, `search/2` (which drops skills already held) and `reset_search/1` appear in `goal_live.ex:114-136,250-256`, `gap_live.ex:79-112,251-255` and `profile_live.ex:97-125,357-362`.
  - **`next_focus/2`** is copied verbatim at `goal_live.ex:240`, `gap_live.ex:257` and `profile_live.ex:336`.
- **Why it matters:** the Phoenix guide says to make reusable UI a function component with `attr`/`slot`. Three copies drift: the empty-state text already differs between them.
- **Enhancement:** a `SwitchbackWeb.SkillSearch` module containing:
  - `<.skill_search id_prefix label empty results searched? results? form>` with an `:after` slot for Gap's custom-skill option;
  - `SkillSearch.assign_results(socket, q, held_ids)` and `SkillSearch.reset(socket)`;
  - `Focus.after_removal(order, id, prefix, fallback)`.

  The LiveViews keep one-line `handle_event` clauses. Keep the existing DOM ids so the tests still pass.
- **Effort:** M. **Risk:** low to medium.
- **Restyle:** yes for Goal and Gap. Build the component during TASK-112/113 and point Profile at it afterwards.

### W-6 (medium): stage marks, "today" and the clock are worked out in component modules

- **Category:** thin shell, SRP and DIP.
- **Evidence:**
  - `Layouts.stage_facts/1` queries the database (`layouts.ex:27-34`). Its own doc says "Queries, so call it from a LiveView, never a component".
  - `SessionComponents.today_for/2` queries `Paths.today` (`session_components.ex:9-14`).
  - Components call `Clock.today()` themselves: `path_components.ex:80,88,250,624`, `goal_components.ex:53`, `profile_components.ex:59`.
  - The same marks pipeline is pasted into five LiveViews: `gap_live.ex:316`, `path_live.ex:295`, `progress_live.ex:127`, `profile_live.ex:372`, `goal_live.ex:266`.
- **Why it matters:**
  - Components that read `Clock.today()` depend on global app-env state. Tests can pin the date through the demo clock (`:clock_offset_days`, used in 10 test files), but that forces `async: false`. Passing `today` in as an attr removes the hidden input.
  - A UI module that holds queries breaks the design's rule that contexts are the only API.
  - Five copies of the same pipeline invite drift.
- **Enhancement:**
  - Add `Paths.stage_facts(scope)` next to `has_path?/1`. Not in `Learners`: `has_path?` calls `Learners.get_goal` (`paths.ex:285-289`), so putting it in `Learners` would create a `Learners`↔`Paths` cycle (domain architect).
  - Add a pure `SwitchbackWeb.Stages.marks(facts, page)`. The marks are navigation, so they stay in the web layer.
  - Add one helper, `PageContext.assign(socket, page)`, that sets `marks`, `today` (one `Clock.today()` per load) and `today_info`.
  - Components take `today` as an attr: `attr :today, Date, required: true`.
- **Effort:** M. **Risk:** low. **Restyle:** yes, fold it in. The restyle rewrites these chapter heads anyway.

### W-7 (medium): page view models are assembled inside LiveViews, and the gap counts are duplicated

- **Category:** thin shell, SRP (spec 7: "No business logic in LiveViews or components").
- **Evidence:**
  - `GapLive.load/1` makes 9 context calls and derives `counts`, `nothing?` and `estimates` (`gap_live.ex:297-346`).
  - `GapLive.counts/1` (`:337-346`) repeats `ApiJSON.gap/1` (`controllers/api_json.ex:17-26`) line for line.
  - `PathLive.build_rows/2` joins plan slots to route rows and move hints (`path_live.ex:341-372`).
  - Each `load/1` runs after every event and every PubSub message.
- **Why it matters:** the logic can only be tested through a LiveView, and two web modules can disagree about the same counts.
- **Enhancement** (agreed with the domain architect; the rule is that pure data shaping lives in the domain, and wording and layout in the web):
  - Move `counts` into the pure core (`Planning.Gap.counts(items)`) and have both GapLive and ApiJSON call it.
  - Move `build_rows` into `Planning.Layout.path_rows(plan, route)`, beside `move_hints/1`. `Paths.path_steps/1` is already a pure filter (`paths.ex:29`).
  - **Joint item with D-6:** a `Paths.load(scope)` snapshot plus pure views. Each `load/1` then becomes one context call followed by `assign`.
- **Effort:** M. **Risk:** low. **Restyle:** yes for Gap and Path; fold it in.

### W-8 (low): date and plural formatting spread across about 12 places

- **Category:** readability, DRY.
- **Evidence:**
  - **Dates:** 13 `Calendar.strftime` calls in 9 files. `"%a %-d %b %Y"` appears in `plan_components.ex:56`, `gap_live.ex:349` and `progress_live.ex:372`.
  - **Plurals:** pluralisers exist at `plan_components.ex:59`, `gap_live.ex:354,574`, `start_controller.ex:68`, `schedule_chart.ex:325` and `profile_components.ex:629`.
- **Enhancement:** a `SwitchbackWeb.Format` module with `date/1`, `short_date/1`, `month_year/1`, `count/2` and `noun/2`, imported in `html_helpers`.
- **Effort:** S–M. **Risk:** low (watch tests that assert on text).
- **Restyle:** partly; best done in the same pass.

### W-9 (low): StartLive depends on StartController

- **Category:** DIP, direction of coupling.
- **Evidence:** `start_live.ex:13,158,188,422` call `StartController.cv_token/1` and `StartController.skills/1`.
- **Why it matters:** a LiveView calling into a controller reverses the usual layering, and the hand-off token's signing and verifying sit in a controller.
- **Enhancement:** a `SwitchbackWeb.Handoff` module with `sign/1` and `verify/1` (salt and `max_age` inside), plus `Format.count/2` from W-8.
- **Effort:** S. **Risk:** low. **Restyle:** no.

### W-10 (low): small domain leaks

- **Category:** thin shell.
- **Evidence:**
  - Whole lists are fetched to find one row:
    - `profile_live.ex:351-355` loads the whole profile to find one row; `held?` and `search` run it twice per event;
    - `goal_live.ex:162-163` and `gap_live.ex:176-177` do `Enum.find(Learners.list_goal_skills(scope), …)`.
  - `start_live.ex:148` counts CV skills by listing the profile.
  - Time and HTTP reached around their modules:
    - `calendar_controller.ex:14` rebuilds "now" from `Clock.offset()`;
    - `demo_live.ex:89` calls the HTTP client `Anthropic.messages/2` directly (dev only).
- **Enhancement:**
  - Make the private `Learners.fetch_profile_skill/2` (`learners.ex:615-620`) public, and add `fetch_goal_skill/2` with the same `{:ok, row} | {:error, :not_found}` return (domain D-24).
  - Have `Coach.run` report the number of skills added.
  - Add `Clock.now/0` (domain D-22) and `Coach.ping/1`.
  - Dropped after review: the "ignored `confirm_all` result" item. That function returns a count and raises on failure (`learners.ex:277-285`), so it has no error to handle.
- **Effort:** S each. **Risk:** low.
- **Restyle:** the Goal and Gap items fold in.

### W-11 (low): LiveView idiom nits

- **Evidence:**
  - `{:ok, socket, layout: false}` appears in all 8 LiveViews (e.g. `gap_live.ex:69`). Phoenix 1.8 LiveViews have no layout unless one is configured, so this is redundant.
  - `coach_live.ex:23` calls `LearnerAuth.on_mount(:mount_scope, …)` by hand. Declaring `on_mount {LearnerAuth, :mount_scope}` in the module also runs for a nested, sticky mount (check this with a test).
  - `learner_auth.ex:30` uses `redirect(socket, to: "/")` where it should use `~p"/"`.
  - Constant module attributes are assigned inside `render/1` (`start_live.ex:444`, `gap_live.ex:365`, `profile_live.ex:418-421`). This defeats change tracking: those keys count as changed on every render. Assign them once in `mount`, or read the attribute directly in the template.
  - Missing `:key` on the long dynamic lists that re-render on every event: the route rows and the step groups on Path and Gap. LiveView 1.1+ uses keyed comprehensions to diff these more cheaply. The other `:for` comprehensions are static or tiny; leave them, as the chair advised.
- **Effort:** S. **Risk:** low. **Restyle:** the `:key` and render-time assign items fold in.

### W-12 (low): the step pin-and-patch handler is written three times

- **Evidence:** `gap_live.ex:114-124`, `path_live.ex:76-86` and `progress_live.ex:52-62`. ProgressLive also rebuilds `numbers` twice (`:46`, `:53`).
- **Enhancement:** `Params.pin_target(base_path, id, pinned, numbers) :: {:patch, path} | :ignore`, and assign `numbers` in `load` as PathLive already does.
- **Effort:** S. **Risk:** low. **Restyle:** yes.

### W-13 (low): loose and wide component attrs

- **Category:** ISP.
- **Evidence:**
  - About 40 `attr …, :any` where the type is known. Forms should be `Phoenix.HTML.Form`, streams `Phoenix.LiveView.LiveStream`, the goal `Switchback.Learners.Goal`, the plan `Switchback.Planning.Plan`, and `action_error` `:string`. Examples: `path_components.ex:23-30`, `goal_components.ex:75-82`.
  - `skills_table` receives the whole `@streams` map (`profile_components.ex:425`, `profile_live.ex:492`).
  - `schedule_card` takes 12 attrs (`path_components.ex:168-179`).
- **Why it matters:** `attr` types are checked at compile time, so precise types catch call-site mistakes. A component that receives every stream depends on more than it uses.
- **Enhancement:**
  - Use struct and `Phoenix.HTML.Form` types.
  - Pass the streams the component needs by name.
  - Group the budget drawer's five attrs into a single `budget` map built by `PathBudget`.
- **Effort:** S–M. **Risk:** low. **Restyle:** yes for Path and Goal.

### W-14 (medium): the GitHub import's async run is built twice

- **Category:** DRY, SRP.
- **Evidence:**
  - `start_live.ex:122-140`: the `handle_info` progress clauses.
  - `start_live.ex:180-234`: four `handle_async` clauses.
  - `start_live.ex:256-304`: start, the ref and the notifier.
  - `profile_import.ex:76-110`: start, the notifier, finished, failed and stopped.
  - Both build the same ref-tagged notifier closure and map `Intake.failure_message/2` the same way.
- **Why it matters:** fixes to the import flow (rate limit, partial failure) have to be made twice. StartLive is the largest file in the slice at 770 lines.
- **Enhancement:**
  - A `SwitchbackWeb.ImportRun` module with `start(socket, key, scope, name)`, `progress(run, msg)` and `outcome(result, name) :: {:ok, summary} | {:error, message, field?}`.
  - StartLive and ProfileLive keep their callbacks but delegate to it.
  - Optionally move the CV section's markup into a `StartComponents` module.
- **Effort:** M. **Risk:** medium (the Start flow, which the demo video uses). **Restyle:** no.

### W-15 (low): a coach turn is an untyped 13-key map built in the LiveView

- **Evidence:** the turn is built at `coach_live.ex:257-271`, updated at `:140-147` and `:315`, and failed at `:350-351`.
- **Why it matters:** a typo in a key fails at runtime, and the turn's lifecycle can only be tested through a LiveView. Spec 7 asks for structs with `@enforce_keys`.
- **Enhancement:** a `SwitchbackWeb.CoachTurn` struct with pure `new/3`, `settle/1`, `add_line/2`, `finish/2` and `fail/3`. This shrinks CoachLive by about 60 lines.
- **Effort:** M. **Risk:** low to medium. **Restyle:** no.

### W-16 (low, S; ranks right after W-3): assigns passed wholesale to helpers in a template

- **Category:** rubric P7 (a 3-anchor marker in category 4).
- **Evidence:** in `progress_live.ex`:
  - `{lede(assigns)}` at `:231`;
  - `since_banner?(assigns)` and `show_banner?(assigns)` at `:290`, `:294` and `:314`;
  - `next_row(@rows)`, computed three times at `:328-335`.
- **Why it matters:** LiveView docs, "Assigns and HEEx templates: pitfalls". An expression that receives `assigns` loses change tracking and is re-evaluated and re-sent on every change.
- **Enhancement:** compute `lede`, `since_banner?`, `show_banner?` and `next` in `load_plan/5` as assigns, or pass explicit args (`lede(@rows, @session, @behind, @plan)`).
- **Effort:** S. **Risk:** low. **Restyle:** yes, Progress; fold it in.

### W-17 (medium, M; ranks right after W-7): forms are built from raw params, and validation is duplicated in the UI

- **Category:** rubric P4/D1-D2, AGENTS.md form rules, spec 7 ("Changesets for all validation").
- **Evidence:**
  - `PathBudget` hard-codes the range `10..240` and its message (`path_budget.ex:5,55`), copying `validate_number(:minutes_per_day, …10…240)` (`learners/learner.ex:35`).
  - `GoalLive` checks for an empty title by hand (`goal_live.ex:95-101`), copying `validate_required([:kind, :title])` (`learners/goal.ex:30`).
  - `GapLive` turns changeset errors back into its own messages by hand (`gap_live.ex:270-290`).
  - All three forms use `to_form(params, …)`, not `to_form(changeset)`.
- **Why it matters:** AGENTS.md says "the UI should always be driven by a `to_form/2` … derived from a changeset". With two copies of the rule, the UI and the database can disagree.
- **Enhancement:**
  - None of these exists yet (a grep finds no `def change_` in `learners.ex` or `skills.ex`). Add three context functions over the schema changesets that already exist:
    - `Learners.change_time_budget(scope, attrs)` over `Learner.budget_changeset/2` (`learner.ex:31`);
    - `Learners.change_goal(scope, attrs)` over `Goal.changeset/2` (`goal.ex:27`);
    - `Skills.change_custom_skill(scope, attrs)` over `Skill.custom_changeset/3` (`skill.ex:53`).

    Each returns the plain changeset. The LiveView calls `to_form(changeset, action: :validate)`, as Phoenix 1.8's generated LiveViews do, so the same function also serves the save path (agreed with the domain architect).
  - The LiveViews assign `to_form(changeset)`.
  - Custom wording moves into the changeset (`message:` options), and `translate_error/1` renders it.
- **Effort:** M. **Risk:** low to medium (tests that assert the error text).
- **Restyle:** yes, Goal, Gap and Path; fold it in.

**Count by severity:** high 1 (W-1); medium 6 (W-4, W-5, W-6, W-7, W-14, W-17); low 10 (W-2, W-3, W-8, W-9, W-10, W-11, W-12, W-13, W-15, W-16).

**Not a finding.** The pages load synchronously in `mount`, with no `assign_async`. On local SQLite these are millisecond reads, so `assign_async` would add loading states for no user-visible gain. Spec 7 asks for async assigns only for slow loads, and those (the coach, the GitHub import and the CV read) already use `start_async`.

### Plan mapping, for the joint sign-off

- **Before the deadline:**
  - W-1, S. The minimum GoalLive fix, with T-15 as its red run.
  - W-2, S.
  - W-3, S.
  - W-4, M, including the test rewrites.
  - W-11, S. Everything except `:key`.
- **Fold into the restyle:**
  - W-5, M. Goal and Gap; Profile later.
  - W-6, M.
  - W-7, M. `Gap.counts` and `Layout.path_rows`; the `Paths.load` snapshot follows domain D-6.
  - W-8, S–M.
  - W-10, S. The Goal and Gap parts.
  - W-11's `:key`, S.
  - W-12, S.
  - W-13, S–M. Path and Goal.
  - W-16, S.
  - W-17, M.
- **Later:**
  - W-9, S.
  - W-10, S. The rest.
  - W-14, M.
  - W-15, M.
  - The `PageSync` hook, M.
  - W-13, S–M. Outside the restyled screens.

## The 5 refactors with the most leverage (about 1.5 days)

1. **W-1, GoalLive subscribes and reloads (S, about 1 h with tests).** This fixes a real bug a reviewer can see: the Goal page goes stale after "Set my goal from a job ad". Add "a change made elsewhere updates the open page" tests for Goal, Gap, Progress and Profile. The shared `PageSync` hook is "later".
2. **W-5, the `SkillSearch` component and helpers (M, about 3 h, inside TASK-112/113).** This is the most visible duplication in the slice: three LiveViews and three component modules.
3. **W-7 and W-6, view models out of the LiveViews and components (M, about 4 h, folded into the restyle; joint with domain D-6).**
   - `Planning.Gap.counts/1`, shared with ApiJSON;
   - `Planning.Layout.path_rows/2`;
   - `Paths.stage_facts/1` plus `SwitchbackWeb.Stages`;
   - `PageContext.assign/2` for marks, `today` and `today_info`;
   - components take `today` as an attr.

   This turns "thin shell" from a claim into something visible in the code.
4. **W-4, fetch the resume link on click (M, about 2.5 h including the `coming_back` and e2e test rewrites).** This removes a domain call and signing from render, and makes the token handling consistent, which a security-minded reviewer will check.
5. **A hygiene pack: W-2, W-3, W-16, W-11 and W-8 (S–M, about 2 h).** Delete the dead generator components, take the retry counts from `Retry`, drop the redundant `layout: false`, declare CoachLive's `on_mount`, and add `SwitchbackWeb.Format`. This is cheap and removes the "unfinished" signals a senior reader looks for first.

Fold into the TASK-112 to 114 restyle: W-5, W-6, W-7, W-17 (changeset-driven forms on Goal, Gap and Path), W-12, W-13 and W-16.

Leave until after the deadline: W-14 (the import is risky to touch before the video), W-15, the `PageSync` hook, and W-13 outside the restyled screens.
