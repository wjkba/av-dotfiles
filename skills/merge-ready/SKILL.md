---
name: merge-ready
description: Pre-merge gate for a finished feature branch or PR. Checks that it does what the task asked, has no real blocking bugs, is safe to ship to production and passes the repo's gates, then gives a merge verdict. Use when the user asks "review przed PR/merge", "czy gotowe do merge", "czy mogę wystawiać PR", "daj zielone światło", "is it safe and ready to merge", "review, test, repeat", or passes a PR number/URL to judge.
argument-hint: "[PR#|URL|branch] [ticket URL] [fix] [quick|deep] [cross]"
metadata:
  version: "0.4.0-av"
---

# Merge ready

Answer one question with evidence: **can this be merged and deployed today?**
Not "is the code perfect". A good run finds the few things that would hurt
after merge (wrong behaviour, broken flow, data or permission damage, failing
CI) and stays quiet about the rest.

The author of the change is the worst reviewer of it: it shares the author's
blind spots and grades its own summary. So the judging is done by reviewers
with fresh context, and the author session's job is to gather the facts,
run things, verify the findings and report.

## Arguments

- target: PR number/URL, branch name, or nothing (= current branch vs its base).
- ticket: Linear/GitHub issue URL. If missing, take `ONS-123`-style keys from
  the branch name, commits or PR body. If there is no ticket, the intent is
  whatever the user said in this conversation; ask only if nothing exists.
- `fix`: after the report, fix blockers and "fix before merge" items, then
  re-check (section 6). Without it, report and stop: the user picks fixes.
- `quick` / `deep`: force the low / high risk tier (section 1, step 4)
  instead of inferring it.
- `cross`: add a reviewer on another model family (`subagent` with a model
  from a different provider than the other reviewers). Off by default: in 2026
  studies a second model reviewing Claude-written code added little recall and
  sometimes made fixes worse, so treat its output as hints to verify.

## 0. Repo profile

Look for `profiles/<repo-name>.md` next to this file (repo name = basename of
the `origin` remote). It lists the gates, how to run the app, data sources and
known CI traps. Without a profile, discover the same from CI workflows,
`AGENTS.md`/`CLAUDE.md`, `package.json` scripts and the check config, and
offer at the end to save a profile.

## 1. Scope (author session, ~5 tool calls)

1. Resolve base and head: `git fetch origin`, base = `git merge-base origin/<default> HEAD`
   (or the PR's base). Work only from `base...head`; never review the working
   tree by accident. Note uncommitted changes separately.
2. Collect: `git diff --stat base...head`, commit list, PR title/body, CI
   status (`gh pr checks` or the PR tools), linked ticket text and its
   comments, notes the user gave in this conversation.
3. Write a one-screen **brief** to `~/.local/state/merge-ready/<repo>-<branch>/brief.md`
   (outside the checkout, so it never gets committed): intent (ticket text quoted,
   not paraphrased), acceptance points as a numbered list, touched risk areas
   (migrations/data, permissions/policies, background jobs, external APIs,
   emails, mobile, deps, public UI), and the diff ref. Do **not** include the
   PR description or your own account of what was built or why: an author's
   summary measurably hides defects from reviewers. They read the code.
4. Pick the risk tier from what the change touches, not from who wrote it:
   - **low**: copy, styling, isolated UI, internal tooling → one reviewer,
     behaviour check of the touched screen.
   - **medium** (default): new behaviour in one area → one reviewer, full
     behaviour check.
   - **high**: migrations/data changes, permissions/auth, deletion, money,
     emails to real users, background jobs at scale, deps with runtime impact →
     two reviewers with split lenses, full behaviour check, production data
     check.

## 2. Gates (background, start immediately)

Start the repo's full local gate from the profile in the background (e.g. the
project's `check` task) on the head commit, with its output in a log file
next to the brief. If it runs out of memory, raise the sandbox's limit with
`sandbox_memory` and lower it again at the end. Add the CI-only traps the profile
lists (commit message lint, extra linters). Look at remote CI too: a red or
pending CI means the verdict cannot be green, only "green after CI".
When a gate or CI job fails, rerun just the failing tests on head before
calling it flaky; compare against base only if that is inconclusive. Rerunning
a failed CI job is the user's call: suggest it, don't do it.

## 3. Independent review (fresh context, in parallel)

Start them in one message with the `subagent` tool, on a strong model (look
the ID up with the `models` tool). Each gets the brief path, the diff ref and
the repo rules (`AGENTS.md`, relevant files in `.agents/skills/` or
`.claude/skills/`), and nothing else from this conversation. They share this
sandbox: tell them to read and run, never to edit files.

- **Reviewer A, intent**: map every acceptance point to code
  (file:line) or mark it missing; flag behaviour the ticket did not ask for.
  Read the test diff first: tests rewritten or deleted to pass, and new tests
  whose assertions would still pass if the feature were broken (agent-written
  tests often have no real oracle).
- **Reviewer B, production risk** (high tier only; in low and
  medium tiers reviewer A takes this lens too): correctness bugs and
  production risks in the touched risk areas: permissions, data and migration
  safety, job retries and idempotency, deploy order, existing data that the
  change will not fix. Must try to break the change: name the input, state or
  order that makes it wrong. For anything that runs per record, per document or
  per batch (repairs, backfills, jobs, imports), give it the largest real unit
  from the brief and check it against the limits on the path: transaction and
  pool timeouts, job timeouts, request timeouts, memory.
- **Second model** (only with `cross`): reviewer A's brief, on a model from
  another family.
- **Hygiene pass** (author session, cheap, after the gates): repo conventions
  from `AGENTS.md`, new tests against the `lean-tests` skill, new comments
  against `claudy-comment-detector`, leftover debug code, dead code, duplicated
  helpers, files that must not be committed. Cap at the 5 most useful items.

Every reviewer must return findings in this shape, and nothing else:

```
[blocker|fix|note] file:line — what is wrong
  scenario: concrete input/state → wrong result
  evidence: code path / spec line / data that shows it
  confidence: high|medium|low
```

Tell reviewers: a reviewer asked for problems always finds some, so an empty
list is a valid and welcome answer. Skip style, anything a linter, formatter,
type checker or CI already enforces, problems that existed before this diff,
"consider adding" ideas and hypothetical scale. At most 3 `note` items.

## 4. Behaviour check (author session, while reviewers run)

Reading the diff is not testing it. Exercise what the diff touches in the
running app, as the roles it affects:

- From the diff, list affected flows and roles (who sees/does what differently,
  including who must **not** be able to).
- If the ticket's main flow is something a user sees (web screen, mobile app)
  and no dev server runs in this sandbox yet, start one yourself as the
  profile describes. The sandbox is the session's own: one checkout (no
  `git worktree add`), one dev server, one set of local databases. Ask the
  user only if that is not possible. "Not checked" on the
  ticket's main flow is not an acceptable outcome for a medium or high tier:
  on-device checks found bugs that code review missed.
- Run them for real: the session's `browser` tools for web screens
  (`localhost` is this sandbox; happy path, the permission boundary, one
  realistic error path, phone width if the screen is user-facing), the app
  console/eval tool for jobs and domain actions. There is no mobile emulator
  in a sandbox: judge mobile from the code and list it under "Czego nie
  sprawdziłem". Use the profile's run instructions.
- If the problem the PR fixes comes from production, confirm with production
  data (read-only) that the problem is real and the fix covers the actual
  cases, with numbers.
- Size the worst case, not only the total: the largest document, club, batch
  or file the change will process in one go (max per unit, not counts). Put it
  in the brief for reviewer B, and when you can, run the change once on a unit
  of that size (a synthetic one is fine) and time it.
- Record what you ran and what you could not (missing local data, iOS, etc.).

## 5. Verify and triage (author session)

For each finding from any lane:

1. **Verify.** Reproduce it (test, console, browser) or show the exact code
   path. If you think it is wrong, you need a counter-proof (cite code or run
   it), and when the reviewer was confident, send the counter-proof back to
   that reviewer (`subagent` with its `sessionID`) instead of overruling it alone.
   Two reviewers agreeing is weak evidence: they share a model and read the
   same source. A claim about how a library, framework or runtime behaves,
   read from its source, becomes a blocker only after you run it and see the
   effect (old vs new config on real inputs, with caches off).
2. **Weigh likelihood.** Will real users or data hit it? Check evidence
   (production data, error tracker, the ticket). Improbable cases with no
   evidence get one line at most, or are dropped.
   Exception: security, permission leaks, data loss/corruption and
   irreversible migrations are judged by impact, not by how often honest users
   hit them.
3. **Classify:**
   - **Blocker:** merge would ship wrong behaviour, break a flow, leak or
     damage data, fail CI or deploy.
   - **Fix before merge:** real and cheap to fix now, costly later.
   - **Note:** true but safe to merge; one line.
   - **Dropped:** count only, with the reason category (unverified, improbable,
     style, out of scope).
4. Things outside the ticket that are worth doing are **follow-ups**, not
   findings. Don't grow the PR.

## 6. Fix loop (only with `fix`, or when the user says so)

Fix blockers and "fix before merge" items, smallest change each. Re-run the
affected gates and behaviour checks, then send only the new diff to the
existing reviewer (`subagent` with its `sessionID`, warm context), asking it to check the fixes
and not to repeat findings already raised. Stop when a round brings no new
blocker. After 3 rounds stop anyway: repeated findings mean the approach is
wrong, so report that to the user instead of patching further.
Commits only if the user asked for them; follow the repo's commit rules.

## 7. PR hygiene

- PR body says only what the PR does and how it was verified. Missing scope
  and open questions go to the user in chat, not into the PR.
- Commits: conventional format, body lines within the repo's limit, no merge
  commits, no fixup noise if the repo squashes nothing. Propose a cleanup
  (don't rewrite pushed history unasked).
- Nothing in the diff that must never be committed (secrets, local config).

## 8. Report (in the user's language; Polish by default)

Keep it to one screen. Lead with the verdict:

```
**Werdykt:** Gotowe do merge | Gotowe po zielonym CI | Gotowe po poprawkach (N) | Nie gotowe — <powód w pół zdania>
CI: <zielone / w toku: X / czerwone: X>. Lokalne bramki: <wynik>.

## Blokery            (only if any)
## Warto poprawić przed merge   (only if any)
## Czy robi to, o co chodziło   — acceptance points: ✓ / ✗ / częściowo, one line each
## Co sprawdziłem       — flows run, roles, data checked, reviewers used
## Czego nie sprawdziłem — honest gaps and why
## Po merge / deploy    — migrations to run, reprocessing, monitoring, flags (only if any)
## Pytania otwarte      — for the user, not for the PR (only if any)
```

If a gap in "Czego nie sprawdziłem" covers the change's main risk (the
ticket's main flow, or the production-scale run of a data change), name it in
the verdict line, e.g. "Gotowe do merge; nie sprawdzone na największym
dokumencie". The user often merges minutes after the verdict.

Ask an open question only if the ticket, the user's notes or the data don't
answer it. When they do, state the conclusion and what it rests on instead of
asking (e.g. "z ticketu wynika X, więc proponuję Y").

Notes and follow-ups go in one short list at the end. Never pad a section; an
empty section is omitted. "Co sprawdziłem" is a list of what ran and its
result, one line each; the story of how a dropped finding was disproved gets
two lines at most. If a gate or reviewer is still running, say so and
give the verdict only when it finishes, or say exactly what it waits for.

The verdict is advice. The user merges and owns the merge; never merge, push
or approve a PR as part of this skill unless the user said so.
