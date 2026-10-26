#!/usr/bin/env bash
# Build parallax-desktop_<version>_all.deb without root.
#
#   packaging/build-deb.sh            -> dist/parallax-desktop_<version>_all.deb
#
# The package only places files under /usr/share and two commands under /usr/bin. It changes no user's settings:
#   parallax-apply     switch the current user's Plasma profile to the theme (backs up what it changes)
#   parallax-restore   put the previous settings back
#   parallax-layout    rebuild the top bar in a running session (a fresh Plasma profile gets it automatically)
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="${PARALLAX_VERSION:-0.1.0}"
PKG=parallax-desktop
STAGE="$ROOT/packaging/build/${PKG}_${VERSION}"
OUT="$ROOT/dist"

rm -rf "$STAGE"; mkdir -p "$STAGE/DEBIAN" "$OUT"
for g in plasma kvantum aurorae look-and-feel latte; do python3 "$ROOT/theme/$g/build.py" >/dev/null; done

put() { mkdir -p "$STAGE/$2"; cp -a "$1" "$STAGE/$2/"; }          # put <src> <dest dir under the package root>
putdir() { mkdir -p "$STAGE/$2"; cp -a "$1/." "$STAGE/$2/"; }

# GTK theme (generated from MacTahoe); the package is still valid without it
if command -v sassc >/dev/null 2>&1 && python3 "$ROOT/theme/gtk/build.py" >/dev/null 2>&1; then
  putdir "$ROOT/theme/gtk/out/Parallax" usr/share/themes/Parallax
else
  echo "note: GTK theme not included (sassc or the MacTahoe source is missing)"
fi
put "$ROOT/theme/colors/ParallaxDark.colors" usr/share/color-schemes
putdir "$ROOT/theme/plasma/parallax" usr/share/plasma/desktoptheme/parallax
putdir "$ROOT/theme/look-and-feel/org.parallax.desktop" usr/share/plasma/look-and-feel/org.parallax.desktop
putdir "$ROOT/theme/aurorae/parallax" usr/share/aurorae/themes/parallax
putdir "$ROOT/theme/kvantum/Parallax" usr/share/Kvantum/Parallax
mkdir -p "$STAGE/usr/share/wallpapers/parallax/contents/images"
cp "$ROOT/assets/wallpapers/parallax-ink.png" "$STAGE/usr/share/wallpapers/parallax/contents/images/2560x1440.png"
cp "$ROOT/theme/wallpaper-metadata.desktop" "$STAGE/usr/share/wallpapers/parallax/metadata.desktop"
mkdir -p "$STAGE/usr/share/fonts/truetype/parallax"
cp "$ROOT"/theme/fonts/*.ttf "$STAGE/usr/share/fonts/truetype/parallax/"
mkdir -p "$STAGE/usr/share/icons/hicolor/scalable/apps"
cp "$ROOT/assets/logo/mark.svg" "$STAGE/usr/share/icons/hicolor/scalable/apps/parallax.svg"
mkdir -p "$STAGE/usr/share/parallax-desktop"
cp -a "$ROOT/assets/logo" "$STAGE/usr/share/parallax-desktop/logo"
[ -d "$ROOT/theme/plymouth/parallax" ] && cp -a "$ROOT/theme/plymouth/parallax" "$STAGE/usr/share/parallax-desktop/plymouth"
mkdir -p "$STAGE/usr/bin"
install -m 0755 "$ROOT/theme/apply.sh"   "$STAGE/usr/bin/parallax-apply"
install -m 0755 "$ROOT/theme/restore.sh" "$STAGE/usr/bin/parallax-restore"
mkdir -p "$STAGE/usr/share/parallax-desktop/latte"; cp "$ROOT/theme/latte/Parallax.layout.latte" "$STAGE/usr/share/parallax-desktop/latte/"
mkdir -p "$STAGE/usr/share/parallax-desktop/layout"; cp "$ROOT/theme/layout/top-bar.js" "$STAGE/usr/share/parallax-desktop/layout/"
install -m 0755 "$ROOT/theme/layout/apply-layout.sh" "$STAGE/usr/bin/parallax-layout"

# licences and notices
mkdir -p "$STAGE/usr/share/doc/$PKG"
cp "$ROOT/NOTICE.md" "$STAGE/usr/share/doc/$PKG/NOTICE.md"
cp "$ROOT/theme/fonts"/OFL-*.txt "$STAGE/usr/share/doc/$PKG/"
cat > "$STAGE/usr/share/doc/$PKG/copyright" <<COPY
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: parallax

Files: *
Copyright: 2026 Yasiru Fernando
License: GPL-3.0+
 The theme files derived from KvMojave (Kvantum), Breeze (look-and-feel lock screen) and MacTahoe are GPL-3.0 or
 later or LGPL-2.0 or later, see NOTICE.md. Fonts (Geist, Barlow Condensed) are under the SIL OFL 1.1, see OFL-*.txt.
COPY

SIZE=$(du -sk "$STAGE" | cut -f1)
cat > "$STAGE/DEBIAN/control" <<CTL
Package: $PKG
Version: $VERSION
Section: x11
Priority: optional
Architecture: all
Installed-Size: $SIZE
Depends: plasma-desktop (>= 4:5.24), kwin-x11, plasma-workspace, qt5-style-kvantum, fontconfig, python3
Recommends: latte-dock, kde-config-gtk-style, kscreen
Maintainer: Yasiru Fernando <dyrfernando@gmail.com>
Homepage: https://github.com/YasiruRF/parallax
Description: Parallax, a dark macOS-style desktop for KDE Plasma
 Colour scheme, Plasma theme, Kvantum style, window decoration with traffic-light buttons, lock screen and
 boot splash in a flat dark palette with one red accent. Installing changes nothing for any user until they run
 parallax-apply; parallax-restore puts their previous settings back.
CTL
cat > "$STAGE/DEBIAN/postinst" <<'SH'
#!/bin/sh
set -e
[ "$1" = configure ] && command -v fc-cache >/dev/null 2>&1 && fc-cache -f /usr/share/fonts/truetype/parallax || true
exit 0
SH
cat > "$STAGE/DEBIAN/postrm" <<'SH'
#!/bin/sh
set -e
command -v fc-cache >/dev/null 2>&1 && fc-cache -f || true
exit 0
SH
chmod 0755 "$STAGE/DEBIAN/postinst" "$STAGE/DEBIAN/postrm"

dpkg-deb --root-owner-group --build "$STAGE" "$OUT/${PKG}_${VERSION}_all.deb" >/dev/null
echo "built $OUT/${PKG}_${VERSION}_all.deb ($(du -h "$OUT/${PKG}_${VERSION}_all.deb" | cut -f1))"
