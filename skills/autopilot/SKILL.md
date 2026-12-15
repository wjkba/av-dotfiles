---
name: autopilot
description: Runs a task autonomously for as long as it takes, in a verified loop, then comes back with a report. Writes a run contract (goal, checkable done criteria, allowed actions, budget), iterates do → verify with real evidence → log, survives compaction and restarts through a state file, and keeps going until the criteria hold. Use when the user says "take as long as you need", "pracuj w pętli", "pracuj tak długo jak potrzebujesz", "wróć do mnie z wynikami", "sprawdzaj, testuj, powtarzaj aż będziesz zadowolony", "kontynuuj pętlę, nie przerywaj", "zajmij się tym i wróć później", or asks for unattended research, a fix or a feature. For judging a finished PR alone, use merge-ready.
argument-hint: "<task, ticket URL or PR> [investigate|build|verify|polish] [variants] [commit|nocommit] [push] [budget=4h] [resume]"
metadata:
  version: "0.2.0-av"
---

# Autopilot

The user hands over a task and walks away. Success is a report they can act
on in two minutes, backed by evidence, with nothing done that they would have
to undo. Long effort is not the goal. A run that finishes in 20 minutes
because the criteria hold is a good run.

Three things make long runs fail. Each part of this skill exists to prevent
one of them:

1. **"Done" is a claim the worker makes about its own work.** So done is
   decided by checkable criteria written down before work starts, and judging
   is done by a fresh-context reviewer. The worker's summary of its own work
   is never the evidence.
2. **Context gets lost** to compaction, sandbox restarts and killed background
   processes. So the run lives in files (contract, progress log, state) and
   in commits.
3. **Thrashing**: re-running a check that cannot pass, or growing the scope
   to look busy. So every retry needs new evidence, and there is a budget and
   a stall rule.

## Arguments

- **task**: the user's words, a ticket URL (Linear, GitHub) or a PR. Quote it in
  the contract; don't paraphrase it.
- **mode** (inferred if not given):
  - `investigate`: root cause, research, analysis, "find out", "how does X work".
    The output is findings and a recommendation. Change code only to prove a
    point, on a throwaway local branch you delete afterwards.
  - `build`: implement or fix. The output is working code with evidence.
  - `verify`: "is this PR/branch ready, does it really work". Run the
    `merge-ready` skill with `fix` and add the autopilot loop around it.
  - `polish`: UI to iterate against Figma or a reference. Loop on screenshots
    and a written rubric.
- `variants`: build 2–3 competing approaches, each on its own local branch
  of this checkout, one after another, then compare them on the same criteria. Use it when the user asks, or in
  `investigate` when two or more approaches are viable and only a prototype
  can tell them apart. Not for routine fixes.
- `commit` / `nocommit`: commit each finished step locally (the default in
  `build` and `polish`), or leave everything uncommitted (the default in
  `investigate`).
- `push`: you may push the session branch after each committed step. Off by
  default. Without it, nothing leaves the sandbox, and the report says so.
- `budget=<duration>`: the wall-clock budget. Default 4h.
- `resume`: continue an existing run (see Resume).

## 0. Intake (≤10 tool calls, then start)

1. Read the task sources: the ticket with its comments, linked PRs, the
   notes the user pasted, and Figma if referenced. Read the repo rules:
   `AGENTS.md`/`CLAUDE.md`, matching skills in `.agents/skills/` or
   `.claude/skills/`, and `profiles/<repo>.md` next to this file
   (repo = basename of the `origin` remote).
2. Look for earlier decisions and "don't re-add" lists in the ticket, the
   repo's docs and what the user wrote in this session. Apply them as
   constraints.
3. Create the run dir `~/.local/state/autopilot/<repo>-<branch>/` (outside
   the checkout, so nothing in it gets committed) and write:
   - `contract.md`, from the template below.
   - `progress.md`: empty. The run appends to it.
   - `state.json`: `{"status":"running","iteration":0,"mode":"…","deadline":"<now+budget, ISO-8601 UTC>","cwd":"…","branch":"…"}`.
4. Show the user the contract digest in a short message: goal in one line,
   the done criteria, what you will and won't do, the budget, and the run dir
   path. **Do not wait for a reply** and do not end the turn; start working
   in the same turn. The user corrects course
   by writing in the thread.

Ask before starting only if a decision blocks every path forward and no
reversible default exists. One question, then stop. Everything else goes
into "Decisions to confirm" in the report.

### contract.md template

```markdown
# <short title>
Run: <run dir> · mode: <mode> · budget until <deadline> · started <time>

## Goal (user's words)
> <quoted>

## Done when (each must be provable by output you produce)
1. <criterion> — proof: <command / browser flow / prod query / file check>
2. …

## Must not change
- <behaviour, files, tests, APIs that must stay as they are>

## Allowed
- read-only prod data via <tool>; local commits on <branch> (or: no commits);
  push to the session branch only with `push`
## Forbidden without asking
- push (without `push`), open/merge PR, write to Linear/Slack/GitHub comments,
  prod writes, deleting data, new deps

## Plan
- [ ] step 1 …  (smallest steps that each end in a check)
```

Make the done criteria concrete enough that two independent reviewers would
judge them the same way. Turn vague asks into checks. "Works well" becomes
"flow X as role Y in the browser shows Z". "Fixed" becomes "repro from the
ticket no longer fails; prod query shows N affected rows handled". "Safe" becomes
"gate green + reviewer finds no blocker". In `investigate`, the criteria are
questions that must have an answer backed by evidence, for example: "root cause
named with the code path and prod data showing it", "≥2 options compared on
cost and risk", "a recommendation".

## 1. Loop

Repeat until every criterion has evidence or a stop rule fires:

1. **Pick** the next plan step. Work on one step at a time.
2. **Do** it with the smallest change that fits the repo's style. Grow the
   scope only for something the goal needs. Write side discoveries down as
   follow-ups and leave them.
3. **Verify** it with real output: targeted tests, a browser flow (the
   session's `browser` tools; `localhost` is this sandbox; close tabs you
   open), the app console/eval tool, or a read-only
   prod data query that shows the change matters. Use the narrowest gate that
   proves the step, and leave the full gate for the finish. Run anything
   slower than ~2 min in the background (output to a log file) and keep
   working meanwhile.
4. **Log** one entry in `progress.md`:
   `## <n> · <time> — <step>` then `did:`, `evidence:` (the command and its
   result, or what the screen showed), and `next:`. Bump `iteration` in
   `state.json`, and tick the plan step in the contract. This is the run's
   memory. Write it before starting anything else.
5. **Commit** the step if commits are allowed (repo commit rules, body lines
   within the lint limit). Push only with `push`.

Rules inside the loop:

- **Retry only with new evidence.** When a check fails, fix the code, not the
  check. Changing an existing test or assertion needs a stated reason in
  `progress.md`, and the reviewer will see it. If the same failure comes back
  twice (same failing test IDs or same error), stop that line of attack:
  change the approach, or mark the criterion blocked with the reason.
- **"Can't run here" is not "failed."** If the environment can't run a check
  (iOS, missing data, no access), record it as not checked, with the reason,
  and move on. Never mark such a check as passed, and never loop on it.
- **Don't stop to ask mid-run.** For a choice the contract doesn't settle,
  take the reversible default, write it under "Decisions" in
  `progress.md`, and continue.
- **When the user writes during the run** (e.g. "jak tam", "how is it
  going"): answer in ≤3 lines from `progress.md` (current step, what's done,
  what's next), then continue. If they change the goal, update the contract
  and say what changed. "Stop" or "stopuj po tej rundzie" means: finish the
  current step, then go to Finish with status `stopped`.
- **Subagents** (`subagent` tool): use them only for independent parallel
  work (wide searches, reading) or for the fresh-context review. They share
  this sandbox, so never let two edit the same files, and keep heavy builds
  sequential. Say why in `progress.md`.
- **The sandbox is yours, with limits**: one checkout (no `git worktree add`,
  no second clone), one dev server and one set of local databases. Reuse
  them instead of starting duplicates. If a gate runs out of memory, raise
  the limit with `sandbox_memory` and lower it again at the end.

`polish` mode adds a rubric to the contract, and each iteration checks it
with a screenshot at desktop and phone width. Default rubric: matches the
reference, no repeated controls or text, clear hierarchy, nothing that looks
like a generic template. One iteration means one visible improvement, judged
against the rubric, not against the previous attempt.

`variants`: one local branch per approach, each with the same brief and the
same done criteria, built one after another in this checkout. Compare them on
the criteria with evidence, then keep one and delete the other branches.

## 2. Finish (when every criterion has evidence, or a stop rule fired)

1. **Full gate** from the profile, in the background. Look at CI, if a PR exists.
2. **Hygiene pass** on the diff: anything that isn't needed for the goal
   (bloat), new comments (`claudy-comment-detector`), new tests (`lean-tests`:
   keep only tests that guard a real contract), repo spirit (`AGENTS.md`),
   debug leftovers, files that must never be committed. Fix what you find.
3. **Independent check**: one fresh-context reviewer, started with the
   `subagent` tool on a strong model (look the ID up with the `models` tool),
   gets the contract path and the diff ref (or the findings file in
   `investigate`), and nothing from your own account. Tell it to read and run
   only, not to edit. Ask it, per criterion: is the evidence real, and
   does the code or the finding hold? Have it name the concrete scenario that
   breaks each finding. Read the test diff first. This skill being invoked
   is the user's request for that reviewer. Verify each finding before acting
   (reproduce or cite code). Fix the real ones and send the fixes back to the
   same reviewer (`subagent` with its `sessionID`), at most 2 rounds. Skip this step only for
   `investigate` runs with no code and a short findings list. In `verify`
   mode, `merge-ready` already did it.
4. **Filter what you report**: only issues backed by the spec, the user's notes
   or real data. Improbable cases with no evidence get one line or are dropped.
   Security, permissions and data loss are judged by impact.
5. Write `report.md`, set `status` to `done`, `stopped`, `budget` or
   `needs_user`, and end the turn with the report.

## 3. Report (user's language; Polish by default; one screen)

```
**Status:** Zrobione | Zrobione częściowo (X/Y kryteriów) | Zablokowane — <powód> | Przerwane
<one sentence: what is now true that wasn't before>

## Kryteria        ✓/✗/nie sprawdzone + one line of evidence each
## Co zmieniłem     commits (hash, subject) or files; branch; pushed or local to the sandbox
## Decyzje do potwierdzenia   choices made for the user, with the alternative (only if any)
## Czego nie sprawdziłem       honest gaps and why
## Pytania otwarte  only questions the ticket, Figma or data don't answer (only if any)
## Dalej            one recommended next step (open PR, test on device, ask X)
```

In `investigate` mode, put "Wnioski" (findings with evidence) and
"Rekomendacja" (options compared, one recommended) before "Kryteria". Skip
empty sections. No process story: the run log is in `progress.md`. Point to
it with one line.

## Resume

After a compaction, a sandbox restart or `resume`: read `state.json`,
`contract.md` and the tail of `progress.md` in the run dir
(`~/.local/state/autopilot/`, the one whose `cwd` and `branch` match).
Restart any background work that died. A recreated sandbox starts from origin
and loses the run dir and unpushed commits: rebuild `contract.md` from the
digest you posted in the session, say what was lost, and continue. Check
`git status` and `git log` against the log, then continue the loop. When
you compact on your own, keep the run dir path in the summary.

## Budget and stop rules

Nothing outside you keeps the run going: when you end a turn, the run waits
for the user. So do not end a turn while `status` is `running`, except when:

- you wait on a background subagent (its result starts your next turn);
- the deadline in `state.json` has passed: finish the step in progress, write
  `report.md`, set `status` to `budget`, and end with the report;
- three loop passes in a row brought no new iteration (stalled): set
  `status` to `stopped` or `needs_user` and report why.

Check the deadline each time you log an iteration. Bump `iteration` only
after real progress, and set a final status before you hand back. Never set
`done` to get out of the loop: if a criterion is not met, the status is
`stopped`, `budget` or `needs_user`, and the report says which criteria are
missing.
