#!/usr/bin/env python3
"""Add (or refresh) the sound hooks in ~/.claude/settings.json. Idempotent.

Run directly, or pipe it at a remote box:  ssh host python3 - < add-hooks.py
"""
import json
import os
import shutil

PLAYER = "bash ~/.claude/sounds/play-sound.sh"

# event -> [(tool matcher, sound name)]
WANTED = {
    "SessionStart": [("", "session-start")],
    "Stop": [("", "task-complete")],
    "PostToolUse": [
        ("AskUserQuestion", "waiting-input"),
        ("Edit", "file-modified"),
        ("Write", "file-modified"),
    ],
    # Claude Code fires this only on a failed tool call — no exit-code sniffing needed.
    "PostToolUseFailure": [("Bash", "command-warning")],
}

path = os.path.expanduser("~/.claude/settings.json")
settings = {}
if os.path.exists(path):
    shutil.copyfile(path, path + ".bak")
    with open(path) as f:
        settings = json.load(f)

hooks = settings.setdefault("hooks", {})


def is_ours(cmd):
    return "sounds/play-sound.sh" in cmd or "sounds/play-on-error.sh" in cmd


# Drop whatever we installed last time, so re-running never duplicates.
for event, entries in list(hooks.items()):
    for entry in entries:
        entry["hooks"] = [h for h in entry.get("hooks", []) if not is_ours(h.get("command", ""))]
    hooks[event] = [e for e in entries if e["hooks"]]

for event, pairs in WANTED.items():
    entries = hooks.setdefault(event, [])
    for matcher, sound in pairs:
        cmd = {"type": "command", "command": f"{PLAYER} {sound}", "timeout": 5}
        entry = next((e for e in entries if e.get("matcher", "") == matcher), None)
        if entry:
            entry.setdefault("hooks", []).append(cmd)
        else:
            entries.append({"matcher": matcher, "hooks": [cmd]})

with open(path, "w") as f:
    json.dump(settings, f, indent=2)
print(f"sound hooks written to {path} (previous copy: {path}.bak)")
