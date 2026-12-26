#!/usr/bin/env python3
"""Check the greeter's and the music app's stand-ins against the shell's design system.

greeter/ and apps/music/ each have a thin config/Atelier.qml over the shared AtelierBase.qml and
reuse shell files through symlinks (components, lock modules, AtelierBase.qml). Two things break them silently, and both happened:
  1. a shared file uses an Atelier token the stand-in Atelier.qml doesn't define;
  2. a shared component uses another shell component that isn't linked into that tree.
Prints one line per problem and exits 1 if there are any.
"""
import os
import re
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHELL_COMPONENTS = os.path.join(REPO, "quickshell", "components")
ROOTS = ["greeter", "apps/music"]

shell_types = {f[:-4] for f in os.listdir(SHELL_COMPONENTS) if f.endswith(".qml")}
problems = []


def members(atelier_qml):
    text = open(atelier_qml, encoding="utf-8").read()
    names = set(re.findall(r"property\s+[\w<>.]+\s+(\w+)", text))
    names |= set(re.findall(r"function\s+(\w+)\s*\(", text))
    names |= set(re.findall(r"signal\s+(\w+)", text))
    return names


for root in ROOTS:
    base = os.path.join(REPO, root)
    # tokens = the app's Atelier.qml (its inputs and extras) + the shared AtelierBase.qml it links
    defined = members(os.path.join(base, "config", "Atelier.qml")) | members(os.path.join(base, "config", "AtelierBase.qml"))
    local_types = {f[:-4] for f in os.listdir(os.path.join(base, "components")) if f.endswith(".qml")}
    for dirpath, _dirs, files in os.walk(base, followlinks=True):
        for name in files:
            if not name.endswith(".qml") or name in ("Atelier.qml", "AtelierBase.qml"):
                continue
            path = os.path.join(dirpath, name)
            rel = os.path.relpath(path, REPO)
            text = open(path, encoding="utf-8").read()
            for token in sorted(set(re.findall(r"\bAtelier\.(\w+)", text)) - defined):
                problems.append(f"{rel}: Atelier.{token} is not defined in {root}/config/Atelier.qml")
            # shared components only: a shell component they use must be linked here too
            if os.path.islink(path) and dirpath.endswith("components"):
                used = set(re.findall(r"(?m)^\s*([A-Z]\w+)\s*\{", text)) & shell_types
                for t in sorted(used - local_types):
                    problems.append(f"{rel}: uses {t}, which is not linked into {root}/components")

for p in problems:
    print(p)
sys.exit(1 if problems else 0)
