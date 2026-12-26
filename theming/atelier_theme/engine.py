"""Applying a theme: run every target, then remember it in state.json.
"""
import json
import sys
from .colour import resolved
from .core import save_state, state, themes
from .targets import TARGETS


def apply(tid):
    ts = themes()
    if tid not in ts:
        sys.exit(f"unknown theme: {tid} (have: {', '.join(ts)})")
    t = ts[tid]
    c = resolved(t)
    failed = []
    for fn in TARGETS:
        try:
            fn(t, c)
        except Exception as e:
            failed.append(f"{fn.__name__[2:]}: {e}")
    s = state()
    s["current"] = tid
    s["last_" + t["variant"]] = tid
    save_state(s)
    print(json.dumps({"status": "ok" if not failed else "partial", "theme": tid, "failed": failed}))


def cmd_list():
    cur = state().get("current", "")
    out = []
    for t in themes().values():
        c = resolved(t)
        out.append({"id": t["id"], "name": t["name"], "variant": t["variant"], "description": t.get("description", ""),
                    "current": t["id"] == cur,
                    "swatch": {k: c[k] for k in ("base", "mantle", "crust", "surface0", "surface1", "surface2",
                                                 "text", "subtext0", "subtext1", "accent", "onAccent", "mauve",
                                                 "red", "peach", "yellow", "green", "teal", "sapphire", "blue",
                                                 "lavender", "pink") if k in c}})
    out.sort(key=lambda x: (x["variant"] != "dark", x["name"]))
    print(json.dumps(out, ensure_ascii=False))


def toggle_mode():
    ts = themes()
    s = state()
    cur = ts.get(s.get("current", ""), ts.get("catppuccin-mocha"))
    target = cur.get("pair") or ""
    if target not in ts:
        want = "light" if cur["variant"] == "dark" else "dark"
        target = s.get("last_" + want) or ("catppuccin-latte" if want == "light" else "catppuccin-mocha")
    apply(target)
