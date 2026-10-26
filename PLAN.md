# parallax: build plan

macOS-style desktop for Ubuntu 22.04 on KDE Plasma 5.24 + Latte Dock, painted in the Praxis palette.
Repo: github.com/YasiruRF/parallax (private). Upstream: msavox/cosmoduck-niri (archived approach).

## Why we moved off niri
The cosmoduck-niri rice was laggy (about 10 always-on Python/GTK daemons, 2 waybars, sleep-ordered
startup), had duplicated top bars and an empty dock (autopin daemon lost the niri socket, spawn list
ran twice), and the lock screen would not unlock (suspect: PAM file was just `auth include login`).
The niri rice is uninstalled; user config backup is at `~/cosmoduck-userconfig-backup.tar.gz`.

## Decisions (agreed 2026-10-27)
| Area | Decision |
|---|---|
| Base | KDE Plasma 5.24 + Latte Dock, X11 session first, Wayland later |
| Login | Keep GDM. Do NOT install sddm. GNOME session stays as fallback |
| Shape | macOS shapes: rounded corners, soft shadows, blur |
| Palette | Exact Praxis, dark only, no light mode |
| Fonts | Geist (UI, 400/500/600), Geist Mono (small labels), Barlow Condensed 800 (big headings only) |
| Icons | MacTahoe icons |
| Window buttons | Traffic lights, red/yellow/green |
| Branding | Parallax logo is in `assets/logo/parallax.png` (1672x941, red P mark + PARALLAX wordmark on near-black, not transparent) |
| Keys | Super acts as Cmd (MSI Windows keyboard). Ctrl stays for in-app shortcuts |
| Delivery | Theme package (.deb) + one setup script + uninstall script |
| Hardware | Intel iGPU + RTX 3050, on-demand. `nvidia-smi` currently fails to reach the driver |

Palette (from `docs/praxis-design/Guide_ Colour.png`):

| Token | Hex | Use |
|---|---|---|
| Ink | `#0B0B0C` | Page background, desktop |
| Surface | `#111113` | Panels, windows, dock |
| Raise | `#19191B` | Hover, inset |
| Footer mark | `#151517` | Watermarks |
| Off-white | `#ECECE9` | Text |
| Mute | `#8D8D92` | Secondary text |
| Accent | `#C1121F` | Fills, borders, focus, selection (one accent only) |
| Accent text | `#EF4A4A` | Small red text, red over photos |
| On accent | `#F4F1EE` | Text on red |
| Hairline | `#FFFFFF` at 12% (28% strong) | Borders and dividers |

Rules carried over from the guide: one accent, red is about 2% of the screen; hairlines do structure;
no gradients except a scrim over photos; no em-dashes in any text we write.

## Priorities (in order)
1. Top bar: short (24px), floating rounded pill, no app name or app menus. Logo menu on the left; workspace dots, search, status icons and clock on the right
2. Window look (traffic-light buttons, rounded, blur)
3. Dock with hover zoom + Launchpad-style grid
4. Spotlight (Super+Space), Mission Control, notification centre

## Phases
1. **Repo reset.** Move niri `build/` and `rice/` into `archive/niri-backport/`. New layout:
   `theme/`, `dock/`, `install.sh`, `uninstall.sh`, `packaging/`. Move `praxis-design/` into `docs/`.
2. **Install Plasma** (user runs sudo): `plasma-desktop kwin-x11 plasma-workspace plasma-nm plasma-pa
   powerdevil bluedevil kscreen kde-config-gtk-style latte-dock qt5-style-kvantum
   appmenu-gtk3-module plasma-widgets-addons fonts-inter`. 430 packages, no sddm. If asked for a
   display manager, keep gdm3.
3. **Palette and fonts.** Plasma colour scheme + Kvantum theme with the exact hexes. Install Geist,
   Geist Mono, Barlow Condensed.
4. **Window look.** Recolour MacTahoe (source in `~/Documents/MacTahoe-gtk-theme`) for Plasma
   (Kvantum/Aurorae) and GTK. Rounded corners, blur, soft shadows, traffic-light buttons.
5. **Top bar.** Floating 24px panel (detached from the screen edges, rounded) with the logo menu
   (Settings, Lock, Sleep, Shut down), workspace dots, search, tray and quick toggles, clock. No global menu.
6. **Dock.** Latte floating dock, hover zoom, running indicators, Launchpad grid.
7. **Spotlight and Mission Control.** Restyle KRunner on Super+Space, Overview on a hotkey,
   notification centre.
8. **Lock screen + test.** Style it, then actually test lock and unlock before calling it done.
9. **Packaging.** `.deb` + `install.sh` + `uninstall.sh`, screenshot pass, push to the repo.

## Logo assets
`assets/logo/parallax.png` is a full frame, so it works as-is for the wallpaper and lock screen background.
For the top-bar logo button, dock launcher icon and about screen, crop the red P mark and cut it out
to a transparent PNG/SVG (monochrome off-white variant for the menu bar). Ask the user for the
original vector or a transparent export if one exists. Generate icon sizes 16 to 512.

## Notes and risks
- X11 first because hybrid NVIDIA + Plasma 5.24 Wayland can be rough. Revisit Wayland after the theme works.
- No global app menu (dropped by the user), so `appmenu-gtk3-module` is not needed.
- Super is the Windows key here; no Cmd key. System shortcuts go on Super, app shortcuts stay on Ctrl.
- Always have an uninstall path and test it. User runs sudo steps via `! sudo ...`.
- Do not run `apt autoremove` blindly: it can remove packages the user relies on.

## Status
- [x] Old niri rice uninstalled, user config cleaned (backup kept)
- [x] Repo created and pushed (YasiruRF/parallax)
- [x] Design guide read, decisions agreed
- [ ] Phase 2: user installs Plasma packages
- [ ] Phases 1, 3 to 9
