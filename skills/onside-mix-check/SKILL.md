---
name: onside-mix-check
description: Onside repo only (Alergeek-Ventures/onside, its worktrees). Use before running `mix check`, `mix dialyzer` or the pre-PR quality gate there, and whenever a check run is slow, looks hung, times out, gets killed, or fails with DB pool or build-lock errors. Picks the right subset, keeps Dialyzer's PLT valid, and runs the full gate without blocking or losing it.
---

# Running mix check in onside

Personal notes, not part of the repo: don't add them to AGENTS.md or `.agents/skills`.

In an AV cloud sandbox: there is one checkout and no shared `onside-main-postgres`,
so the DB and worktree notes below apply only on the laptop (start a private
paradedb with `podman` and set `DB_PORT`). The sandbox starts with 3 GiB of RAM:
raise it with `sandbox_memory` (6 or 8 GiB) before a full run and lower it after.
Where the shell tool has no background mode, start the full gate with
`nohup sh -c '<command>' > <log> 2>&1 &` and read the log when you need it.

`.check.exs` runs its tools in parallel, so a run takes as long as its slowest
tool. Measured over ~120 agent runs in this repo:

| Tool | Typical | Notes |
| --- | --- | --- |
| `ex_unit` | 85 s (max 3 min) | needs the test DB |
| `dialyzer` | 70 s with a valid PLT | **10–15 min when the PLT is rebuilt** |
| everything else | under 30 s each | |

So `mix check --except dialyzer` takes about 2 minutes. When a full run takes
12+ minutes or "hangs", Dialyzer is rebuilding its PLT almost every time.

## Pick the smallest command

- While iterating: `mix test <files>`, or only the tools the change touches,
  e.g. `mix check --only formatter --only credo --no-retry`. With `--only`,
  list a tool's deps too: `web_build` needs `web_js`, `web_ast`, `web_oxlint`.
- Before committing: `mix check --except web_build --except dialyzer --no-retry`
  in the foreground with a 300000 ms timeout.
- Final gate, once, after the last change: `mix check --no-retry`, in the
  background (see below).
- Mobile-only changes: `npm run mobile:check`; `mix check` doesn't cover
  `lib/onside_mobile`.

Always pass `--no-retry`. Without it, a rerun after a failure re-runs only the
failed tools, and its 5-second "green" says nothing about the rest.

## Dialyzer's PLT

`priv/plts/dialyzer.plt` stores absolute paths of the dependency beams
(`<checkout>/_build/<env>/lib/...`). Dialyzer drops and re-analyses all ~8,000
dependency modules whenever those paths differ, which costs 10–15 minutes:

- **Environment flip.** `mix check` runs Dialyzer with `MIX_ENV=test`; a plain
  `mix dialyzer` runs in dev. Each switch rebuilds the PLT for the other env.
  Run Dialyzer alone only as `MIX_ENV=test mix dialyzer`.
- **Other checkout.** Copying `priv/plts` from the main checkout into a worktree
  doesn't help: the paths point at the main checkout, so the PLT is rebuilt
  anyway ("Removing 7847 modules … Adding 7844 modules").

A dependency change in `mix.lock` updates only the changed deps, which is cheap.

Check the PLT before a full run (about 2 s):

```bash
python3 -c "import zlib,os;d=zlib.decompress(open('priv/plts/dialyzer.plt','rb').read()[6:]);print(d.count((os.getcwd()+'/_build/test/').encode()))"
```

A count above 0 means the PLT fits this checkout. With 0 or no file, Dialyzer
rebuilds first. Then either run the full gate in the background and let it
build (later runs in this checkout take ~70 s), or use `--except dialyzer` and
say that CI runs Dialyzer with its cached PLT. In a short-lived worktree, prefer
the second unless the change touches typespecs or code Dialyzer is likely to
flag.

## Running the full gate

The Bash tool caps foreground commands at 10 minutes, so a full run with a PLT
rebuild never fits. Run it in the background with a 30-minute limit and the
output in a file:

```bash
mix check --no-retry > <scratchpad>/check.log 2>&1; echo "exit=$?" >> <scratchpad>/check.log
```

with `run_in_background: true`, `timeout: 1800000`, then wait for the
completion notification. Don't:

- wrap it in `timeout 590` or another limit below 15 minutes: a killed
  Dialyzer throws away all PLT progress, and the next run starts over;
- pipe it through `tail`/`grep` (AGENTS.md); a backgrounded pipeline shows
  nothing until it ends, so it looks hung;
- poll with `sleep`/`until pgrep` loops; the notification arrives by itself;
- start a second `mix check` in the same checkout while one runs.

Read the result from the summary lines (`✓ tool success in m:ss`,
`✕ tool error code N`) and the "reprinting errors" section for failed tools.

## When it hangs or fails for no reason

- **"Waiting for lock on the build directory"**: another mix process in this
  checkout holds `_build` (a check from an earlier session, `mix test`, a
  compile). Find it with `pgrep -af "mix (check|test|dialyzer|compile)"`; stop it
  only if this session started it, otherwise wait.
- **DB errors** (`connection refused`, `DBConnection.ConnectionError`) or
  ex_unit stalling: the test DB on `DB_PORT` (default 5434, the shared
  `onside-main-postgres`) is down. Check with `pg_isready -h localhost -p
  ${DB_PORT:-5434}`. Don't stop or restart the shared container, since other
  sessions use it. For a private DB, run the local paradedb image on another
  port (`podman run --rm -d -p 127.0.0.1:<port>:5432 -e POSTGRES_PASSWORD=postgres
  --tmpfs /var/lib/postgresql <image>`) and set `DB_PORT=<port>`.
- **`queue_timeout` / ownership checkout failures in random tests**: machine
  load (ex_unit next to a Dialyzer rebuild or other dev stacks), not the change.
  Rerun ex_unit alone: `mix check --only ex_unit --no-retry` or `mix test --failed`.
- **Sessions sharing a DB**: give each worktree or parallel session its own
  `MIX_TEST_PARTITION=<suffix>` so they don't share `onside_test`.

## Worktrees

A fresh worktree has no `.env.worktree`, so set
`AV_SKIP_INFISICAL=1 PHX_URL=http://localhost:4000` (plus `DB_PORT` and
`MIX_TEST_PARTITION`). Run `mix deps.get`, `npm ci`, `mix ash_typescript.codegen`
and `mix onside.codegen` first if deps or node_modules were copied, or
`web_js` and `web_anti_slop` fail on missing packages and generated types.
