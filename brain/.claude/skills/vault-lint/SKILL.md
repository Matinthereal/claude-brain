---
name: vault-lint
description: 'Run the vault health check: broken links, orphans, missing frontmatter, stale statuses, MEMORY.md size.'
---

# vault-lint

Run the vault health linter and act on what it finds.

## Steps

1. **Start clean.** Run `git status`. If the working tree is dirty, tell me and
   suggest committing or stashing first — lint findings are only meaningful
   against a clean tree, and any fixes should land as their own commit.

2. **Run the check** from the vault root:

   ```
   python3 scripts/vault-check.py
   ```

   It scans every note (skipping `.obsidian`, `.git`, `.claude`, `templates`,
   and `knowledge/assets`) and prints a grouped summary. Exit code is nonzero
   when any **HIGH** issue is present.

3. **Triage the output** by group:
   - **HIGH — missing frontmatter / required keys:** add the `type` (and
     `status` for non-daily notes) per the schema in `CLAUDE.md`.
   - **HIGH — unresolved wikilinks:** fix the typo, create the missing note, or
     drop the link. Do not leave a dangling `[[link]]`.
   - **WARN — orphans:** wire the note into the graph from a relevant MOC or
     sibling note, or accept that it is intentionally standalone.
   - **WARN — stale active notes:** flip `status` to `resolved`/`archived`, or
     confirm the work is genuinely still active.
   - **WARN — MEMORY.md bloat:** distil or prune it back under the word limit.

4. **Fix or explicitly waive every finding.** For each item either apply the fix
   or state, in your reply to me, why it is being waived (e.g. "orphan is a
   deliberate cold-storage stub"). Never silently ignore a finding.

5. **Re-run** `python3 scripts/vault-check.py` and confirm HIGH is back to zero
   before committing the fixes.
