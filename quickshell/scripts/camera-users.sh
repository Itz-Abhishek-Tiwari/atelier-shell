#!/bin/sh
# Processes that have a /dev/video* node open: "<pid> <name>" per line. One pass over
# /proc/*/fd, about 13x cheaper than fuser once per node.     (services/Privacy.qml)
find /proc/[0-9]*/fd -lname '/dev/video*' 2>/dev/null | cut -d/ -f3 | sort -un | while read -r p; do
    echo "$p $(cat "/proc/$p/comm" 2>/dev/null)"
done
