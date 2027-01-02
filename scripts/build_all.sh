#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
dest="${1:-$PWD/../out}"
mkdir -p "$dest"
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
godot --headless --import
for target in AMD64 ARM64; do
  godot --headless --export-release "$target" "$temp/DeadContract-$target"
  bash scripts/appimage.sh "$target" "$temp/DeadContract-$target" "$dest/DeadContract-$target.AppImage"
done
godot --headless --export-release APK "$dest/DeadContract.apk"
