#!/usr/bin/env bash
# Screenshot every drawer, Settings page, Control center layout and lock style, cropped to
# what changed, into one folder: a quick way to see that a change didn't break a screen.
#
#   setup/shots.sh [out-dir]            default: ~/.cache/atelier/shots/<date-time>
#   setup/shots.sh --only drawers|settings|controlcenter|lock [out-dir]
#
# Needs a running shell (qs), grim and ImageMagick (magick). Drawers open on the screen the
# shell picks (the focused one); each shot is taken of that screen. Never opens the Camera
# drawer (it would turn the webcam on). Restores the Control center layout it started with.
set -uo pipefail

only=""
[[ ${1:-} == --only ]] && { only=$2; shift 2; }
out=${1:-$HOME/.cache/atelier/shots/$(date +%F_%H%M%S)}
mkdir -p "$out"
command -v grim >/dev/null && command -v magick >/dev/null || { echo "needs grim and magick"; exit 1; }
qs ipc show >/dev/null 2>&1 || { echo "the shell isn't running"; exit 1; }

# the output a drawer / preview is on (falls back to the focused monitor)
where() {
    hyprctl layers -j | python3 -I -c '
import json, sys
names = sys.argv[1:]
for mon, v in json.load(sys.stdin).items():
    for ls in v["levels"].values():
        for l in ls:
            if l["namespace"] in names: print(mon); sys.exit()
' "$@" || true
}
focused() { hyprctl monitors -j | python3 -I -c 'import json,sys; print(next(m["name"] for m in json.load(sys.stdin) if m["focused"]))'; }

# snap <name> <close command…>: shot with the drawer open, close it, shot again, and crop the
# first to where they differ. The "closed" shot is taken right after, so a busy window
# behind (an editor, a video) barely changes in between.
snap() {
    local name=$1; shift
    local mon; mon=$(where quickshell-drawers); [[ -n $mon ]] || mon=$(focused)
    grim -o "$mon" "$out/$name.png"
    "$@" >/dev/null 2>&1; sleep 0.7
    grim -o "$mon" "$out/.closed.png"
    local g
    g=$(magick compare -metric AE -fuzz 8% "$out/$name.png" "$out/.closed.png" -compose src \
          -highlight-color white -lowlight-color black png:- 2>/dev/null \
        | magick - -morphology Open Square:3 -trim -format '%w %h %X %Y' info: 2>/dev/null | tr -d '+')
    if [[ -n $g ]]; then
        read -r w h x y <<<"$g"
        x=$((x > 12 ? x - 12 : 0)); y=$((y > 12 ? y - 12 : 0))
        magick "$out/$name.png" -crop "$((w + 24))x$((h + 24))+$x+$y" +repage "$out/$name.png"
    fi
    echo "  $name"
}

qs ipc call drawers dropAll >/dev/null 2>&1 || true

if [[ -z $only || $only == drawers ]]; then
    echo "drawers"
    for t in apps bluetooth calendar clipboard colorpicker controlcenter emoji games git keybinds launcher media \
             notifications overview ports power privacy scratchpad software sysmon timers wallpaper wifi; do
        qs ipc call "$t" open >/dev/null 2>&1 || continue
        sleep 1.4; snap "$t" qs ipc call "$t" close
    done
    qs ipc call theme toggle >/dev/null 2>&1 && { sleep 1.4; snap theme qs ipc call theme toggle; }
fi

if [[ -z $only || $only == settings ]]; then
    echo "settings"
    for p in appearance animations widgets bar controlcenter notifications windows layout displays sound input shortcuts \
             power modes lock login defaults tools phone profile profiles about storage plugins; do
        qs ipc call settings open "$p" >/dev/null 2>&1; sleep 1.2; snap "settings-$p" qs ipc call settings close
    done
fi

if [[ -z $only || $only == controlcenter ]]; then
    echo "control center"
    was=$(qs ipc call settings get controlCenter layout)
    for l in list tiles icons cards bento chips sections; do
        qs ipc call settings set controlCenter layout "\"$l\"" >/dev/null
        qs ipc call controlcenter open >/dev/null; sleep 1.4; snap "cc-$l" qs ipc call controlcenter close
    done
    qs ipc call settings set controlCenter layout "$was" >/dev/null
fi

if [[ -z $only || $only == lock ]]; then
    echo "lock styles (previews: nothing is actually locked)"
    for s in atelier cupertino hyper harmony oxygen material dot terminal analog aurora poster flip split hud; do
        qs ipc call lock previewStyle "$s" >/dev/null 2>&1; sleep 2
        mon=$(focused); grim -o "$mon" "$out/lock-$s.png"; echo "  lock-$s"
        qs ipc call lock stopPreview >/dev/null 2>&1; sleep 0.6
    done
fi

rm -f "$out"/.closed.png
# a contact sheet of everything, for a one-glance check
magick montage "$out"/*.png -tile 6x -geometry '360x360>+6+6' -background '#111' -fill '#ccc' \
    -set label '%t' "$out/_sheet.jpg" 2>/dev/null && echo "sheet: $out/_sheet.jpg"
echo "$(ls "$out"/*.png | wc -l) shots in $out"
qs log 2>&1 | grep -E 'ERROR|TypeError|ReferenceError' | tail -3
