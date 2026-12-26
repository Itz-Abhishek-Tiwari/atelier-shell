#!/bin/sh
# Every wallpaper the next/previous/random keys step through, one resolved path per line.
#   wallpapers.sh     (services/Wallpaper.qml)
for d in "$HOME/.config/hypr/wall" "$HOME/Pictures/Wallpapers"; do
    [ -d "$d" ] && find -L "$d" -maxdepth 1 -type f \
        \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \) -exec readlink -f {} +
done | sort -u
