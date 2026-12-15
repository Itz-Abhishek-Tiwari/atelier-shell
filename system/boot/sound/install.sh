#!/usr/bin/env bash
# Boot sound, to go with the boot animation. Run as your user; asks for sudo.
#
#   system/boot/sound/install.sh --listen          hear all three now; changes nothing
#   system/boot/sound/install.sh --listen koto     hear one
#   system/boot/sound/install.sh sparkle           install one: sparkle, koto or opening
#   system/boot/sound/install.sh file.mp3          your own sound (its first 5 seconds)
#   system/boot/sound/install.sh --off             remove it
#
# It plays on the laptop speakers (or plugged-in headphones) at a set level, whatever the volume was
# when you shut down. To change it: sudo systemctl edit atelier-boot-sound, then
#   [Service]
#   Environment=ATELIER_BOOT_VOLUME=40%
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
unit=/etc/systemd/system/atelier-boot-sound.service
[ "$(id -u)" != 0 ] || { echo "Run it as your user, not with sudo." >&2; exit 2; }

if [ "${1:-}" = "--off" ]; then
    sudo systemctl disable atelier-boot-sound.service 2>/dev/null || true
    sudo rm -f "$unit" /usr/local/share/atelier/boot.wav /usr/local/lib/atelier/boot-sound
    sudo systemctl daemon-reload
    echo "Boot sound removed. (The package is left: sudo pacman -Rns alsa-utils)"
    exit 0
fi

listen=0
if [ "${1:-}" = "--listen" ]; then listen=1; shift; fi
case "${1:-}" in -*) echo "usage: $0 [--listen] [sparkle | koto | opening | sound file] | --off" >&2; exit 2 ;; esac
if [ $listen = 0 ] && [ -z "${1:-}" ]; then
    echo "Which one? $0 sparkle | koto | opening | a sound file   (hear them: $0 --listen)" >&2; exit 2
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
if [ -z "${1:-}" ]; then
    for s in sparkle koto opening; do
        echo "$s"
        python3 -I "$here/make-sound.py" "$s" "$tmp/boot.wav"
        pw-play "$tmp/boot.wav"
        sleep 0.6
    done
    exit 0
fi
case "$1" in
sparkle|koto|opening) python3 -I "$here/make-sound.py" "$1" "$tmp/boot.wav" ;;
*)
    # levelled like the built-in ones, so a loud file can't startle you
    ffmpeg -v error -nostdin -i "$1" -t 5 -vn -af "loudnorm=I=-22:TP=-9,afade=t=out:st=4.2:d=0.8" \
        -ar 48000 -ac 2 -c:a pcm_s16le "$tmp/boot.wav" ;;
esac
if [ $listen = 1 ]; then pw-play "$tmp/boot.wav"; exit 0; fi

sudo pacman -S --needed --noconfirm alsa-utils
sudo install -Dm644 "$tmp/boot.wav" /usr/local/share/atelier/boot.wav
sudo install -Dm755 "$here/play.sh" /usr/local/lib/atelier/boot-sound
sudo install -Dm644 "$here/atelier-boot-sound.service" "$unit"
sudo systemctl daemon-reload
sudo systemctl enable atelier-boot-sound.service
echo "Done. You'll hear it at the next start. To remove it: $0 --off"
