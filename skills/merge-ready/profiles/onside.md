# onside profile

Elixir/Phoenix + Ash backend, React/Volt SPA, Expo mobile app. Rules in
`AGENTS.md`; domain skills in `.agents/skills/` (ash-policies, ash-testing,
ash-declarative, spa-policies, spa-forms, av-guidelines, android-emulator-testing…).
Load the ones matching the touched risk areas and pass their paths to reviewers.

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

## Gates

- Load the personal `onside-mix-check` skill first (subsets, DB pool
  and build-lock problems).
- Fetching: `git fetch` over ssh fails here; use
  `git fetch https://github.com/Alergeek-Ventures/onside.git main pull/<N>/head:refs/remotes/pr/<N>`.
  Never switch branches in the main checkout (it has local changes): use
  `git worktree add --detach ../onside.pr<N> <sha>` and remove it at the end.
- Full local gate: `mix check --no-retry` (main checkout). In a fresh worktree:
  copy `deps`, `_build`, `node_modules` from the main checkout, run
  `mix deps.get` + `npm ci`, start a private paradedb container
  (`podman run --rm -d -p 127.0.0.1:<port>:5432 -e POSTGRES_PASSWORD=postgres
  --tmpfs /var/lib/postgresql <paradedb image>`), then
  `AV_SKIP_INFISICAL=1 PHX_URL=http://localhost:4000 DB_PORT=<port>
  MIX_TEST_PARTITION=<suffix> mix check --except web_build --except dialyzer --no-retry`.
  Leave Dialyzer to CI (a copied PLT is useless: absolute paths).
- Known flake: MCP tests (`McpAuditStatusReportTest`, `OnsideWeb.McpTest`) fail
  with `DBConnection ... tcp recv: closed` under parallel `mix check` load and
  pass alone. Rerun them alone before blaming the diff.
- CI-only traps local `mix check` misses:
  - commitlint on every commit base..HEAD: Angular conventional format, subject
    not starting with a capital, body lines ≤ 100 chars, no merge commits.
    Check: `git log --format=%B base..HEAD | awk 'length > 100'`.
  - `npm run web:lint:oxlint` for SPA changes (anti-slop rules).
  - Generated TS (`mix ash_typescript.codegen` + `mix onside.codegen`) must be
    current; `mix ash.codegen --check` for resource changes (migrations).
- Mobile changes: `npm run mobile:check`.
- Remote CI: Build and test, Quality Checks, Docker, Commit Message Lint, Expo.

## Running the app

- The user's dev server: port in `.server.port`; started by the user with
  `mix dev.up`. Don't stop or restart it, and never stop `onside-main-postgres`
  (5434). If it is down and the diff is user-visible, ask the user to run
  `mix dev.up` right after scoping. For pure backend changes a script in the
  test env (`mix run` in the worktree) on real files is an acceptable
  substitute; say so in the report.
- Private stack when the user's server is down: in the PR worktree,
  `mix dev.up` gives its own hashed ports (see `.server.port`) and its own
  containers; seed it, and run `mix dev.down` in that worktree at the end (it
  removes that worktree's volumes, never run it in the main checkout).
  Mobile: start the emulator and Metro per the android-emulator-testing skill
  against that port, then stop them and remove `adb reverse` afterwards.
- Sample documents for extraction/OCR checks: `tmp/*.pdf` in the main checkout
  and `~/Downloads`. Production files are in S3 and not reachable.
- Tidewave MCP (`project_eval`) for domain actions, jobs and DB state. After
  running `mix compile`/`mix check`, reload modules in the server before trusting
  what it shows.
- Browser: T3 preview tools against `http://localhost:<port>`. Close tabs you open.
- Mobile: repo skill `.agents/skills/android-emulator-testing`. iOS can't be
  tested here; judge iOS impact from the code and say so.
- Local DB is sparse: missing data is a reason to say "not checked", not to
  call it fine.

## Data and intent

- Ticket: Linear (keys `ONS-<n>` in branch names / PR bodies). Read the issue
  and its comments. Never write to Linear unasked.
- Production data: `anonimized-mcp`, source `onside`, read-only. Use it to prove
  a bug is real and to size impact (counts), e.g. `oban_jobs`, affected rows.

## Production risk areas worth a reviewer's attention

- Ash policies: who can read/act; a new action without a policy, or a read path
  that bypasses the actor.
- AshOban workers: retries re-running expensive work (OCR, LLM calls), jobs that
  error forever, idempotency.
- Migrations: Ash-generated only; data backfills; deploy order.
- Transactions: the DB pool timeout is the default 15 s. A repair or backfill
  that writes one unit per transaction must fit its largest real unit in that
  (#707 missed this: ~45 ms per clue, a 500-clue document failed; fixed in #711).
  Query the max per unit in prod, not just totals.
- Emails/notifications going to real users; localisation (Polish clubs).
- Already-processed data won't change after deploy: say whether reprocessing is
  needed.

## Never in a diff

`.infisical.yaml` changes, `.env*`, local config, scratch files under `tmp/`.

## Reporting preferences (from past sessions)

- Polish, short. Verdict first.
- Real issues only: no rare/impossible cases, nothing far from the task's goal.
- PR body: only what the PR does; missing scope and open questions go to chat.
- Minimal code comments (one-line "why" only); tests only for a new contract
  (`lean-tests`).
