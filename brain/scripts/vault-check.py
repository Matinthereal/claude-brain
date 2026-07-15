#!/usr/bin/env python3
"""vault-check.py — health lint for the ~/brain Obsidian vault.

Scans every Markdown note (skipping infra + asset dirs) and reports:
  HIGH  1. missing frontmatter / required `type` (and `status` on non-daily notes)
  HIGH  2. unresolved [[wikilinks]] (target basename is not a known .md file)
  WARN  3. orphan non-daily notes (nothing links to them)
  WARN  4. stale project/debug notes (status: active, mtime > 30 days old)
  WARN  5. MEMORY.md bloat (> 1500 words)

Exit status is nonzero when any HIGH issue is found. Pure python3 stdlib, read-only.
"""

import os
import re
import sys
import time

VAULT = os.environ.get("BRAIN_VAULT", os.path.expanduser("~/brain"))
SKIP_DIRS = {".obsidian", ".git", ".claude", "templates"}   # pruned anywhere in the tree
SKIP_RELPATHS = {os.path.join("knowledge", "assets")}       # kept out but keep knowledge/learned
STALE_DAYS = 30
MEMORY_WORD_LIMIT = 1500
# Operating files, not content notes: still scanned for links, but exempt from the
# per-note frontmatter/orphan rules (MEMORY.md has its own word-budget rule below).
EXEMPT_NOTES = {"CLAUDE.md", "MEMORY.md"}
# Illustrative link targets that appear in docs/templates, not real notes.
IGNORE_LINKS = {"wikilinks", "related-note", "knowledge", "create a link"}
IGNORE_LINK_EXT = (".png", ".jpg", ".svg")                  # embedded images, not note links

WIKILINK_RE = re.compile(r"\[\[([^\[\]]+)\]\]")             # [[target]], [[target|alias]], [[t#h]]
FRONTMATTER_RE = re.compile(r"^---\s*\n(.*?)\n---", re.DOTALL)
FENCE_RE = re.compile(r"```.*?```", re.DOTALL)              # fenced code — Obsidian ignores links inside
INLINE_CODE_RE = re.compile(r"`[^`]*`")                     # inline code spans, likewise


def strip_code(text):
    """Remove fenced + inline code so illustrative [[examples]] in code aren't counted as links."""
    return INLINE_CODE_RE.sub("", FENCE_RE.sub("", text))


def walk_notes():
    """Yield absolute paths of every .md file that should be linted."""
    for root, dirs, files in os.walk(VAULT):
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS]   # prune infra dirs in place
        rel = os.path.relpath(root, VAULT)
        if any(rel == p or rel.startswith(p + os.sep) for p in SKIP_RELPATHS):
            continue
        for f in files:
            if f.endswith(".md"):
                yield os.path.join(root, f)


def parse_frontmatter(text):
    """Return a dict of top-level `key: value` pairs from YAML frontmatter, or None if absent."""
    m = FRONTMATTER_RE.match(text)
    if not m:
        return None
    fm = {}
    for line in m.group(1).splitlines():
        # only top-level scalar keys — skip nested list/comment/indented lines
        if ":" in line and not line.startswith((" ", "\t", "-", "#")):
            k, v = line.split(":", 1)
            fm[k.strip()] = v.strip()
    return fm


def link_target(raw):
    """Normalise a raw wikilink body to its bare target basename (drop |alias, #heading, path)."""
    t = raw.split("|", 1)[0].split("#", 1)[0].strip()
    return os.path.basename(t)


def main():
    notes = sorted(walk_notes())
    basenames = {os.path.splitext(os.path.basename(p))[0] for p in notes}

    missing_fm, broken_links, orphans, stale = [], [], [], []
    linked_targets = set()          # every basename that some note links to (for orphan check)
    parsed = {}                     # path -> (frontmatter|None, text)

    # First pass: parse frontmatter and collect all outbound link targets.
    for p in notes:
        with open(p, encoding="utf-8", errors="replace") as fh:
            text = fh.read()
        parsed[p] = (parse_frontmatter(text), text)
        for raw in WIKILINK_RE.findall(strip_code(text)):
            tgt = link_target(raw)
            if tgt:
                linked_targets.add(tgt)

    # Second pass: evaluate each note against the rules.
    now = time.time()
    for p in notes:
        rel = os.path.relpath(p, VAULT)
        fm, text = parsed[p]
        base = os.path.splitext(os.path.basename(p))[0]
        ntype = fm.get("type") if fm else None
        exempt = rel in EXEMPT_NOTES        # operating file — skip per-note rules

        # (1) frontmatter present, with a `type`, and `status` for non-daily notes.
        if not exempt:
            if fm is None:
                missing_fm.append(rel + "  (no frontmatter)")
            elif "type" not in fm:
                missing_fm.append(rel + "  (no `type`)")
            elif ntype != "daily" and "status" not in fm:
                missing_fm.append(rel + "  (no `status`)")

        # (2) every wikilink resolves to a known note (ignoring images + illustrative links).
        for raw in WIKILINK_RE.findall(strip_code(text)):
            tgt = link_target(raw)
            low = tgt.lower()
            if not tgt or low in IGNORE_LINKS or low.endswith(IGNORE_LINK_EXT):
                continue
            if tgt not in basenames:
                broken_links.append("%s  ->  [[%s]]" % (rel, tgt))

        # (3) orphan: a non-daily note nothing links to.
        if not exempt and ntype != "daily" and base not in linked_targets:
            orphans.append(rel)

        # (4) stale: active project/debug note untouched for over STALE_DAYS.
        if ntype in ("project", "debug") and (fm or {}).get("status") == "active":
            age = (now - os.path.getmtime(p)) / 86400
            if age > STALE_DAYS:
                stale.append("%s  (%d days old)" % (rel, age))

    # (5) MEMORY.md word budget.
    mem_path = os.path.join(VAULT, "MEMORY.md")
    mem_words = 0
    if os.path.exists(mem_path):
        with open(mem_path, encoding="utf-8", errors="replace") as fh:
            mem_words = len(fh.read().split())
    mem_bloat = mem_words > MEMORY_WORD_LIMIT

    # ---- grouped summary --------------------------------------------------
    def section(title, items):
        print("\n%s (%d)" % (title, len(items)))
        for it in items:
            print("  - " + it)

    print("=" * 64)
    print("VAULT HEALTH CHECK  —  %d notes scanned" % len(notes))
    print("=" * 64)
    print("\n## HIGH (fail the check)")
    section("1. Missing frontmatter / required keys", missing_fm)
    section("2. Unresolved wikilinks", broken_links)
    print("\n## WARN (review, do not fail)")
    section("3. Orphan notes (no inbound links)", orphans)
    section("4. Stale active project/debug notes", stale)
    print("\n5. MEMORY.md size: %d words (limit %d) -- %s"
          % (mem_words, MEMORY_WORD_LIMIT, "BLOAT" if mem_bloat else "ok"))

    high = len(missing_fm) + len(broken_links)
    warn = len(orphans) + len(stale) + (1 if mem_bloat else 0)
    print("\n" + "-" * 64)
    print("HIGH issues: %d   |   warnings: %d" % (high, warn))
    sys.exit(1 if high else 0)


if __name__ == "__main__":
    main()
