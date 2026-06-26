# Project Context

## What this repo is
MiYo Tomo Tsukai (友使い) — a Claude Code toolkit (NOT an Obsidian plugin) that runs in host
coding sessions. The model judges whether a coding event is noteworthy and writes an initial
note; deterministic nudge hooks supply the trigger. All vault writes go through Kado's
`kado-write` MCP tool; notes land in the Obsidian inbox for later sifting by Tomo.

- GitHub repo: `miyo-tomo-tsukai` (public — repo carries no secrets; the Kado token is only ever
  written to `~/.claude.json`, never to a tracked file, so the source is safe to expose)
- Toolkit / package id: `tomo-tsukai`
- First skill + slash command: `capture-insight` → `/capture-insight`

## Key paths (planned — see build spec in _inbox/from-kouzou/)
- `skills/capture-insight/SKILL.md`: the capture skill (default + `--recap` + `--skip` modes)
- `hooks/tomo-tsukai/commit-nudge.sh`: PostToolUse (matcher Bash) — nudges after `feat:`/`BREAKING` commits
- `hooks/tomo-tsukai/recap-nudge.sh`: SessionStart — nudges on unrecorded notable commits
- `config/config.example.json`: seeded to `~/.claude/tomo-tsukai/config.json`
- `install.sh` / `update.sh` / `uninstall.sh`: deploy artifacts + idempotent settings.json merge
- `bootstrap.sh` + `manifest.txt`: remote installer — `curl … | bash` fetches the manifest's files
  one-by-one into a temp source root, then runs the chosen entrypoint from there (no local checkout)

## Deployed-artifact locations (when installed on host)
- Skill: `~/.claude/skills/capture-insight/`
- Hooks: `~/.claude/hooks/tomo-tsukai/`
- Watermark cache: `~/.claude/cache/tomo-tsukai/`
- User config: `~/.claude/tomo-tsukai/config.json`

## Conventions
- Bash, macOS bash 3.2 safe; `jq`-guarded; early-exit fast. `commit-nudge.sh` runs on EVERY
  Bash call, so its early-exit-on-non-commit path is a hard requirement.
- Settings.json merges must be idempotent (re-run = no duplicate hook entries).
- Config seeded only-if-absent; never clobber user edits.
- Install never generates, prompts for, or persists the Kado bearer token into a tracked file.
- Each deployed artifact carries a `# version: X.Y.Z` stamp (`.md`: a YAML-comment in the
  frontmatter; `.sh`: a header comment). The skill bundle is keyed off `SKILL.md`'s stamp.
  `update.sh` re-deploys a unit only when its stamp differs from the installed copy. Root `VERSION`
  is the umbrella toolkit version — bump it (and the touched artifacts' stamps) on every release.

## Open questions / deferred
- Docker template integration (so MiYo Docker sessions get the toolkit) is a later, separate pickup.
- Recap filter is lossy: `feat:`/`BREAKING` misses arch changes committed as `refactor:`
  (optional later refinement — also detect new ADR / `decisions.md` files in `BASE..HEAD`).
