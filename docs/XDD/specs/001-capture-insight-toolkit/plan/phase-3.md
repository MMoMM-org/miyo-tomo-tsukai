---
title: "Phase 3: Nudge hooks"
status: pending
version: "1.0"
phase: 3
---

# Phase 3: Nudge hooks

## Phase Context

**GATE**: Read before starting.

**Specification References**:
- `[ref: SDD/Runtime View/Trigger Flows]`, `[ref: SDD/Complex Logic]` (recap-nudge algorithm)
- `[ref: SDD/Constraints]` CON-1 (bash 3.2, early-exit), CON-6
- `[ref: PRD/Feature 3,4]`
- Original verbatim scripts: build spec §4a/§4b

**Key Decisions**:
- commit-nudge runs on EVERY Bash call → non-commit early-exit is a hard requirement.
- recap-nudge seeds watermark on first contact; never advances it.
- Both hooks read `triggerSubjectRegex` via config resolution with a safe built-in default.

**Dependencies**: Phase 1 (config), Phase 2 (config-resolution idiom reused). Deliverable: the two deterministic triggers.

---

## Tasks

Delivers the deterministic nudges that prompt capture without authoring.

- [ ] **T3.1 `hooks/tomo-tsukai/commit-nudge.sh`** `[activity: bash-hook]` `[parallel: true]`
  1. Prime: Read Trigger Flows + build spec §4a `[ref: SDD/Runtime View]`.
  2. Test (crafted stdin):
     - non-`git commit` command → exit 0, **no output**.
     - `git commit` with `feat:` subject (temp repo) → emits `additionalContext`.
     - `jq` absent → exit 0 silent.
  3. Implement: PostToolUse(Bash) hook; `case` early-exit before any git work; config regex with default `^feat(\(.+\))?:|BREAKING CHANGE`; nudge text instructs `/capture-insight --auto` iff `autoCapture` resolves true, else suggests manual.
  4. Validate: `bash -n`; bash 3.2 constructs only; crafted-input cases pass (incl. autoCapture on/off text).
  5. Success: `[ref: PRD/AC F4]` (silent on non-commit; nudge on notable commit; auto-flag honored).

- [ ] **T3.2 `hooks/tomo-tsukai/recap-nudge.sh`** `[activity: bash-hook]` `[parallel: true]`
  1. Prime: Read Complex Logic algorithm + build spec §4b `[ref: SDD/Complex Logic]`.
  2. Test (temp git repo + throwaway HOME):
     - first run → seeds `<hash>.captured-sha`, **no nudge**.
     - watermark==HEAD → exit 0, no nudge.
     - add `feat:` commit → run → nudge listing ≤5 commits; watermark **unchanged**.
  3. Implement: SessionStart hook; cache keyed by `<repo-name>-<sha1-8(root)>`; seed/compare/list; never advance watermark.
  4. Validate: `bash -n`; bash 3.2 safe; watermark file content is the SHA; nudge omitted when expected.
  5. Success: `[ref: PRD/AC F5]` (seed-no-nudge; nudge-without-advancing).

- [ ] **T3.3 `chmod +x` + executability** `[activity: bash-hook]`
  1. Prime: Deployed-artifact expectations `[ref: SDD/Building Block View]`.
  2. Test: both hooks have exec bit; shebang `#!/usr/bin/env bash`.
  3. Implement: set exec bits in repo (install also re-chmods on deploy).
  4. Validate: `test -x` both.
  5. Success: hooks runnable as registered commands.

- [ ] **T3.4 Phase Validation** `[activity: validate]`
  - All crafted-input cases pass; `bash -n` clean; no bash-4 constructs (`grep -nE '\$\{[a-zA-Z_]+\^|declare -A|mapfile'` finds nothing). Commit (`feat`).
