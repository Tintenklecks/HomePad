#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release -j 5
bin=$(swift build -c release --show-bin-path)
mkdir -p dist
stage=$(mktemp -d "$PWD/dist/stage.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
app="$stage/HomePad.app"
res="$app/Contents/Resources"
mkdir -p "$app/Contents/MacOS" "$res"
cp "$bin/HomePad" "$app/Contents/MacOS/"
cp mac/Info.plist "$app/Contents/"
cp mac/HomePad.icns "$res/"
ditto Sources/HomePad/Web "$res/Web"
for locale in mac/*.lproj; do ditto "$locale" "$res/$(basename "$locale")"; done
for name in Week Battery; do
  bash mac/plugin.sh "Examples/$name" "$res"
done
codesign --force --sign - "$app"
codesign --verify --strict --deep "$app"
if [[ -d dist/HomePad.app ]]; then mv dist/HomePad.app "$stage/previous.app"; fi
mv "$app" dist/
