---
name: lean-tests
description: Keeps automated tests few, realistic and meaningful. Use whenever you are about to write, add, extend or change tests (after a feature, bug fix or refactor, or when asked to "add tests"/"cover this"), when deciding whether a change needs tests at all, when a test fails and you are tempted to edit it, and when asked to review, audit, slim down or prune a test suite.
metadata:
  version: "1.0.0"
---

# Lean tests

A test is a liability until it proves otherwise: someone has to read it, run it in CI, keep it in context, and update it on every intentional change. It earns its place only by catching a realistic bug that would otherwise slip through. Write the smallest set of tests a careful senior maintainer would keep after code review, and no more. Zero new tests is often the right answer.

Left alone, coding agents drift toward the opposite: many tests per small change, tests that restate the implementation, tests of mocks and libraries, impossible edge cases, and leftover scratch tests. Each of those costs reviewers time and makes the suite slower and more brittle without adding protection. This skill exists to counter that drift, not to discourage testing that matters.

## 1. Decide whether to test at all

Before writing any test, answer these three questions for the change in front of you:

1. **What realistic bug would this test catch?** Name a concrete production change that is a mistake (wrong branch, off-by-one, missing permission check, dropped field, wrong rounding), not a deliberate decision (a renamed label, a changed constant).
2. **Would that bug be silent?** If it breaks loudly and immediately (the page doesn't render, the build fails, the type checker complains, the endpoint 500s on first use), a test adds little. If it would quietly corrupt data, charge the wrong amount, leak records, or only surface weeks later in a cron job, it deserves a test.
3. **Is it already covered?** Search the existing tests first, including integration and end-to-end suites, not only the file next to the code. If a test already exercises this path, extend it or rely on it.

If you cannot answer the first question, do not write the test. The check you need is probably a type check, a build, running the code once, or looking at the UI.

**Usually worth a test:** non-trivial business rules and calculations with interacting conditions; authorization and data isolation; parsing or validating untrusted input; data migrations and anything that writes persistent state; money, time zones, and units; a bug that actually happened and could plausibly recur; contracts with critical external systems at your boundary.

**Usually not worth a test:** copy, styling, layout; plain wiring and configuration; getters, setters, constructors and pass-through functions that don't validate, transform or cause side effects; behavior of the framework, ORM, or third-party library; constants; logging; one-off scripts; code that is about to be deleted or is still being sketched out.

If the user, `CLAUDE.md`/`AGENTS.md`, or the project's process requires tests or TDD, follow that requirement, and still apply the quality rules below to whatever you write.

## 2. Keep the count proportional

- Default to the fewest tests that protect the risks you named. For a typical small change that means zero to a few cases. Many new tests for a small change is a signal to stop and consolidate, not a sign of thoroughness.
- Extend before adding. Add a row to an existing table-driven/parameterized test, or one assertion to an existing scenario, rather than a new test block or a new file.
- One behavior per test case, but not one test case per line of code. Don't test the same path again at another layer (unit plus integration plus E2E) unless each layer can catch something the others can't.
- Never add tests to raise coverage, the test count, or to make the work look finished.

## 3. Keep tests realistic

- Use inputs that can actually occur in this system. Don't test states the type system, schema, or upstream validation already make impossible, and don't build speculative edge-case matrices (every null/empty/negative/unicode combination) for internal functions that only receive trusted data.
- Do test edge cases at real boundaries: user input, external APIs, files, and other places where bad data actually arrives.
- Prefer real collaborators over mocks. Mock only what is slow, non-deterministic or external (network, clock, payment provider), and make the fake mirror the real data shape. If mock setup is larger than the test, write an integration-style test with real components instead.
- Never assert on the mock itself (that it was rendered, that it exists). That tests your test, not the code.

## 4. Make each test able to fail

- **Assert behavior through the public interface**: return values, persisted state, emitted events, HTTP responses, what the user sees. Don't assert private structure or call sequences unless the call is the contract (for example, "the email is sent exactly once").
- **Derive expected values independently.** Use hand-written literals or fixtures. An expectation computed with the same function or helper as the code under test always passes.
- **No change detectors.** A test that only fails when someone changes a constant, a message string, or markup on purpose sleeps through real bugs and fires on every redesign. Test the behavior that depends on the value instead. Avoid snapshots of large or incidental output.
- **No smoke-only tests.** "It doesn't throw" or "the result is not null" is not an assertion about the business rule.
- **Deterministic and isolated.** No fixed sleeps (wait for a condition), no shared mutable state between tests, no dependence on test order or wall-clock time.
- **Watch it fail once.** For a new test, either write it before the fix and see it fail for the right reason, or temporarily break the production code (flip the condition, return the default), confirm the test goes red, then revert. A test you have never seen fail may be tautological.

## 5. Keep the tests honest

When a test fails, assume the code is wrong until you have evidence the test is wrong.

- Do not delete, skip, loosen (exact value to "truthy", specific error to any error), or rewrite a failing test to make it pass. If you believe the test itself is wrong or outdated, change it only when the reason is clear, and state the reason explicitly in your report so the user can check it.
- Do not special-case test inputs, hard-code expected outputs, or detect the test environment in production code. The solution has to work for all valid inputs, not just the ones in the tests.
- If a requirement looks impossible or the tests contradict each other, stop and say so instead of forcing them green.

Reducing test count never justifies weakening an assertion that protects something real.

## 6. Clean up scratch work

Throwaway checks you run to understand the code or debug (ad-hoc scripts, temporary test files, `console.log` probes) are not part of the deliverable. Put them in a temp location or delete them before finishing; never leave them in the suite where they will run forever.

## 7. Before you finish: review your own tests

For every test you added or changed, ask:

- Would it fail if I introduced the bug it is meant to catch? (Mentally mutate the code: wrong constant, wrong branch, missing side effect, default return, missing validation.)
- Does it duplicate something an existing test already catches?
- Would a reviewer ask "why does this exist?" If you can't answer in one sentence, delete it.

Then run the smallest relevant set of existing checks (affected tests, type check, lint, build), broadening only if the change's scope or a failure justifies it. Don't re-run unchanged suites once they've passed.

Report briefly, for example:

```
Tests: added 2, extended 1
- rejects refund above original charge (would silently over-refund)
- cross-tenant invoice read returns 404 (data leak)
- extended pricing table with the stacked-discount case
Verified: affected unit tests, type check, ran the checkout flow locally
Deliberately not tested: button copy change, new config flag wiring
```

Saying what you chose not to test, and why, is part of the job; it is not a gap to apologize for.

## Pruning an existing suite

When asked to audit, slim down, or speed up a test suite, read [references/pruning.md](references/pruning.md). Short version: identify redundant, tautological, change-detector and mock-only tests, propose a deletion or merge list with a reason per test, and delete only after the user agrees.

## Examples of the judgment

- **Button label or spacing change** → check the rendered result; no new test, no snapshot.
- **Discount calculation with stacking rules** → add one row per realistic rule interaction to the existing pricing table test, with literal expected totals.
- **Permission fix that could expose another tenant's records** → one focused regression test through the real endpoint, seen failing before the fix.
- **Refactor with unchanged behavior and decent coverage** → run the existing tests; add nothing.
- **New thin CRUD endpoint on top of the ORM** → no unit tests for the ORM calls; if there is real validation or authorization, one test per rule at the HTTP level.
- **A test fails after your change** → investigate the code first; if the test encoded an old, intentionally changed requirement, update it and say so in the report.
