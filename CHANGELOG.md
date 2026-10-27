# Changelog

## Unreleased

- Windows tile instead of floating (dwindle); tiled windows drop their shadow. Overlapping floating windows were the main
  source of lag. Super+arrows move and focus tiles, Super+F floats a window.
- Apps start immediately: `parallax-autostart` now hands the session's display and desktop name to D-Bus/systemd activated
  services and stops portals and the terminal server left from another session. Before, xdg-desktop-portal started with the
  wrong environment, waited on the GNOME backend and every GTK app and snap stalled on it; the terminal often never opened.
- Alt+Tab and Super+Tab switch on release again (Hyprland shadowed the release bind while Tab was held).
- Dock: right-click menu (open windows, New Window, Quit; Trash: Open, Empty Trash).
- Mouse and touchpad follow GNOME Settings (speed, acceleration, natural scrolling, tap to click, left-handed, ...).
- One pointer everywhere: the macOS cursor theme for the compositor, XWayland and GTK apps (install.sh downloads it).
- Electron apps (VS Code) and Chromium run as Wayland clients, so they are sharp at 1.25 instead of stretched by XWayland.
- Launch feedback: the pointer spins (macOS "progress" cursor) from the click until the app's first window opens (max 10s),
  from the dock, Launchpad, Spotlight, the menus and Super+E / Ctrl+Alt+T (plugin: `hyprctl parallax busy on|off`).
- Splash: covers the screen from the shell's first frame (the wallpaper no longer flashes before it) and plays on every login,
  not only the first one since boot.

## 1.0 (2026-10-27)

First Hyprland release of parallax, on Ubuntu 24.04.

- Desktop: Hyprland built from source, Quickshell shell (bar with logo menu, clock and status pills, dock, Control Center,
  notifications and calendar, to-do, Spotlight, Launchpad, Mission Control, Alt+Tab switcher, start-up splash), hyprlock.
  Layout, sizes and motion follow the browser preview in `preview/`.
- Motion: the parallax-fx Hyprland plugin (genie minimise into the dock icon, launch from the icon).
- Icons: the recoloured MacTahoe theme (off-white and the red accent) in the dock, Launchpad, Spotlight and the switcher.
- Apps: GTK header bars with traffic lights on the left; Ubuntu 24.04 default shortcuts.
- Display scale 1.25, matching the GNOME session.
- GNOME compatibility: `XDG_CURRENT_DESKTOP=Hyprland:GNOME`, so GNOME Settings (and every About/Network/Bluetooth/Sound/Battery
  link in the shell) opens; `parallax-autostart` adds a polkit agent, gnome-keyring and XDG autostart; a GTK portal config
  for file pickers and dark mode in snaps and Flatpaks.
- Hyprland's hyprland-guiutils warning is off (the helper is not built; only the "app not responding" prompt is missing).
