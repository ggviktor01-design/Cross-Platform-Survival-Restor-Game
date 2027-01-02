#!/usr/bin/env bash
# Build a type-2 AppImage, including when cross-packaging on another CPU.
set -euo pipefail
arch=${1:?AMD64 or ARM64}
game=${2:?embedded Linux export}
out=${3:?output AppImage}
case "$arch" in
  AMD64) runtime=x86_64; machine=x86-64 ;;
  ARM64) runtime=aarch64; machine=aarch64 ;;
  *) exit 2 ;;
esac
file -b "$game" | grep -q "ELF 64-bit.*$machine"
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
app="$tmp/DeadContract.AppDir"
mkdir "$app"
install -m755 "$game" "$app/AppRun"
cp "$root/icon.svg" "$app/deadcontract.svg"
ln -s deadcontract.svg "$app/.DirIcon"
cat > "$app/deadcontract.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Dead Contract
Exec=AppRun
Icon=deadcontract
Terminal=false
Categories=Game;AdventureGame;
DESKTOP
# The official continuous release moves. Verify the pinned revision, or
# use a locally mirrored runtime with the same digest via DC_RUNTIME_DIR.
case "$runtime" in
  x86_64) sha=617aa77314d57c8b8e4fae9c3f0b35af7b30d5529cb69e98f64f92510ed98a46 ;;
  aarch64) sha=9a72a744d221576c9347ec074243acc5c3c7568896b12714e0e82e9f0bf47900 ;;
esac
if [[ -n "${DC_RUNTIME_DIR:-}" ]]; then
  cp "$DC_RUNTIME_DIR/runtime-$runtime" "$tmp/runtime"
else
  curl -fsSL --retry 3 "https://github.com/AppImage/type2-runtime/releases/download/continuous/runtime-$runtime" -o "$tmp/runtime"
fi
echo "$sha  $tmp/runtime" | sha256sum -c -
mksquashfs "$app" "$tmp/fs" -comp gzip -all-root -noappend -no-progress
cat "$tmp/runtime" "$tmp/fs" > "$tmp/game.AppImage"
install -m755 "$tmp/game.AppImage" "$out"
file "$out"
