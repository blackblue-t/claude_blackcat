# Agent Orchestration

Subagents live in `.claude/agents/`. Send work there when the process is long and
the answer is short; keep back-and-forth with the user in the main session.

| Agent | When to Use |
|-------|-------------|
| code-finder | Locate code, callers, impact |
| check-runner | Run build, types, lint, tests |
| bug-investigator | Cause of a runtime bug is unclear, or two fixes failed |
| conflict-resolver | A merge or rebase stopped on conflicts |
| security-infrastructure-auditor | Auth, permissions, payments, secrets, external input |
| architect | New subsystem, technology choice, data model change |
| documentation-specialist | API, env vars, commands or layout changed |

Optional (`blackcat --team`): planner, build-error-resolver, code-quality-specialist,
test-automation-engineer, refactor-cleaner, e2e-validation-specialist,
deployment-expert, skill-curator.

## Rules

- A subagent sees none of the conversation. Put the goal, the files and what was
  already tried in the prompt.
- Independent read-only questions may run in parallel. Never let two agents edit
  the same files.
- One or two files answer the question? Read them yourself.
