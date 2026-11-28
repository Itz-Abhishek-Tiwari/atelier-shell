#!/usr/bin/env bash
# The "VSCode Icons Mac" file-icon theme has no QML icon, so .qml files show a blank page.
# This adds one (Qt green) to the installed theme. Re-run it after the extension updates.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
dir="$(ls -d "$HOME"/.vscode/extensions/wayou.vscode-icons-mac-* 2>/dev/null | sort -V | tail -1 || true)"
[ -n "$dir" ] || { echo "VSCode Icons Mac is not installed; nothing to do."; exit 0; }
cp "$here/file_type_qml.svg" "$dir/icons/file_type_qml.svg"
python3 - "$dir/out/src/icons.json" <<'PY'
import json, sys
p = sys.argv[1]
d = json.load(open(p))
d["iconDefinitions"]["_f_qml"] = {"iconPath": "../../icons/file_type_qml.svg"}
for section in (d, d.get("light", {})):
    section.setdefault("fileExtensions", {})["qml"] = "_f_qml"
    section.setdefault("fileNames", {})["qmldir"] = "_f_qml"
    section.setdefault("languageIds", {})["qml"] = "_f_qml"
json.dump(d, open(p, "w"), indent="\t")
PY
echo "QML icon added to $dir (reload VS Code: Developer: Reload Window)"
