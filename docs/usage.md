# Usage

## Basic use

After a noteworthy coding event — a feature shipped, an architecture decision, a significant fix —
capture it as an initial Obsidian inbox note:

```
/capture-insight
```

You give it a short title, a one-sentence summary, a body (what / why / consequence / follow-ups),
and a category (`feature`, `architecture`, `decision`, or `fix`). The skill builds the note inline,
tags it `MiYo/Tsukai/<repo>` (a fixed prefix plus the repo name), writes it to your inbox through Kado, and
records a watermark at the current commit. Run it from inside a git repo.

## Modes

`/capture-insight` takes one optional argument:

| Mode | What it does |
|------|--------------|
| *(none)* | Interactive capture — you supply the occasion. |
| `--auto` | No prompts — derives the occasion from the latest commit's subject, body, and diff. Used automatically by the commit-nudge when `autoCapture` is on. |
| `--recap` | Records the backlog of notable commits since the last capture (one bundled note by default, or one per commit — see `recapMode`), then advances the watermark. |
| `--skip` | Discards that backlog: advances the watermark to the current commit without writing anything. |

## The nudge flow

Two hooks remind you to capture. The hooks themselves never write notes — they emit a nudge and the
skill does the writing. With `autoCapture` **off** (the default) a nudge is just a suggestion you act
on manually; with `autoCapture` **on**, the commit-nudge instructs `/capture-insight --auto`, so a
notable commit is captured automatically without confirmation.

- **commit-nudge** (after a commit): when you make a `feat:` or `BREAKING CHANGE` commit, it suggests
  `/capture-insight` — or, if `autoCapture` is on, instructs `/capture-insight --auto`. Other commits
  are silent.
- **recap-nudge** (at session start): if notable commits piled up since your last capture, it lists
  them and points you to `/capture-insight --recap` (record) or `--skip` (discard). It never advances
  the watermark itself, so the reminder persists until you resolve it.

A typical loop: make a `feat:` commit → see the nudge → `/capture-insight` → note lands in your
inbox. Miss a few? Next session the recap-nudge catches them up.

## What a successful capture looks like

- A new note at `<inboxPath>/<timestamp>_<slug>.md` in your vault, tagged `MiYo/Tsukai/<repo>`,
  visible in Obsidian's inbox.
- The repo's watermark advances to the current `HEAD`, so the recap-nudge stops reminding you about
  those commits.

If Kado isn't reachable, `/capture-insight` reports the unmet prerequisite and writes nothing — it
never fabricates a note. See [Troubleshooting](troubleshooting.md).
