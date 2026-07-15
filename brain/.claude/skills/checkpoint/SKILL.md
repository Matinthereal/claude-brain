---
name: checkpoint
description: End of session. Write state to today's daily note, reconcile MEMORY.md, commit.
---
End of session. Do these in order:

1. **Daily note** — append to today's `daily/` note: what we did, what's unresolved, and the exact
   next action. Keep the session entry to ~one paragraph; detail lives in the notes we linked.

2. **Reconcile MEMORY.md — do NOT append a session summary.** MEMORY.md is a lean index, not a log.
   - REPLACE any line the session superseded (never stack a newer line above a stale one).
   - Add at most 1–2 new one-line facts, each with a `[[link]]` to the note holding the detail.
   - "Latest commit" and "▶ NEXT" live ONLY in the project's MOC resume block — MEMORY.md points there.
   - Per-project budget in MEMORY.md ≈ 5 lines. If the whole file exceeds ~80 lines / ~1500 words,
     distill the oldest entries into their MOC before finishing. Run `python3 scripts/vault-check.py`
     if unsure.

3. **Commit** — the checkpoint isn't done until the tree is clean: `git add -A && git commit` with a
   descriptive message, then `git push` if a remote exists. Warn me if push fails or if there's a
   remote to set up.

4. Confirm what you saved in 3 lines.
