#!/usr/bin/env bash
# Root step: the GDM login session entry and the lock-screen PAM service. Usage: sudo ./scripts/install-root.sh
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "run with sudo"; exit 1; }
U="${SUDO_USER:?run via sudo from your own account}"
H="$(getent passwd "$U" | cut -d: -f6)"
[ -x "$H/.local/share/parallax/bin/parallax-session" ] || { echo "run ./install.sh first"; exit 1; }

cat > /usr/share/wayland-sessions/parallax.desktop <<DESKTOP
[Desktop Entry]
Name=Parallax
Comment=Hyprland with the parallax shell
Exec=$H/.local/share/parallax/bin/parallax-session
Type=Application
DesktopNames=Hyprland;GNOME
DESKTOP

# hyprlock authenticates through PAM. Use the distro's common stack (the niri rice's bare 'auth include login' would not unlock).
cat > /etc/pam.d/hyprlock <<'PAM'
auth     include   common-auth
account  include   common-account
PAM
echo "installed: /usr/share/wayland-sessions/parallax.desktop and /etc/pam.d/hyprlock"
