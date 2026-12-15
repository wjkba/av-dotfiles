# onside profile (autopilot)

Gates, worktree recipe, running the app and CI traps are in
`~/.agents/skills/merge-ready/profiles/onside.md`. Read it at intake. This
file only adds what matters for long runs.

## In an AV cloud sandbox (read first; overrides the laptop notes below)

The rest of this file was written on the laptop. In an AV session sandbox:

- There is one checkout, the session's, on the session branch. No
  `git worktree add`, no `../onside.pr<N>` directories, no copying `deps` or
  `_build` from a "main checkout". The laptop's local changes and
  `onside-main-postgres` (5434) don't exist here.
- Nothing here is shared with the user's other work: start the stack yourself
  (`mix dev.up`), once, and reuse it. Test DBs are rootless `podman`
  containers in this sandbox.
- The sandbox starts with 3 GiB of RAM. Before a full `mix check` (Dialyzer,
  web build), raise it with `sandbox_memory` (6 or 8 GiB) and lower it after.
- Browser: the session's `browser` tools (`localhost` is this sandbox), not
  T3 preview tools. No Android emulator and no iOS: judge mobile from the code
  and say so.
- Tidewave runs inside the dev server, which the coordinator can't reach as an
  MCP server: use `mix run -e` or a script in the test env for domain actions,
  jobs and DB state.
- `anonimized-mcp` and Linear work only if they are added for this project in
  the config panel (MCP servers). If one is missing or asks for a sign-in,
  tell the user once and carry on without it.
- No `~/Downloads`: sample documents only from the repo's `tmp/`, if any.
- Secrets: the sandbox reads the project's Infisical `dev` secrets; set
  `AV_SKIP_INFISICAL=1` only if that fails.
- git and `gh` use the session's HTTPS token, for this repository only.

## Evidence sources (use them without being reminded)

- Production data: `anonimized-mcp`, source `onside`, read-only. Use it in
  every mode to prove a problem is real and to count affected rows. If it
  needs a login, tell the user once and carry on.
- Live app and DB state: Tidewave MCP (`project_eval`) against the user's
  dev server. After `mix compile`/`mix check` outside the server, reload the
  modified modules before trusting what it shows.
- Browser: T3 preview tools on `http://localhost:<.server.port>`. If the
  server is down and the work is user-visible, ask the user to run
  `mix dev.up` right after intake.
- Ticket: Linear `ONS-<n>`. Read the issue and its comments; never write to Linear.
- Sentry: ask the user for exports; there is no token in the env.

## Gates inside the loop

Follow `.agents/skills/mix-check`: `mix test <files>` or `--only` subsets
while iterating, `mix check --except web_build --except dialyzer --no-retry`
before a commit, and the full `mix check --no-retry` once at Finish, in the
background. Leave Dialyzer to CI in worktrees. The user has complained about
slow checks (dialyzer, full runs), so never run the full gate on every iteration.

## Commits

Conventional Angular format; the subject doesn't start with a capital; body
lines ≤100 chars (commitlint). Run `npm run web:lint:oxlint` before committing
SPA changes. Never commit `.infisical.yaml`. Never push and never open a PR
inside a run.

## Long-run hazards seen in past sessions

- Sandbox restarts kill background processes; on resume, restart them.
- `onside-main-postgres` (5434) is the shared dev DB. Never stop it. Use a
  private paradedb container for isolated test runs.
- `tmp/phoenix.pid` in the main checkout points at the user's tmux server;
  `mix dev.down` there kills it.
- Editing SPA files with `sed -i` breaks the Tailwind watcher; edit in place.

## Reporting

The user decides on PRs, merges, Linear and Slack. End with the report; if
they then ask for a Slack update, use the `slack-update` skill.
