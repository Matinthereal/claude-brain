# MCP server templates

[Model Context Protocol](https://modelcontextprotocol.io) servers give Claude Code
extra tools (web search, databases, cloud APIs, …). These are **templates** — no real
credentials are included. Fill in placeholders before use.

## Included

- **`exa.json`** — [Exa](https://exa.ai) web search + fetch over HTTP. Powers
  research-style workflows. The hosted endpoint works without a key for basic use.

## How to install one

Either add it via the CLI:

```bash
claude mcp add exa --transport http https://mcp.exa.ai/mcp
```

…or merge the `mcpServers` block from the template into your `~/.claude.json`.

## Add your own

Any server that speaks MCP works. Drop a new `*.json` here following the same shape,
keep credentials out of the file (use `${ENV_VARS}` or `claude mcp add`), and never
commit real keys.
