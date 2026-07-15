# Optional dependencies

This repo ships **only original config** — the brain vault, the router hook, the status line,
and the skills. It deliberately does **not** bundle third-party plugins (that would be a
redistribution and licensing mess, and they're better installed from source so they stay
updated). None of these are required — the core loop works without any of them.

If you want the fuller experience this setup was tuned against, install the plugins below via
Claude Code's plugin marketplace (`/plugin`), then extend `route-check.js` to name their
commands in the routing paths.

## Plugins

| Plugin | What it adds | Source |
|---|---|---|
| **document-skills** | Read/write `.docx`, `.pptx`, `.xlsx`, `.pdf` | `anthropics/skills` |
| **everything-claude-code** | `/plan`, `/tdd`, `/code-review`, `/e2e`, `/refactor-clean` workflows + specialist agents | `worldflowai/everything-claude-code` |
| **GSD (get-shit-done)** | Structured plan → execute → verify project workflow (`/gsd-*`) | search the marketplace for "get-shit-done" |
| **Cloudflare skills** | `wrangler`, `workers-best-practices`, `durable-objects`, etc. | Cloudflare's skills marketplace |

## Adding a marketplace

```bash
# inside Claude Code
/plugin marketplace add anthropics/skills
/plugin install document-skills
```

Or add marketplaces in `~/.claude/settings.json` under `extraKnownMarketplaces`, then enable
plugins under `enabledPlugins`. See the
[official docs](https://docs.claude.com/en/docs/claude-code/overview) for the current format.

## MCP servers

See [`../mcp/`](../mcp/) for MCP server templates (currently Exa web search). These extend
Claude's *tools* rather than its behavior, and are also optional.
