#!/bin/sh
# Restart hypridle with a new config (waits up to 1 s for the old one to exit).
#   restart-hypridle.sh <config>     (services/Idle.qml)
pkill -x hypridle
for _ in 1 2 3 4 5 6 7 8 9 10; do
    pgrep -x hypridle >/dev/null || break
    sleep 0.1
done
exec hypridle -q -c "$1"
