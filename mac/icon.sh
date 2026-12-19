#!/bin/bash
set -eu
cd "$(dirname "$0")"
folder=$(mktemp -d)
trap 'rm -rf "$folder"' EXIT
mkdir "$folder/HomePad.iconset"
for size in 16 32 128 256 512; do
  rsvg-convert -w "$size" HomePad.svg -o "$folder/HomePad.iconset/icon_${size}x${size}.png"
  rsvg-convert -w "$((size*2))" HomePad.svg -o "$folder/HomePad.iconset/icon_${size}x${size}@2x.png"
done
iconutil -c icns "$folder/HomePad.iconset" -o HomePad.icns
