#!/bin/bash
# Make the app icon from the Ultimate R boot logo (center square). Needs ImageMagick.
# Usage: bash make_icon.sh [image]   (default ~/ur_logo.jpg)
set -e
cd "$(dirname "$0")"; SRC=${1:-$HOME/ur_logo.jpg}
command -v convert >/dev/null || sudo apt install -y imagemagick >/dev/null
for d in mdpi:48 hdpi:72 xhdpi:96 xxhdpi:144 xxxhdpi:192; do
  n=${d%%:*}; s=${d##*:}; mkdir -p app/src/main/res/mipmap-$n
  convert "$SRC" -resize ${s}x${s}^ -gravity center -extent ${s}x${s} app/src/main/res/mipmap-$n/ic_launcher.png
done
ls -l app/src/main/res/mipmap-*/ic_launcher.png
