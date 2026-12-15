# Pruning an existing test suite

Use this when the user asks to audit, reduce, deduplicate, or speed up tests. The goal is a suite that catches the same real bugs with fewer, clearer tests, not a lower number for its own sake.

## 1. Find candidates

Read the tests and classify each suspicious one into a category:

| Category | Signs | Usual action |
|---|---|---|
| Tautological | Expected value computed with the code under test or its helpers; setup and assertion share the same object | Rewrite with literals, or delete |
| Mock-only | Asserts that a mock was rendered or called, with nothing about real behavior; fails only if the mock is removed | Delete, or replace with a test against the real component |
| Change detector | Asserts a constant, exact copy, CSS class or large snapshot; fails on every intentional change, never on a bug | Delete, or replace with a behavior test that depends on the value |
| Framework/library test | Verifies that the router routes, the ORM saves, the library parses | Delete |
| Smoke-only | Only checks "doesn't throw" / "not null" / "renders" | Delete if another test covers the path; otherwise add a real assertion |
| Redundant | Same path and same assertions as another test, often at another layer or as copy-pasted blocks with tiny input changes | Merge into one table-driven test, or delete the weaker one |
| Unrealistic | Inputs the types, schema or validation make impossible | Delete |
| Scratch leftover | Named `tmp`, `debug`, `test2`, or tests an intermediate step that no longer exists | Delete |
| Flaky | Fixed sleeps, shared state, order dependence | Fix the root cause or delete if it protects nothing |

Keep tests that look odd but encode a real past bug or a non-obvious requirement, even if they are ugly. Check `git log -S` / `git blame` on a test before proposing to delete it; a linked bug or incident is a reason to keep it.

## 2. Measure when you can

Static reading misses things. If the project can run them, use tooling to back up the list:

- **Mutation testing** shows which tests actually catch bugs and which tests catch exactly the same mutants as another test. Examples: StrykerJS (JS/TS), mutmut or cosmic-ray (Python), PIT (Java/JVM), cargo-mutants (Rust; cargo-test-prune builds a suggested minimal suite on top of it), go-mutesting (Go). Mutation runs are slow; scope them to the package in question.
- **Per-test coverage**: a test whose covered lines are a strict subset of another test's, and which kills no unique mutants, is a merge/delete candidate.
- **Timing**: list the slowest tests; slow tests with no unique protection are the cheapest wins.

Mutation scores show what a test can detect, not why it exists. A test documenting a requirement (for example, "never send data to third-party hosts") can be valuable even when it kills few mutants.

## 3. Propose, then act

Present a list grouped by category, one line per test: name, category, reason, and what (if anything) still covers that behavior. Do not delete anything until the user approves. After approved deletions and merges, run the full affected suite and report the before/after test count and runtime.

Never "prune" by weakening assertions, adding skips, or deleting tests that currently fail. A failing test is a bug report until proven otherwise.
