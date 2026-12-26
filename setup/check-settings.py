#!/usr/bin/env python3
"""Check that Hyprland's fallback defaults agree with the Settings app's defaults.

The Settings app's defaults live in quickshell/config/Settings.qml (the JsonAdapter). Hyprland
reads settings.json through hypr/atelier-mode.lua (M.from_shell), and keeps M.defaults for keys the
file lacks (before the shell's first run). This reads every default out of Settings.qml, runs it
through the real M.from_shell (with `lua`), and compares the result with M.defaults.
Prints one line per difference; exit 1 if there are any.
"""
import json
import os
import re
import subprocess
import sys
import tempfile

REPO = os.environ.get("ATELIER_REPO") or os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
QML = os.path.join(REPO, "quickshell", "config", "Settings.qml")
# Hyprland-only keys with no Settings-app default (worked out at runtime or per machine)
IGNORE = {"reserved", "monitors", "binds", "shell_glass"}


def literal(text):
    t = text.strip().rstrip(";").strip()
    t = re.sub(r"\s*//.*$", "", t)
    if t.startswith("(") and t.endswith(")"):
        t = t[1:-1].strip()
    try:
        return json.loads(t)
    except ValueError:
        return None          # an expression, not a plain default


def qml_defaults():
    """{section: {key: default}} from the adapter's JsonObject blocks."""
    out, section = {}, None
    for line in open(QML, encoding="utf-8"):
        m = re.match(r"\s*property JsonObject (\w+): JsonObject \{", line)
        if m:
            section = out.setdefault(m.group(1), {})
            continue
        if section is not None and re.match(r"\s*\}\s*$", line):
            section = None
            continue
        m = re.match(r"\s*property \w+ (\w+):\s*(.+)$", line)
        if section is not None and m:
            v = literal(m.group(2))
            if v is not None:
                section[m.group(1)] = v
    return out


def main():
    defaults = qml_defaults()
    if not defaults.get("windows"):
        print("could not read the defaults out of Settings.qml")
        return 1
    lua = next((p for p in ("lua", "lua5.4", "lua5.5") if subprocess.run(["sh", "-c", "command -v " + p],
                                                                            capture_output=True).returncode == 0), None)
    if not lua:
        print("lua not installed; skipped")
        return 0
    with tempfile.TemporaryDirectory() as tmp:
        # atelier-mode.lua loads conf/json.lua from ~/.config/hypr: give it a HOME that has it
        os.makedirs(os.path.join(tmp, ".config"))
        os.symlink(os.path.join(REPO, "hypr"), os.path.join(tmp, ".config", "hypr"))
        sj = os.path.join(tmp, "settings.json")
        json.dump(defaults, open(sj, "w"))
        script = r"""
local M = dofile(arg[1])
local json = dofile(arg[3])
local t = M.from_shell(json.read(arg[2]))
local ignore = {}
for k in arg[4]:gmatch("[^,]+") do ignore[k] = true end
local bad = 0
local function cmp(a, d, path)
    if type(d) == "table" and type(a) == "table" then
        for k, v in pairs(d) do cmp(a[k], v, path .. "." .. k) end
    elseif a == nil then
        -- produced nothing for this key: Settings.qml has no default for it
    elseif type(a) == "number" and type(d) == "number" then
        if math.abs(a - d) > 0.0005 then bad = bad + 1; print(path .. ": Settings.qml gives " .. a .. ", M.defaults has " .. d) end
    elseif a ~= d then
        bad = bad + 1; print(path .. ": Settings.qml gives " .. tostring(a) .. ", M.defaults has " .. tostring(d))
    end
end
local n = 0
for k, d in pairs(M.defaults) do if not ignore[k] then cmp(t[k], d, k); n = n + 1 end end
if bad == 0 then print(n .. " Hyprland defaults match Settings.qml") end
os.exit(bad == 0 and 0 or 1)
"""
        sp = os.path.join(tmp, "cmp.lua")
        open(sp, "w").write(script)
        r = subprocess.run([lua, sp, os.path.join(REPO, "hypr", "atelier-mode.lua"), sj,
                            os.path.join(REPO, "hypr", "conf", "json.lua"), ",".join(sorted(IGNORE))],
                           env=dict(os.environ, HOME=tmp), capture_output=True, text=True)
        sys.stdout.write(r.stdout + r.stderr)
        return r.returncode


if __name__ == "__main__":
    sys.exit(main())
