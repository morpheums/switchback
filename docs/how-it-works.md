# How it works

## What the LLM is for

The LLM does three things. It moves your hours after a check of your own work. It reads a CV or a job ad into skills. It argues about order.

The engine still owns every number. The gap, the time estimate, the plan and the schedule are plain Elixir, and the same input always gives the same path. The model gives a verdict ("shown", "partly" or "not shown"). The planning core maps that verdict to hours (D19).

| Capability | With the coach | Without it (no key) |
|---|---|---|
| Skip credit on a step | A check of your own work moves it: hours and the finish date change, and a banner says why | Labelled "generic estimate". The check is off and says why |
| CV and job ad | Read into profile skills and goal skills | Type the skills by hand |
| Order | Argued, with the reason and the two legitimate routes | Move steps by hand. Hard prerequisites still hold |
| Progress | Recorded in the chat | Recorded by hand. The editor path still works |

The coach is a Claude model with tools. It operates the app the way the buttons do:

- After a GitHub import it reads the overview and asks only about weak or conflicting points (a work skill missing from public code, a skill untouched for years), one question at a time with reply buttons.
- It turns a pasted CV into profile skills, and a pasted job ad into goal skills.
- It checks a skip credit. It shows a short piece of code, asks one question, and records a verdict only with words quoted from your reply. The engine then moves the hours. "Clear check" restores the generic credit.
- It argues about order. A move against a hard prerequisite is refused with the chain and the two legitimate routes (mark the prerequisite as known, or drop the dependent skill). A move against a recommended order gets one pushback with the reason, then goes through if you insist.
- It sets the time budget and records progress, and the path replans live while it works.
- It knows which page you are on. Each message you send goes with a short `[Page: Gap analysis]` line, the panel opens with two or three starter questions for the page, and moving to another page shows "Now on Gap analysis" with that page's starters. The conversation carries on across pages.

Its 13 tools (`lib/switchback/coach/tool_specs.ex`, run by `lib/switchback/coach/tools.ex`) call the same context functions and changesets as the pages, for the signed-in learner only. A result that came from the coach is labelled with its source. A run stops after 8 model turns or 2 minutes. Requests use automatic prompt caching, and the token counts are in the coach metrics (see Extensions).

Without a key the coach panel says "AI coach is off: ANTHROPIC_API_KEY is not set." and makes no request. With a rejected key it says "The API key was rejected." and stays off until "Try again". Either way every page still works by hand.

## The five capabilities

| Capability | Page | Where to look |
|---|---|---|
| Skill profile | Start, Profile, Goal | `Switchback.Learners`, `Switchback.Intake` (GitHub signals and evidence), `lib/switchback_web/live/start_live.ex`, `profile_live.ex`, `goal_live.ex` |
| Gap analysis | Gap | `Switchback.Planning.Gap`, `Planning.SkipCredit` (what you can skip from a related skill), `Planning.Layout` (route rows), `lib/switchback_web/live/gap_live.ex` |
| Learning path | Learning path | `Switchback.Planning.Planner`, `Planning.Estimate` (hours), `Planning.Schedule` (sessions and dates), `lib/switchback_web/live/path_live.ex` |
| Progress check | Progress | `Switchback.Paths` (sessions, step completion, versions), `Planning.Diff` (what changed and why), `lib/switchback_web/live/progress_live.ex` |
| Agent feature | Coach panel on every page | `Switchback.Coach.Loop`, `Coach.Tools`, `Coach.Anthropic`, `Coach.Retry`, `lib/switchback_web/live/coach_live.ex` |

## Limits

- GitHub import reads public repositories only, by default. With `GITHUB_READ_OWN_PRIVATE=true` it also reads your own private ones when `GITHUB_TOKEN` belongs to the account you import (checked with `GET /user`); without it, no `GET /user` call is made and the token only raises the rate limit. The app has no sign-in, so anyone using that server who imports that account would see skills drawn from those private repos: that is why it is off by default and meant only for a server you run for yourself. A published app should offer a GitHub sign-in instead (not built). An own import is never cached; evidence from a private repo says "includes private repos".
- After a thin import (under 5 repos scanned, or every skill at level 1) Skill profile says the levels may read low and offers Edit levels.
- Levels follow one 1 to 5 rubric (`priv/data/level_rubric.json`): years, what was built and how recent. Skill profile shows it under "What the levels mean", the coach's system prompt carries the same text, and the coach's year reply buttons are built from it, one per level. An import's level is only an estimate: repo dates are a hint ("repos since 2019"), and a CV's years come from its job dates. Every level from an import, a CV or the coach is an estimate until you confirm it, and a level you set by hand is saved confirmed; "Check my levels with the coach" walks through the estimates and the coach sets a level only after you confirm it. Every estimate row has its own Confirm, with the coach on or off.
- The home stack is the stack most of your own repos are in, after a GitHub import. Without one it is the stack of the language your profile rates highest, from a CV, your answers or by hand; it sets the distance and its hours factor. A profile with no language in the tiers table has none.
- Without `GITHUB_TOKEN`, GitHub allows 60 API requests an hour. A rate-limited import says when the limit resets; manual entry still works.
- A complete public import is cached per username for an hour. It reads up to 100 repos and scans the 10 most recently pushed non-fork repos for manifests.
