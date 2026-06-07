---
title: "Tomo Tsukai — capture-insight toolkit"
status: draft
version: "1.1"
---

# Product Requirements Document

> Scope note: internal developer toolkit for a single-owner PKM system (MiYo).
> Market/competitive/user-research sections are **N/A — internal toolkit**. Source of truth:
> Kouzou build spec (`_inbox/from-kouzou/2026-06-06_kouzou-to-tsukai_build-toolkit.md`) +
> Kokoro **ADR-020** + decisions logged 2026-06-06 (planning + PRD review).

## Review Resolutions (2026-06-06)
Owner comments on v1.0 and how they were resolved (full trail in `README.md` Decisions Log):
- **Drop the vault template.** No `kado-read`. Notes are built **inline** with a configurable tag;
  Kado access is **write-only, inbox-only**. Tomo decides downstream handling. *(reverses ADR-5)*
- **Tagging.** Every note gets the **fixed** tag `MiYo/Tsukai/<repo>` (prefix + repo name). _(v1.2: the
  prefix was a config key `tagBase` in v1.1; made fixed so Tomo can match a stable, predictable tag — miyo-tomo#47.)_ `extraTags` stays configurable.
- **Configurable note frontmatter.** Minimal by default (no owner-specific vault taxonomy hardcoded); extra tags/fields configurable.
- **Configurable** `inboxPath` **and** `dateFormat` (filename timestamp).
- **Automation.** Manual is the default; opt-in `autoCapture` makes the nudge carry `--auto` so the skill captures without confirmation.
- **Global config** lives at `~/.claude/tomo-tsukai/global-config.json`.
- **Per-repo config** filename is `<repo-name>-<sha1-8(repo-root)>.json` (readable + collision-safe).
- **`--defaults`** applies only if global-config exists; otherwise the wizard prompts.
- **Install configures the MCP server**: prompts ip/port/token and writes `mcpServers.kado-tsukai`
  into **global `~/.claude.json`** (one Kado target per host). Token never lands in a tracked repo file.
- **Kado server name** = `kado-tsukai`. Install shows a **Tomo-style splash screen**.
- **Action item (Tomo):** filed as **miyo-tomo#47** — "Tomo handling for Tsukai-tagged inbox notes"
  (Tomo lets the user configure how Tsukai messages are processed). Tomo-side work, tracked there.

## Validation Checklist

### CRITICAL GATES (Must Pass)
- [x] All required sections complete
- [x] No [NEEDS CLARIFICATION] markers remain
- [x] Problem statement specific and measurable
- [x] Every feature has testable acceptance criteria (Gherkin)
- [x] No contradictions between sections

### QUALITY CHECKS (Should Pass)
- [x] Problem validated by evidence (ADR-020 + handoff spec)
- [x] Context → Problem → Solution flow makes sense
- [x] Every persona has a journey
- [x] MoSCoW categories addressed
- [x] Every metric has tracking events
- [x] No feature redundancy
- [x] No technical implementation details (deferred to SDD)
- [x] A new team member could understand this PRD

---

## Product Overview

### Vision
A frictionless capture reflex for coding sessions: when something noteworthy happens, an initial
Obsidian note lands in the inbox — judged and written by the model, triggered by deterministic
nudges — so insights reach Tomo for sifting instead of evaporating.

### Problem Statement
During focused coding sessions, noteworthy events — a feature shipping, an architecture
decision, a significant fix — happen and are immediately forgotten. Capturing them means breaking
flow: switching to Obsidian, writing a note, formatting frontmatter. The consequence is a vault
that lags reality and a Tomo sifting workflow starved of raw material. Today there is **zero**
automated bridge from a coding session to the vault inbox.

### Value Proposition
- **Zero context-switch capture.** The note is written from inside the session via Kado's MCP tool.
- **Model judges, not rigid rules.** The model decides if an event is worth a note and drafts it; hooks only *nudge*.
- **Privacy-preserving by construction.** All vault contact routes through Kado; Tsukai is
  outbound-only, write-only to the inbox, never touches the vault filesystem.
- **Vault-agnostic.** Notes carry a Tsukai tag + the captured info; Tomo owns enrichment and routing.
- **Optional hands-free.** With `autoCapture`, notable commits capture themselves; off by default.

## User Personas

### Primary Persona: Marcus, the MiYo owner-developer
- **Demographics:** Solo developer/owner of the MiYo ecosystem; expert with Claude Code, bash, git,
  Obsidian; works in host macOS coding sessions across many repos.
- **Goals:** Capture coding insights without breaking flow; keep the vault current; feed Tomo.
- **Pain Points:** Insights lost to flow-protection; manual note creation is high-friction; no
  reminder that notable commits went uncaptured.

### Secondary Personas
**N/A — single-owner toolkit.** (MiYo Docker coding sessions are a *deferred* distribution target.)

## User Journey Maps

### Primary User Journey: Capture an insight mid-session
1. **Awareness:** A `feat:`/`BREAKING` commit triggers the PostToolUse commit-nudge.
2. **Consideration:** Developer judges noteworthiness (nudge is advisory; ignoring is frictionless).
3. **Adoption:** Developer runs `/capture-insight` — **or**, if `autoCapture` is on, the nudge carries
   `--auto` and the skill captures immediately without confirmation.
4. **Usage:** The skill builds an inline tagged note, writes it to the inbox via Kado, sets the watermark to `HEAD`.
5. **Retention:** Next session, unrecorded notable commits trigger the SessionStart recap-nudge
   (`/capture-insight --recap` or `--skip`).

### Secondary User Journeys
**Recap:** session-start backlog → recap-nudge → `--recap` (write) or `--skip` (discard by advancing watermark).
**Install/configure:** `install.sh` → splash → choose global vs per-repo → gather config (pre-filled
from global) → configure the `kado-tsukai` MCP server (ip/port/token) → register hooks → report Kado status.

## Feature Requirements

### Must Have Features

#### Feature 1: `capture-insight` skill — default (manual) capture
- **User Story:** As the owner-developer, I want to capture a noteworthy coding event as an inbox
  note without leaving my session, so the insight reaches Tomo.
- **Acceptance Criteria (Gherkin):**
  - [ ] Given Kado (`kado-tsukai`) is reachable, When I run `/capture-insight` and provide
    title/summary/body/category, Then an inline tagged note is written to
    `<inboxPath>/<timestamp(dateFormat)>_<slug>.md` via `kado-write`.
  - [ ] Given a successful write, When the capture completes, Then the repo watermark is set to `HEAD`.
  - [ ] Given Kado is **not** reachable, When I run `/capture-insight`, Then the skill reports the
    unmet prerequisite and does **not** fabricate or simulate the write.
  - [ ] Given the note is built, When tags are applied, Then it includes the fixed `MiYo/Tsukai/<repo>` (prefix + repo name) plus any configured `extraTags`.
  - [ ] Given `category` is provided, When the note is built, Then it is one of `feature | architecture | decision | fix`.
  - [ ] Given a strict vault, When the note is written, Then its frontmatter is minimal but valid; no owner-specific taxonomy is hardcoded. **Default fields: `title`, `tags`, `category`, `created`, `Summary`** (set is configurable).

#### Feature 2: `--auto` capture (opt-in automation)
- **User Story:** As the owner-developer, I want notable commits to optionally capture themselves, so
  I don't have to act on every nudge.
- **Acceptance Criteria:**
  - [ ] Given `autoCapture` is `true`, When the commit-nudge fires for a notable commit, Then the
    emitted nudge instructs the model to run `/capture-insight --auto` (no user confirmation).
  - [ ] Given `--auto`, When the skill runs, Then it derives the occasion from commit context and
    writes the note without interactive prompts, then sets the watermark.
  - [ ] Given `autoCapture` is `false` (default), When the commit-nudge fires, Then it only *suggests* `/capture-insight` (manual).

#### Feature 3: `capture-insight --recap` and `--skip`
- **User Story:** As the owner-developer, I want to record or discard the backlog of notable commits
  since my last capture, so the recap nudge resolves cleanly.
- **Acceptance Criteria:**
  - [ ] Given notable commits exist since the watermark, When I run `--recap`, Then the skill
    summarizes them and writes per `recapMode`: **`bundled`** (default) = one recap note with a
    section per commit; **`per-commit`** = one note per notable commit. Then it sets the watermark to `HEAD`.
  - [ ] Given I run `--skip`, When it completes, Then the watermark advances to `HEAD` with **no** note.

#### Feature 4: commit-nudge hook (PostToolUse, Bash matcher)
- **User Story:** As the owner-developer, I want a gentle prompt after notable commits.
- **Acceptance Criteria:**
  - [ ] Given a Bash call that is **not** a `git commit`, When the hook fires, Then it exits 0 immediately with no output (hard requirement — runs on every Bash call).
  - [ ] Given a `git commit` whose subject matches the trigger regex, When the hook fires, Then it
    emits a PostToolUse `additionalContext` nudge naming the commit and project — `--auto`-instructing iff `autoCapture` is on.
  - [ ] Given `jq` is unavailable, When the hook fires, Then it exits 0 silently.

#### Feature 5: recap-nudge hook (SessionStart)
- **User Story:** As the owner-developer, I want a session-start reminder when notable commits went uncaptured.
- **Acceptance Criteria:**
  - [ ] Given no watermark exists (first contact), When the hook fires, Then it seeds the watermark to `HEAD` and emits **no** nudge.
  - [ ] Given the watermark equals `HEAD`, When the hook fires, Then it exits 0 with no nudge.
  - [ ] Given notable commits since the watermark, When the hook fires, Then it emits a nudge listing up to 5 commits and the resolve options, and does **not** advance the watermark.

#### Feature 6: Interactive install/update/uninstall wizard
- **User Story:** As the owner-developer, I want install to ask how and where to set up Tsukai and to
  wire the Kado MCP server, so setup is one guided pass.
- **Acceptance Criteria:**
  - [ ] Given I run `install.sh`, When it starts, Then it shows a Tomo-style splash screen.
  - [ ] Given the wizard, When prompted, Then I choose a **global** install (registers in
    `~/.claude/settings.json`) or a **per-repo** install (registers in `<repo>/.claude/settings.local.json`).
  - [ ] Given no global-config exists, When I gather config, Then I am prompted and the answers are
    written to `~/.claude/tomo-tsukai/global-config.json`.
  - [ ] Given per-repo install, When config is written, Then prompt defaults are pre-filled from the
    global config and overrides are saved to `~/.claude/tomo-tsukai/repos/<repo-name>-<sha1-8>.json`.
  - [ ] Given I pass `--defaults`, When global-config exists, Then defaults are applied with no
    prompts; **otherwise the wizard prompts** (a global-config must exist first).
  - [ ] Given the Kado step, When prompted, Then I provide ip/port/token and install writes
    `mcpServers.kado-tsukai` into global `~/.claude.json` (one host target); the token is never written to a tracked repo file.
  - [ ] Given install runs twice, When it merges hook/MCP entries, Then no duplicates are created (idempotent).
  - [ ] Given I run `update.sh`, When it completes, Then skill+hooks are re-deployed idempotently,
    existing config is preserved, and old→new VERSION is reported; `--reconfigure` re-runs the wizard.
  - [ ] Given I run `uninstall.sh`, When it completes, Then deployed skill+hooks and Tsukai hook
    entries (global and any per-repo `settings.local.json`) are removed; config/cache and the
    `kado-tsukai` MCP entry removal is prompted.

#### Feature 7: Layered config + inline configurable note
- **User Story:** As the owner-developer, I want config resolved per-repo → global → built-in defaults,
  and notes built inline with a configurable tag, so behavior is per-repo tunable and vault-agnostic.
- **Acceptance Criteria:**
  - [ ] Given a per-repo config exists, When the skill/hooks read config, Then per-repo keys override
    global keys, falling back to global then built-in defaults (per key).
  - [ ] Given no template mechanism, When a note is built, Then it is constructed **inline** (no `kado-read`); only `kado-write` to the inbox is used.
  - [ ] Given configurable frontmatter, When a note is built, Then its tags/fields come from config (defaults are minimal, not owner-specific).

### Should Have Features
- `--reconfigure` on update to re-run the wizard without a fresh install.
- Kado prerequisite **detection** in install (reachability/key presence) with actionable next-steps.
- Recap supports one-note-per-commit or a single bundled recap note.

### Could Have Features
- Detect new ADR / `decisions.md` in `BASE..HEAD` to catch arch changes committed as `refactor:` (ADR-020 §9).
- `--dry-run` for install/update to preview deploy + merge without writing.

> Note: per-repo override of `autoCapture` was a Could-Have; **promoted to Must** — it falls out of the
> layered config for free (a per-repo `autoCapture` overrides the global one via normal key resolution).

### Won't Have (This Phase)
- Wiring Tsukai into the claude-docker **template** (deferred; `host.docker.internal` Kado URL).
- More than **one** Kado target per host.
- Vault-fetched note templates / `kado-read` (dropped — inline only).
- Any inbound surface — server, port, listener.
- Direct vault filesystem access (all vault contact via Kado).
- Tomo-side handling of Tsukai-tagged notes (separate Tomo work — **miyo-tomo#47**).
- Editing/curating notes after capture (Tomo's job).

## Detailed Feature Specifications

### Feature: Interactive install/update wizard (most complex)
**Description:** `install.sh` shows a splash, deploys versioned artifacts, runs a config wizard
(global or per-repo), wires the `kado-tsukai` MCP server, and registers hooks — all idempotent.

**User Flow:**
1. User runs `./install.sh` (optionally `--defaults`).
2. Splash screen (Tomo-style).
3. Deploy `skills/capture-insight/` + `hooks/tomo-tsukai/` to `~/.claude/...`; record VERSION.
4. Prompt: global or per-repo install?
5. Gather config (`inboxPath`, `dateFormat`, `extraTags`, `kadoServer`, `autoCapture`,
   `recapMode`, `triggerSubjectRegex`), pre-filled from global-config (or built-in defaults).
   (The note tag prefix is fixed `MiYo/Tsukai/` and is not prompted.)
6. Configure Kado: prompt ip/port/token → write `mcpServers.kado-tsukai` to global `~/.claude.json`.
7. Write config to chosen scope; register hooks in the chosen `settings*.json` (idempotent merge).
8. Detect Kado reachability; print status/next-steps.

**Business Rules:**
- Per-repo prompt defaults derive from the current global-config (or built-in defaults if none).
- Hook + MCP merges are idempotent — re-running never duplicates entries.
- Tsukai config files live under `~/.claude/tomo-tsukai/` — never inside arbitrary target repos
  (only the gitignored `.claude/settings.local.json` is added to a target repo on per-repo install).
- The Kado token is written **only** to global `~/.claude.json` — never to a tracked repo file.
- One Kado target per host: the `kado-tsukai` MCP entry is global regardless of install scope.

**Edge Cases:**
- Missing `jq` → install aborts early with a clear message.
- Existing global hooks/MCP servers from other tools → merge preserves them; only Tsukai entries change.
- Existing `kado-tsukai` MCP entry or Tsukai hook entries (re-install) → updated in place, never duplicated;
  if the existing `kado-tsukai` token differs, confirm before overwriting (don't clobber a working key).
- `~/.claude.json` / `settings.json` absent or empty → tolerate (default to `{}` then merge).
- Per-repo install in a non-git directory → fall back to global with a warning (no repo-root key).
- `--defaults` with no global-config → prompt (cannot apply non-existent defaults).
- `update.sh` before any install → instruct to run `install.sh` first.

## Success Metrics

### Key Performance Indicators
Internal toolkit; "success" is functional adoption by the single owner.
- **Adoption:** Toolkit installed; both nudges active; `kado-tsukai` wired; ≥1 capture note in the inbox.
- **Engagement:** Notable commits reliably nudge; `/capture-insight` round-trips to the vault.
- **Quality:** commit-nudge adds no perceptible latency to non-commit Bash calls; notes write
  successfully; settings/MCP merges never duplicate.
- **Business Impact:** N/A — qualitative (fewer lost insights).

### Tracking Requirements
No telemetry (constitution L1). Local-only state + operator-visible signals:

| Event | Properties | Purpose |
|-------|------------|---------|
| Capture written | inbox path, watermark SHA (local file) | Mark repo captured up to `HEAD` |
| Recap/skip | watermark SHA | Advance watermark, clear recap nudge |
| Nudge emitted | commit subject, project, auto-flag (transient `additionalContext`) | Prompt the operator; not persisted |

## Constraints and Assumptions

### Constraints
- **House style:** bash, **macOS bash 3.2 safe** (no `${var^}`, assoc arrays, `mapfile`), `jq`-guarded, early-exit.
- **Privacy (constitution L1):** local-first; no telemetry; vault access via Kado only; Kado scope **write-only, inbox-only**.
- **Token handling (CON-4, revised):** install **does** write the Kado token, but **only** to global
  `~/.claude.json`; never to a tracked repo file or any `~/.claude/tomo-tsukai/` config file.
- **Build/test split:** built in a Linux container; target is the macOS host; live `kado-write` e2e needs host Kado.
- **Outbound-only:** no server/port/listener; MCP client of Kado.
- **One Kado target per host.**

### Assumptions
- `jq` available on the host (hooks + install guard on it).
- The user has (or creates during install) a Kado **write-scoped, inbox-only** key.
- `kado-write` may surface as `kado-write` or `mcp__kado-tsukai__kado-write` — referenced flexibly.
- The vault has an inbox folder (default `100 Inbox/`) set at install time.

## Risks and Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| commit-nudge slows every Bash call | High | Low | Hard early-exit on non-`git commit`; `jq`-guard; no network |
| Lossy recap filter misses `refactor:` arch changes | Medium | Medium | Documented (ADR-020 §9); Could-Have detection |
| Kado not wired → silent no-op | Medium | Medium | Skill reports prerequisite; install detects + guides |
| Token mishandled | High | Low | Written only to global `~/.claude.json`; never tracked; uninstall prompts removal |
| `autoCapture` writes noisy/unwanted notes | Medium | Medium | Off by default; opt-in; per-repo override (Could-Have) |
| settings/MCP merge corrupts/duplicates | Medium | Low | jq-based idempotent merge; double-run assertion |

## Open Questions
_All resolved 2026-06-06 (point-by-point review):_
- [x] **Minimal frontmatter default** → `title`, `tags`, `category`, `created`, `Summary` (set configurable).
- [x] **Recap output** → `bundled` default (section per commit); config `recapMode = bundled|per-commit`.
- [x] **`autoCapture` scope** → per-repo overridable (free via layered config); global value is the baseline.

---

## Supporting Research

### Competitive Analysis
**N/A — internal toolkit.** Closest reference is the MiYo handoff/nudge pattern (hooks emitting `additionalContext`).

### User Research
**N/A — single-owner toolkit.** Requirements derive from ADR-020 + the Kouzou build spec + owner review.

### Market Data
**N/A — internal toolkit.**
