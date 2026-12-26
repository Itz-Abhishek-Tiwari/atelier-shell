#!/bin/sh
# Screen recorder: mp4 → GIF (15 fps, max 960 px wide, per-clip palette), delete the mp4, copy
# the GIF to the clipboard as a file and print its path.
#   to-gif.sh <src.mp4> <dst.gif>     (services/Recorder.qml)
mkdir -p "$(dirname "$2")" &&
ffmpeg -y -loglevel error -i "$1" \
    -vf "fps=15,scale='min(960,iw)':-1:flags=lanczos,split[a][b];[a]palettegen=stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4" \
    "$2" && rm -f "$1" &&
printf 'file://%s\n' "$2" | wl-copy -t text/uri-list
echo "$2"
