#!/usr/bin/env bash
# parallax: the steps that need root. Read it first, then from the repo root run:
#
#     sudo ./scripts/morning.sh              install the package and clean up the old niri leftovers
#     sudo ./scripts/morning.sh --plymouth   ...and also register the boot splash (UNTESTED, needs a reboot)
#
# It never touches your user settings. After it finishes, run as YOUR user (not root):
#     parallax-apply        switch your Plasma profile to the theme (backs up what it changes)
#     parallax-restore      undo that
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "run this with sudo" >&2; exit 1; }
cd "$(dirname "${BASH_SOURCE[0]}")/.."
PLYMOUTH=0; [ "${1:-}" = "--plymouth" ] && PLYMOUTH=1
step() { printf '\n==> %s\n' "$*"; }

step "1/4  install the package (pulls in Plasma pieces already installed; nothing else changes)"
DEB="$(ls dist/parallax-desktop_*_all.deb 2>/dev/null | tail -1 || true)"
[ -n "$DEB" ] || { echo "no .deb in dist/: build it first with packaging/build-deb.sh" >&2; exit 1; }
apt-get install -y "./$DEB"

step "2/4  remove leftovers of the old niri package"
# the old postinst created this file; purging the package does not remove it. Only delete it if it is exactly what it wrote.
if [ -f /etc/pam.d/swaylock ] && [ "$(cat /etc/pam.d/swaylock)" = "auth include login" ]; then
  rm -v /etc/pam.d/swaylock
else
  echo "no old /etc/pam.d/swaylock to remove (or it was changed, so it is left alone)"
fi

step "3/4  Bluetooth: undo the old package's Experimental flag (it broke auto-reconnect on jammy's bluez)"
if grep -q '^Experimental = true$' /etc/bluetooth/main.conf 2>/dev/null; then
  sed -i 's/^Experimental = true$/#Experimental = false/' /etc/bluetooth/main.conf
  systemctl restart bluetooth || true
  echo "reset; bluetooth restarted"
else
  echo "already at the default"
fi

step "4/4  boot splash"
if [ "$PLYMOUTH" = 1 ]; then
  T=/usr/share/plymouth/themes/parallax
  rm -rf "$T"; cp -a /usr/share/parallax-desktop/plymouth "$T"
  update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth "$T/parallax.plymouth" 200
  update-alternatives --set default.plymouth "$T/parallax.plymouth"
  update-initramfs -u
  echo "registered. To go back: update-alternatives --auto default.plymouth && update-initramfs -u"
else
  echo "skipped (add --plymouth to register it; it is untested on real hardware)"
fi

cat <<'DONE'

Done. Next, as your own user:
  1. parallax-apply
  2. Log out, choose "Plasma (X11)" at the login screen, log in.
  3. BEFORE relying on it, press Super+L, then unlock with your password. If it ever refuses, press Ctrl+Alt+F3,
     log in there, run:  loginctl unlock-session   and then Ctrl+Alt+F1 (or F2) to come back.
  4. To leave: parallax-restore, or just pick the "Ubuntu" session at login. GNOME is untouched.
DONE
