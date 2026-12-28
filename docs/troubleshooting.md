# Troubleshooting

## Common issues

**The commit-nudge doesn't appear after a `feat:` commit.**
Most likely the hook isn't active yet, or the commit isn't "notable". Check, in order: you opened a
**new** session after installing (hooks load at startup); the hook is registered — `commit-nudge.sh`
appears under `PostToolUse` in `~/.claude/settings.json` (global install) or
`<repo>/.claude/settings.local.json` (per-repo); `jq` is on your PATH (without it the hook exits
silently by design); and the commit subject matches `triggerSubjectRegex` (default: `feat:` or a body
containing `BREAKING CHANGE`). Other commit types are intentionally silent.

**`/capture-insight` reports an unmet Kado prerequisite and writes nothing.**
This is the deliberate "never fabricate a write" path — Kado isn't reachable. Verify: Obsidian is
running with the Kado plugin and server up; `~/.claude.json` has an `mcpServers.kado-tsukai` entry
with the right host/port and a **write-scoped, inbox-only** token; the `kadoServer` config value
matches that entry's name; and you started a new session after install so the MCP tool loaded.
Re-run `./install.sh` to re-enter the Kado details.

**The recap-nudge never reminds me, even though I have notable commits.**
The watermark seeds to your current commit on first contact (so it won't nag about pre-existing
history) and the nudge only fires for commits *after* that point. It also stays silent if the
watermark already equals `HEAD`, or if no commit since the watermark matches the trigger regex. After
your first capture (or `--skip`), subsequent notable commits will be picked up.

**The note was written, but setting the watermark failed with `operation not permitted`.**
A Bash sandbox denies writes under `~/.claude/`. The skill writes the watermark outside the sandbox
for that one command; if your permission mode refuses that too, allow it (or run the `--skip` step
yourself), otherwise the recap-nudge keeps listing commits you already captured.

**A nudge appeared but no note showed up in my vault.**
Expected — a nudge is only a reminder; it doesn't write. Run `/capture-insight` to actually capture
(unless `autoCapture` is on, in which case the commit-nudge runs `--auto` for you).

## Diagnostics

Tsukai keeps **no log of its own** (vault writes are recorded in Kado's audit log). To diagnose, check
its state directly:

1. **Run the self-test:** `./test/run-tests.sh` — exit 0 confirms the hooks and the
   install/update/uninstall lifecycle work against a throwaway environment.
2. **Config:** `~/.claude/tomo-tsukai/global-config.json` (and `repos/<repo-name>-<sha1-8>.json` for
   per-repo overrides) — confirm your settings resolved as expected.
3. **Hook registration:** look for `tomo-tsukai/commit-nudge.sh` and `recap-nudge.sh` in the relevant
   `settings.json` / `settings.local.json`.
4. **Kado wiring:** `mcpServers.kado-tsukai` in `~/.claude.json` (host, port, token present).
5. **Watermark:** `~/.claude/cache/tomo-tsukai/<repo-name>-<sha1-8>.captured-sha` holds the last
   captured commit for a repo.
6. **Kado-side:** if writes are rejected, check Kado's own audit log and the key's path-ACL/scope.

## Getting help

If the steps above don't resolve it, file an issue at
[github.com/MMoMM-org/miyo-tomo-tsukai/issues](https://github.com/MMoMM-org/miyo-tomo-tsukai/issues).
Include: the output of `./test/run-tests.sh`; your OS and `bash` / `jq` / `git` versions; which
install scope you used (global or per-repo); and your config **with the Kado token redacted**.
