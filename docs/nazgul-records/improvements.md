# Improvements backlog (proposals only)

- **red-run.sh and ExUnit (2026-12-07, Switchback GROUP-17 QA follow-up 7).** On an ExUnit failure the script writes "FAILED (exit 1) — the file exited non-zero without naming a case". It looks for `FAIL:` lines, and ExUnit prints `  1) test <name> (<Module>)`. So it can't tell a real red from a crash or a missing dependency. Proposals:
  - Parse ExUnit's numbered failure headers, and refuse to write an entry that names no case.
  - Let the project config pass env to the pre-change run (for example `MIX_DEPS_PATH`), since the detached worktree has no `deps/`.
  - Default `--project-root` to the task worktree when one exists, since before a merge the main tree still has the old tests.
