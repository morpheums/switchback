# Work log

Record the decisions that shaped your solution, and why you made them. Pick real choices you had to weigh, not every small step. Judges and reviewers read this alongside your code, demo and agent files.

Keep it short: a few lines per field is enough. Don't put your name or other personal details in this file.

## Linking decisions to your git history

Every decision must be traceable in your commits. Follow these three rules:

1. **Give each decision an ID**: `D1`, `D2`, `D3`, and so on, in the order you make them.
2. **Log it when you make it.** Add the entry to this file in the same commit as the first code that carries the decision out, or in an earlier commit. Don't write the log at the end.
3. **Tag every commit that carries the decision out** with a trailer on the last line of the commit message:

   ```
   Add retry wrapper for outbound HTTP calls

   Decision: D4
   ```

   A commit that carries out more than one decision gets one trailer line per decision.

Don't squash, rebase or force-push your history, because that removes the link between this log and your code.

Check your links before you submit:

```
git log --grep="Decision: D4" --oneline
git log --oneline -- .worklog/README.md
```

The first command should list the commits for that decision. The second should show this file growing over the five days, not appearing in one commit at the end.

## About your build

| | |
|---|---|
| Stack you built in | Elixir 1.20, Phoenix 1.8 LiveView, SQLite (assigned tier: Far; home stack: C# (.NET)) |
| Interface (API, CLI, UI, other) | UI (Phoenix LiveView) |
| Coding agent(s) and model(s) | Claude Code. Claude Fable 5.2 for design, planning and review; cheaper Claude models for implementation, run by the Nazgul loop plugin |
| LLM used in the agent feature | Claude through the Anthropic Messages API |
| Extensions built, if any | Eleven: GitHub import, CV import, resume link, level rubric, agent endpoint (MCP), evaluations against the real model, stack distance badge, path history with diffs, `.ics` calendar export, JSON API, coach metrics in LiveDashboard (dev only). Not built: goal from a repository, focus timer, streaming replies |

## Decisions

### D1. Elixir with Phoenix LiveView, not Rust
- **When:** day 1 · **Area:** architecture
- **Context:** the Far tier offers Rust or Elixir. The service needs a live UI, an LLM feature that survives failed calls, and a build that fits four days. Options: Elixir with Phoenix LiveView; Rust as a CLI or an axum API.
- **Choice:** Elixir 1.20 on OTP 29 with Phoenix 1.8 LiveView, generated with SQLite and no mailer.
- **Why:** supervised tasks and timeouts for failing LLM calls are part of the runtime, a server-rendered live UI keeps everything in one stack, and the edit-and-reload loop is fast. Trade-off: no static types, so the pure core leans on structs, typespecs and property tests.
- **Agent's role:** the agent compared both stacks and recommended Elixir. I accepted on the condition that the frontend could be really good, and had it check that before agreeing.
- **Commits:** 6037662 · **Looking back:** the right call. Live pages, the sticky coach and the editor's live Progress update came nearly free, and 1162 tests, including property tests, stood in for static types.

### D2. Coach as a sticky LiveView running supervised tasks, no GenServer
- **When:** day 1 · **Area:** architecture
- **Context:** the coach panel sits on every page and a run can take many seconds. It must survive moving between pages without a process of our own to keep it alive. Options: a GenServer per conversation; one workspace LiveView with patch navigation; a nested LiveView rendered with `sticky: true` from the layout, running its work with `start_async` under a `Task.Supervisor`.
- **Choice:** the sticky nested LiveView with `start_async`.
- **Why:** the conversation need not outlive the page, so a custom process would be state without a reason. Unverified in the docs was whether a sticky view inside the Phoenix 1.8 function-component layout keeps a running task across a live navigation. A one-hour spike checked it in headless Chrome: the coach mounted once, the page navigated, and the task started before the navigation delivered its result to the same process afterwards. Trade-off: the layout needs the socket passed in, and all pages must share one `live_session`.
- **Agent's role:** the agent wrote and ran the spike, then removed the throwaway pages. I had asked for the spike before any build work, with the single-LiveView fallback if it failed.
- **Commits:** a23e79f · **Looking back:** held to the end. The hour spent on the spike settled the riskiest question on day 1, and the failure table grew from 14 to 17 rows without a process of our own.

### D3. Tidewave for current library docs, refused on a keyed server
- **When:** day 1 · **Area:** agent setup
- **Context:** Phoenix 1.8, LiveView 1.2 and Req 0.7 are newer than the agent's training data, so calls written from memory would be wrong. The tool that fixes this can also evaluate code in the running app, and so could read the API key. Options: hexdocs pages by hand; Tidewave in dev on every server; Tidewave in dev, off wherever a key is configured.
- **Choice:** Tidewave 0.9 in dev only, behind a plug that answers 403 when `ANTHROPIC_API_KEY` is set.
- **Why:** docs for the exact installed versions cost one tool call, and the agent's server never has a key. The refusal keeps that true by construction on the owner's keyed server instead of by habit. Trade-off: no agent tooling on the keyed server, which is the point.
- **Agent's role:** the agent installed it and wrote the refusal test first. I required the refusal in the design after a review pointed out that the evaluation tool could read a real key.
- **Commits:** 7165c37 · **Looking back:** worth it. Calls for Phoenix 1.8, LiveView 1.2 and Req 0.7 came from the installed versions' docs, not from memory, and no key ever reached the agent's server.

### D4. Look reopened: impeccable pass and designer improvements
- **When:** day 1 · **Area:** UX / design
- **Context:** the approved Learning path page was made with an older impeccable. A fresh critique scored it 28/40 with 60 findings: only the coach could reorder steps, the primary action did nothing defined, the hero read as a stock Gantt and the skip win sat below the fold. Options: fix the findings and keep the schedule as hero; make "this week" the hero; replace the look.
- **Choice:** fix all 60 and keep the schedule as hero, redrawn so each bar shows what existing skills saved (real length over a dashed outline of the length without them), with the skip credit in the finish summary and this week in the Today band.
- **Why:** honesty about time is the brand, and "how long" must read at a glance. Showing the saving inside every bar makes the chart Switchback's own. Manual reorder through the coach's rule check keeps the AI a colleague, not a gate.
- **Agent's role:** the agent ran the critique and the pass in one page, verified it in headless Chrome at 1440 and 1280, and checked contrast numerically. I ruled that every finding is fixed and asked for the best hero rather than the smallest change; the agent's design-director recommendation above is what was built.
- **Commits:** 83f01a1 · **Looking back:** superseded by D12. Fixing every finding did not make the old look the right one; choosing a direction before polishing would have saved a round.

### D5. Authored prerequisite and transfer overlay, added stacks marked as ours
- **When:** day 1 · **Area:** data
- **Context:** `skills.json` has names and parents only. The gap analysis needs a kind and base hours per skill, which skills must come first, and how much knowing one skill saves on another. The kit's tier table also lists stacks the file lacks. Options: derive the edges from the parent tree; ask the LLM for them at run time; author them as data, reviewed by hand.
- **Choice:** one JSON overlay in `priv/data` with kind and hours for all 100 kit skills, ten added skills flagged `added_by_us` (Elixir, Rust, Ruby, Swift, Scala, Clojure, Phoenix, OTP, LiveView, Ecto), 53 prerequisite pairs marked hard or recommended, and 41 transfer pairs with a percent from 1 to 90. A seed loader upserts it by kit id or slug, so running it twice changes nothing.
- **Why:** the numbers drive every estimate, so they must be fixed, readable and testable, not drawn fresh from a model. Tests check that every name resolves and that the hard prerequisites have no cycle. Trade-off: the figures are judgment, not measurement, and the 90 percent cap says so.
- **Agent's role:** the agent authored the sample figures from general knowledge of the stacks. I review them before submission.
- **Commits:** fc8e702 · **Looking back:** held. The figures stayed fixed and testable, and the skip check (D19) now corrects a transfer guess for each learner instead of editing the table.

### D6. A signed cookie and a resume link, no accounts
- **When:** day 1 · **Area:** identity
- **Context:** the app must remember a person between visits and let them continue on another device, with nothing to sign up for and no password or email to store. Options: accounts with email and password; the browser cookie only; a cookie plus a private resume link.
- **Choice:** a learner row whose id sits in the signed session cookie, and a resume link carrying a `Phoenix.Token` with its own salt, valid 180 days. "Start over" drops the cookie's tie to the learner. Every context function takes a `%Scope{}` first.
- **Why:** it keeps personal data out of the database and needs no mail server. Trade-off: GET `/resume?token=...` signs in whoever opens it, a bearer link that can leak through browser history or a shared screen for its 180 days, so it is shown as private and expires.
- **Agent's role:** the agent chose the token shape and wrote the expiry and tamper tests first. SQLite cannot add a foreign key to a column, so `skills.learner_id` was swapped for a referenced one while the table held no learner data.
- **Commits:** 80e5b26 · **Looking back:** held. "No account to create" became a selling point, and the same resume token later authorised the JSON API and the editor endpoint (D20).

### D7. 20-minute sessions and a forward-only schedule
- **When:** day 1 · **Area:** planning
- **Context:** a path of hours means little to someone with twenty free minutes a day. The app must say when each step starts and ends, and must not punish a missed day. Options: show hours only; plan by weeks; plan in sessions, rewriting the past when days are missed.
- **Choice:** a session is the learner's minutes per day (default 20) on their chosen weekdays (default Monday to Friday). A step takes `ceil(hours * 60 / minutes)` sessions, one per study day, and the next step starts on the next study day. `Planning.Schedule` takes today as an argument and only schedules from it forward, so a missed day moves later dates and never rewrites earlier ones.
- **Why:** sessions are what a person actually does each day, and a clock-free pure function is easy to test with properties (dates never go backwards, every session lands on a chosen weekday, more minutes never finish later). Trade-off: rounding each step up adds a little idle time, and two steps never share a day.
- **Agent's role:** the agent chose one session per day with no shared days, and wrote the Friday-to-Tuesday doctest and the four properties first.
- **Commits:** c0cc107 · **Looking back:** held. Progress check, the calendar export and the editor's daily session all read the same sessions, so they never disagree on a date.

### D8. The path is a pure function of the profile
- **When:** day 1 · **Area:** planning
- **Context:** the path must stay right after every change to skills, goal, order or time, and later versions must be comparable. Options: store the path and edit it in place; recompute it from stored data each time.
- **Choice:** `Planning.plan/5` takes the profile, goal, graph, preferences and today, and returns a `%Plan{}`. Only `Paths.current/1` loads data, and `Clock.today/0` is the one place that reads the date, with a dev-only day offset. The far-stack factor applies only to the language step of the target stack, as on the reference page.
- **Why:** a derived path cannot drift from its inputs, and a property test can prove that planning twice gives the same plan. Trade-off: every change re-plans, and a stored version keeps only the embedded fields.
- **Agent's role:** the agent chose the distance rule and the best-transfer tie-break (highest percent times level, then lowest skill id), and wrote the tests first. · **Commits:** daae969 · **Looking back:** the decision that paid most. Path history, the diff per version and the early-finish preview all come from re-planning, so none of them needed state of its own.

### D9. Our own Claude client and failure strategy
- **When:** day 1 · **Area:** coach
- **Context:** the coach is the one outside dependency that can fail, and the page must show each failure state and stay usable by hand. Options: `req_llm`; Req's built-in retry; a thin Req client with our own retry.
- **Choice:** `Coach.Anthropic` posts to `/v1/messages` with `retry: false` and an explicit `receive_timeout`. A recursive function asks the pure `Coach.Retry.decide/2`, sleeps through an injected function and tells the caller it is retrying. Every outcome becomes a `%Coach.Error{}` by status and error type, never by text. Each attempt is a telemetry span. The key comes from `config/runtime.exs`, is never logged, and never appears in an error.
- **Why:** Req's retry has one `max_retries`, follows `Retry-After` without a cap and tells the page nothing. Our own loop gives each failure row its own policy and a visible notice, and a test per row proves it. Trade-off: about 150 lines to maintain, and the spend-limit marker needs the live check.
- **Agent's role:** the agent wrote the seven failure-row tests and the log-capture test first, then the client. · **Commits:** 957c37b · **Looking back:** held, and every new failure row became one more test. The one surprise stubs could not show, a reply lost beside a tool call on Opus 5.5, came from the live suite and was fixed in the prompt (a9a9e56).

### D10. Coach tools mirror the UI and are bound to the session's learner
- **When:** day 1 · **Area:** coach
- **Context:** the model can call tools, and its input is untrusted. A tool that took a learner id, or skipped the UI's validation, would let one learner's chat reach another's data. Options: tools with their own queries; tools that take a learner id and check it; tools that call the same contexts as the buttons with the learner from the scope.
- **Choice:** `Coach.Tools.dispatch/3` matches known tool-name strings (never `String.to_atom`), takes the learner from the `%Scope{}` only, picks fields out of the input by name, and calls the same context functions and changesets as the UI. Skill ids go through `Skills.fetch_skill/2`, so another learner's custom skill is refused. Each call is one transaction, so a failure changes nothing. Coach profile rows use `record_profile_skill` with source `:coach`. Reorder returns the Planner's refusal or pushback as data.
- **Why:** one validation path means a tool cannot do what a button cannot. Trade-off: the tool surface only grows when a context function exists first.
- **Agent's role:** the agent wrote the tests first, including the foreign-skill and other-learner-id cases, then the module. · **Commits:** c0d3bb9 · **Looking back:** held. The editor endpoint (D20) reused the same dispatch, so it got the same checks and scoping without new code.

### D11. GitHub intake is deterministic, bounded and cached
- **When:** day 1 · **Area:** intake
- **Context:** the import must work with the AI off, survive a bad repo, and fit the 60 requests an hour GitHub allows without a token. Options: let the coach read GitHub; read it in code with no cache; read it in code and cache per username.
- **Choice:** `Switchback.GitHub` reads the account, repos, trees for the 10 latest non-fork repos, and manifests from the raw host, over Req. Per-repo reads run under `Task.Supervisor.async_stream_nolink` with a timeout and `on_timeout: :kill_task`, so a crash or hang skips that repo and reports it. Every size is capped (100 repos, 5000 tree entries, 200 KB a manifest) and the username is checked against GitHub's rules before it reaches a URL. A complete import is cached for an hour in `github_cache`, keyed by lowercase username; a partial one is not, so a retry can fill the gap.
- **Why:** the same account gives the same profile, a failing repo cannot take the page down, and a second import costs no quota. Trade-off: the cache stores the trimmed repo data, including manifests, as JSON.
- **Agent's role:** the agent chose to cache only complete imports and to keep a skipped repo's metadata, and wrote the failure row 13 and 14 tests first. · **Commits:** d51c5d3 · **Looking back:** held. One miss: the home stack was set only by this import until day 4, when it moved to the profile, so a CV or skills picked by hand set it too.

### D12. Look redesigned after owner review
- **When:** day 1, and again on day 3 (7 Dec) · **Area:** UX / design
- **Context:** I rejected the second look: too much data on screen, every section the same colour, no clear next step, and a large empty area beside the text. Options: trim it, a dashboard with a fixed sidebar, or a "technical book". On 7 Dec I rejected the built book too: an impeccable critique scored it 22/40 with 38 findings. Options then: a category-standard dashboard, a "computation pad", or a transit line.
- **Choice:** the Transit line: an anthracite top bar with the stage tabs and the goal, a true-grey ground, white cards with soft elevation, one line colour per skill family, signal red only for "you are here" and the one primary action, amber for estimates, levels as five-stop lines, Path drawn as a route of stations, and Source Sans 3 with tabular figures.
- **Why:** it is the product's own picture: each skill a station, what you know an interchange that saves time, the finish date an arrival. It keeps the route rows I called "clean and readable", and it fixes what the book got wrong: plum on everything, one surface for every job, and edits that saved on every click.
- **Agent's role:** the agent ran the critique, showed three directions side by side, built the screen mockups I approved, carried them out in TASK-110 to TASK-115, fixed all 38 findings, ran impeccable's finish review and verdict (ship), and rewrote DESIGN.md from the built app.
- **Commits:** 33c24b0 · 5ec9e35 · **Looking back:** the right look, and the one in the demo video. Later changes made the pages consistent rather than new, such as giving Goal and Gap analysis a stage each.

### D13. Role goals pick a stack
- **When:** day 2 · **Area:** product / goals
- **Context:** design 4 has role templates and stack templates as separate goals. I wanted "Backend engineer · Elixir", not a generic backend role.
- **Choice:** a role template plus a stack template from the same JSON. Skills are the union, once each, at the higher target level. Each role lists its own stacks, recommended first; the page offers only those, the rest behind "Other stacks", and a quiet "Any stack" keeps the plain role. Frontend and full-stack get framework stacks (React, Vue, Angular, Svelte; Svelte joins the overlay as in D5). The coach asks for the stack with reply buttons before set_goal, and sends any only after "No preference"; the server refuses a role with no stack.
- **Why:** a role says what you do and the stack says where. The goal stores the stack as its target, so the distance badge and the gap work unchanged.
- **Commits:** 376e03d · `git log --grep="Decision: D13"`

### D14. GitHub import reads your own private repos
- **When:** day 2 · **Area:** intake
- **Context:** my real import found 5 public repos and put every skill at level 1. My work is in private repos.
- **Choice:** when `GITHUB_TOKEN` belongs to the imported account (`GET /user`, any case), the listing is `GET /user/repos?affiliation=owner&visibility=all`; private manifests come through the contents API, never the raw host. That import skips the cache both ways, so no other import sees a private repo. Evidence says "includes private repos"; a thin import (under 5 repos scanned, or every skill at level 1) shows a one-line notice with Edit levels.
- **Why:** levels from five public repos misread a working engineer. Reading only the token owner's own repos keeps every other account public-only.
- **Commits:** 5e485d5

### D15. The coach knows which page you are on
- **When:** day 2 · **Area:** coach
- **Context:** the coach panel is one sticky conversation. On my second page it still showed "Updated your profile" from the first, and it did not know where I was.
- **Choice:** each page announces itself from a `:handle_params` hook on a PubSub topic named after its tab's socket (`transport_pid/1`), where the sticky coach listens. The panel opens with the page's 2-3 starter questions and a one-line note on what the coach can do there, and a page change adds a quiet "Now on Gap analysis" line with that page's starters; both are kept in the panel and never sent. Every message goes to the API as `[Page: Gap analysis]` plus your text; the panel shows only your text.
- **Why:** a page line inside the message keeps design 6.3's fixed system prompt, fixed tools and append-only history. A per-tab topic keeps two tabs, even of one learner, apart.
- **Commits:** `git log --grep="Decision: D15"`

### D16. Private repos are an operator opt-in, off by default
- **When:** day 2 · **Area:** intake
- **Context:** D14 read the token owner's private repos whenever that account was imported. On a published server, anyone typing the owner's name would get skills drawn from private repos.
- **Choice:** `GITHUB_READ_OWN_PRIVATE=true` (any case) turns D14 on; anything else or unset is off. Off, no `GET /user` call is made and the token only raises the rate limit. The UI says public repos; only the README mentions the opt-in.
- **Why:** the app has no sign-in, so it cannot tell the owner from a visitor. Off by default is safe for a published app, which should offer a GitHub sign-in instead; the opt-in keeps D14 for running Switchback for yourself.
- **Commits:** `git log --grep="Decision: D16"`

### D17. Levels follow a visible rubric of years, depth and recency
- **When:** day 2 · **Area:** product / profile
- **Context:** imports only estimate a level, and I asked whether years should count for seniority, not just code. Repo dates are a weak stand-in for years of use.
- **Choice:** one 1 to 5 rubric in `priv/data/level_rubric.json`: years, what was built and how recent, per level. Skill profile shows it on request, and each level label links to its line. The coach's fixed prompt carries the rubric text: it names the line an answer meets, asks for years and what was built when missing, and never sets a level from repo data alone. When the coach asks for years, the server builds its reply buttons from the same file, one per level, so Expert can always be picked. A CV's years come from its job dates, cited in the evidence; GitHub says "repos since 2019", never years.
- **Why:** years are one input, never the whole score. One file feeds the page, the prompt and the coach's year buttons, so they cannot disagree. The import's level rule stays as the starting estimate.
- **Commits:** `git log --grep="Decision: D17"`

### D18. Estimate, then confirm
- **When:** day 2 · **Area:** product / profile
- **Context:** imports and typed levels were saved as if final, and the coach could change a level without the person ever agreeing to it.
- **Choice:** every level from an import, a CV or the coach is an estimate until the person confirms it (the existing `confirmed` column carries the state; no migration is needed). A level the person sets or changes by hand on Skill profile is their own statement, so it is saved confirmed (owner critique F9, 2026-12-07); rows typed before that keep Estimate until "Confirm all". Skill profile marks estimates and offers "Check my levels with the coach" as a secondary beside the one primary, Continue to Goal & gap: a fixed starter, built from the estimates and their evidence, makes the coach state each estimate and its rubric line, ask for years and what was built, and call `update_profile` set with basis `answer` only after the person's reply, which marks the row confirmed; the coach has no confirm action of its own. The server checks one flag it sets itself: a basis `answer` confirms only in a run the server marked as a reply, which is any message the person types or clicks (a typed message or a reply button). Divider starters and the levels-check starter are not replies. It proves only that a person spoke in that run. It cannot prove the message answered a levels question, so the model can confirm a level on an unrelated message, and the prompt and the starter carry the rest. A narrower "levels check pending" gate (TASK-087 round 1) was tried and dropped: it saved answers to Skill profile starters ("Add a skill I use at work") as coach estimates, against the spec's "your answer" source (design lines 131 and 203). To narrow again, restore that gate (commit b454b60). Making `source/3` ignore the flag removes the person-spoke check entirely. An inferred coach change to a confirmed level makes it an estimate again. Every estimate row has its own Confirm, with the coach on or off, and the row editor holds the level control. Gap and Learning path use every level; Gap adds a quiet note linking to Skill profile.
- **Why:** an estimate should never pass for something the person said, and nothing changes silently. The instructions ride in the starter, so the system prompt stays fixed (D7, D15). The app still works without the coach.
- **Commits:** `git log --grep="Decision: D18"`

### D19. The skip check: the model gives a verdict, the engine sets the numbers
- **When:** day 2 · **Area:** product / coach
- **Context:** Gap analysis credited skipped hours from a generic prerequisite table, and nothing let a person show they already knew a skill.
- **Choice:** "Check what I can skip" starts a short coach check on a step that has a skip credit: a code piece, one question, then a verdict (`shown`, `partly`, `not_shown`) with the quoted words and a reason. The model never picks a percent: the engine maps the verdict (plus 15 points capped at 90, unchanged, or halved) and the check is stored per learner and skill. Plan versions now record their author, so history says who changed the path.
- **Why:** a model's number would be unrepeatable and unreviewable; a verdict with a quote is checkable by the person. Alternatives rejected: reading repository files (a private-code and token-cost problem, and code shows use, not recall), a fixed question bank (cannot cover custom skills), the model picking a percent. To reverse: drop the `skip_checks` table and the credit step; credits fall back to the generic estimate.
- **Commits:** `git log --grep="Decision: D19"`

### D20. The agent endpoint: hand-written, over the coach's tools
- **When:** day 3 · **Area:** coach / integrations
- **Context:** a coding agent should read the learner's path and report work with no API key on our side. No library was confirmed to follow the July 2026 revision of the Model Context Protocol, which dropped `initialize`, sessions and `ping` for `server/discover` and per-request headers; Tidewave hand-writes its own. Options: a hex package; a hand-written plug; a proxy to Tidewave.
- **Choice:** about 150 lines by hand, matching D9: `POST /mcp` takes the same bearer resume token as the JSON API, checks `Origin`, answers both handshakes, and sends five tools (`read_overview`, `search_skills`, `record_progress`, `record_skip_check`, and the editor-only `todays_session`) through `Coach.Tools.dispatch/4`, so D10's validation and scoping are shared. The learner comes only from the token. The editor's progress logs `source: :editor`. Its skip check forces that source and still requires the learner's own words, which the server cannot check against a reply. Plan versions it causes are stored as the editor's. Stateless: no session id.
- **Why:** the shapes come from the specification pages, not a dependency that may lag them, and a tool cannot do what a button cannot. Trade-off: we track the protocol ourselves. To reverse: delete the `/mcp` routes, `McpController` and `lib/switchback_web/mcp/`; the plugs and tools stay in use.
- **Commits:** `git log --grep="Decision: D20"`

## Anything else

Optional: known limitations, shortcuts you took because of the five-day window, or what you'd build next.
