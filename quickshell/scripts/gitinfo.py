#!/usr/bin/env python3
"""Everything the Git drawer shows about one repository, as one JSON object.

    gitinfo.py <repo>

{ repo, name, branch, detached, upstream, ahead, behind, lastFetch (unix s, 0 = never),
  added, removed (lines, staged + unstaged), stashes,
  files:    [{ path, x, y, kind }]   kind: staged | modified | untracked | deleted | renamed | conflict
  branches: [{ name, current, upstream, when }]   local, most recently used first
  commits:  [{ hash, subject, author, when }]     the last 8 on HEAD
  tools:    { lazygit: bool } }

Read-only: never changes the repository. Every git call has a short timeout.
"""
import json
import os
import shutil
import subprocess
import sys


def git(repo, *args, timeout=4):
    try:
        r = subprocess.run(["git", "-C", repo, *args], capture_output=True, text=True, timeout=timeout,
                           env={**os.environ, "GIT_OPTIONAL_LOCKS": "0", "LC_ALL": "C"})
        return r.stdout if r.returncode == 0 else ""
    except (OSError, subprocess.TimeoutExpired):
        return ""


def kind_of(x, y):
    if x == "?":
        return "untracked"
    if "U" in (x, y) or (x, y) in (("A", "A"), ("D", "D")):
        return "conflict"
    if "D" in (x, y):
        return "deleted"
    if x == "R" or y == "R":
        return "renamed"
    if x not in (".", " ") and y in (".", " "):
        return "staged"
    return "modified"


def main():
    repo = git(sys.argv[1], "rev-parse", "--show-toplevel").strip() if len(sys.argv) > 1 else ""
    if not repo:
        print(json.dumps({"repo": ""}))
        return

    out = {"repo": repo, "name": os.path.basename(repo), "branch": "", "detached": False, "upstream": "",
           "ahead": 0, "behind": 0, "files": [], "added": 0, "removed": 0}
    for line in git(repo, "status", "--porcelain=v2", "--branch", "-z").split("\0"):
        if line.startswith("# branch.head "):
            out["branch"] = line[14:]
        elif line.startswith("# branch.upstream "):
            out["upstream"] = line[18:]
        elif line.startswith("# branch.ab "):
            a, b = line[12:].split()
            out["ahead"], out["behind"] = int(a), -int(b)
        elif line[:2] in ("1 ", "2 ", "u "):
            f = line.split(" ")
            xy = f[1]
            path = " ".join(f[8:]) if line[0] == "1" else " ".join(f[9:]) if line[0] == "2" else " ".join(f[10:])
            out["files"].append({"path": path, "x": xy[0], "y": xy[1], "kind": "conflict" if line[0] == "u" else kind_of(xy[0], xy[1])})
        elif line.startswith("? "):
            out["files"].append({"path": line[2:], "x": "?", "y": "?", "kind": "untracked"})
    if out["branch"] == "(detached)":
        out["detached"] = True
        out["branch"] = git(repo, "rev-parse", "--short", "HEAD").strip()

    for spec in (("diff", "--numstat"), ("diff", "--cached", "--numstat")):
        for line in git(repo, *spec).splitlines():
            a, r, *_ = line.split("\t") + ["", ""]
            out["added"] += int(a) if a.isdigit() else 0
            out["removed"] += int(r) if r.isdigit() else 0

    gitdir = git(repo, "rev-parse", "--absolute-git-dir").strip()
    try:
        out["lastFetch"] = int(os.path.getmtime(os.path.join(gitdir, "FETCH_HEAD")))
    except OSError:
        out["lastFetch"] = 0
    out["stashes"] = len(git(repo, "stash", "list").splitlines())

    out["branches"] = []
    fmt = "%(refname:short)\t%(HEAD)\t%(upstream:short)\t%(committerdate:unix)"
    for line in git(repo, "for-each-ref", "--sort=-committerdate", "--count=30", "--format=" + fmt, "refs/heads").splitlines():
        name, head, up, when = (line.split("\t") + ["", "", "", "0"])[:4]
        out["branches"].append({"name": name, "current": head == "*", "upstream": up, "when": int(when or 0)})

    out["commits"] = []
    for line in git(repo, "log", "-8", "--format=%h%x1f%s%x1f%an%x1f%ct").splitlines():
        h, s, a, t = (line.split("\x1f") + ["", "", "", "0"])[:4]
        out["commits"].append({"hash": h, "subject": s, "author": a, "when": int(t or 0)})

    out["tools"] = {"lazygit": shutil.which("lazygit") is not None}
    print(json.dumps(out))


if __name__ == "__main__":
    main()
