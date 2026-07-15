---
type: debug
project: example-webapp
status: resolved
tags: [vite, build]
date: 2026-01-02
links: [[example-webapp]], [[relative-asset-paths]]
---

# Blank page after `npm run build`

## Symptom
Dev server works, but the production build renders a blank page. Console:
`Failed to load module script: Expected a JavaScript module script but the server responded with a MIME type of "text/html"`.

## Repro
1. `npm run build && npx serve dist` — works.
2. Deploy `dist/` to a sub-path (e.g. `example.com/app/`) — blank page.

## Investigation
- Ruled out a JS error: the bundle never loads at all.
- Ruled out the server: the asset URLs in `index.html` start with `/assets/…` — absolute,
  so they 404 (as HTML) when the app is served from a sub-path.

## Root cause
Vite defaults `base` to `/`. Served from a sub-path, every asset URL points at the wrong root.

## Fix
Set `base: './'` in `vite.config.ts`. Commit `abc1234`.

## Lesson
Absolute asset paths break sub-path deploys — see [[relative-asset-paths]].

> _This is an example note showing the debug format. Delete it once you've logged a real bug via `/log-bug`._
