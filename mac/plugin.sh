#!/bin/bash
# Build a standalone widget from a directory containing Swift sources and manifest.json.
set -euo pipefail
src=${1:?Quellordner angeben}
out=${2:-dist/Plugins}
name=$(basename "$src")
target="$out/$name.homepadplugin"
mkdir -p "$out"
stage=$(mktemp -d "$out/.stage.XXXXXX")
trap 'rm -rf "$stage"' EXIT
swift -e 'import Foundation; _ = try JSONSerialization.jsonObject(with: FileHandle.standardInput.readDataToEndOfFile())' < "$src/manifest.json"
cp "$src/manifest.json" "$stage/manifest.json"
swiftc -O "$src"/*.swift -o "$stage/widget"
codesign --force --sign - "$stage/widget"
if [[ -e "$target" ]]; then
  echo "Ziel existiert bereits: $target" >&2
  exit 1
fi
mv "$stage" "$target"
