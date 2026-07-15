# Architecture — how the pieces fit

Two directories get installed, and they play different roles.

```
~/.claude/                 # global Claude Code config (behavior)
  CLAUDE.md                # 2-line pointer: "the vault lives at ~/brain"
  settings.json            # wires the router hook + statusline, sane defaults
  statusline.py            # custom status line (context %, rate limits, daily tokens)
  hooks/
    route-check.js         # UserPromptSubmit hook — the "pick a path" nudge

~/brain/                   # the knowledge vault (memory)
  CLAUDE.md                # the Operating Brain — rules the assistant follows
  MEMORY.md                # lean one-line-per-fact index of durable state
  .claude/skills/          # /brain /checkpoint /decision /doc /log-bug /newproject /vault-lint
  templates/               # note skeletons (daily, debug, decision, knowledge, project)
  scripts/vault-check.py   # the vault health linter (/vault-lint)
  projects/ decisions/ debug/ knowledge/ daily/ 00-inbox/ 40-archive/
```

## The loop

```
          ┌──────────────────────────────────────────────┐
          │                                              │
   /brain │  read MEMORY.md + latest daily + active MOC  │
   ───────►  → 5-line "where we are"                     │
          │                                              │
          │  ...do the work (code lives in other repos)  │
          │  decisions → /decision   bugs → /log-bug     │
          │                                              │
/checkpoint  write today's daily note, reconcile         │
   ───────►  MEMORY.md, git commit                       │
          │                                              │
          └──────────────────────────────────────────────┘
                    next session picks up here
```

## The two config layers

- **`~/.claude/` is *behavior*** — how Claude routes requests, what the status line shows,
  which hooks fire. It's small and rarely changes.
- **`~/brain/` is *memory*** — what Claude knows about your work. It grows every session and
  is the thing worth backing up.

Keeping them separate means you can wipe and reinstall the config without touching your
accumulated knowledge, and vice-versa.

## The router hook

`route-check.js` runs on every prompt you submit (skipping slash commands and very short
prompts). It injects a short reminder telling Claude to commit to one execution path before
acting. It's deliberately tool-agnostic — see [dependencies.md](dependencies.md) for
optional plugins that give it more specific paths to route into.

## The vault linter

`vault-check.py` (run via `/vault-lint`) is pure-stdlib Python. It flags missing frontmatter,
broken `[[wikilinks]]`, orphan notes, stale "active" notes, and a bloated `MEMORY.md`. Run it
on a clean tree and fix or explicitly waive every finding.
