#!/usr/bin/env bash
# Asks Hyprland's own parser whether hypr/hyprland.lua is valid. Safe: --verify-config exits inside the config manager,
# before any socket, backend, seat or systemctl call. Still isolated: scratch runtime dir and fake HOME.
set -euo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"
P="${PARALLAX_PREFIX:-$HOME/.local/parallax}"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
mkdir -p "$T/xdg" "$T/home"; chmod 700 "$T/xdg"
out="$(env -i HOME="$T/home" PATH="$P/bin:/usr/bin:/bin" XDG_RUNTIME_DIR="$T/xdg" HYPRLAND_NO_SD_VARS=1 \
  "$P/bin/Hyprland" --verify-config -c "${1:-$REPO/hypr/hyprland.lua}" 2>&1 | sed -n '/parsing result/,$p' | tail -n +2 | sed '/^\s*$/d')"
echo "$out"
[ "$out" = "config ok" ]
