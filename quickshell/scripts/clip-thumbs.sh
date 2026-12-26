#!/bin/sh
# Clipboard drawer: decode image entries into <dir>/<id>.img thumbnails, and delete the
# thumbnails of entries that have left the history.
#   clip-thumbs.sh <dir> [id …]     (modules/drawers/ClipboardOverlay.qml)
d="$1"; shift
mkdir -p "$d"
keep=" $(cliphist list | cut -f1 | tr '\n' ' ')"
for f in "$d"/*.img; do
    [ -e "$f" ] || continue
    i="${f##*/}"
    case "$keep" in *" ${i%.img} "*) ;; *) rm -f -- "$f" ;; esac
done
for id in "$@"; do
    f="$d/$id.img"
    [ -s "$f" ] || printf '%s\t\n' "$id" | cliphist decode > "$f" 2>/dev/null
done
