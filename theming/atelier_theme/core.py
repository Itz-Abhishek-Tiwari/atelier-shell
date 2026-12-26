"""Paths, file writing, commands and the theme/state files.
"""
import json
import os
import subprocess
import sys
from pathlib import Path


HOME = Path.home()
CONF = HOME / ".config"
REPO_THEMES = Path(os.path.realpath(__file__)).parent.parent / "themes"
USER_THEMES = CONF / "atelier/themes"
STATE_DIR = CONF / "atelier"
STATE = STATE_DIR / "state.json"
# Root for system lookups (installed icon/GTK themes, Qt styles, Spotify). The golden tests point it
# at an empty folder so their output doesn't depend on what this machine has installed.
SYS = Path(os.environ.get("ATELIER_SYSROOT") or "/")


def write(path, text):
    """Write a file, replacing a symlink (old NamiThemes links) instead of following it."""
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    if path.is_symlink():
        path.unlink()
    tmp = path.with_name(path.name + ".atelier-tmp")
    tmp.write_text(text)
    tmp.replace(path)


def run(*cmd):
    try:
        subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=15)
    except Exception:
        pass


def spawn(*cmd):
    try:
        subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    except Exception:
        pass


def themes():
    out = {}
    for d in (REPO_THEMES, USER_THEMES):
        if d.is_dir():
            for f in sorted(d.glob("*.json")):
                try:
                    t = json.loads(f.read_text())
                    out[t["id"]] = t
                except Exception as e:
                    print(f"skipping {f}: {e}", file=sys.stderr)
    return out


def state():
    try:
        return json.loads(STATE.read_text())
    except Exception:
        return {}


def save_state(s):
    STATE_DIR.mkdir(parents=True, exist_ok=True)
    STATE.write_text(json.dumps(s, indent=2))
