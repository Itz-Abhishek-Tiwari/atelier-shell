#!/usr/bin/env bash
# Waydroid: Android apps in a container on your own kernel (no VM), drawn on the AMD iGPU.
# Run it as your user, not with sudo; it asks for your password where it needs it.
#
#   setup/waydroid.sh            install, download Android (LineageOS + Google Play), firewall, service
#   setup/waydroid.sh --play-id  print the ID Google needs before the Play Store will sign in
#   setup/waydroid.sh --remove   remove Waydroid and all Android data
#
# Why these choices:
#  - GPU: Waydroid only accelerates with Mesa drivers. It uses /dev/dri/renderD128, which is the
#    AMD chip here; the NVIDIA proprietary driver is not supported (software rendering only).
#  - GAPPS image: the Play Store works after one registration step (--play-id).
#  - Not started at login: a running Android takes ~1.5 GB of RAM. Opening "Waydroid" from the
#    launcher starts it; the launcher's "Stop Android" (> stop android) ends it.
#  - ufw: the default forward policy drops Android's traffic, so allow its bridge (waydroid0).
set -euo pipefail

say() { printf '\n\033[1;36m==>\033[0m %s\n' "$*"; }

if [ "$(id -u)" -eq 0 ]; then
    echo "Run this as your user (it calls sudo itself)." >&2
    exit 1
fi

case "${1:-}" in
--play-id)
    if ! waydroid status 2>/dev/null | grep -q "Session:.*RUNNING"; then
        echo "Start Waydroid first (open it from the launcher), then run this again." >&2
        exit 1
    fi
    # the Waydroid docs' recipe: sqlite3 inside Android needs these runtime paths set
    id=$(sudo waydroid shell -- sh -c "ANDROID_RUNTIME_ROOT=/apex/com.android.runtime ANDROID_DATA=/data \
ANDROID_TZDATA_ROOT=/apex/com.android.tzdata ANDROID_I18N_ROOT=/apex/com.android.i18n \
sqlite3 /data/data/com.google.android.gsf/databases/gservices.db \"select value from main where name = 'android_id';\"" 2>/dev/null | tr -d '\r')
    if [ -z "$id" ]; then
        echo "No ID yet: open the Play Store once inside Android, wait a minute, then run this again." >&2
        exit 1
    fi
    echo "Android ID: $id"
    command -v wl-copy >/dev/null && printf '%s' "$id" | wl-copy && echo "(copied)"
    echo "1. Open https://www.google.com/android/uncertified and paste it there (signed in to Google)."
    echo "2. Wait a few minutes, then: waydroid session stop, and open Waydroid again."
    exit 0 ;;
--remove)
    say "Removing Waydroid and all Android data"
    waydroid session stop 2>/dev/null || true
    sudo systemctl disable --now waydroid-container.service 2>/dev/null || true
    sudo pacman -Rns waydroid || true
    sudo rm -rf /var/lib/waydroid "$HOME/.local/share/waydroid"
    rm -f "$HOME"/.local/share/applications/waydroid.*.desktop
    if systemctl is-active -q ufw; then
        sudo ufw delete allow in on waydroid0 || true
        sudo ufw route delete allow in on waydroid0 || true
        sudo ufw route delete allow out on waydroid0 || true
    fi
    exit 0 ;;
"") ;;
*) sed -n '2,9p' "$0"; exit 1 ;;
esac

# The kernel needs binder (Android's IPC). The zen kernel has it built in.
if ! grep -qw binder /proc/filesystems; then
    echo "This kernel has no binder support. Use linux-zen (or install binder_linux-dkms)." >&2
    exit 1
fi

say "Installing waydroid"
sudo pacman -S --needed waydroid

say "Checking the GPU Waydroid will use"
node=/dev/dri/renderD128
drv=$(basename "$(readlink -f /sys/class/drm/renderD128/device/driver)" 2>/dev/null || echo "?")
echo "$node -> $drv"
case "$drv" in
    amdgpu|i915|xe|radeon) echo "OK: hardware-accelerated" ;;
    *) echo "Warning: $drv is not a Mesa driver; Android will render on the CPU (slow)." ;;
esac

if ! sudo test -f /var/lib/waydroid/images/system.img; then
    say "Downloading Android (LineageOS with Google Play, about 1 GB)"
    # If this sits at 0 KB/s for minutes, IPv6 on your network is probably broken: Python tries
    # it first and waits ~60 s per connection. Prefer IPv4 system-wide, then run this again:
    #   echo 'precedence ::ffff:0:0/96 100' | sudo tee -a /etc/gai.conf
    sudo waydroid init -f -s GAPPS
else
    echo "Android is already downloaded (/var/lib/waydroid)."
fi

if systemctl is-active -q ufw; then
    say "Letting Android through the firewall (ufw, waydroid0 only)"
    sudo ufw allow in on waydroid0 comment "waydroid DHCP/DNS"
    sudo ufw route allow in on waydroid0 comment "waydroid"
    sudo ufw route allow out on waydroid0 comment "waydroid"
fi

say "Enabling the container service"
sudo systemctl enable --now waydroid-container.service

say "Done"
cat <<'EOF'
Open "Waydroid" from the launcher (Super+Space). The first start takes about a minute.
Android runs as one window that tiles like any other; Super+F makes it fullscreen.

Google Play: open the Play Store once, then run  setup/waydroid.sh --play-id
Stop Android when you're done: launcher → "Stop Android" (or: waydroid session stop)
EOF
