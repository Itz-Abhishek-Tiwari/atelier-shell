#!/usr/bin/env python3
"""Every shell action a keybind or gesture asks for must exist.

hypr/conf/*.lua calls lib.shell("launcher toggle"); quickshell/modules/Shortcuts.qml registers those
names, and each runs a function of an IpcHandler. Hyprland ignores a global shortcut nobody
registered, so a missing name is a key that silently does nothing. Exit 1 if any is missing.
"""
import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent


def handlers():
    """target -> {function: takes arguments}, from every IpcHandler block"""
    found = {}
    for f in (REPO / "quickshell").rglob("*.qml"):
        text = f.read_text()
        for m in re.finditer(r"^( *)IpcHandler \{(.*?)^\1\}", text, re.M | re.S):
            t = re.search(r'target: "(\w+)"', m[2])
            if t:
                fns = re.findall(r"function (\w+)\(([^)]*)\)", m[2])
                found.setdefault(t[1], {}).update({n: bool(a.strip()) for n, a in fns})
    return found


def main():
    qml = (REPO / "quickshell/modules/Shortcuts.qml").read_text()
    block = re.search(r"names: \[(.*?)\]", qml, re.S)
    names = set(re.findall(r'"([^"]+)"', block[1])) if block else set()
    names |= set(re.findall(r'root\.run\("([^"]+)"\)', qml))
    used, bad, have = set(), [], handlers()
    for f in sorted((REPO / "hypr/conf").glob("*.lua")):
        for n, line in enumerate(f.read_text().splitlines(), 1):
            if line.lstrip().startswith("--"):
                continue
            for name in re.findall(r'\bshell\("([^"]+)"\)', line):
                used.add(name)
                if name not in names:
                    bad.append(f'{f.relative_to(REPO)}:{n}: "{name}" is not in Shortcuts.qml')
    if len(used) < 20:
        bad.append(f"only {len(used)} shell() calls found in hypr/conf; did the helper change?")
    for name in sorted(names):
        target, _, fn = name.partition(" ")
        if fn not in have.get(target, {}):
            bad.append(f'Shortcuts.qml: no IpcHandler function for "{name}"')
        elif have[target][fn]:
            bad.append(f'Shortcuts.qml: "{name}" takes an argument, so a shortcut can\'t call it')
        elif name not in used:
            bad.append(f'Shortcuts.qml: no keybind or gesture uses "{name}"')
    for b in bad:
        print(b)
    if not bad:
        print(f"{len(used)} shell actions used by keybinds and gestures; all exist")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
