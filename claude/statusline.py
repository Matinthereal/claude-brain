#!/usr/bin/env python3
"""Claude Code status line.

Segments:
  model  cwd | <ctx bar> pct used/window | 5h <bar> pct (resets in ..) | 7d <bar> pct | today <tokens>

- Context: prefers the native context_window.* fields; falls back to parsing the
  session transcript for the most recent usage object.
- Rate limits: from rate_limits.* (Claude.ai subscribers only; segment is
  omitted when absent).
- Today: billed tokens across every session dated today, cached 30s.
"""
import datetime
import glob
import json
import os
import sys

HOME = os.path.expanduser("~")
PROJECTS = os.path.join(HOME, ".claude", "projects")
CACHE = os.path.join(HOME, ".claude", ".statusline_daily.json")
TTL = 30  # seconds

RESET, DIM, CYAN = "\033[0m", "\033[2m", "\033[36m"
GREEN, YELLOW, RED = "\033[32m", "\033[33m", "\033[31m"


def colour_for(pct: float) -> str:
    return RED if pct >= 80 else YELLOW if pct >= 50 else GREEN


def bar(pct: float, width: int = 10) -> str:
    pct = max(0.0, min(100.0, pct))
    filled = int(round(pct / 100 * width))
    filled = max(0, min(width, filled))
    col = colour_for(pct)
    return f"{col}{'█' * filled}{RESET}{DIM}{'░' * (width - filled)}{RESET}"


def k(n: int) -> str:
    if n >= 1_000_000:
        return f"{n / 1_000_000:.1f}M"
    if n >= 1000:
        return f"{n / 1000:.0f}k"
    return str(n)


def until(epoch: float, now: float) -> str:
    secs = int(epoch - now)
    if secs <= 0:
        return "now"
    h, m = secs // 3600, (secs % 3600) // 60
    if h >= 24:
        return f"{h // 24}d{h % 24}h"
    if h:
        return f"{h}h{m:02d}m"
    return f"{m}m"


def context_from_transcript(transcript: str) -> int:
    used = 0
    if not (transcript and os.path.exists(transcript)):
        return 0
    try:
        with open(transcript, "r", encoding="utf-8") as fh:
            for line in fh:
                line = line.strip()
                if not line:
                    continue
                try:
                    rec = json.loads(line)
                except Exception:
                    continue
                usage = (rec.get("message") or {}).get("usage")
                if not usage:
                    continue
                total = (
                    usage.get("input_tokens", 0)
                    + usage.get("cache_read_input_tokens", 0)
                    + usage.get("cache_creation_input_tokens", 0)
                )
                if total:
                    used = total  # latest wins
    except Exception:
        pass
    return used


def daily_total(today: str, now: float) -> int:
    try:
        with open(CACHE, "r", encoding="utf-8") as fh:
            c = json.load(fh)
        if c.get("date") == today and now - c.get("at", 0) < TTL:
            return c.get("tokens", 0)
    except Exception:
        pass

    total = 0
    for path in glob.glob(os.path.join(PROJECTS, "*", "*.jsonl")):
        try:
            if datetime.date.fromtimestamp(os.path.getmtime(path)).isoformat() != today:
                continue
        except Exception:
            continue
        try:
            with open(path, "r", encoding="utf-8") as fh:
                for line in fh:
                    line = line.strip()
                    if not line:
                        continue
                    try:
                        rec = json.loads(line)
                    except Exception:
                        continue
                    if not rec.get("timestamp", "").startswith(today):
                        continue
                    u = (rec.get("message") or {}).get("usage")
                    if u:
                        total += (
                            u.get("input_tokens", 0)
                            + u.get("output_tokens", 0)
                            + u.get("cache_read_input_tokens", 0)
                            + u.get("cache_creation_input_tokens", 0)
                        )
        except Exception:
            continue

    try:
        with open(CACHE, "w", encoding="utf-8") as fh:
            json.dump({"date": today, "at": now, "tokens": total}, fh)
    except Exception:
        pass
    return total


def main() -> None:
    try:
        data = json.load(sys.stdin)
    except Exception:
        data = {}

    model_info = data.get("model") or {}
    model = model_info.get("display_name") or "Claude"
    model_id = model_info.get("id") or ""

    cwd = (data.get("workspace") or {}).get("current_dir") or data.get("cwd") or ""
    cwd_base = os.path.basename(cwd.rstrip("/")) or "~"

    # --- context window: native fields preferred, transcript as fallback ---
    cw = data.get("context_window") or {}
    window = cw.get("context_window_size") or (
        1_000_000 if "1m" in model_id.lower() else 200_000
    )
    cu = cw.get("current_usage") or {}
    if cu:
        used = (
            cu.get("input_tokens", 0)
            + cu.get("cache_creation_input_tokens", 0)
            + cu.get("cache_read_input_tokens", 0)
        )
    else:
        used = context_from_transcript(data.get("transcript_path"))
    cpct = cw.get("used_percentage")
    if cpct is None:
        cpct = (used / window * 100) if window else 0

    ctx = (
        f"{bar(cpct)} {colour_for(cpct)}{cpct:.0f}%{RESET} "
        f"{DIM}{k(used)}/{k(window)}{RESET}"
    )

    # --- today ---
    now_dt = datetime.datetime.now()
    now = now_dt.timestamp()
    day_tokens = daily_total(now_dt.date().isoformat(), now)
    today_seg = f"{CYAN}today {k(day_tokens)}{RESET}"

    segs = [f"{DIM}{model}{RESET}  {cwd_base}", ctx]

    # --- rate limits (subscribers only; each window may be absent) ---
    rl = data.get("rate_limits") or {}
    for key, label in (("five_hour", "5h"), ("seven_day", "7d")):
        w = rl.get(key)
        if not w or w.get("used_percentage") is None:
            continue
        pct = w["used_percentage"]
        seg = f"{DIM}{label}{RESET} {bar(pct)} {colour_for(pct)}{pct:.0f}%{RESET}"
        ra = w.get("resets_at")
        if ra:
            seg += f" {DIM}({until(ra, now)}){RESET}"
        segs.append(seg)

    segs.append(today_seg)
    print(f" {DIM}|{RESET} ".join(segs))


if __name__ == "__main__":
    main()
