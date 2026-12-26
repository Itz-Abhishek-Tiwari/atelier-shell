#!/usr/bin/env python3
"""Golden-file tests for the theme engine.

Runs `atelier-theme apply <id>` for a few themes in a throwaway HOME (no system themes, every
command it would run replaced by a no-op) and compares every file it writes with the copy in
theming/tests/golden/<id>/. A change to any target shows up here as a diff.

    python3 -I theming/tests/test_golden.py            check (exit 1 on any difference)
    python3 -I theming/tests/test_golden.py --update   rewrite the golden files after an intended change
"""
import difflib
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ENGINE = HERE.parent / "atelier-theme"
GOLDEN = HERE / "golden"
THEMES = ["catppuccin-mocha", "gruvbox-light", "tokyo-night"]
# pretend these apps are installed, so their targets run too (a target skips an app it can't find)
FAKE_APPS = {".config/Code/User/settings.json": "{}\n", ".config/nvim/lua/chadrc.lua": "return {}\n",
             ".config/vesktop/settings/settings.json": "{}\n", ".config/zed/settings.json": "{}\n"}
# commands the engine runs; each becomes a no-op so nothing touches the real desktop
STUBS = ["hyprctl", "pkill", "gsettings", "gtk-update-icon-cache", "spicetify", "code", "codium", "antigravity"]


def render(theme):
    """Apply `theme` in a fresh HOME; return {relative path: text}."""
    with tempfile.TemporaryDirectory(prefix="atelier-golden-") as tmp:
        tmp = Path(tmp)
        home, sysroot, stubs = tmp / "home", tmp / "sys", tmp / "bin"
        for d in (home, sysroot, stubs):
            d.mkdir()
        for name in STUBS:
            f = stubs / name
            f.write_text("#!/bin/sh\nexit 0\n")
            f.chmod(0o755)
        for rel, text in FAKE_APPS.items():
            (home / rel).parent.mkdir(parents=True, exist_ok=True)
            (home / rel).write_text(text)
        shutil.copy(HERE.parents[1] / "config/starship.toml", home / ".config/starship.toml")
        env = {"HOME": str(home), "ATELIER_SYSROOT": str(sysroot), "PATH": f"{stubs}:/usr/bin:/bin",
               "LANG": "C.UTF-8", "PYTHONDONTWRITEBYTECODE": "1"}
        r = subprocess.run([sys.executable, "-I", str(ENGINE), "apply", theme], env=env,
                           capture_output=True, text=True, timeout=120)
        if r.returncode != 0 or '"failed": []' not in r.stdout:
            raise SystemExit(f"{theme}: apply failed\n{r.stdout}{r.stderr}")
        out = {}
        for p in sorted(home.rglob("*")):
            rel = str(p.relative_to(home))
            if p.is_symlink():
                out[rel] = "-> " + os.readlink(p).replace(str(home), "@HOME@") + "\n"
            elif p.is_file():
                out[rel] = p.read_text(errors="replace").replace(str(home), "@HOME@")
        return out


def main():
    update = "--update" in sys.argv
    bad = 0
    for theme in THEMES:
        got = render(theme)
        gdir = GOLDEN / theme
        if update:
            shutil.rmtree(gdir, ignore_errors=True)
            for rel, text in got.items():
                (gdir / rel).parent.mkdir(parents=True, exist_ok=True)
                (gdir / rel).write_text(text)
            continue
        want = {str(p.relative_to(gdir)): p.read_text() for p in sorted(gdir.rglob("*")) if p.is_file()} if gdir.is_dir() else {}
        for rel in sorted(set(got) | set(want)):
            if rel not in want:
                print(f"{theme}: new file {rel}"); bad += 1
            elif rel not in got:
                print(f"{theme}: no longer written: {rel}"); bad += 1
            elif got[rel] != want[rel]:
                bad += 1
                diff = list(difflib.unified_diff(want[rel].splitlines(), got[rel].splitlines(), f"golden/{rel}", rel, lineterm="", n=1))
                print(f"{theme}: {rel} differs\n  " + "\n  ".join(diff[:12]) + ("\n  …" if len(diff) > 12 else ""))
    if update:
        print(f"golden files rewritten for {len(THEMES)} themes")
    elif bad:
        print(f"{bad} difference(s). If they are intended: python3 -I theming/tests/test_golden.py --update")
        return 1
    else:
        print(f"theme engine output unchanged ({len(THEMES)} themes)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
