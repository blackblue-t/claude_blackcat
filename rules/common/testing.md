# Testing Requirements

## What to Test

| Code | Test |
|---|---|
| Calculation, parsing, decisions, permissions, money | Unit tests, written first, every branch and error path |
| API endpoints, database, external services | Integration tests |
| Critical user flows (login, checkout) | E2E |
| Config, getters, pass-through functions, screen layout | None (check screens by screenshot) |

No project-wide coverage target; if the project's CI has one, follow it.

## How Much to Run

- While coding: only the test file being worked on
- Before review: tests related to the changed files
- Before merging to the main branch (or pushing it): the full suite, once
- Full suite right away: dependencies, build/test config, schema or migrations, shared fixtures, or no related test found

## Test-Driven Development

For the first row above:
1. Write test first (RED)
2. Run test - it should FAIL
3. Write minimal implementation (GREEN)
4. Run test - it should PASS
5. Refactor (IMPROVE)
6. Check for untested branches

## Troubleshooting Test Failures

1. Use **bug-investigator** agent when the cause is unclear
2. Check test isolation
3. Verify mocks are correct
4. Fix implementation, not tests (unless tests are wrong)

## Agent Support

- **test-automation-engineer** - adds tests to existing risky code; new features are tested by whoever writes them
