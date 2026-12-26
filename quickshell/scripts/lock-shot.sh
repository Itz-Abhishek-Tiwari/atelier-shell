#!/bin/sh
# Screenshot from the lock screen: ~/Pictures/Screenshots/Screenshot_<time>_lock.png, copied to
# the clipboard; prints the path. Exit 1 = no folder, 2 = grim failed.
#   lock-shot.sh [output]     (modules/lock/LockScreen.qml)
d="${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots"
mkdir -p "$d" || exit 1
f="$d/Screenshot_$(date +%Y-%m-%d_%H-%M-%S)_lock.png"
if [ -n "$1" ]; then grim -o "$1" "$f"; else grim "$f"; fi || exit 2
wl-copy --type image/png < "$f"
echo "$f"
