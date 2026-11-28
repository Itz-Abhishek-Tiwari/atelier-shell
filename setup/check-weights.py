#!/usr/bin/env python3
"""Catch mono text asking for a font weight SpaceMono doesn't have.

Atelier.font (SpaceMono Nerd Font Propo) only has Regular and Bold. Ask it for anything in
between (DemiBold, Medium, Light…) and Qt falls back to the Italic face: numbers and glyphs
suddenly lean. It happened in a dozen places, most often where the family is conditional
(`mono ? Atelier.font : Atelier.fontUi`) but the weight was a fixed DemiBold.

Rule: in an element whose font.family can be Atelier.font, the weight must be Normal/Bold
(Atelier.wBody / wMono), or itself conditional. Prints one line per problem, exits 1 if any.
"""
import os
import re
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROOTS = ["quickshell", "greeter", "apps/music"]
WEIGHT = re.compile(r"font\.weight:\s*([^;\n}]+)")
BAD = re.compile(r"Font\.(DemiBold|Medium|Light|ExtraLight|Thin|ExtraBold|Black)\b|Atelier\.(wStrong|wLabel)\b")


def own_level(text, pos):
    """The text of the innermost { … } around pos, without its nested blocks."""
    depth, i = 0, pos
    while i > 0:
        i -= 1
        if text[i] == "}":
            depth += 1
        elif text[i] == "{":
            if depth == 0:
                break
            depth -= 1
    out, depth = [], 0
    for c in text[i + 1:]:
        if c == "{":
            depth += 1
        elif c == "}":
            if depth == 0:
                break
            depth -= 1
        elif depth == 0:
            out.append(c)
    return "".join(out)


problems = []
for root in ROOTS:
    for dirpath, _dirs, files in os.walk(os.path.join(REPO, root)):
        for name in files:
            path = os.path.join(dirpath, name)
            if not name.endswith(".qml") or os.path.islink(path):
                continue
            text = open(path, encoding="utf-8").read()
            for m in WEIGHT.finditer(text):
                weight = m.group(1).strip()
                if "?" in weight or not BAD.search(weight):
                    continue
                fam = re.search(r"font\.family:\s*([^;\n]+)", own_level(text, m.start()))
                if fam and re.search(r"\bAtelier\.font\b", fam.group(1)):
                    line = text.count("\n", 0, m.start()) + 1
                    problems.append(f"{os.path.relpath(path, REPO)}:{line}: {weight} on a family that can be Atelier.font (renders italic)")

for p in problems:
    print(p)
sys.exit(1 if problems else 0)
