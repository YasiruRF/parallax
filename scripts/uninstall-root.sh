#!/usr/bin/env bash
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "run with sudo"; exit 1; }
rm -f /usr/share/wayland-sessions/parallax.desktop /etc/pam.d/hyprlock
echo "removed the Parallax session entry and hyprlock PAM file"
