#!/bin/sh
# Plays the boot sound on the built-in speakers. Started early in the boot by
# atelier-boot-sound.service, next to the animation; nothing waits for it and it can only fail quietly.
# Uses ALSA directly: PipeWire belongs to a login session, which doesn't exist yet.
wav="${1:-/usr/local/share/atelier/boot.wav}"
volume="${ATELIER_BOOT_VOLUME:-55%}"
i=0
while [ $i -lt 40 ]; do                  # the sound driver loads during the boot: wait up to 4 s
    card="${ATELIER_BOOT_CARD:-$(aplay -l 2>/dev/null | sed -n 's/^card [0-9]*: \([^ ]*\) .*Analog.*/\1/p' | head -n 1)}"
    [ -n "$card" ] && break
    i=$((i + 1))
    sleep 0.1
done
[ -n "$card" ] || exit 0
# a fresh sound card starts muted; the login session sets its own levels later
amixer -q -c "$card" set Master "$volume" unmute 2>/dev/null
for c in Speaker Headphone PCM; do amixer -q -c "$card" set "$c" 100% unmute 2>/dev/null; done
exec aplay -q -D "plughw:CARD=$card,DEV=0" "$wav"
