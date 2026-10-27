# Changelog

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
