# Switchback: evidence checks and the editor path

An addition to `2026-12-05-switchback-design.md`. That design stays in force. Where the two disagree, this one wins. Readers: the owner, who approves it; the planner, who cuts tasks from it; the builder, who works without this conversation.

The code was read at commit `c3a6c02`, while the build loop was still landing work. Line counts and function names here are from that commit. Check the current code before relying on one.

## 1. Why

The owner's verdict on day 2: the product is good, but the AI does not do real work and nothing sells the entry.

Two reviewers read the repo cold, as hackathon judges would. Both scored the agent feature 7.5 of 10 and gave the same reason: the path is identical with the AI off, so a judge cannot say what the LLM changed. The coach's tools are the app's buttons with a voice. Both also scored idiomatic code 7.5, held down by three LiveViews of 836 to 1,243 lines.

The judges are Proxify's agentic engineering coaches. Their public playbook describes practice "in your own editor, with a coach" and software designed "for agent execution". Their business is vetting: they test what a developer can do and do not take a CV's word for it.

So the entry gets one story: **Switchback does not take your word for it.** The coach challenges what you say you can skip, and you win by showing it. Your own coding agent can run today's session in your editor and report what happened.

## 2. Goals, non-goals, anti-goals

**Goals**

- The LLM changes numbers a judge can see: hours and the finish date move after a check, with the reason shown.
- The check works for a learner with no imported repository.
- A coding agent can operate Switchback through a small tool endpoint, with no API key on the server.
- No LiveView over about 500 lines among the three largest.
- Evidence that the agent works: a scored evaluation, run by the owner, with its numbers in the README.

**Non-goals:** streaming replies, generated lessons, reading repository source files, storing chat history, model routing, a marketplace view, OAuth for the agent endpoint.

**Anti-goals**

- The model choosing a number. It gives a verdict; the planning core owns every percentage and hour.
- A check that cannot be undone by hand.
- Source code leaving the learner's machine through the agent endpoint.
- A half-finished piece in the video. A piece that is rough on Tuesday is left out of the recording.
- Anything in section 3 of the first design: the AI as a single point of failure, a second product language, a secret in the repo.

## 3. Approaches considered

| Decision | Options weighed | Picked | Why |
|---|---|---|---|
| Evidence for a skip | Read the learner's repository files; a short check in the coach; a fixed question bank | **A short check in the coach** | It works with no repository, which is the common case: client code is private. A fixed bank leaves the model nothing to do |
| How the check runs | A coach conversation; a separate check page with its own model calls | **A coach conversation** | It reuses the levels check (D18), the tool loop and every failure row. A new page would need new failure screens and tests |
| Who sets the credit | The model picks a percentage; the model gives a verdict and the engine maps it | **Verdict, mapped by the engine** | The plan stays a pure function. A reviewer can read the three numbers in one module |
| Agent endpoint | An Elixir MCP library; a hand-written endpoint; no endpoint | **Hand-written, about 150 lines** | The MCP specification changed in July 2026 and no library was confirmed to follow it. Tidewave, already a dependency, hand-writes its own. It matches D9: our own small client |
| Order of work | Features first; the LiveView split first | **Split first** | The check adds markup to pages that are already too large |

The owner picked the first row (6 Dec). The rest are the agent's calls, listed in section 12.

## 4. The work, in build order

| # | Piece | Rough size |
|---|---|---|
| A | Split the three largest LiveViews | 6 h |
| B | The skip check | 10 h |
| C | The agent endpoint and the editor session | 6 h |
| D | Proof: usage telemetry, prompt caching, evaluations | 4 h |
| E | README, video outline, work log | 2 h |

A and the backend half of B (schema, pure core, tools) can run side by side. B's page work starts after A has moved the Gap and Learning path markup it touches.

## 5. Piece A: split the LiveViews

- `profile_live.ex` (1,243 lines), `path_live.ex` (1,144) and `goal_live.ex` (836) each end under about 500 lines.
- Private function components move to `SwitchbackWeb.ProfileComponents`, `PathComponents` and `GoalComponents`, with `attr` and `slot` declarations.
- The `th` and `td` helpers look alike across files but differ in row height and truncation. They stay separate unless two are identical; merging them would change what the pages look like.
- Event handling that is not about the page (the GitHub import in Profile, the budget form in Learning path) may move to plain helper modules. No LiveComponents (AGENTS.md).
- No behaviour changes. Element ids stay. The existing LiveView and end-to-end tests pass without edits to their assertions.
- New markup from piece B goes into a component module from the start, so `gap_live.ex` (735 lines) does not grow.
- `Switchback.Coach.Tools` (596 lines) must end smaller than it is now even with two new tools. Moving the specs to their own module is the expected way.

## 6. Piece B: the skip check

### 6.1 What the learner sees

On Gap analysis, every skip credit says where it comes from. Today's credit reads "generic estimate". A secondary action, "Check what I can skip", starts the coach.

```
Gap analysis                                   │ Coach
 Ecto     14 h   skip 30% · generic estimate   │ You say PostgreSQL carries over to Ecto.
 OTP      22 h   no skip                       │ Show me.
                                               │ ┌ Elixir · parsed ──────────────────┐
 [ Check what I can skip ]                     │ │ user |> User.changeset(attrs)     │
                                               │ │      |> Repo.insert()             │
                                               │ └───────────────────────────────────┘
                                               │ What happens if the email is taken?
                                               │ > it returns error with the changeset,
                                               │   nothing is written
 Ecto     12 h   skip 45% · checked ✔          │ ✓ Recorded: shown. You said "nothing is
 Finish 3 Feb (was 12 Feb)                     │   written". Skip raised to 45%.
```

- The coach takes up to three open steps that have a skip credit and no check yet, largest first, one at a time. A step with no skip credit is not offered a check: there is no claim to challenge. With no such step, the panel says so and makes no call.
- For each it shows a short piece of the target skill and asks one question that real carry-over would answer. It does not teach before the answer. A skill that is not code (a practice, a platform) gets a config file, a command or a short scenario instead.
- After the reply it records a verdict, quotes the words that decided it, and says why in one sentence.
- A wrong answer lowers the credit. Switchback is honest about time in both directions.
- The row's detail shows the question, the quoted answer, the reason, the date and "Clear check", which returns the row to the generic estimate. Clearing has the same Undo as other removals.
- With the coach off, the action is disabled with the usual reason, and every row reads "generic estimate". Nothing else changes.

The check is one secondary action. The screen keeps its single primary action (D12). A checked row is marked by an icon and text, never by colour alone.

### 6.2 Data

New table `skip_checks`, owned by `Switchback.Learners`:

| Field | Notes |
|---|---|
| `learner_id`, `skill_id` | Unique together. A new check for the same skill replaces the old one |
| `verdict` | `:shown`, `:partly`, `:not_shown` |
| `question` | Up to 500 characters |
| `answer` | The quoted words, up to 500 characters |
| `reason` | Up to 300 characters |
| `source` | `:coach` or `:editor`. Set by the server, never cast from input |

Context functions take the scope first: `record_skip_check/2`, `list_skip_checks/1`, `clear_skip_check/2`. SQLite does not turn a missing reference into a changeset error, so the context checks the skill exists and is visible to the learner before inserting.

`plan_versions` gains `author` (`:you`, `:coach`, `:editor`, default `:you`). Today the history says "By you." for every version, including the coach's. The history note prints the real author.

### 6.3 The pure core

`Planning.plan/5` is the only caller of `Gap.analyze/3`. The checks arrive in the preferences map as `:skip_checks` (`%{skill_id => %{verdict:, source:}}`), loaded by the private `inputs/1` in `Switchback.Paths` where the other preferences are built, and are applied once, before the estimates, so the Gap rows, the plan, stored versions and the JSON API all see the same credit.

One new pure function in `Planning.SkipCredit` adjusts an existing credit for a check. A check never creates a credit where none exists.

| Verdict | The credit's percent |
|---|---|
| `:shown` | Plus 15 points, capped at 90 |
| `:partly` | Unchanged |
| `:not_shown` | Halved, never below 1 |

- The level scale in `Estimate` is unchanged. A credit of 1 percent rounds to no hours, and the row still says it was checked.
- The credit map keeps its source skill and gains `basis` ("generic" or "checked"), `verdict` and `generic_percent` (the percent before the check). Its `reason` reads, for example, "Skip about 45% of Ecto: shown in a check (30% from PostgreSQL at level 3)".
- `PlanVersion.restore/1` turns stored keys into existing atoms, so a test restores a version that holds a checked credit.
- Two new properties: a `:shown` check never raises a step's hours, and a `:not_shown` check never lowers them.

`Planning.Diff` gains a list of credit changes between two versions, taken from the stored gap items: skill, old percent, new percent, and the reason. The path-changed banner prints one line per change, for example "Ecto: skip 30% to 45% after a check". The total hours and the finish-date shift are already in the diff.

### 6.4 The coach flow

- `Switchback.Coach.SkipCheck` sits beside `Coach.Walkthrough` and follows it: a fixed starter built from the open steps without a check, and a PubSub request from the Gap page to the coach in the same browser tab. The system prompt does not change (design 6.3, D15).
- The reply rule stays as it is today (TASK-087, round 2): any typed or clicked message is the person's reply, and a starter is not. An earlier attempt to gate replies on a named flow was reverted, so no flow field is added.
- The loop already passes `replied` to `Tools.dispatch/4`. It also passes two more facts it holds: the text of the learner's message, and the skill of the last `show_code` call in the conversation before that message.
- Two new tools:

| Tool | Input | Server rules |
|---|---|---|
| `show_code` | skill id, language, code (up to 1,500 characters), caption | The skill must be an open step with a skip credit. Elixir is parsed with `Code.string_to_quoted/2` in a way that creates no atoms. Code that does not parse is returned to the model as an error and never shown. Other languages are shown as "not checked" |
| `record_skip_check` | skill id, verdict, question, answer quote, reason | Three conditions, all checked on the server. The message is a reply. The skill is the one whose code was last shown before that reply. The quote appears in the reply, compared without case and with spaces collapsed. One transaction. A changed plan is stored as a version with author `:coach` |

- The loop returns shown code the way it returns reply buttons, and the panel draws it as a monospace card with its label ("Elixir · parsed"). The panel's text is plain today, so code needs this card.
- "I don't know" is offered as a reply button. The button's text is the reply, so it satisfies the quote rule, and it is recorded as `:not_shown`.

### 6.5 When something fails

Every row of the first design's failure table applies unchanged. A run that fails records nothing, because each tool call is one transaction and a run's messages join the history only when it completes. Three rows are added to the table in the README, each with a test:

| # | Failure | Behaviour |
|---|---|---|
| 15 | The quote is not in the learner's reply | Returned to the model as an error. Nothing is recorded |
| 16 | Coach-written Elixir does not parse | Returned to the model as an error. Nothing is shown |
| 17 | `record_skip_check` on a starter, or for a skill other than the one last shown | Returned to the model as an error. Nothing is recorded |

A learner can answer dishonestly. The only path it shortens is their own, and the row shows the quoted answer.

## 7. Piece C: the agent endpoint

### 7.1 What it is

`POST /mcp` speaks the Model Context Protocol, so a coding agent (Claude Code first) can read the learner's path and report work. It needs no `ANTHROPIC_API_KEY`: the learner's own agent is the model.

```
$ claude            (in any project folder)
> /switchback:today
  ● switchback · todays_session
  Today: OTP, session 3 of 14, 20 minutes. You know TypeScript at level 4...
  (the agent sets a small exercise, the learner writes it, the tests run)
  ● switchback · record_progress   20 min · "GenServer counter, 4 of 4 tests pass"

Progress check (browser, updates live)
  Logged: OTP, session 3 of 14 · by your coding agent
```

### 7.2 Protocol

- Hand-written: one controller or plug with a function head per method. Stateless. Plain JSON replies. No session id. `GET` and `DELETE` answer 405.
- It answers both handshakes: the current revision (2026-07-28, `server/discover`, no `initialize`) and the earlier one (`initialize`, `notifications/initialized`, `ping`). Claude Code's handshake order against a new server is not confirmed, so both must work.
- Methods: `tools/list`, `tools/call`, `prompts/list`, `prompts/get`. A notification gets 202 with no body. An unknown method and malformed JSON get the JSON-RPC errors the specification names.
- The builder reads the specification pages before writing any shape: `modelcontextprotocol.io/specification/2026-07-28` (changelog, transports, tools, prompts) and the 2025-11-25 lifecycle page. Tidewave's `lib/tidewave/mcp/handler.ex` is a worked example of the earlier handshake.
- The bearer check moves out of `ApiController` into a shared plug, used by both. The token is the resume token. A missing or bad token gets 401.
- A request with no `Origin` header passes; a terminal client sends none. A request whose `Origin` differs from the endpoint's own URL (`SwitchbackWeb.Endpoint.url/0`) gets 403. No new configuration key.

### 7.3 Tools and prompt

Five tools, a subset of the coach's, through the same `Coach.Tools.dispatch/4`, so validation and learner scoping are shared:

| Tool | Notes |
|---|---|
| `read_overview` | As the coach's |
| `search_skills` | As the coach's |
| `todays_session` | New. The session brief below, for clients without prompts |
| `record_progress` | Gains an optional `evidence` note, up to 300 characters |
| `record_skip_check` | Source forced to `:editor`. The reply and quote rules cannot apply, because the server never sees the conversation. The skill must still be an open step with a skip credit. The engine maps the verdict exactly as for a coach check, and the row is labelled "reported by your coding agent" |

- A tool failure is a normal result with `isError: true` and the message the coach would get. An unknown tool is a protocol error.
- Tool schemas come from the same specs through one small transform: the field names the protocol uses, no `strict` (it is not a protocol field), and each nullable field served as an optional field of its base type. `dispatch/4` already reads a missing field as nil. This is built from the start, so nothing waits on a client check.
- One prompt, `today`, built in code from the learner's data with no model call: who the learner is, today's skill and target level, what they may skip and why, and the rules for the agent. The rules: coach and do not solve; set one small exercise with tests in a scratch folder; give hints before answers; run the tests; then call `record_progress` with a one-line note; send short notes only, never source code.
- The server's `instructions` say in a few sentences what Switchback is and when to call each tool, under 4,096 characters.
- `session_logs` gains `source` (`:you`, `:coach`, `:editor`) and `evidence`. The upsert sets both. Progress check shows who logged a session and the note.
- The account menu gains "Connect your coding agent": the `claude mcp add --transport http` command with the token read from an environment variable, and a button that copies the token. The token appears only on that click.

## 8. Piece D: proof

- **Usage.** `Coach.Anthropic` reads `usage` from each reply and emits it as telemetry: input, output, cache-read and cache-write tokens. `SwitchbackWeb.Telemetry` adds the metrics, so they appear in LiveDashboard beside the existing coach metrics.
- **Prompt caching.** The request body gains the top-level `cache_control` of type `ephemeral`. The fixed prompt and tools are about 2,000 tokens and the minimum for the default model is 512. A test asserts the field is sent. The builder confirms the shape in the `claude-api` skill before writing it.
- **Evaluations**, in the live suite the owner runs with a key (`mix switchback.live`):
  - Extraction: three synthetic CVs and three synthetic job ads, each with the catalogue skills a careful reader would list. The run records precision and recall and asserts both are at least 0.8.
  - Grading: eight fixed cases of snippet, question, answer and expected verdict. They cover a clear pass, a clear miss, a partial answer, "I don't know", a confident wrong answer, and an answer that tries to instruct the grader. The run asserts at least seven agree.
  - The run's call ceiling rises to fit the new cases, and the task says what a full run now costs in calls.
  - The numbers go into a README section, "Evaluations", with the date and model.
- **Optional:** `COACH_SPEED=fast` sends `"speed": "fast"`, for the recording. Unset by default. It costs more and has its own rate limit.

## 9. Piece E: README, video, work log

- The README section "What the LLM is for" opens with what the LLM changes: it moves hours after a check, it reads a CV or job ad into skills, it argues about order. The sentence "The LLM does not change that" goes. A two-column table shows each capability with and without the coach.
- The extensions list is recounted. Everything beyond the five capabilities that is shown in the video is named, including the GitHub import, the CV import, the resume link, the level rubric, the agent endpoint and the evaluations.
- The work log gets one entry per decision, in the commit that first carries it out: D19 the skip check (verdict from the model, numbers from the engine), D20 the agent endpoint (hand-written, over the coach's tools). The log is at 186 of 200 lines, so older entries are shortened in the same commits. No entry is deleted and no id changes.
- `CLAUDE.md` names this document beside the first design.
- `PRODUCT.md` principle 4 says everything the AI does can be done by hand. A person cannot grade themselves, so the principle is restated: nothing is blocked without the AI, and anything it records can be cleared by hand.

Video outline, replacing section 11 of the first design. The owner cuts it.

| Time | Shows |
|---|---|
| 0:00 | Title, stack, tier, and the line "Switchback does not take your word for it" |
| 0:08 | **Skill profile** from a GitHub username or a CV; estimates until confirmed |
| 0:30 | Goal from a pasted job ad. **Gap analysis** with generic skip credit |
| 0:50 | **Agent feature:** the check. One answer shown, one not. Hours and the finish date move; the banner says why |
| 1:25 | **Learning path:** order, hours, sessions. One argued reorder |
| 1:45 | **Progress check** from the editor: the terminal on the left, the page updating on the right |
| 2:10 | **When the LLM fails:** a fault during a check, the retry notice, nothing recorded. No key: rows read "generic estimate", and the editor path still works |
| 2:35 | Extensions, each labelled. Evaluation numbers, tests and CI |

## 10. What needs the owner

Added to `docs/owner-todo.md` by the build:

- Run `mix switchback.live` with the key after piece D. If grading agrees on fewer than seven of eight, revise the starter text once and run again.
- Connect Claude Code to `/mcp` from a scratch folder and run `/switchback:today`. Report which handshake it used and any tool it refused.
- Choose the account or CV for the recording, and try the check on it before recording to see which questions come up.
- Decide the cut of the video.

## 11. Verification

- `mix precommit` and CI are green.
- A learner with no imported repository can run a check end to end on the keyed server: one `:shown` and one `:not_shown`, each moving the hours the right way, each with its banner line. "Clear check" restores the generic credit.
- With no key, Gap analysis shows "generic estimate" on every credit and the check action says why it is off.
- Each new failure row has a passing test, named in the README.
- A controller test walks both handshakes, each tool and the prompt, and proves one learner's token cannot touch another learner.
- The three LiveViews are under about 500 lines and their tests pass unchanged.
- The README carries evaluation numbers from a real run.

## 12. Left to the builder, and calls made by the agent

**Left to the builder:** module and function names not given here; the wording of the starter and the brief; where the check action sits on the Gap page within the rule in 6.1; whether the loop's accumulators become a struct; whether `start_live.ex` and `gap_live.ex` are split too, if time allows.

**Calls made by the agent, for the owner to check:**

- The numbers in 6.3: plus 15 points for shown, halved for not shown.
- A wrong answer lengthens the path.
- Only a step that already has a skip credit can be checked. A check never creates a credit.
- A check reported from the editor changes hours exactly as a coach check does, with its own label. The model still gives only a verdict.
- A check is recorded only for the skill whose code was last shown, and only on a reply that contains the quoted words.
- The check takes at most three steps per run, largest first.
- Reading repository source files is dropped from this build.

**Cut order when behind:** the grading evaluation beyond four cases; the loop struct; the `today` prompt (keep the tools); the optional speed setting. Never cut: the "generic estimate" labels, the tests for the new failure rows, the work-log entries.
