#!/bin/sh
# start.sh [restart]: start the shell (hypr/conf/autostart.lua), or stop the running one and start it again.
#
# Quickshell allocates with jemalloc, which by default keeps 4 arenas per CPU core and holds on to
# what they free. Two arenas that give memory back after 0.5 s use ~120 MB less, with drawers
# opening as fast as before (measured 2026-12-26). jemalloc reads this before main(), so it can't be a
# pragma in shell.qml. Apps opened from the shell inherit it, but only programs linked to the system's
# jemalloc read it (few do); don't add variables here that other apps act on, like the EGL vendor.
if [ "$1" = restart ]; then
    pkill -x quickshell
    n=0
    while pgrep -x quickshell >/dev/null && [ $n -lt 50 ]; do sleep 0.1; n=$((n + 1)); done
    # through Hyprland: started from a terminal or editor, the shell (and every app opened from it)
    # would inherit that program's environment
    exec hyprctl dispatch "hl.dsp.exec_cmd(\"$HOME/.config/quickshell/scripts/start.sh\")"
fi
export MALLOC_CONF="narenas:2,dirty_decay_ms:500,muzzy_decay_ms:0,background_thread:true"
exec quickshell
