#!/usr/bin/env bash
# Builds Hyprland 0.56.2 and its newer-than-24.04 dependencies into a private prefix. No root needed.
# Usage: tools/build-hyprland.sh [step ...]   (no args = everything, skipping steps already built)
set -euo pipefail
PREFIX="${PARALLAX_PREFIX:-$HOME/.local/parallax}"
SRC="${PARALLAX_SRC:-$HOME/src/parallax-build}"
JOBS="$(nproc)"
mkdir -p "$PREFIX" "$SRC"
export PATH="$PREFIX/venv/bin:$PREFIX/bin:$PATH"
export PKG_CONFIG_PATH="$PREFIX/lib/pkgconfig:$PREFIX/lib/x86_64-linux-gnu/pkgconfig:$PREFIX/share/pkgconfig"
export LD_LIBRARY_PATH="$PREFIX/lib:$PREFIX/lib/x86_64-linux-gnu${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
QT="$PREFIX/qt/6.8.3/gcc_64"
export CC=gcc-15 CXX=g++-15
export CMAKE_PREFIX_PATH="$PREFIX"
# CMake resolves libs in the order pkg-config prints -L paths, which lets the older system libinput win.
# This wrapper moves the private prefix first.
mkdir -p "$PREFIX/bin"
cat > "$PREFIX/bin/pkg-config-first" <<WRAP
#!/usr/bin/env bash
out=\$(/usr/bin/pkg-config "\$@") || exit \$?
first=(); rest=()
for t in \$out; do case "\$t" in -L$PREFIX/*) first+=("\$t");; *) rest+=("\$t");; esac; done
echo "\${first[@]} \${rest[@]}"
WRAP
chmod +x "$PREFIX/bin/pkg-config-first"
CMK=(-DPKG_CONFIG_EXECUTABLE="$PREFIX/bin/pkg-config-first" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$PREFIX" -DCMAKE_INSTALL_LIBDIR=lib -DCMAKE_LIBRARY_PATH="$PREFIX/lib" -DCMAKE_INSTALL_RPATH="$PREFIX/lib" -DCMAKE_BUILD_RPATH="$PREFIX/lib")

fetch() { # name url tag
  [ -d "$SRC/$1" ] || git -c advice.detachedHead=false clone -q --depth 1 --branch "$3" "$2" "$SRC/$1"
}
done_() { [ -f "$PREFIX/.built-$1" ]; }
mark() { touch "$PREFIX/.built-$1"; }
cmake_build() { # name url tag [extra cmake args]
  local n=$1 u=$2 t=$3; shift 3
  done_ "$n" && return 0
  echo "== $n $t"; fetch "$n" "$u" "$t"
  cmake -S "$SRC/$n" -B "$SRC/$n/build" "${CMK[@]}" "$@" >/dev/null
  cmake --build "$SRC/$n/build" -j"$JOBS" >/dev/null
  cmake --install "$SRC/$n/build" >/dev/null; mark "$n"
}
meson_build() { # name url tag [meson args]
  local n=$1 u=$2 t=$3; shift 3
  done_ "$n" && return 0
  echo "== $n $t"; fetch "$n" "$u" "$t"
  meson setup "$SRC/$n/build" "$SRC/$n" --prefix="$PREFIX" --libdir=lib --buildtype=release "$@" >/dev/null
  ninja -C "$SRC/$n/build" -j"$JOBS" >/dev/null
  ninja -C "$SRC/$n/build" install >/dev/null; mark "$n"
}

step_tools() {
  [ -x "$PREFIX/venv/bin/cmake" ] && return 0
  python3 -m venv "$PREFIX/venv"
  "$PREFIX/venv/bin/pip" -q install cmake meson ninja aqtinstall
}
step_wayland() {
  meson_build wayland https://gitlab.freedesktop.org/wayland/wayland.git 1.26.0 -Ddocumentation=false -Dtests=false
  meson_build wayland-protocols https://gitlab.freedesktop.org/wayland/wayland-protocols.git 1.49 -Dtests=false
  meson_build libxkbcommon https://github.com/xkbcommon/libxkbcommon.git xkbcommon-1.11.0 -Denable-docs=false -Denable-tools=false -Denable-bash-completion=false
  meson_build libinput https://gitlab.freedesktop.org/libinput/libinput.git 1.32.0 -Ddocumentation=false -Dtests=false -Ddebug-gui=false -Dlibwacom=false
}
step_lua() {
  done_ lua && return 0
  echo "== lua 5.5"
  local v; v=$(curl -s https://www.lua.org/ftp/ | grep -oE 'lua-5\.5\.[0-9]+\.tar\.gz' | sort -V | tail -1)
  curl -sL "https://www.lua.org/ftp/$v" -o "$SRC/lua.tgz"; mkdir -p "$SRC/lua"; tar xf "$SRC/lua.tgz" -C "$SRC/lua" --strip-components=1
  make -C "$SRC/lua" -j"$JOBS" linux MYCFLAGS="-fPIC" >/dev/null
  make -C "$SRC/lua" install INSTALL_TOP="$PREFIX" >/dev/null
  mkdir -p "$PREFIX/lib/pkgconfig"
  cat > "$PREFIX/lib/pkgconfig/lua55.pc" <<PC
prefix=$PREFIX
Name: Lua
Description: Lua 5.5
Version: ${v#lua-}
Libs: -L\${prefix}/lib -llua -lm -ldl
Cflags: -I\${prefix}/include
PC
  sed -i 's/^Version: \(.*\)\.tar\.gz/Version: \1/' "$PREFIX/lib/pkgconfig/lua55.pc"; mark lua
}
step_xcberrors() {
  done_ xcb-errors && return 0
  echo "== xcb-util-errors"
  [ -d "$SRC/xcb-errors" ] || git -c advice.detachedHead=false clone -q --recurse-submodules https://gitlab.freedesktop.org/xorg/lib/libxcb-errors.git "$SRC/xcb-errors"
  (cd "$SRC/xcb-errors" && ./autogen.sh --prefix="$PREFIX" >/dev/null && make -j"$JOBS" >/dev/null && make install >/dev/null); mark xcb-errors
}
step_glslang() {
  done_ glslang && return 0
  echo "== glslang"
  local t; t=$(git ls-remote --tags --refs https://github.com/KhronosGroup/glslang.git | awk -F/ '{print $3}' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -1)
  fetch glslang https://github.com/KhronosGroup/glslang.git "$t"
  (cd "$SRC/glslang" && python3 update_glslang_sources.py >/dev/null)
  cmake -S "$SRC/glslang" -B "$SRC/glslang/build" "${CMK[@]}" -DENABLE_OPT=ON -DBUILD_TESTING=OFF >/dev/null
  cmake --build "$SRC/glslang/build" -j"$JOBS" >/dev/null
  cmake --install "$SRC/glslang/build" >/dev/null; mark glslang
}
step_qt() {
  [ -x "$QT/bin/qmake" ] && return 0
  "$PREFIX/venv/bin/aqt" install-qt linux desktop 6.8.3 linux_gcc_64 -m qtshadertools qtimageformats qt5compat -O "$PREFIX/qt"
}
step_quickshell() {
  done_ quickshell && return 0
  echo "== quickshell"   # Qt is reached through RPATH below, so no global LD_LIBRARY_PATH is needed
  fetch quickshell https://github.com/quickshell-mirror/quickshell.git v0.3.2
  cmake -S "$SRC/quickshell" -B "$SRC/quickshell/build" "${CMK[@]}" -DCMAKE_PREFIX_PATH="$QT;$PREFIX" \
    -DCRASH_HANDLER=OFF -DINSTALL_QML_PREFIX=lib/qml \
    -DCMAKE_INSTALL_RPATH="$PREFIX/lib;$QT/lib" -DCMAKE_BUILD_RPATH="$PREFIX/lib;$QT/lib" -DDISTRIBUTOR="parallax" >/dev/null
  cmake --build "$SRC/quickshell/build" -j"$JOBS" >/dev/null
  cmake --install "$SRC/quickshell/build" >/dev/null; mark quickshell
}
step_hypr() {
  meson_build libdisplay-info https://gitlab.freedesktop.org/emersion/libdisplay-info.git 0.3.0
  local gh=https://github.com/hyprwm
  cmake_build hyprwayland-scanner $gh/hyprwayland-scanner.git v0.4.6
  cmake_build hyprutils $gh/hyprutils.git v0.14.3
  cmake_build hyprlang $gh/hyprlang.git v0.6.8
  cmake_build hyprland-protocols $gh/hyprland-protocols.git v0.8.0
  cmake_build hyprgraphics $gh/hyprgraphics.git v0.5.1
  cmake_build hyprcursor $gh/hyprcursor.git v0.1.13
  # nested-test only: Mutter 46 offers wl_seat v8, aquamarine binds v9. The DRM backend (real sessions) is unaffected.
  fetch aquamarine $gh/aquamarine.git v0.15.1
  sed -i "s/wl_seat_interface, 9)/wl_seat_interface, 8)/" "$SRC/aquamarine/src/backend/Wayland.cpp"
  cmake_build hyprwire $gh/hyprwire.git v0.3.1
  cmake_build aquamarine $gh/aquamarine.git v0.15.1
}
step_hyprland() {
  done_ hyprland && return 0
  echo "== Hyprland 0.56.2"
  [ -d "$SRC/Hyprland" ] || git -c advice.detachedHead=false clone -q --recurse-submodules --depth 1 --branch v0.56.2 https://github.com/hyprwm/Hyprland.git "$SRC/Hyprland"
  git -C "$SRC/Hyprland" submodule update --init --recursive -q
  cmake -S "$SRC/Hyprland" -B "$SRC/Hyprland/build" "${CMK[@]}" -DNO_TESTS=ON -DCMAKE_CXX_FLAGS="-include $(cd "$(dirname "$0")" && pwd)/compat/libstdcxx15.hpp" >/dev/null
  cmake --build "$SRC/Hyprland/build" -j"$JOBS" -- -k 0
  cmake --install "$SRC/Hyprland/build" >/dev/null; mark hyprland
}

step_lock() {
  # hyprlock needs sdbus-c++ >= 2, newer than the 1.4 in 24.04
  cmake_build sdbus-cpp https://github.com/Kistler-Group/sdbus-cpp.git v2.3.1 -DSDBUSCPP_BUILD_DOCS=OFF -DSDBUSCPP_BUILD_TESTS=OFF -DSDBUSCPP_BUILD_EXAMPLES=OFF -DBUILD_SHARED_LIBS=ON
  cmake_build hyprlock https://github.com/hyprwm/hyprlock.git v0.9.6
}
step_plugins() {
  local shim="-include $(cd "$(dirname "$0")" && pwd)/compat/libstdcxx15.hpp"
  local repo; repo="$(cd "$(dirname "$0")/.." && pwd)"
  # title bars: hyprbars from hyprland-plugins (v0.56.0 supports Hyprland 0.56 and its Lua config)
  if ! done_ hyprbars; then
    echo "== hyprbars"
    fetch hyprland-plugins https://github.com/hyprwm/hyprland-plugins.git v0.56.0
    sed -i 's/CMAKE_CXX_STANDARD 23/CMAKE_CXX_STANDARD 26/' "$SRC/hyprland-plugins/hyprbars/CMakeLists.txt"
    cmake -S "$SRC/hyprland-plugins/hyprbars" -B "$SRC/hyprland-plugins/hyprbars/build" "${CMK[@]}" -DCMAKE_CXX_FLAGS="$shim" >/dev/null
    cmake --build "$SRC/hyprland-plugins/hyprbars/build" -j"$JOBS" >/dev/null
    mkdir -p "$PREFIX/lib/hypr"; cp "$SRC/hyprland-plugins/hyprbars/build/libhyprbars.so" "$PREFIX/lib/hypr/"; mark hyprbars
  fi
  # genie and shake-to-find: our own plugin; always rebuilt (it is small and changes often)
  echo "== parallax-fx"
  cmake -S "$repo/plugin/parallax-fx" -B "$SRC/parallax-fx-build" "${CMK[@]}" -DCMAKE_CXX_FLAGS="$shim" >/dev/null
  cmake --build "$SRC/parallax-fx-build" -j"$JOBS"
  mkdir -p "$PREFIX/lib/hypr"; cp "$SRC/parallax-fx-build/libparallax-fx.so" "$PREFIX/lib/hypr/"
}

STEPS=("$@"); [ ${#STEPS[@]} -gt 0 ] || STEPS=(tools wayland lua xcberrors glslang hypr hyprland qt quickshell plugins lock)
for s in "${STEPS[@]}"; do "step_$s"; done
echo "built: $PREFIX"
