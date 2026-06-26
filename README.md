<p align="center">
  <img src="assets/tsukai_banner_clean.svg" alt="Tsukai (友使い) — capture-insight toolkit" width="680">
</p>

# Tomo Tsukai (友使い) — coding event capture toolkit

Tomo Tsukai (short Tsukai 使い) is a Claude Code toolkit that captures noteworthy coding events — a feature shipping, an architecture
decision, a significant fix — as initial notes into your Obsidian inbox, for later sifting by
[Tomo](https://github.com/MMoMM-org/miyo-tomo).

The **model judges** whether an event is worth a note and **writes** it; deterministic **nudge hooks**
only supply the trigger. All vault contact goes through **Kado**'s `kado-write` MCP tool — Tsukai is
an outbound MCP client only: no server, no port, and it never touches the vault filesystem.

<p align="center">
  <img src="assets/tsukai-hanko.png" alt="MiYo Tsukai (三世使い) hanko seal" width="110">
</p>

## What it does

- **`/capture-insight`** — capture the current occasion as a tagged inbox note (manual).
- **`/capture-insight --auto`** — capture without prompts, deriving the occasion from commit context
  (the commit-nudge uses this automatically when `autoCapture` is on).
- **`/capture-insight --recap`** — record the backlog of notable commits since the last capture.
- **`/capture-insight --skip`** — discard that backlog (advance the watermark, write nothing).
- **commit-nudge** (PostToolUse) — after a `feat:` / `BREAKING CHANGE` commit, suggests a capture.
- **recap-nudge** (SessionStart) — reminds you when notable commits accumulated since the last capture.

Each note is built **inline** and tagged `MiYo/Tsukai/<repo>` (a fixed prefix plus the repo name, so
Tomo can match it reliably). Tsukai does not impose a vault schema — Tomo owns downstream
routing/enrichment (see [Tomo's tagged-notes contract](https://github.com/MMoMM-org/miyo-tomo/blob/main/docs/usage.md#tagged-notes-from-miyo-tools)).

## Quick start

Requires `bash` (macOS bash 3.2 compatible), `jq`, `git`, and a reachable **Kado** server with a
**write-scoped, inbox-only** key.

Install straight from the repo — no clone needed:

```bash
curl -fsSL https://raw.githubusercontent.com/MMoMM-org/miyo-tomo-tsukai/main/bootstrap.sh | bash
```

The wizard walks you through scope → config → Kado wiring → hooks. Already cloned the repo? Run
`./install.sh` instead (and `./test/run-tests.sh` for an optional self-test, no Kado required).

Open a new Claude Code session, then make a `feat:` commit and run `/capture-insight`.

Full walkthrough → [docs/installation.md](docs/installation.md).

<!-- doc-product:documentation:start -->
## Documentation

- [Installation](docs/installation.md)
- [Configuration](docs/configuration.md)
- [Usage](docs/usage.md)
- [Troubleshooting](docs/troubleshooting.md)
<!-- doc-product:documentation:end -->

Design rationale and the full spec: [`docs/XDD/specs/001-capture-insight-toolkit/`](docs/XDD/specs/001-capture-insight-toolkit/).

## Privacy

Local-first, outbound-only, no telemetry. All vault access is via Kado (write-only, inbox-only);
local state is metadata only (a watermark SHA + your config). See the MiYo constitution (privacy L1).

## License

MIT — see [LICENSE](LICENSE).
