# Optional dependencies

This repo ships **only original config** — the brain vault, the router hook, the status line,
and the skills. It does **not** bundle third-party code: plugins are fetched from *their own*
sources, and only when you opt in. None of these are required — the core loop works without
any of them, and the router hook simply skips paths whose tools aren't installed.

> **Trust note:** opting in means Claude Code will download and run code from the repos
> below. Review them first if that matters to you (it should).

## The plugin bundle (offered by `install.sh`)

The installer asks whether to enable these two; saying yes installs
`claude/settings.plugins.json` as your settings, and Claude Code fetches them from their
marketplaces on first run. Force the choice non-interactively with `CLAUDE_BRAIN_PLUGINS=1`
(or `0`).

| Plugin | What it adds | Source |
|---|---|---|
| **everything-claude-code** | `/plan`, `/tdd`, `/code-review`, `/e2e`, `/refactor-clean` workflows + specialist agents (planner, architect, code-reviewer, security-reviewer, tdd-guide) | `worldflowai/everything-claude-code` |
| **document-skills** | Read/write `.docx`, `.pptx`, `.xlsx`, `.pdf` | `anthropics/skills` (Anthropic) |

Enable later by merging `claude/settings.plugins.json` over your `~/.claude/settings.json`,
or inside Claude Code:

```
/plugin marketplace add anthropics/skills
/plugin install document-skills
```

## GSD — structured project workflow (offered by `install.sh`)

[GSD (get-shit-done)](https://www.npmjs.com/package/get-shit-done-cc) adds the
`/gsd-new-project` → `/gsd-plan-phase` → `/gsd-execute-phase` → verify loop the router's
path 1 refers to. The installer offers it (`CLAUDE_BRAIN_GSD=1|0` to force); install it
yourself any time:

```bash
npx get-shit-done-cc
```

## More plugins

Anything in the marketplace works the same way. Other ones this setup plays well with:

| Plugin | What it adds |
|---|---|
| **Cloudflare skills** | `wrangler`, `workers-best-practices`, `durable-objects`, … |

See the [official docs](https://docs.claude.com/en/docs/claude-code/overview) for the
current settings format (`extraKnownMarketplaces` / `enabledPlugins`).

## MCP servers

See [`../mcp/`](../mcp/) for MCP server templates (currently Exa web search). These extend
Claude's *tools* rather than its behavior, and are also optional.
