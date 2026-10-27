#!/usr/bin/env bash
# Root step 2: build dependencies for Hyprland (gcc 14), Quickshell and the genie plugin.
# Hyprland and Quickshell are not in the 24.04 repos; tools/build-hyprland.sh builds them as your user.
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "run with sudo"; exit 1; }
apt-get install -y software-properties-common
add-apt-repository -y ppa:ubuntu-toolchain-r/test   # gcc 15: Hyprland needs libstdc++ 15 (append_range, C++26)
apt-get update
apt-get install -y build-essential cmake ninja-build meson pkg-config git gcc-15 g++-15 \
  libwayland-dev wayland-protocols libdrm-dev libinput-dev libxkbcommon-dev libxkbcommon-x11-dev \
  libpixman-1-dev libcairo2-dev libpango1.0-dev libgbm-dev libegl-dev libgles-dev libgl-dev libvulkan-dev \
  libseat-dev libudev-dev libdisplay-info-dev libliftoff-dev libxcb-composite0-dev libxcb-ewmh-dev \
  libxcb-icccm4-dev libxcb-render-util0-dev libxcb-res0-dev libxcb-xfixes0-dev libxcb-present-dev \
  libxcb-dri3-dev libxcb-xinput-dev libxcb-util-dev libxcb-image0-dev libxcb-cursor-dev libxcursor-dev \
  libpugixml-dev libzip-dev librsvg2-dev libtomlplusplus-dev libre2-dev libmuparser-dev libjpeg-dev \
  libwebp-dev libpng-dev xwayland hwdata glslang-tools uuid-dev libpipewire-0.3-dev libpam0g-dev \
  libjemalloc-dev libcli11-dev spirv-tools libglib2.0-dev libsystemd-dev libsdbus-c++-dev libmagic-dev \
  python3-pip python3-venv xdg-desktop-portal-gtk playerctl brightnessctl wl-clipboard grim slurp \
  cliphist libnotify-bin pipewire wireplumber \
  libeis-dev liblcms2-dev libevdev-dev libmtdev-dev libwacom-dev libgtest-dev autoconf automake libtool \
  xutils-dev libjxl-dev libspng-dev libheif-dev libffi-dev libexpat1-dev libxml2-dev xcb-proto \
  python3-xcbgen libcap-dev libfontconfig-dev libfreetype-dev libxcb-keysyms1-dev libxcb-shape0-dev \
  libxcb-xkb-dev libx11-xcb-dev libxfixes-dev libxrender-dev libxi-dev libxcomposite-dev libdbus-1-dev \
  libpolkit-agent-1-dev libopengl-dev libreadline-dev bison flex glslang-dev libxkbregistry-dev
