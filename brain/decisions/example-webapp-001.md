---
type: decision
project: example-webapp
status: accepted
adr: example-webapp-001
tags: [adr, build-tooling]
date: 2026-01-01
links: [[example-webapp]]
---

# ADR-001 — Use Vite instead of Webpack

## Context
The demo webapp needs a dev server and bundler. This ADR exists to show what a recorded
decision looks like in the vault — replace it with real ones via `/decision`.

## Options considered
- **Vite** — fast HMR, minimal config, modern default.
- **Webpack** — battle-tested, but heavier config and slower cold starts for a small app.

## Decision
Use Vite.

## Consequences
- Faster local iteration and near-zero bundler config.
- If the app later needs an exotic Webpack-only loader, revisit this ADR and mark it `superseded`.
