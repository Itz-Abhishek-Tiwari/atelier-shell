#!/usr/bin/env python3
"""Lint the QML trees for the mistakes that take a whole shell down, without reloading it.

    setup/check-qml.py            quickshell/, greeter/ and apps/music/
    setup/check-qml.py FILE...    only these files
    setup/check-qml.py --all      also print qmllint's style warnings (never fails on them)

Fails (exit 1) on:
  - syntax errors
  - unknown types and failed imports ("X is not a type" at load time)
Everything else qmllint reports (unqualified access, unused imports, ...) is style and does not fail.

`qs.*` imports only resolve while that shell runs: Quickshell writes their qmldir files to a build
folder named in <tree>/.qmlls.ini. Without it (CI, shell not running) only syntax is checked.
"""
import json
import os
import re
import subprocess
import sys
import tempfile

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TREES = ["quickshell", "greeter", "apps/music"]
QMLLINT = next((p for p in ("/usr/lib/qt6/bin/qmllint", "/usr/lib/qt6/qmllint", "/usr/bin/qmllint6", "/usr/bin/qmllint")
                if os.access(p, os.X_OK)), None)

# Reported although they work: gaps in Quickshell's type information, not mistakes in this repo.
KNOWN = [
    re.compile(r"not declared as singleton in qmldir"),     # Quickshell's generated qmldir omits it
    re.compile(r'"(BluetoothAdapter|FileViewAdapter)"'),    # types its plugins don't describe
    re.compile(r"Type margins is used but it is not resolved"),
    re.compile(r"PostReloadHook was not found|Type GlobalShortcut is used but"),   # its base type is internal
]
FATAL_IDS = {"syntax", "import", "missing-type", "unresolved-type", "unresolved-alias"}


def build_dir(tree):
    ini = os.path.join(REPO, tree, ".qmlls.ini")
    try:
        m = re.search(r'^buildDir="?([^"\n]+)"?', open(ini).read(), re.M)
    except OSError:
        return None
    return m.group(1) if m and os.path.isdir(m.group(1)) else None


def files_of(tree):
    out = []
    for d, _dirs, names in os.walk(os.path.join(REPO, tree)):
        out += [os.path.join(d, n) for n in names if n.endswith(".qml")]
    return sorted(out)


def lint(tree, files, show_all):
    bd = build_dir(tree)
    args = [QMLLINT, "-I", "/usr/lib/qt6/qml"] + (["-I", bd] if bd else [])
    with tempfile.NamedTemporaryFile(suffix=".json") as tmp:
        subprocess.run(args + ["--json", tmp.name] + files, cwd=os.path.join(REPO, tree),
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        try:
            report = json.load(open(tmp.name))
        except (OSError, ValueError):
            return ["{}: qmllint produced no report".format(tree)], 0, bd
    fatal, style = [], 0
    for f in report.get("files", []):
        rel = os.path.relpath(f.get("filename", "?"), REPO)
        for w in f.get("warnings", []):
            wid, msg = w.get("id") or w.get("type"), (w.get("message") or "").split("\n")[0]
            line = "{}:{}: [{}] {}".format(rel, w.get("line") or 0, wid, msg)
            is_fatal = wid == "syntax" or w.get("type") == "critical" or (bd and wid in FATAL_IDS)
            if is_fatal and not any(k.search(msg) for k in KNOWN):
                fatal.append(line)
            else:
                style += 1
                if show_all:
                    print("  style  " + line)
    return fatal, style, bd


def main():
    argv = sys.argv[1:]
    show_all = "--all" in argv
    argv = [a for a in argv if a != "--all"]
    if not QMLLINT:
        print("qmllint not found (qt6-declarative); skipped")
        return 0
    jobs = []
    if argv:
        for tree in TREES:
            mine = [os.path.abspath(a) for a in argv if os.path.abspath(a).startswith(os.path.join(REPO, tree) + os.sep)]
            if mine:
                jobs.append((tree, mine))
    else:
        jobs = [(t, files_of(t)) for t in TREES if os.path.isdir(os.path.join(REPO, t))]
    bad = 0
    for tree, files in jobs:
        fatal, style, bd = lint(tree, files, show_all)
        mode = "types + imports" if bd else "syntax only (shell not running)"
        for line in fatal:
            print(line)
        print("{}: {} files, {} problem(s), {} style warning(s) [{}]".format(tree, len(files), len(fatal), style, mode),
              file=sys.stderr)
        bad += len(fatal)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
