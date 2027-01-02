#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
dest="${1:-$PWD/../out}"
mkdir -p "$dest"
godot --headless --import
for target in AMD64 ARM64; do
  godot --headless --export-release "$target" "$dest/DeadContract.$target"
  chmod +x "$dest/DeadContract.$target"
  file "$dest/DeadContract.$target"
done
godot --headless --export-release APK "$dest/DeadContract.apk"
