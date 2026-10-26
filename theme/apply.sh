#!/usr/bin/env bash
# Make the current Plasma profile use parallax. Called by ./install.sh --apply.
# Every config file it touches is backed up once to $STATE/backup (or marked absent) so ./uninstall.sh restores it.
set -euo pipefail
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE="$DATA/parallax"; BK="$STATE/backup"
find_share() { for d in "$DATA" /usr/share; do [ -e "$d/$1" ] && { echo "$d/$1"; return; }; done; return 1; }   # user copy first, then system-wide
COLORS="$(find_share color-schemes/ParallaxDark.colors)" || { echo "parallax: colour scheme not found (install first)" >&2; exit 1; }
WALLPAPER="$(find_share wallpapers/parallax || true)"
mkdir -p "$BK"

# files this script edits (relative to $CONF)
TOUCHED="kdeglobals plasmarc kwinrc kscreenlockerrc ksplashrc kcminputrc lattedockrc latte/Parallax.layout.latte autostart/org.kde.latte-dock.desktop Kvantum/kvantum.kvconfig gtk-3.0/settings.ini gtk-4.0/settings.ini"
for f in $TOUCHED; do
  mkdir -p "$(dirname "$BK/$f")"
  if [ -e "$CONF/$f" ]; then [ -e "$BK/$f" ] || cp "$CONF/$f" "$BK/$f"; else : > "$BK/$f.absent"; fi
done

w()  { kwriteconfig5 --file "$1" --group "$2" --key "$3" "$4"; }

# look: palette. KDE apps read the colour VALUES from kdeglobals (not the scheme name), so merge every
# group/key of the scheme file into it, exactly as plasma-apply-colorscheme does.
python3 - "$COLORS" <<'PY'
import configparser, subprocess, sys
c = configparser.RawConfigParser(); c.optionxform = str; c.read(sys.argv[1])
for section in c.sections():
    groups = [g for g in section.replace('][', '\x00').strip('[]').split('\x00')]   # [Colors:Header][Inactive] -> two nested groups
    for key, val in c.items(section):
        cmd = ['kwriteconfig5', '--file', 'kdeglobals']
        for g in groups: cmd += ['--group', g]
        subprocess.run(cmd + ['--key', key, val], check=True)
PY
w kdeglobals General ColorScheme ParallaxDark
w kdeglobals KDE widgetStyle kvantum
w kdeglobals General font "Geist,10,-1,5,50,0,0,0,0,0"
w kdeglobals General menuFont "Geist,10,-1,5,50,0,0,0,0,0"
w kdeglobals General toolBarFont "Geist,10,-1,5,50,0,0,0,0,0"
w kdeglobals General smallestReadableFont "Geist,8,-1,5,50,0,0,0,0,0"
w kdeglobals General fixed "Geist Mono,10,-1,5,50,0,0,0,0,0"
w kdeglobals WM activeFont "Geist,10,-1,5,63,0,0,0,0,0"
mkdir -p "$CONF/Kvantum"; w Kvantum/kvantum.kvconfig General theme Parallax
w plasmarc Theme name parallax
[ -n "$WALLPAPER" ] && w kdeglobals General parallaxWallpaper "$WALLPAPER"

# window decoration (installed only when the Aurorae theme exists)
if find_share aurorae/themes/parallax >/dev/null; then
  w kwinrc org.kde.kdecoration2 library org.kde.kwin.aurorae
  w kwinrc org.kde.kdecoration2 theme __aurorae__svg__parallax
  w kwinrc org.kde.kdecoration2 ButtonsOnLeft XIA
  w kwinrc org.kde.kdecoration2 ButtonsOnRight ""
fi

# KWin: native effects instead of daemons (Magic Lamp = genie, Present Windows / Desktop Grid = Mission Control, Slide = desktops)
w kwinrc Plugins magiclampEnabled true
w kwinrc Plugins kwin4_effect_squashEnabled false
w kwinrc Plugins presentwindowsEnabled true
w kwinrc Plugins desktopgridEnabled true
w kwinrc Plugins slideEnabled true
w kwinrc Plugins blurEnabled true
w kwinrc Plugins wobblywindowsEnabled false
w kwinrc Plugins kwin4_effect_fadeEnabled true
w kwinrc Compositing LatencyPolicy Medium
w kdeglobals KDE AnimationDurationFactor 1
w kwinrc Windows FocusPolicy ClickToFocus

# GTK apps: the generated theme, traffic lights on the left, dark. (GNOME sessions use gsettings first, so this does not change GNOME.)
if find_share themes/Parallax >/dev/null; then
  for v in 3 4; do
    mkdir -p "$CONF/gtk-$v.0"
    kwriteconfig5 --file "$CONF/gtk-$v.0/settings.ini" --group Settings --key gtk-theme-name Parallax
    kwriteconfig5 --file "$CONF/gtk-$v.0/settings.ini" --group Settings --key gtk-application-prefer-dark-theme 1
    kwriteconfig5 --file "$CONF/gtk-$v.0/settings.ini" --group Settings --key gtk-font-name "Geist 10"
    kwriteconfig5 --file "$CONF/gtk-$v.0/settings.ini" --group Settings --key gtk-decoration-layout "close,minimize,maximize:"
  done
fi

# lock screen and boot splash (the greeter reads its own wallpaper setting)
w kscreenlockerrc Greeter Theme org.parallax.desktop
[ -n "$WALLPAPER" ] && kwriteconfig5 --file kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General --key Image "file://$WALLPAPER"
w ksplashrc KSplash Theme org.parallax.desktop
w ksplashrc KSplash Engine KSplashQML

# dock: the Latte layout, with only the launchers that exist on this machine, started by Plasma sessions only (OnlyShowIn=KDE)
LATTE_SRC="$(find_share parallax-desktop/latte/Parallax.layout.latte || true)"
if [ -n "$LATTE_SRC" ] && command -v latte-dock >/dev/null 2>&1; then
  have() { for d in /usr/share/applications "$DATA/applications" /var/lib/snapd/desktop/applications /var/lib/flatpak/exports/share/applications; do [ -f "$d/$1" ] && return 0; done; return 1; }
  L=""; for a in org.gnome.Nautilus.desktop org.kde.dolphin.desktop firefox.desktop google-chrome.desktop org.gnome.Terminal.desktop org.kde.konsole.desktop code.desktop org.kde.systemsettings.desktop; do
    have "$a" && L="${L:+$L,}applications:$a"; done
  mkdir -p "$CONF/latte" "$CONF/autostart"
  sed "s|^launchers59=.*|launchers59=$L|" "$LATTE_SRC" > "$CONF/latte/Parallax.layout.latte"
  w lattedockrc UniversalSettings singleModeLayoutName Parallax
  w lattedockrc UniversalSettings currentLayout Parallax
  cat > "$CONF/autostart/org.kde.latte-dock.desktop" <<'AUTO'
[Desktop Entry]
Type=Application
Name=Latte Dock
Exec=latte-dock
OnlyShowIn=KDE;
X-GNOME-Autostart-enabled=true
AUTO
fi

# tell running apps the config changed (harmless when nothing is running)
qdbus org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
qdbus org.kde.KGlobalSettings /KGlobalSettings org.kde.KGlobalSettings.notifyChange 0 0 >/dev/null 2>&1 || true
echo "parallax: applied (backups in $BK)"
