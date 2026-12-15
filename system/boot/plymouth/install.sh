#!/usr/bin/env bash
# Boot animation (Plymouth) in the Atelier look. Run as your user; asks for sudo.
#
#   system/boot/plymouth/install.sh                  the Summit animation (mountain, stars, first light)
#   system/boot/plymouth/install.sh clip.mp4         your own video or GIF, looping (add --once to play once)
#   system/boot/plymouth/install.sh --uninstall      remove it: the boot is as it was before
#
# What it does:
# - builds the theme from your current colours (build.py) into /usr/share/plymouth/themes/atelier
# - installs `plymouth`, and adds its hook from a file of its own (/etc/mkinitcpio.conf.d/)
# - adds `splash` to /etc/kernel/cmdline (backed up next to it)
# - rebuilds the boot image of the kernel you are running, and only that one. Another installed
#   kernel keeps its plain boot until its next update, as a way back in.
#
# If the animation ever hangs: Esc shows the normal boot text. If a boot fails, pick the other kernel
# (or GRUB) in rEFInd and run this with --uninstall.
# Re-run it after changing theme to recolour the animation.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
theme=/usr/share/plymouth/themes/atelier
hook=/etc/mkinitcpio.conf.d/atelier-plymouth.conf
quit=/etc/systemd/system/plymouth-quit.service.d/atelier.conf
cmdline=/etc/kernel/cmdline

[ "$(id -u)" != 0 ] || { echo "Run it as your user, not with sudo: it reads your theme." >&2; exit 2; }
[ -f "$cmdline" ] || { echo "No $cmdline: this script is for a unified kernel image (UKI) setup." >&2; exit 1; }

# the mkinitcpio preset of the running kernel (linux, linux-zen, ...)
preset="$(cat "/usr/lib/modules/$(uname -r)/pkgbase" 2>/dev/null || true)"
[ -n "$preset" ] && [ -f "/etc/mkinitcpio.d/$preset.preset" ] || {
    echo "Can't tell which kernel is running (was it just updated?). Reboot, then run this again." >&2; exit 1; }

rebuild() {
    echo "Rebuilding the boot image: $*"
    local p
    for p in "$@"; do sudo mkinitcpio -p "$p"; done
}

if [ "${1:-}" = "--uninstall" ]; then
    sudo rm -f "$hook" "$quit"
    sudo rmdir --ignore-fail-on-non-empty "$(dirname "$quit")" 2>/dev/null || true
    sudo sed -i -E 's/(^| )splash( |$)/\1\2/; s/  +/ /g; s/ +$//' "$cmdline"
    sudo systemctl daemon-reload
    # every kernel: an update may have given the others the animation too
    presets=(/etc/mkinitcpio.d/*.preset)
    presets=("${presets[@]##*/}")
    rebuild "${presets[@]%.preset}"
    sudo rm -rf "$theme"
    [ ! -f /etc/plymouth/plymouthd.conf ] || sudo sed -i '/^Theme=atelier$/d' /etc/plymouth/plymouthd.conf
    echo "Boot animation removed. (The package is left: sudo pacman -Rns plymouth)"
    exit 0
fi

style="${1:-summit}"
[ $# -eq 0 ] || shift
case "$style" in -*) echo "usage: $0 [summit | clip [--once]] | --uninstall" >&2; exit 2 ;; esac
build="$(mktemp -d)"
trap 'rm -rf "$build"' EXIT
python3 -I "$here/build.py" "$style" "$build/atelier" "$@"       # fails here, before anything is changed

pacman -Q plymouth >/dev/null 2>&1 || sudo pacman -S --needed --noconfirm plymouth

sudo rm -rf "$theme"
sudo install -d -m 755 "$theme"
sudo install -m 644 "$build/atelier/"* "$theme/"
sudo plymouth-set-default-theme atelier

sudo install -d -m 755 "$(dirname "$hook")" "$(dirname "$quit")"
sudo tee "$hook" >/dev/null <<'EOF'
# Written by system/boot/plymouth/install.sh (Atelier): the plymouth hook, right after udev.
if [[ " ${HOOKS[*]} " != *" plymouth "* ]]; then
    _hooks=()
    for _h in "${HOOKS[@]}"; do
        _hooks+=("$_h")
        if [[ $_h == udev || $_h == systemd ]]; then _hooks+=(plymouth); fi
    done
    HOOKS=("${_hooks[@]}")
    unset _hooks _h
fi
EOF
# keep the last picture up until the login screen draws, instead of flashing the text console
sudo tee "$quit" >/dev/null <<'EOF'
[Service]
ExecStart=
ExecStart=-/usr/bin/plymouth quit --retain-splash
EOF
sudo systemctl daemon-reload

if ! grep -qE '(^| )splash( |$)' "$cmdline"; then
    sudo cp -a "$cmdline" "$cmdline.bak-$(date +%Y%m%d%H%M%S)"
    printf '%s splash\n' "$(tr -d '\n' < "$cmdline" | sed 's/ *$//')" | sudo tee "$cmdline" >/dev/null
fi

rebuild "$preset"
echo
echo "Done. Restart to see it (shutting down shows it too)."
echo "Esc during boot shows the normal text. To remove it: $0 --uninstall"
