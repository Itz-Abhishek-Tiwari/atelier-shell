#!/bin/sh
# Settings → About: one value per line, in this order:
# hostname, OS, kernel, Hyprland version, CPU, memory, uptime     (modules/settings/AboutPage.qml)
cat /etc/hostname
# shellcheck disable=SC1091
. /etc/os-release
echo "$PRETTY_NAME"
uname -r
hyprctl version | head -1 | cut -d' ' -f2
grep -m1 'model name' /proc/cpuinfo | cut -d: -f2 | sed 's/^ *//; s/ with .*//'
awk '/MemTotal/ {printf "%.0f GB", $2/1048576}' /proc/meminfo
uptime -p | sed 's/^up //'
