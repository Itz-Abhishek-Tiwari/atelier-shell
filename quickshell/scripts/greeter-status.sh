#!/bin/sh
# Settings → Login screen: is the greeter installed, up to date, enabled? key=value lines.
#   greeter-status.sh <shell dir> <install dir> <data dir>     (services/Greeter.qml)
repo=$(dirname "$(readlink -f "$1")")
echo "repo=$repo"
[ -f "$2/shell.qml" ] && echo installed=1
cmp -s "$repo/greeter/shell.qml" "$2/shell.qml" && cmp -s "$repo/greeter/session.sh" "$2/session.sh" \
    && grep -q QT_WAYLAND_DISABLE_WINDOWDECORATION /etc/greetd/config.toml 2>/dev/null && echo uptodate=1
[ "$(systemctl is-enabled greetd.service 2>/dev/null)" = enabled ] && echo active=1
[ -d "$3" ] && [ -w "$3" ] && echo writable=1
grep -qw quiet /proc/cmdline && echo quiet=1
echo "synced=$(cat "$3/.synced" 2>/dev/null || echo 0)"
