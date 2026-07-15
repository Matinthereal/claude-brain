---
type: knowledge
project: example-webapp
status: active
tags: [web, deploys]
date: 2026-01-02
links: [[example-webapp-blank-page]]
---

# Relative asset paths for portable deploys

Bundled web apps should reference their assets relatively (`./assets/…`) unless you control
the exact serving root — absolute paths (`/assets/…`) silently break sub-path deploys.

## How it works
The browser resolves `/assets/x.js` against the *domain root*, not the app's location. An app
served from `example.com/app/` will request `example.com/assets/x.js` — a 404 that usually
comes back as an HTML error page, producing MIME-type module errors.

## How to use
1. Vite: `base: './'` in `vite.config.ts`.
2. Webpack: `publicPath: 'auto'` (or `''`).
3. Plain HTML: prefer `href="./style.css"` over `href="/style.css"`.

## Gotchas
- Client-side routers still need a server rewrite to `index.html`; relative paths don't fix that.
- Absolute paths are *correct* when the app always owns the domain root — this is a portability
  trade-off, not a universal rule.

> _This is an example note showing the knowledge format. Delete it once you have real notes via `/doc`._
