# CLAUDE.md — <Project Name>

> Drop this file at the root of a **code repo** (not the vault). Claude Code loads it
> automatically when you work in that repo. Keep it short — it's context, not a manual.
> The durable *knowledge* about this project lives in your brain vault
> (`~/brain/projects/<slug>.md`); this file is just the in-repo orientation.

## What this is
<One or two sentences: what the project does and who it's for.>

## Stack
- **Language / framework:** <e.g. TypeScript, React, Vite>
- **Package manager:** <npm / pnpm / uv / cargo …>

## Commands
- **Install:** `<install command>`
- **Dev:** `<run command>`
- **Build:** `<build command>`
- **Test:** `<test command>`
- **Lint / format:** `<lint command>`

## Conventions
- <House style, naming, folder layout — anything Claude should match without asking.>
- <e.g. "Match the surrounding code's comment density and idioms.">

## Guardrails
- <Things to never do here — e.g. "don't touch `/legacy`", "no new dependencies without asking".>
- Record notable architectural choices as ADRs in the vault (`/decision`), not just in code comments.

## Where the knowledge lives
- Vault MOC: `~/brain/projects/<slug>.md`
- Related ADRs / debug notes: linked from that MOC.
