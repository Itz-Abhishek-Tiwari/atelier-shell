"""Quickshell: ~/.config/atelier/theme.json, which the shell, login screen and apps watch.
"""
import json
from ..core import CONF, STATE_DIR, write


def t_quickshell(t, c):
    data = dict(t)
    data["colors"] = c
    write(STATE_DIR / "theme.json", json.dumps(data, indent=2, ensure_ascii=False))
    write(CONF / ".current_theme", t["variant"] + "\n")   # legacy light/dark flag
