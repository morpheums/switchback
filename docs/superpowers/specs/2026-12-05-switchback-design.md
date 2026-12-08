# Switchback: design for the "Go beyond your stack" entry

"Switchback" is a working title (a trail that makes a steep climb walkable). Rename before the first commit if wanted.

This document has three readers: the owner, who approves it; the planner (the top model), who writes the task plan from it; and the builder (a cheaper model), who executes that plan without this conversation.

## 0. Two approvals, in this order

1. **Done (5 Dec): the look is approved.** After three rounds of rendered proposals the owner chose "B, connected" (section 5.10) and said to move forward. Two independent reviews of this design (a builder's read and a judge-style Elixir review) are folded in below.
2. **Open: the go-ahead for the repo.** It needs the owner's answers in section 16, because the commit author cannot be changed after the first commit. Until then nothing is installed, pushed or committed.

## 1. Context

- Proxify hackathon "Go beyond your stack": build a service that takes a developer's current skills and a goal, and returns a personal learning path they can work through step by step. Solo, built with coding agents, in an assigned unfamiliar stack. 332 people registered.
- Assigned tier: **Far** (Rust or Elixir). Home stack: C# (.NET). Corrected 8 Dec: this line first said TypeScript; the tier is the same.
- Deadline: Wed 9 Dec 2026 09:00 CET. Practical cut-off: **Tue 8 Dec, evening**.
- The owner wants to place as high as possible, with a really good frontend and an intake that is smart and interactive instead of a form.
- Claude Code (subscription) builds everything. The Anthropic API credits are only for the product's own LLM calls.

## 2. What is judged

| Step | What judges check |
|---|---|
| Gate | The video (max 3 min, screen recording) shows all five capabilities working |
| Points | How idiomatic the code is in the stack |
| Points | How well the agent feature works, including when an LLM call fails |
| Tie-break | Number of extensions, each shown in the video |
| Also reviewed | Work log, agent configuration, session logs, git history |

Five capabilities (kit README and track page combined):

| Capability | Must |
|---|---|
| Skill profile | Store users' skills, levels, experience and goal (a role, a project or a new stack) |
| Gap analysis | List the skills missing for the goal, starting from the skill graph; skills can be added or removed |
| Learning path | Show the steps to get there **and how long they take** |
| Progress check | Tell when a step is done, what comes next, and what happens if the path changes |
| Agent feature | **An LLM doing real work in the service**; show how it changes the experience |

Organizers' clarifications: judges score from the video and the code, and nobody runs the app. The README names the environment variables and says what the LLM is for. A missing or failing key must give a clear message, not a crash.

Organizers' three "places you could start", which we build as sharper versions of the core:

1. A tool that tells you what to skip, because you already know it from another language.
2. An agent that argues with you about the order of the steps.
3. A path that fits into the 20 minutes before standup and still works after a day you missed.

## 3. Goals, non-goals, anti-goals

**Goals**

- All five capabilities on screen under the rubric's own names.
- An agent that operates the app through tools and fails gracefully in every mode, each mode covered by a test.
- Code an Elixir expert reads as idiomatic. Small codebase, standard layout.
- Intake that reads GitHub evidence and then asks only what it cannot infer.
- A modern, distinctive frontend designed with the public `impeccable` skill, run through its real process. No stock theme. The owner rejected a first hand-made screen as generic.
- Real data graphics: the skill graph as an interactive map, and charts for the gap, the schedule and progress.
- A person can leave and come back to their own path with no password.
- A few small extensions.

**Non-goals:** accounts and passwords, deployment, private GitHub data, mobile polish, translation.

**Anti-goals**

- The AI as a single point of failure. Every capability must work with the AI off.
- A separate TypeScript frontend (home stack; risks the "different stack" rule; earns nothing on the idiomatic score).
- A secret or personal data in the repo or the logs. History cannot be rewritten, so this must be prevented, not fixed.
- A decision log written at the end.
- Library calls written from memory. Phoenix, LiveView and Req are newer than the builder's training data.
- Scope that leaves a core capability unfinished.

## 4. Approaches considered

| Decision | Options weighed | Picked | Why |
|---|---|---|---|
| Stack | Elixir + Phoenix LiveView; Rust (CLI or axum) | **Elixir + Phoenix LiveView** | Failure handling is native to the runtime, live UI reads well on video, fast build loop, readable from TypeScript. Owner accepted on condition the frontend can be really good; research confirmed it can |
| Interface | LiveView UI; separate TypeScript frontend; CLI | **LiveView UI, own design system** | One codebase in the assigned stack. Design ceiling is HTML and CSS, same as any frontend |
| Agent feature | Text-only explanations; single-call assists; chat coach that calls tools | **Coach that calls tools** | "LLM doing real work". One mechanism covers intake, goal, reorder and replan. Matches the "agent that argues" hint |
| Intake | Form only; GitHub import plus coach interview; OAuth for private repos | **GitHub import plus coach interview** (form remains as fallback) | Owner's requirement. Public API needs no login. OAuth costs time and adds a secret |
| Scope | All three organizer ideas kept thin; coach deep and rest plain; plain five | **All three, kept thin** | Owner's pick. Each idea is a sharper version of a core capability |
| LLM | Claude API; others | **Claude via the Anthropic API** | API credits are available. A verified API reference is at hand |
| LLM client | `req_llm`; own client on Req | **Own client, about 150 lines** | `req_llm` 1.31 could be configured for the current API, but its defaults target older models. Our own client keeps the failure handling visible in our code, which is what judges score |
| Coach process | LiveView `start_async` under a Task.Supervisor; GenServer per conversation | **`start_async`**, no custom process | Elixir docs: use a process only for runtime properties. The conversation need not outlive the page |
| Returning person | Signed cookie plus private resume link; GitHub sign-in; email magic link | **Signed cookie plus resume link** | No password, no secret to store, no mailer. Sign-in with GitHub would add a client secret and time |
| Database | SQLite; Postgres | **SQLite via Ecto** | Nothing to install or run. Caveats in section 12 |

## 5. Product design

### 5.1 The flow

```
┌ Switchback ────────────────────────────────────────────────┬─ Coach ──────── ● AI on ┐
│ Skill profile   Gap analysis   Learning path   Progress    │ I read 23 public repos. │
├────────────────────────────────────────────────────────────┤ Home stack: TypeScript. │
│ Ana · home stack TypeScript (Node.js) · goal: Elixir  FAR  │ Two things I can't see: │
│                                                            │ Kubernetes at work? Is  │
│ Today · 20 min · session 3 of 9 · Docker        [ Done ]   │ your Angular current?   │
│                                                            │                         │
│ 1 ✔ REST API        skipped: you know it                   │ > put Phoenix first     │
│ 2 ▶ Docker          3h   in progress                       │ Phoenix needs Elixir    │
│ 3 ○ Elixir          28h  next   (far from TypeScript)      │ first. I can move       │
│ 4 ○ Phoenix         14h  after Elixir                      │ Docker later instead.   │
│                                              Finish 12 Feb │ ✓ Moved Docker to last  │
└────────────────────────────────────────────────────────────┴─────────────────────────┘
```

1. **Start.** "Where are you starting from?" Give a GitHub username, paste a CV or describe yourself to the coach, or add skills by hand.
2. **Skill profile.** The profile builds itself live from evidence. The coach asks two or three targeted questions about what the evidence cannot show.
3. **Goal.** A role (a template or a pasted job ad), a project (described, or a repository to read), or a new stack. A badge shows the distance: close, medium or far.
4. **Gap analysis.** Each goal skill is missing, partial or already held, with skip credit and its reason. Skills can be added or removed, including ones not in the graph.
5. **Learning path.** Ordered steps with hours, 20-minute sessions, a finish date and the reason for the order.
6. **Progress check.** Today's session, done, what is next. A missed day moves the dates. Any change produces a new version with a visible diff.
7. **Coach.** A panel on every page. It does all of the above through tools and argues about order.
8. **Coming back.** The browser remembers the person. Opening the app again lands on today's session and shows what changed since the last visit (section 5.9).

**Graphics on every stage (owner's requirement).** The skill graph is drawn as a map: skills as nodes, taxonomy, prerequisite and transfer links, and the route numbered through it. The gap is a have-against-need chart. The path has a schedule chart (weeks, each step's span, today). Progress has a done-against-planned chart. All are SVG rendered by the server from the same data as the lists, with a deterministic layout computed in a pure module.

### 5.2 Smart intake (owner's requirement)

The profile is built from evidence, then corrected by the person. Typing is the last resort.

- **GitHub import, deterministic, works with the AI off.**
  - Two API calls read the account (its age) and its public repos (up to 100, newest push first): primary language, topics, description, fork and archived flags, size, created and pushed dates.
  - For about 10 of the most recently pushed non-fork repos, one API call each returns the whole file list. That gives languages by extension and size, and shows which manifest and tooling files exist (`package.json`, `mix.exs`, `requirements.txt`, `pyproject.toml`, `go.mod`, `pom.xml`, `composer.json`, `Dockerfile`, compose files, `.github/workflows/`, Terraform, Kubernetes manifests, test folders).
  - Manifests that exist are read from GitHub's raw file host, which does not use the API quota. Their dependencies map to skills (`react`, `express`, `prisma`, `jest` and so on).
  - About 12 API calls per import, so several imports per hour fit the unauthenticated limit of 60. Reads run concurrently. A repo that fails or times out is skipped and reported.
  - Signals map to skills in the graph through an authored table (extensions, dependency names, file names, topics).
  - Each inferred skill gets a level, years, a last-used date, a confidence, and the evidence behind it ("14 repos, since 2019, last push 3 days ago"). Old evidence lowers the level.
  - The home stack is derived, shown, and matched against the kit's tiers table.
- **Live and interactive.** Repos appear as they are scanned and the skill list fills in. Every inferred skill shows its evidence and can be adjusted or removed in one click. Inferred values are marked until the person confirms them, one by one or all at once.
- **Coach interview.** The coach reads the evidence summary and asks only about weak or conflicting points: skills used at work but absent from public code, skills not touched for years. It offers reply buttons, so an answer is one click. Answers update the profile through tools.
- **Paste anything.** A CV, a profile summary or a job ad pasted to the coach becomes profile or goal skills through the same tools. Every proposed skill is checked against the graph before it is saved.
- **Limits, stated in the UI and README.** Public repos only. 60 GitHub API requests per hour without a token; optional `GITHUB_TOKEN` raises it. Results are cached per username for an hour.
- **Goal from a repository (extension).** The same reader applied to a target project gives the skills that project needs.
- Test fixtures are synthetic. No real person's data in the repo. The video shows whichever account is typed, so the owner picks one they are happy to show.

### 5.3 Gap analysis with skip credit

- Required skills come from the goal: a role template, a stack template, manual picks, or the coach's proposal. All are skills in the graph or explicit custom skills.
- For each goal skill: held level against target level. Missing hard prerequisites are added automatically and labelled as such.
- **Skip credit.** Knowing a related skill reduces the effort and is shown with its reason ("Skip about 40% of MySQL: you know PostgreSQL at level 4"). Sources, strongest first: authored transfer pairs; the taxonomy (parent, child, sibling); the kit's stack tiers for language to language.
- The kit's graph lacks several stacks from its own tiers table (Elixir, Rust, Ruby and others). We add those as skills of our own, marked as added by us, with authored hours, prerequisites and transfers, so a far-tier goal works with the AI off.
- Custom skills (anything still missing, for example a company framework) can be added by the person with a category, base hours and prerequisites. They belong to that learner only.

### 5.4 Learning path

- Order: topological over hard prerequisites, then recommended order, then user preferences, with a deterministic tie-break.
- Time: authored base hours per skill, a level curve, minus skip credit, times a distance factor for far stacks.
- Sessions: the user's minutes per day (default 20) on chosen weekdays (default Monday to Friday). Each step shows its session count and dates. The path shows a finish date.
- Every step carries the reason for its position.

### 5.5 Progress, missed days, path changes

- "Done for today" logs one session against the current step. When the planned time is used, the app asks "done, or need more?". "Done early" is always available.
- Completing a step raises that skill's level in the profile. The gap and path are recomputed from the profile, so the path is always a function of current state.
- **Missed day:** the schedule only looks forward. The app says which sessions were missed and how far the finish date moved. Nothing is lost.
- **Path changes:** any change to profile, goal, order or time budget recomputes the path. If it differs, a new version is stored and a banner shows what was kept, added, removed and moved.
- Manual reorder goes through the same rule check as the coach, with the same explanation when refused.

### 5.6 The coach (agent feature)

- A chat panel on every page, running a tool loop against the Messages API.
- Tools map one-to-one to the operations behind the buttons: read overview, search skills, import from GitHub, update profile, set or adjust goal, add custom skill, reorder, set time budget, record progress. Inputs are validated by the same changesets as the UI. One extra tool offers reply buttons under a question.
- **Arguing about order.** The engine classifies a requested move. Against a hard prerequisite: the coach refuses with the chain and offers the legitimate routes (mark the prerequisite as known, or drop the dependent skill). Against a recommended order: the coach pushes back once with the reason and an alternative, then complies if the user insists.
- The page updates live while the coach works. Each tool action shows as a line with a tick in the chat.
- One run at a time: the message box is disabled while a run is going, a Stop button cancels it, and a retry shows as "Retrying (2 of 3)".
- Tools act only on the learner in the current session. The learner is never taken from what the model sends.
- Default model `claude-opus-5-5` at low effort, overridable with `COACH_MODEL`. Refusal fallback is enabled, as the API guidance requires for this model.

### 5.7 When something fails

| Failure | Behaviour |
|---|---|
| No API key | Coach panel: "AI coach is off: ANTHROPIC_API_KEY is not set. Everything else works." No call is attempted |
| Key rejected (401, 403) | No retry. "The API key was rejected." Coach stays off until "Try again" |
| Misconfigured request (400, 404 for an unknown `COACH_MODEL`, 413) | No retry. A message naming what is wrong |
| Rate limit (429) | Retry honouring `retry-after`, capped, with a visible "Retrying" notice. Not retried when the spend limit is reached |
| Server error (500, 503, 504, 529) | Two retries with backoff and a visible notice, then stop |
| Timeout, connection error | One retry, then stop |
| Malformed or unexpected reply, including a 200 that is not JSON | Treated as a failure; no tool is run |
| Refusal or truncated reply | No tool is run from that turn; a plain notice is shown |
| Invalid tool input | Returned to the model as an error result so it can correct itself |
| Loop cap or overall deadline reached | Stop and report |
| Coach task crashes | LiveView shows "Coach stopped unexpectedly. Your data is safe." |
| Person presses Stop, or a run is cut off after a tool call | The run is cancelled. Nothing half-finished is kept in the conversation history |
| GitHub unreachable, unknown user, rate limited | Clear message with the reset time; manual entry remains |
| One repo read crashes or times out during import | That repo is skipped and reported. The import and the page carry on |

- After any failure the coach reports what was done before it and what was not. Each tool call is one transaction.
- Every AI-assisted result is labelled with its source.
- **Demo controls (dev only):** a fault switch (timeout, 500, 429, garbage, bad key) and a clock offset, so the video can show failures and a missed day in seconds. The fault is injected at the HTTP layer so the real error handling runs.

### 5.8 Screens to mock up first (the owner approves these before any code)

How the look was settled (5 Dec): a first hand-made screen was rejected as generic. The `impeccable` skill (version 3.8.0) then ran for real: three rendered proposals of the Learning path screen, two hybrids the owner found "too many things", one scored critique (31 out of 40) of the owner's favourite, and a final version with its three views connected, which the owner approved. Section 5.10 records it.

To save time, the remaining screens are not mocked up separately. They are built directly in the app in the approved look, one hero graphic per stage, and the owner reviews each as it appears. The approved Learning path page is the reference for all of them.

| # | Artboard | Shows |
|---|---|---|
| 0 | Flow map | The journey from start to progress, the replan loop, and where the AI acts and where it does not |
| 1 | Start | "Where are you starting from?" with three doors: GitHub username, paste a CV to the coach, pick skills by hand |
| 2 | Skill profile | The GitHub scan filling the profile: repos read, skills with level, years, last used and evidence, source tags (GitHub, CV, your answer), home stack. Coach panel: the interview with reply buttons |
| 3 | Goal | A pasted job ad in the coach panel, the goal skills it produced (in the graph, or new custom skill), target levels, the distance badge |
| 4 | Gap analysis | Have against need per skill, missing or partial or already there, skip credit with its reason, prerequisites added automatically, add and remove |
| 5 | Learning path | Steps in order with hours, 20-minute sessions, dates, the reason for each position, time budget controls, finish date. Coach panel: the argument about order, one move refused and one made |
| 6 | Progress check | Today's session, done and next, a completed step raising the profile, the missed-day notice with the moved finish date |
| 7 | Path changed | The new version and its diff: kept, added, removed, moved, and why |
| 8 | When the AI fails | The same workspace still usable by hand, with the coach panel in each failure state: no key, key rejected, timeout after retries, paused |
| 9 | Extensions | Path history, calendar export, coach metrics |
| 10 | Coming back | The app reopened on another day: today's session, what changed since the last visit, the resume link |

- Screens are wide desktop pages with realistic content for the demo persona (a TypeScript developer aiming at an Elixir role). No real person's data.
- Graphics on the screens: the skill graph map on Skill profile, Gap analysis and Learning path; a have-against-need chart on Gap analysis; a schedule chart on Learning path; a done-against-planned chart on Progress check.
- The look is section 5.10. The trail-map idea is dropped.
- The approved page is the reference for DESIGN.md and the build, and it is committed to the repo under `docs/design/`.

### 5.9 Coming back

- First visit: a learner record is created and its id is kept in the signed session cookie. There is no sign-up.
- A private resume link restores the same learner in another browser or on another device. The link carries a signed token (`Phoenix.Token`, valid 180 days), so nothing secret is stored in the database. "Start over" removes the browser's tie to the learner.
- Returning: the app opens on Progress check with today's session and a short "since your last visit" summary: sessions missed, how far the dates moved, the finish date, and the diff if the path changed.
- An `on_mount` hook loads the learner into a `%Scope{}` (Phoenix 1.8). Every context function and every coach tool takes the scope first.
- Without the cookie or a valid link, the app opens on Start.

### 5.10 Visual direction (approved by the owner, 5 Dec)

Reference: `docs/design/learning-path.html` with its two screenshots. Port its tokens and components; do not redesign.

- **Feel:** light, crisp and calm. One reading column: who and goal, today's action, then the work. The owner's test is "easy to read and follow", and their complaint about richer variants was "too many things".
- **One hero graphic per stage.** Skill profile: the evidence and the skills. Gap analysis: the skill graph as a large map (this is where the big map lives). Learning path: the schedule chart, with the steps and a compact graph below. Progress check: today's session and done against planned. Never two heroes side by side.
- **Connected views.** One shared active step: pointing at or focusing a step card, a schedule bar or a graph node lights up all three and dims the rest, and the known skill that shortens the step lights with it. This was the missing piece the critique named.
- **Graph grammar.** Known skills in family boxes on the left, the goal's stops in one straight column in route order on the right, a quiet route line through them, straight transfer links carrying their percentage, hard prerequisites as dark arrows. States differ by shape and fill as well as colour.
- **Schedule grammar.** Weeks as columns grouped by month, one row per step, a today marker with today's session marked in the first bar, a finish flag, and a ghost marker for the faster budget. The minutes-a-day control rescales it live.
- **Coach.** A column on the right. Its actions are lines with a tick. Reply buttons under a question.
- **Colour (OKLCH).** Pure white surface. Primary plum `0.36 0.147 340` (also missing skills and the route). Known graphite `0.38 0.02 340`. At target green `0.47 0.11 165`. Partial amber `0.72 0.15 78`. Transfer blue `0.50 0.15 258`. Ink `0.21 0.02 340`, muted `0.45 0.02 340`, hairlines `0.915 0.006 340`.
- **Type.** Geist for everything, with tabular numerals for dates and hours. Self-host the font files in the app.
- **Known small fix.** The Elixir to OTP prerequisite arrow bows out too far in the reference; tighten it when porting.

## 6. Architecture

### 6.1 Modules

| Module | Role |
|---|---|
| `Switchback.Skills` | Skills, prerequisites, transfers, custom skills, search. Seeds from `skills.json` and the authored overlay |
| `Switchback.Learners` | Learners, the `%Scope{}`, the resume token, profile skills (level, years, source, confidence, evidence, last used), goal, goal skills, order preferences, time budget |
| `Switchback.Planning.*` | **Pure functional core**, no database calls: `Gap`, `Estimate`, `Planner`, `Schedule`, `Diff`, `Layout` (positions for the graph map). Loaded schema structs in; embedded-schema structs out, reused as the stored snapshot, so there is no mapping layer |
| `Switchback.Paths` | Current plan, versions, reorder, session log, step completion. Broadcasts changes on PubSub |
| `Switchback.Intake.*` | Pure: signals to skills, evidence to levels. `Switchback.GitHub` is the HTTP boundary |
| `Switchback.Coach` | `Tools` (specs and dispatch), `Loop` (tool loop), `Anthropic` (Req client), `Retry` (pure decision: retry or not, and after how long), `Error` |
| `Switchback.Tiers` | Stack distance from the kit's `STACK_TIERS.md` |
| `SwitchbackWeb` | One LiveView per capability in one `live_session` whose `on_mount` hook sets the scope; the coach as its own LiveView kept across navigation; function components for the design system, the graph map and the charts (SVG) |

- The plan is derived data: `Planning.plan(profile, goal, graph, prefs, today)`. Stored versions are snapshots (embedded schemas) used for history and diff.
- Progress is keyed by skill, not by step row, so it survives every replan.
- Goal skills keep the level held when they were added, so completed steps stay visible as done.

### 6.2 Processes

```
Switchback.Supervisor (one_for_one)
├─ SwitchbackWeb.Telemetry
├─ Switchback.Repo
├─ {Phoenix.PubSub, name: Switchback.PubSub}
├─ {Task.Supervisor, name: Switchback.TaskSupervisor}
└─ SwitchbackWeb.Endpoint
```

- The coach loop and the GitHub import run under the Task.Supervisor through `start_async(..., supervisor: ...)`. Retries sleep in the task, never in the LiveView.
- Progress reaches the LiveView as messages; data changes reach every page through PubSub.
- A deadline timer plus `cancel_async/3` bounds a run. `handle_async/3` with `{:exit, reason}` covers crashes.
- GitHub per-repo reads use `Task.Supervisor.async_stream_nolink` with bounded concurrency, a timeout and `on_timeout: :kill_task`, so a crashing read cannot take the import or the page down. (Review: `Task.async_stream` links its tasks to the caller.)
- Every progress and deadline message carries the run's reference, so a message from a cancelled run is ignored. A new run starts only after the previous one finished or was cancelled.
- No custom GenServer. Coach status is derived from configuration and the last result, and the GitHub cache is a database table.

### 6.3 LLM client (verified 5 Dec 2026)

- `POST https://api.anthropic.com/v1/messages` with `x-api-key`, `anthropic-version: 2026-10-21`, `content-type: application/json`.
- Do not send `temperature`, `top_p`, `top_k`, `thinking: disabled`, `budget_tokens`, assistant prefill, or forced `tool_choice`. Use `tool_choice` auto and `strict: true` tools (`additionalProperties: false` and `required` on every object).
- Return all `tool_result` blocks for a turn in one user message. Never run tools from a `refusal` or `max_tokens` turn.
- On `claude-opus-5-5` thinking is always on: omit `thinking`, set depth with `output_config.effort`, and leave room for thinking in `max_tokens`.
- Conversation history is append-only. Append the assistant's `content` list exactly as received, thinking blocks included. Never edit earlier messages, the system prompt or the tool list inside a conversation (the API can reject that with a 400). To shorten history, start a new conversation.
- Refusal fallback: header `anthropic-beta: server-side-fallback-2026-07-01` with `"fallbacks": "default"` in the body.
- Req 0.7.5: set `retry: false` and retry ourselves. A small recursive function asks a pure `Retry.decide(error, attempt)` what to do, sleeps through a function passed in, and tells the LiveView it is retrying. (Review: Req's own retry has one `max_retries`, follows `Retry-After` without a cap, and gives the page no retry event.)
- `receive_timeout` defaults to 15 s per chunk, so set it explicitly. Non-2xx comes back as `{:ok, %Req.Response{}}`. A malformed JSON body comes back as `{:error, %Jason.DecodeError{}}`. A 200 with another content type comes back as `{:ok, response}` with a binary body.
- Map every outcome to one tagged error type. Branch on status and error type, never on message text.
- Wrap each call in `:telemetry.span/3`.
- The key is read in `config/runtime.exs` and passed in at call time. Req hides only the `authorization` header when a request is inspected, so never log or inspect the request and keep it out of error tuples. A test captures the logs of a failing call and asserts the key is absent.
- A run's messages join the conversation history only when the run completes, so a run cut off after a tool call never leaves a call without its result.
- First live call on day one: the owner runs a smoke command on the keyed server (one tool round trip). It writes key-free request and response bodies (success, tool use, 401, 429), which become the test fixtures. The latency measured then decides the model and effort for the recording.
- Before writing this module the builder loads the `claude-api` skill and reads its `curl/examples.md`, `shared/tool-use-concepts.md`, `shared/error-codes.md` and the refusal section of `shared/model-migration.md`.

### 6.4 Frontend

- Generate with the defaults, then remove daisyUI: delete the `:daisyui` dep, delete the three daisyUI `@plugin` blocks in `assets/css/app.css`, rewrite the classes in `core_components.ex`, `layouts.ex` and the home page. Keep heroicons and the theme script.
- Design tokens live in `app.css` with Tailwind 4 `@theme`. Components are Phoenix function components with `attr` and `slot`.
- JavaScript only as colocated hooks (names start with a dot). Transitions through `Phoenix.LiveView.JS`.
- The coach panel is a nested LiveView rendered from `Layouts.app` with `live_render(@socket, ..., id: "coach", sticky: true)`. It mounts with `layout: false`, and all pages share one `live_session`. Tests reach it with `find_live_child/2`.
- **impeccable workflow:** PRODUCT.md is written. `document` writes DESIGN.md from the approved reference page (section 5.10), the build ports its tokens and markup, and `critique` and `polish` run on the rendered pages on Monday. Its per-edit hook does not watch `.heex`, so run its detector once at the end against the running app.
- The look is section 5.10. Every new screen follows it.

## 7. Quality bar

**Idiomatic checklist for every change**

- Contexts are the only public API. No business logic in LiveViews or components.
- Pure core with structs, `@enforce_keys`, typespecs, docs and doctests.
- Pattern matching in function heads, guards, `with` over nested `case`, tagged tuples, pipelines.
- Changesets for all validation. Bang functions only where failure is a bug.
- Processes only for state, concurrency or fault isolation.
- Verified routes, streams for collections, `to_form/2`, forms with ids, async assigns for slow loads.
- Runtime config in `runtime.exs`. Telemetry around external calls.
- No `String.to_atom` on input, no `Process.sleep` in tests, no dead or commented-out code.

**Tests**

- Planning core: unit tests, doctests, and two StreamData properties (the order always respects hard prerequisites; planning twice gives the same plan).
- Coach: one test per row of the failure table, using `Req.Test` stubs with `plug: {Req.Test, Switchback.Coach.Anthropic}`.
- Intake: synthetic GitHub fixtures, including partial failure and rate limit.
- LiveView: one test per capability, using element ids and `render_async`.
- Database tests are not async on SQLite. Pure tests are.

**Gates**

- `mix precommit` extended with `credo --strict`. CI (GitHub Actions, `erlef/setup-beam@v1`, OTP 29, Elixir 1.20.5) runs `mix format --check-formatted`, `mix compile --warnings-as-errors`, `mix credo --strict`, `mix test`.
- A small commit gate (a tracked git hook): scan staged changes for key patterns, home paths and emails; check that a `Decision: Dn` trailer names an entry in the work log; check the work log stays under 200 lines (about 12 decisions, kept terse).
- Each evening: a judge-style review by the top model of the pure core and the coach against this section and section 5.7. Findings are fixed the next morning.

## 8. Repository and process

- **New repo** in a new sibling directory, created under the owner's GitHub account. **Private until submission day, then public** (an accidental leak cannot be removed from history).
- Kit files copied in: `skills.json`, `STACK_TIERS.md`, `.worklog/README.md`; the kit README kept as `docs/challenge.md`. Our own README names the stack, the run steps, the variables (`ANTHROPIC_API_KEY`, optional `COACH_MODEL` and `GITHUB_TOKEN`), what the LLM is for, what happens without a key, where to look in the code, the failure table with test names, and the extensions.
- **Work log:** `.worklog/README.md`, under 200 lines, no personal details, example entry deleted. One entry per decision, written in the commit that first carries it out. Expected early entries: D1 stack; D2 LiveView with own design system; D3 Claude with our own HTTP client; D4 SQLite; D5 prerequisite and transfer overlay; D6 path as a pure function of the profile; D7 coach as a tool loop under `start_async`; D8 failure strategy; D9 20-minute sessions and forward-only schedule; D10 GitHub intake.
- **Commits:** small, directly on `main`, never squashed, rebased, amended after push, or force-pushed. Trailer block ends with the `Decision: Dn` line, placed after the co-author line. **The owner's go-ahead after approving the screens (section 0) authorises creating the repo and committing and pushing to it throughout the build.** Approving this document alone does not. The commit author email is the owner's choice before the first commit, because it cannot be changed afterwards (section 16).
- **Agent files in the repo:** the generated `AGENTS.md` with a project section on top and its two known errors fixed (stream prepend is `at: 0`; `validate_number/3`); `CLAUDE.md` importing `@AGENTS.md`; `.claude/settings.json` with a format-after-edit hook and a session-end hook that archives the transcript; `.mcp.json` registering Tidewave; PRODUCT.md, DESIGN.md and `.impeccable/`; the spec and task plan under `docs/superpowers/`.
- **Tidewave** (`{:tidewave, "~> 0.9", only: :dev}`, at least 0.9.2) gives the agent docs for the exact installed versions (`get_docs`), evaluation in the running app, logs and SQL. Use `get_docs` before writing any Phoenix, LiveView, Ecto or Req call.
- **Key handling**
  - The owner creates a separate API key for this project.
  - It is never pasted into an agent session, never put in a shell profile, never set in the terminal where Claude Code runs. Otherwise it reaches the submitted logs, and Claude Code may bill the credits.
  - The agent's dev server runs on port 4000 with no key. The owner runs a second server on port 4001 with the key, in their own terminal, for real-LLM checks and for recording.
  - Automated tests never need a key.
  - Tidewave must refuse requests on a server that has an API key configured, so the agent's evaluation tool can never read a real key.
  - The builder may use the keyed server only through the app's own pages, while the owner has it running, to see the real coach after each coach task. A scripted stand-in for the LLM, clearly labelled on screen, lets the coach panel be seen populated without a key during design work.
- **Build sessions run in a clean Claude Code profile:** a new config directory, signed in with the owner's personal account, holding only the public plugins this project uses. (Review: every transcript lists the installed skills and servers, and a scrub by deny-list can miss private ones.)
- **Session logs:** the build sessions' transcripts are archived by the session-end hook into an ignored folder. A script outside the app scrubs them: image payloads are dropped; the home path, emails, key patterns and extra terms from an untracked list are replaced; UUIDs become stable placeholders. It fails if any pattern is still found. Only scrubbed copies are committed.
- **This planning session's raw log is not submitted.** It ran in a profile with unrelated private tools. The design document and the work log carry its decisions. An allow-listed export (messages and decisions only) is optional, late work.
- Public plugins and skills only: superpowers, impeccable (4.13.2 in the build profile; the look was produced with 3.8.0), the built-in claude-api skill, and agent-comment-lint, the owner's own public comment linter, which the owner chose to use. Since version 1.8.0 (installed on day 1, replacing 1.7.0) it also checks Elixir `.ex` and `.exs` files, alongside CSS, JavaScript, YAML and shell. It does not cover `.heex` templates, so the rule for those lives in the agent file. The build loop runs unattended under Nazgul, the owner's own public autonomous-loop plugin, with the standing directions in the repo's `CLAUDE.md`. No private skills or agents.

## 9. Priorities and schedule

| Priority | Content | Target |
|---|---|---|
| Gate | Look approved (done, Saturday morning). Owner's answers in section 16, then the go-ahead for the repo | Saturday |
| P0 | Scaffold and the sticky-coach spike (one hour at most). Then capabilities before tooling: skill graph and overlay; learner scope and resume link; profile (manual); gap; path with time and sessions; progress and replan; the graph map and charts. Then the coach with tools and the full failure table with tests. First live API call and latency measurement on day one. CI and the commit gate stay minimal until this works | Sat to Sun night |
| P1 | GitHub intake with live UI and coach interview; skip credit; missed day with demo clock; arguing polish; design system applied everywhere | Sun to Mon midday |
| P2 | README and review first, then extensions in order (section 10); impeccable critique and polish; log scrub | Monday |
| Final | Video, form text, logs exported and scrubbed, repo made public, submit | Tue by evening |

Milestones: **Saturday night** capabilities 1 to 3 on screen. **Sunday night** all five working end to end, and a first rough video recorded as a fallback. **Monday night** feature freeze.

Cut order when behind: extensions from the bottom; the progress chart; manifest reading (keep languages); coach interview (keep import). Never cut: the five capabilities, coming back, the failure table and its tests, the work log, the video.

## 10. Extensions, in build order

Extensions only break ties, so five cheap ones, after the review and the README:

1. Stack distance badge and effect, from the kit's own tiers table.
2. Path history with a diff per version.
3. Calendar export of the sessions (`.ics`).
4. JSON API for profile, gap and path.
5. Coach metrics in Phoenix LiveDashboard (calls, retries, failures), fed by the telemetry events.

Only if everything else is done: goal from a target repository, a twenty-minute focus timer, streaming coach replies.

## 11. Video outline (3 minutes)

| Time | Shows |
|---|---|
| 0:00 | Title, stack, tier |
| 0:08 | **Skill profile:** GitHub username, profile builds live, coach asks two questions |
| 0:35 | Goal set by the coach from a pasted job ad; distance badge. **Gap analysis:** skip credit, add and remove a skill, a custom skill |
| 0:55 | **Learning path:** order, hours, 20-minute sessions, finish date |
| 1:15 | **Agent feature:** argue about order; the coach refuses one move and makes another |
| 1:35 | **Progress check:** session done, next step. Close the tab and come back: today's session is waiting. Then a missed day, a completed step, the new version and its diff |
| 1:55 | **When the LLM fails:** a forced timeout with the retry notice, then a wrong key. Then the same learner on the keyless server in a second tab: "AI coach is off", and the app keeps working by hand |
| 2:20 | Extensions, each labelled |
| 2:50 | Tests and CI green, repo link |

Page headings use the rubric's own names so a judge can tick boxes without captions.

Recording notes (review): the outline needs about a dozen coach calls in about a minute of screen time, so the coach model and effort are chosen from the latency measured on day one. Import with a GitHub token or a warm cache. The keyed and keyless servers share one database file and one cookie, so the second tab shows the same learner without a restart.

## 12. Verified facts for the builder (5 Dec 2026)

- Install: `brew install elixir` gives Elixir 1.20.5 and Erlang/OTP 29.1.3. Then `mix archive.install hex phx_new 1.8.17`.
- Versions: phoenix 1.8.17, phoenix_live_view 1.2.15, ecto_sqlite3 0.27.0, req 0.7.5, tidewave 0.9.2, credo 1.7.19, stream_data 1.4.0, Tailwind 4.3.3.
- Generator: `mix phx.new switchback --database sqlite3 --no-mailer --no-gettext`. No flag removes daisyUI alone. With `--no-mailer`, `req` is not generated, so add it to the dependencies. Tests use LazyHTML. LiveDashboard is generated by default.
- Generated alias: `precommit: ["compile --warnings-as-errors", "deps.unlock --unused", "format", "test"]`.
- Phoenix 1.8: one root layout; every LiveView template starts with `<Layouts.app flash={@flash}>`. HEEx uses `{...}` except for block constructs.
- LiveView 1.2: `assign_async`, `start_async`, `stream_async` are macros; `cancel_async/3`; `handle_async(name, {:ok, _} | {:exit, _}, socket)`; `render_async` in tests; a form with `phx-change` and no id warns in tests; colocated CSS needs a module we would have to write, so use `app.css`.
- SQLite: WAL and `busy_timeout: 2000` by default; `:map` and `:array` are stored as JSON text; **no async tests with the SQL sandbox**; `foreign_key_constraint/3` may not work; equality is case-sensitive.
- Req.Test: stubs are found through `$callers` and `$ancestors`, so tasks started with `start_async` see them. Our own retry takes its sleep function as an argument, so tests pass one that returns at once.
- GitHub (checked live): 60 API requests per hour unauthenticated, and development burns them fast, so cache and use fixtures. Send a `user-agent` header.
  - `GET /users/{login}/repos?per_page=100&sort=pushed` returns `language`, `topics`, `description`, `fork`, `archived`, `size`, `default_branch`, `created_at`, `pushed_at`.
  - `GET /repos/{owner}/{repo}/git/trees/HEAD?recursive=1` returns every path with `type` and `size`, plus a `truncated` flag.
  - `https://raw.githubusercontent.com/{owner}/{repo}/HEAD/{path}` returns 200 or 404 and does not count against the API quota.
- Sticky LiveView (LiveView docs): `live_render(@socket, Mod, id: "...", sticky: true)` keeps a nested LiveView alive across live redirects within one `live_session`. The sticky view must return `{:ok, socket, layout: false}` from mount. Tests use `find_live_child/2`.
- Claude Code session logs: `<config dir>/projects/<project>/<session-id>.jsonl`. The format is internal and changes, so scrub as text.
- Type-checker warnings do fail `--warnings-as-errors` (checked in review).
- `Layouts.app` as generated has no `socket` attribute: add one to render the sticky coach.
- Not verified, check before relying on it: the sticky coach inside the Phoenix 1.8 function-component layout while a `start_async` task runs (spike it first, one hour at most; the fallback is one workspace LiveView with patch navigation); whether the API offers a faster output mode worth using for the recording; `usage_rules` sync behaviour (not used).

## 13. Left to the builder

- Exact schema fields, level names (default 1 to 5: novice to expert), the level curve and base hours.
- Authoring the overlay data: kind and base hours for the 100 kit skills; about ten added skills for the stacks in the kit's tiers table that `skills.json` lacks (Elixir, Rust, Ruby, Swift, Scala, Clojure, plus Phoenix and OTP for the demo), each marked as added by us; about 50 prerequisite pairs with strength; about 40 transfer pairs; about 8 role templates and one template per tier-table stack; and the GitHub signal table. Tests check that every name resolves and that prerequisites are acyclic.
- The tool list and schemas, the system prompt, loop cap and deadlines.
- Whether the chat history is stored (default: not stored).
- Dates are UTC plus the demo clock offset.

## 14. Order of work

1. Done: the look is approved (section 5.10). The reference page, PRODUCT.md and this design sit in the project folder, uncommitted.
2. Owner answers the open questions (section 16) and says to go ahead with the repo.
3. Owner: create a clean Claude Code profile signed in with the personal account, create the project API key and keep it aside. Steps 4 to 8 run in a fresh session in that profile, so they start with a small context.
4. Install Elixir and the Phoenix installer.
5. Generate the app in a new sibling directory, copy the kit files, create the private repo, first commit with D1 in the work log.
6. Commit this design as `docs/superpowers/specs/2026-12-05-switchback-design.md`, and the approved prototype under `docs/design/`.
7. Run the sticky-coach spike (one hour at most) and record the result.
8. Start the build loop: Nazgul plans the tasks from this design and builds unattended, with cheaper models for implementation. If Nazgul cannot be started, fall back to `superpowers:writing-plans` and `superpowers:subagent-driven-development`.
9. The owner checks `docs/owner-todo.md` when back: it lists what needs them, such as the live API check.

## 15. Verification

- The built Learning path page matches the approved reference in `docs/design/`, and the other pages follow section 5.10.
- `mix precommit` and CI are green: format, warnings as errors, Credo strict, all tests.
- One passing test per row of the failure table, and their names listed in the README.
- A fresh clone runs with only the README: `mix setup`, `mix phx.server`.
- By hand, on the keyed server: the five capabilities end to end; the coach fills a profile, sets a goal, refuses one reorder and makes another.
- By hand: start with no key, and with a wrong key. Clear message, no crash, everything else works.
- With the fault switch: timeout, 500, 429 and garbage each give the designed message.
- `git log --grep="Decision: D1" --oneline` lists commits for every decision; `git log --oneline -- .worklog/README.md` shows the log growing each day.
- The scrub task reports zero remaining matches, and a manual search of the repo for the home path, email and key patterns finds nothing.
- The video is under 3 minutes and shows every row of section 11.
- Close the browser and open the app again: it lands on today's session for the same learner. The resume link does the same in a private window.
- The owner's smoke command has run against the real API, and its key-free fixtures are used by the tests.

## 16. Open questions for the owner

1. **Commit author email.** A GitHub noreply address (recommended: the personal address then never appears in the public history) or the personal address. It cannot be changed after the first commit.
2. **Project name.** Keep "Switchback" or rename, now that the trail theme is not assumed.
3. **Coach model for the recording.** Decided from the latency measured on day one.
