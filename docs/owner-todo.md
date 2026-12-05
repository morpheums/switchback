# Owner to-do

Where the build agent leaves things that need the owner. Newest at the bottom. Remove an item once it is handled.

## Before submission

- The scrub script only knows patterns and listed terms. On day 1 it passed a log that still named a private GitHub project, which only a read caught. So read before committing, above all the output of commands that touch GitHub or folders outside this repo.
- Run `elixir scripts/scrub_session_logs.exs`, skim the new files in `.session-logs/scrubbed/`, add anything private to `.session-logs/scrub-terms.txt` (never committed), then `git add -f .session-logs/scrubbed` and commit. A commit cannot be taken back.
- Nazgul's plan and task records are not in git (local mode). If you want judges to see them, copy them into `docs/` after checking them for paths.
- Rule question: your own plugins (nazgul, agent-comment-lint) are allowed only if they are public and other people already use them.

## Skills and plugins outside the allowed list (2026-12-05, build start)

- Visible in this session and not used by the build: the `dataviz` skill, the `claude-platform` docs plugin and the `easel` chart plugin. I could not tell whether these ship with Claude Code, so they are listed here for you to check.

## Look at the revised reference page (TASK-005, impeccable pass)

- Open `docs/design/learning-path.png`, or `docs/design/learning-path.html` in a browser once TASK-005 is merged. Judge whether the dashed "time saved by what you know" outline in each schedule bar reads at a glance. That is the new hero idea.
- Known rough edges, to be handled in the designer review (TASK-006):
  - at 40 minutes a day the saving label is too narrow to show (the tooltip still has it);
  - the 25% hatch for "weeks you get back" is loud at 40 minutes;
  - there is empty space beside the goal title next to the taller Today panel;
  - the RabbitMQ date label grazes the finish line.

## Designer review (TASK-006)

- Look over `DESIGN.md` and `docs/design/improvements.md` (37 UX items, four rough edges fixed in the reference page); strike any item you do not want before the UI tasks build it.
