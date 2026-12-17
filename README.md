# av-dotfiles

Dotfiles for the Alergeek AV cloud (opencode coordinator and session sandboxes).

Config panel (`https://jakub.config.alergeek.me`) → Dotfiles:

- Repository: `wjkba/av-dotfiles`
- Set up with: **Script**, path `install.sh`

The coordinator applies it every 30 minutes; new sandboxes get it within half an hour
(the image is rebuilt). Running sandboxes keep what they started with.

## What it installs

| From | To |
| --- | --- |
| `skills/<name>/` | `~/.agents/skills/<name>/` |
| `AGENTS.md` | `~/.config/opencode/AGENTS.md` |

`install.sh` refuses to run outside AV (no `av-dotfiles` on `PATH`), so running it on the
laptop by accident changes nothing. It replaces only the skills it installed itself
(list in `~/.agents/skills/.av-dotfiles`).

## Skills

| Skill | What for |
| --- | --- |
| `autopilot` | long unattended task in a verified loop, report at the end |
| `merge-ready` | pre-merge verdict for a branch or PR |
| `lean-tests` | few, meaningful tests |
| `simplify` | behavior-preserving cleanup |
| `claudy-comment-detector` | comments that only make sense to the agent |
| `onside-mix-check` | `mix check` in Onside without PLT rebuilds and DB stalls |
| `security-audit` | Cloudflare's security audit: unit review, second check, cross-unit passes |

The originals live in `~/.claude/skills` on the laptop (Claude Code). The copies here are
adapted to opencode in a sandbox:

- `autopilot`: no Stop hook (opencode has none), so the skill itself says when a turn may
  end; run dir in `~/.local/state/autopilot/`; reviewer through the `subagent` tool;
  `variants` as local branches, since a sandbox has one checkout; new `push` argument.
- `merge-ready`: reviewers through `subagent`, `browser` tools, `cross` = a reviewer on
  another model family instead of `codex review`.
- `security-audit`: a copy of `cloudflare/security-audit-skill` at `0f8d276` without its
  tests, plus an "In AV cloud" section on top: Opus at effort `high` for every agent,
  reviewers through `run-agents.cjs --harness claude`, `node` from Nix, `sandbox_memory`.
  To update: copy `skills/security-audit/` from a newer commit again (without
  `*.test.*`) and keep the section.
- Onside profiles and `onside-mix-check`: a section on top with what differs in a
  sandbox (one checkout, own dev stack, `sandbox_memory`, no emulator or Tidewave).

Left out: the stack packs (`elixir`, `react`, `react-extras`, `design`), which opencode
cannot turn on per project; `figma-implement` (`lupa` needs Figma on the laptop);
`avoid-ai-writing` (93 KB).

MCP servers do not belong here: add them in the config panel (MCP servers).

## Testing locally

```sh
AV_DOTFILES_FORCE=1 HOME=$(mktemp -d) ./install.sh
```
