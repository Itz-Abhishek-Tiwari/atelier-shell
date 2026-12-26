#!/usr/bin/env python3
"""Every drawer name the shell uses must belong to a drawer.

Drawers are opened by name (toggleOverlay("wifi"), activeOverlay === "wifi", IPC), so a typo
doesn't fail: the drawer just never opens. The names are the `name:` of each LazyDrawer in
quickshell/shell.qml (plus its `aliases`); this lists every other use that isn't one of them.
Exit 1 if any is unknown.
"""
import os
import re
import sys
from pathlib import Path

ROOT = Path(os.environ.get("ATELIER_QS") or Path(__file__).resolve().parent.parent / "quickshell")
# names toggleOverlay handles itself, before looking for a drawer
SPECIAL = {"keyboard", "recents"}
SPECIAL_PREFIX = ("settings:", "record", "screenshot")

USES = [
    re.compile(r'activeOverlay\s*[!=]==?\s*"([^"]*)"'),
    re.compile(r'"([^"]*)"\s*[!=]==?\s*(?:\w+\.)*activeOverlay\b'),
    re.compile(r'\b(?:toggleOverlay|openOverlay|hoverOverlay|requestOverlay|prefetch)\(\s*"([^"]*)"'),
    re.compile(r'lazyDrawers\[\s*"([^"]*)"\s*\]'),
    re.compile(r'\blazyDrawers\.([a-z]\w*)'),
]


def main():
    shell = (ROOT / "shell.qml").read_text()
    known = set(re.findall(r'^\s+name: "([a-z]+)"', shell, re.M))
    for a in re.findall(r'^\s+aliases: \[([^\]]*)\]', shell, re.M):
        known |= set(re.findall(r'"([^"]+)"', a))
    if len(known) < 20:
        print(f"only {len(known)} drawer names found in shell.qml; did the LazyDrawer layout change?")
        return 1
    bad, uses = [], 0
    files = sorted(ROOT.rglob("*.qml"))
    for f in files:
        for n, line in enumerate(f.read_text().splitlines(), 1):
            if line.lstrip().startswith("//"):
                continue
            for rx in USES:
                for name in rx.findall(line):
                    uses += 1
                    if name == "" or name in known or name in SPECIAL or name.startswith(SPECIAL_PREFIX):
                        continue
                    bad.append(f"{f.relative_to(ROOT.parent)}:{n}: unknown drawer \"{name}\"")
    for b in bad:
        print(b)
    if not bad:
        print(f"{len(known)} drawers; all {uses} uses of a name in {len(files)} QML files match one")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
