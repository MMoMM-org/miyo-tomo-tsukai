# Documentation

Tsukai (友使い) is a Claude Code toolkit that captures noteworthy coding events — a feature shipped,
an architecture decision, a significant fix — as initial notes in your Obsidian inbox, for later
sifting by Tomo. The model judges whether an event is worth a note and writes it; deterministic
nudge hooks only supply the trigger. All vault contact goes through Kado's `kado-write` MCP tool, so
Tsukai is outbound-only and never touches the vault filesystem. It is built for MiYo's owner-developer
working in host coding sessions across many repos.

## Overview

These pages take you from install to daily use:

- **[Installation](installation.md)** — prerequisites, the install wizard (scope, config, Kado
  wiring), verification, and updating.
- **[Configuration](configuration.md)** — every setting, its default, and the layered
  global/per-repo resolution.
- **[Usage](usage.md)** — `/capture-insight` and its modes, the nudge-driven flow, and what a
  successful capture looks like.
- **[Troubleshooting](troubleshooting.md)** — common failure modes, diagnostics, and how to get help.

## Documentation map

- [Installation](installation.md)
- [Configuration](configuration.md)
- [Usage](usage.md)
- [Troubleshooting](troubleshooting.md)

## Quick links

- New here? Start with [Installation](installation.md), then [Usage](usage.md).
- Changing a setting? See [Configuration](configuration.md).
- Something not working? See [Troubleshooting](troubleshooting.md).
- Project overview and design rationale: the root [README](../README.md) and the spec under
  `docs/XDD/specs/001-capture-insight-toolkit/`.
