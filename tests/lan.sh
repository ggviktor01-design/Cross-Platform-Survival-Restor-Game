#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
temp=$(mktemp -d)
XDG_DATA_HOME=$temp/host godot --headless -s tests/lan.gd -- --net-test --host --name Alfa host > "$temp/host.log" 2>&1 &
host=$!
trap 'kill "$host" 2>/dev/null || true; cat "$temp"/*.log; rm -rf "$temp"' EXIT
for mode in first return; do
  XDG_DATA_HOME=$temp/guest timeout 22 godot --headless -s tests/lan.gd -- --net-test --name Bravo "$mode" > "$temp/$mode.log" 2>&1
  grep -q "LAN PASS $mode" "$temp/$mode.log"
  sleep 1
done
grep -q 'RESTORED GUEST' "$temp/host.log"
if grep -Eq 'SCRIPT ERROR|ERROR:' "$temp"/*.log; then exit 1; fi
