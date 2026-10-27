#!/usr/bin/env bash
# Root step 1: remove the Plasma build of parallax. GNOME and GDM are left alone.
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "run with sudo"; exit 1; }
apt-get purge -y parallax-desktop latte-dock kwin-x11 plasma-desktop plasma-workspace plasma-nm \
  plasma-pa plasma-widgets-addons powerdevil bluedevil kscreen kde-config-gtk-style qt5-style-kvantum
apt-get autoremove --purge -y
dpkg -l ubuntu-desktop gdm3 gnome-shell | grep -c '^ii' | grep -qx 3 && echo "GNOME intact"
