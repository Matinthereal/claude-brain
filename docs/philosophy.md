# Philosophy

This setup is built on one idea: **an AI assistant is only as good as its memory.**

A fresh Claude Code session knows nothing about your projects, your decisions, or the bug
you fixed last week. So every session, you re-explain — or worse, you don't, and the same
mistakes come back. This config fixes that by giving Claude a **second brain**: a durable,
version-controlled knowledge vault it reads at the start of each session and writes back to
at the end.

## The five principles

1. **The vault is memory.** If a decision, a bug, or a useful fact isn't written down, it
   didn't happen. Capture it — proactively, but only with your quick yes.

2. **Read narrow, not wide.** Never ingest the whole vault. Filter by frontmatter and
   filenames, follow a Map of Content, then open only the 1–3 notes that matter. Token
   discipline is a feature.

3. **Link everything.** Notes connect via `[[wikilinks]]` into a graph, so related context
   surfaces itself. Link only where understanding A genuinely changes how you read B.

4. **Route before you act.** A prompt-submit hook nudges Claude to pick one deliberate
   execution path — plan-and-build, capture-knowledge, research, or just-answer — instead
   of defaulting to "start typing code."

5. **Proactive, but ask first.** Claude flags what's worth logging and writes it on your
   confirmation. It never makes wide edits or deletes without asking.

## Why a plain-files vault

The vault is just Markdown in a Git repo (readable in [Obsidian](https://obsidian.md), any
editor, or on GitHub). No database, no lock-in, no service. That means:

- **It survives.** Your knowledge outlives any single tool or model.
- **It's diffable.** Every change to your memory is a Git commit you can review.
- **It's yours.** Plain text you fully own and can grep, back up, and carry anywhere.

## What "good" looks like

You start a session with `/brain`, get a five-line status of where things stand, do the
work, then `/checkpoint` to save state and commit. Next session — days later, different
machine, cleared context — Claude picks up exactly where you left off. That continuity is
the whole point.
