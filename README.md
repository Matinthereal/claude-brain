# 🧠 claude-brain

[![CI](https://github.com/Matinthereal/claude-brain/actions/workflows/ci.yml/badge.svg)](https://github.com/Matinthereal/claude-brain/actions/workflows/ci.yml)

**Give Claude Code a second brain.** A persistent, version-controlled memory vault plus
smart request-routing and disciplined build/debug/decision workflows — so every session
starts already knowing what you're working on.

> A fresh Claude Code session knows nothing about your projects. This setup fixes that:
> Claude reads a knowledge vault at the start of each session and writes back to it at the
> end. Your context survives across sessions, machines, and cleared histories.

---

## What it makes Claude good at

- 🗂 **Remembering across sessions.** A Markdown "brain" vault holds your projects,
  decisions (ADRs), bug logs, and distilled knowledge. `/brain` loads it; `/checkpoint`
  saves it. Next session picks up exactly where you left off.
- 🧭 **Routing before acting.** A prompt hook nudges Claude to pick one deliberate path —
  plan-and-build, capture-knowledge, research, or just-answer — instead of blindly typing code.
- ✍️ **Capturing decisions as you go.** `/decision` writes an ADR, `/log-bug` writes a
  structured bug note, `/doc` writes a how-to — all linked into a graph via `[[wikilinks]]`.
- 🩺 **Keeping memory healthy.** `/vault-lint` flags broken links, orphan notes, stale
  statuses, and a bloated index, so the brain stays trustworthy.
- 📊 **A useful status line.** Context usage, rate-limit windows, and today's token spend at
  a glance.

It's opinionated but small, and every piece is plain text you own.

---

## Quick install

```bash
git clone https://github.com/Matinthereal/claude-brain.git
cd claude-brain
./install.sh
```

The installer is **safe and idempotent**: it backs up anything it would overwrite
(timestamped under `~/.claude-brain-backups/`) and, if you already have a `~/brain` vault,
it installs only the system files and **never touches your existing notes**.

Then start Claude Code and run:

```
/brain
```

### Prefer to look before you leap?

```bash
git clone https://github.com/Matinthereal/claude-brain.git
cd claude-brain
cat install.sh          # read exactly what it does
CLAUDE_DIR=/tmp/try-claude BRAIN_DIR=/tmp/try-brain ./install.sh   # dry-run into temp dirs
```

---

## What gets installed where

```
~/.claude/                 # Claude Code config (behavior)
  CLAUDE.md                #   2-line pointer to the vault
  settings.json            #   wires the router hook + status line (only if you have none)
  statusline.py            #   the custom status line
  hooks/route-check.js     #   the "pick a path" prompt hook

~/brain/                   # the knowledge vault (memory)
  CLAUDE.md                #   the Operating Brain — rules Claude follows in the vault
  MEMORY.md                #   lean one-line-per-fact index of durable state
  .claude/skills/          #   the slash-command skills (below)
  templates/               #   note skeletons
  scripts/vault-check.py   #   the vault linter
  projects/ decisions/ debug/ knowledge/ daily/ 00-inbox/ 40-archive/
```

If you already have a `settings.json`, the installer drops ours as
`settings.json.claude-brain-new` and asks you to merge the `hooks` + `statusLine` blocks —
it won't overwrite your keys.

---

## What a session looks like

```
you    > /brain
claude > 1. Last did: fixed the blank-page deploy bug (absolute asset paths) — logged +
            distilled into a knowledge note.
         2. Open: nothing blocking; example project is a placeholder.
         3. Suggested next: delete the example notes and /newproject your first real project.
         Waiting for your go-ahead.

you    > let's add auth to the webapp. use httpOnly cookie sessions, not JWTs.
claude > [builds it] …done, tests green. That's an architectural choice worth recording —
         want me to log "cookie sessions over JWTs" as an ADR?         ← proactive, asks first

you    > yes
claude > Wrote decisions/example-webapp-002-cookie-sessions.md, linked from the project MOC.

you    > /checkpoint
claude > Appended today's daily note, reconciled MEMORY.md (1 line updated), committed.
```

Days later, on a different machine, `/brain` reconstructs all of that in five lines.

## The skills

| Command | What it does |
|---|---|
| `/brain` | Start of session — loads state and gives a 5-line "where we are". |
| `/checkpoint` | End of session — writes today's note, reconciles `MEMORY.md`, commits. |
| `/newproject` | Scaffold a new project MOC + first ADR. |
| `/decision` | Record an architecture decision (ADR) into `decisions/`. |
| `/log-bug` | Capture a bug into `debug/` (symptom → repro → root cause → fix → lesson). |
| `/doc` | Generate or update a `knowledge/` how-to. |
| `/vault-lint` | Run the vault health check and fix findings. |

---

## Customize it

- **Make it yours.** Edit `~/brain/CLAUDE.md` — it's the rulebook. The default is written in
  first person; keep it, or rewrite the voice and preferences to match how *you* work.
- **Seed `MEMORY.md`** with your standing preferences and environment facts.
- **Extend the router.** `~/.claude/hooks/route-check.js` is deliberately tool-agnostic. If
  you install the optional plugins (below), add their commands to the routing paths.
- **Add skills.** Drop a new folder under `~/brain/.claude/skills/<name>/SKILL.md`.

## Optional extras (the full experience)

The installer **offers** two opt-ins — it never installs third-party code silently:

- **The plugin bundle** — [everything-claude-code](https://github.com/worldflowai/everything-claude-code)
  (`/plan`, `/tdd`, `/code-review`, `/e2e` + specialist agents) and Anthropic's
  [document-skills](https://github.com/anthropics/skills) (.docx/.pptx/.xlsx/.pdf). Saying yes
  ships a settings variant that has Claude Code fetch them from their own marketplaces.
- **GSD** — the structured `/gsd-*` plan→execute→verify project workflow
  (`npx get-shit-done-cc`).

Say no to both and everything still works — the router just skips those paths. Force choices
non-interactively with `CLAUDE_BRAIN_PLUGINS=1|0` and `CLAUDE_BRAIN_GSD=1|0`. Details and
trust notes: [`docs/dependencies.md`](docs/dependencies.md); MCP servers: [`mcp/`](mcp/).

## Using it with other AI coding agents

The brain vault is agent-agnostic: plain Markdown + git, no Claude-specific format. For
agents that read [`AGENTS.md`](https://agents.md) instead of `CLAUDE.md`:

```bash
ln -s CLAUDE.md ~/brain/AGENTS.md
```

The skills/hooks are Claude Code-specific, but the conventions (`MEMORY.md` index, MOCs,
ADRs, debug notes, the checkpoint ritual) work with any agent that can read files — point it
at `~/brain/CLAUDE.md` and ask it to follow the rules.

## Learn the philosophy

- [`docs/philosophy.md`](docs/philosophy.md) — why memory-first, and the five principles.
- [`docs/architecture.md`](docs/architecture.md) — how the two config layers fit together.

---

## Tests

The installer's safety properties are covered by an automated suite (fresh install,
idempotent re-run, **existing-vault-is-never-touched**, uninstall) that runs in CI on
every push:

```bash
./tests/test-install.sh
```

## Uninstall / restore

```bash
./uninstall.sh
```

Removes the hook and helper files, points you at your latest backup to restore, and — by
design — **never deletes your vault**. Your notes are yours.

---

## License

[Apache-2.0](LICENSE). Not affiliated with or endorsed by Anthropic. Third-party plugins
referenced in the docs are installed separately under their own licenses and are not
distributed here.
