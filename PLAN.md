# parallax: build plan

> **Superseded 2026-10-27:** the base is now Hyprland on Ubuntu 24.04 (see the Hyprland section at the end). Plasma/Latte/KWin parts below describe the old build (tag `plasma-final`); palette, fonts, motion and performance rules still apply.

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

## Assets
All brand files live in `assets/`. SVGs are the source of truth; PNGs are generated from them.

| Path | Use |
|---|---|
| `assets/logo/mark.svg`, `mark-white.svg` | The P mark (colour on dark, all white). Menu bar button, dock launcher, about screen, boot |
| `assets/logo/wordmark.svg`, `logo.svg`, `logo-white.svg` | Wordmark and full lockups for dark backgrounds |
| `assets/logo/logo-on-light.svg` | Lockup with a black wordmark, for light backgrounds (unused: the theme is dark only) |
| `assets/logo/png/mark-{16..512}.png` | Square icon sizes for the real desktop (app icon, panel, Plymouth) |
| `assets/wallpapers/parallax-frame.png` | The original logo-on-black frame |
| `assets/splash/parallax-splash.html` | Boot splash (design source): offline, local fonts, hands off with a `parallax:done` message |

Boot on the real system: Plymouth cannot render HTML, so the final boot screen is a Plymouth script theme built from the mark and wordmark with the same motion and progress line; the Plasma login splash (QML) follows the same design. The HTML splash drives the browser preview and stays the reference for timing.

## Motion system (spatial continuity)
Source: the user's motion guidelines (macOS-inspired). Implemented in `preview/motion.js` plus the window manager in `preview/index.html`. Principle: every object moves from where it was to where it is going; nothing appears or vanishes without a spatial reason.

| Preset | Behaviour |
|---|---|
| Launch | Window grows from the live dock icon rectangle to its own rectangle (FLIP), icon bounces on a spring |
| Minimise / restore | Genie: window is cloned into 40 trapezoid strips (perspective matrices) pulled into the icon, bottom first; restore reverses it. Fallback: scale to the icon. Switch in Control Center |
| Dock | Gaussian falloff, each icon is a spring (stiffness 320, damping 26); tooltips keep constant size |
| Mission Control | The same window elements move into a grid and back (no duplicates), desktops strip above. `M` or `Ctrl+Up` |
| Desktops | Dots, `[` `]`, `Ctrl+Alt+Left/Right`, or a horizontal scroll that drags the desktops live and snaps on release (distance or flick) |
| Popovers, banner | Spring on entry (about 3% overshoot), plain ease on exit, scale origin at the trigger |
| Resize | Direct manipulation from all edges and corners, no easing while dragging |
| Shake to find pointer | 3+ quick reversals (40 px strokes, 650 px travel, 500 ms window) enlarge a stand-in pointer on a spring, then it settles back. Preview only: Plasma 5.24 has no native effect |

Rules: geometry is read live at transition time; only transform and opacity animate; every preset is interruptible; reduced motion collapses all durations; large windows never overshoot. Durations: fast .2s, base .4s, slow .6s, genie .72s.

Real desktop mapping (Plasma 5.24): KWin ships these natively, so no daemons are needed. Magic Lamp is the built-in genie; Present Windows and Desktop Grid cover Mission Control; Slide handles desktop switching; the global animation speed scales all of it. The preview is the reference for timing and feel when tuning those effects and Latte's zoom.

## Performance rules (the niri rice failed on lag, so these are requirements)
Budget: the desktop must idle with no runaway CPU, and every popover, dock zoom and desktop switch must hold 60fps on the Intel iGPU.

1. **No always-on helper daemons.** Everything is native Plasma/KWin, Latte or a one-shot script. No Python/GTK background processes polling for state (the old rice ran about 10).
2. **No `sleep N` startup ordering.** Use Plasma autostart or systemd user units with real dependencies.
3. **Measure before and after.** Record idle CPU, RAM and `systemd-analyze --user` startup time on plain GNOME first (baseline), then on parallax. A change that regresses the baseline needs a reason.
4. **GPU:** the compositor runs on the Intel iGPU; the RTX 3050 stays on-demand for apps only. Check with `glxinfo -B` after login.
5. **Blur is the expensive effect.** Keep it on panels, dock and menus only; never on full-screen layers that are always visible. Prefer one blurred layer over stacked ones.
6. **Animation:** one set of durations (fast .2s, base .4s, slow .6s) and two easing curves, defined once in the theme and in `preview/tokens.css`. Animate only `transform` and `opacity`. Honour reduced-motion.
7. **Idle work:** clock updates once a minute; nothing polls faster than it displays. Indexing (Baloo) stays off unless wanted.
8. **Assets:** wallpapers and logos ship as optimised WebP/SVG, fonts are the variable files only.

Measured results and the findings behind them are in `docs/performance.md`; re-run `tools/perf.py` after touching dock, popovers or window motion.

## Overnight build (started with the user asleep)
Live notes: `docs/overnight-log.md`. Final report: `docs/OVERNIGHT-REPORT.md`. Overview of the current preview: `docs/ui-overview.jpg`.

### Constraints I worked under
- No sudo (needs a password). Everything that needs root is written to `scripts/morning.sh` and **not run**.
- Nothing is written to the real `~/.config` or the GNOME session. Plasma is tested in a nested session with a throwaway `HOME`.
- Questions I could not ask are answered with the recommended default (below) and re-listed in the report.

### Facts found on this machine (they shape the plan)
| Finding | Consequence |
|---|---|
| `/etc/pam.d/kde` does not exist, but Ubuntu's `/etc/pam.d/other` fallback includes `common-auth` | Plasma's lock screen will still authenticate normally (corrected: an earlier note here wrongly called this critical). Lock and unlock must still be tested once, with a TTY escape ready, before relying on it |
| `/etc/pam.d/swaylock` (`auth include login`) is still on the machine | Leftover written by the old niri package's postinst, not removed by purging it. Harmless without swaylock; `scripts/morning.sh` removes it |
| KWin 5.24 has Magic Lamp, Present Windows, Desktop Grid, Slide, Blur | Genie, overview, desktop switching and glass are native, no daemons |
| KWin 5.24 has **no** Shake Cursor effect | Pointer-locate stays a preview feature; the real desktop needs a later decision |
| MacTahoe GTK theme source is present, MacTahoe icon theme is not | GTK theme is generated from source; icons are cloned (network is available) |
| Xephyr, Xvfb, `startplasma-x11`, `lookandfeeltool`, `sassc`, `fakeroot`, `dpkg-deb` all present | Nested testing and an unprivileged `.deb` build are possible |

### Defaults I used for the questions I could not ask
1. Real Plasma theme first, preview polish alternating.
2. Test in a nested session I can screenshot, with a throwaway HOME.
3. Top bar: three small Latte panels where possible; fall back to one transparent panel with pill-styled widgets.
4. GTK apps: recolour MacTahoe to the palette.

### Build order and outcome
| # | Piece | Outcome |
|---|---|---|
| 1 | Preview: wallpaper from the vector logo, Praxis footer in the logo menu, shake-to-find pointer | done, verified |
| 2 | Preview performance pass | done, measured (`docs/performance.md`) |
| 3 | Nested Plasma harness | done (`tools/nested-plasma.sh`, Xvfb + private D-Bus + throwaway HOME) |
| 4 | Kvantum theme | done, verified on real Qt apps |
| 5 | Plasma desktop theme (popups, tooltips; panels use Plasma's own frame) | done, verified |
| 6 | Window decoration (Aurorae, traffic lights) | done, verified |
| 7 | KWin config (Magic Lamp, Present Windows, Desktop Grid, Slide) | done; genie verified (sandbox needed a software-GL flag) |
| 8 | Look-and-feel (defaults, lock screen, splash, top-bar layout) | done; lock screen and splash render; **unlock untested** |
| 9 | Latte dock | done, hover zoom verified with a real pointer |
| 10 | GTK theme | done (recoloured MacTahoe), verified; **icon set not done** (see report) |
| 11 | Plymouth boot theme | files built, **untested** (needs reboot and root) |
| 12 | `.deb`, install/apply/uninstall, morning script | done; clean-room round trip passes |

## Performance rules (the niri rice failed on lag, so these are requirements)
Budget: the desktop must idle with no runaway CPU, and every popover, dock zoom and desktop switch must hold 60fps on the Intel iGPU.

1. **No always-on helper daemons.** Everything is native Plasma/KWin, Latte or a one-shot script. No Python/GTK background processes polling for state (the old rice ran about 10).
2. **No `sleep N` startup ordering.** Use Plasma autostart or systemd user units with real dependencies.
3. **Measure before and after.** Record idle CPU, RAM and `systemd-analyze --user` startup time on plain GNOME first (baseline), then on parallax. A change that regresses the baseline needs a reason.
4. **GPU:** the compositor runs on the Intel iGPU; the RTX 3050 stays on-demand for apps only. Check with `glxinfo -B` after login.
5. **Blur is the expensive effect.** Keep it on panels, dock and menus only; never on full-screen layers that are always visible. Prefer one blurred layer over stacked ones.
6. **Animation:** one set of durations (fast .2s, base .4s, slow .6s) and two easing curves, defined once in the theme and in `preview/tokens.css`. Animate only `transform` and `opacity`. Honour reduced-motion.
7. **Idle work:** clock updates once a minute; nothing polls faster than it displays. Indexing (Baloo) stays off unless wanted.
8. **Assets:** wallpapers and logos ship as optimised WebP/SVG, fonts are the variable files only.

Measured results and the findings behind them are in `docs/performance.md`; re-run `tools/perf.py` after touching dock, popovers or window motion.

## Overnight build (started with the user asleep)
Live notes: `docs/overnight-log.md`. Final report: `docs/OVERNIGHT-REPORT.md`. Overview of the current preview: `docs/ui-overview.jpg`.

### Constraints I worked under
- No sudo (needs a password). Everything that needs root is written to `scripts/morning.sh` and **not run**.
- Nothing is written to the real `~/.config` or the GNOME session. Plasma is tested in a nested session with a throwaway `HOME`.
- Questions I could not ask are answered with the recommended default (below) and re-listed in the report.

### Facts found on this machine (they shape the plan)
| Finding | Consequence |
|---|---|
| `/etc/pam.d/kde` does not exist, but Ubuntu's `/etc/pam.d/other` fallback includes `common-auth` | Plasma's lock screen will still authenticate normally (corrected: an earlier note here wrongly called this critical). Lock and unlock must still be tested once, with a TTY escape ready, before relying on it |
| `/etc/pam.d/swaylock` (`auth include login`) is still on the machine | Leftover written by the old niri package's postinst, not removed by purging it. Harmless without swaylock; `scripts/morning.sh` removes it |
| KWin 5.24 has Magic Lamp, Present Windows, Desktop Grid, Slide, Blur | Genie, overview, desktop switching and glass are native, no daemons |
| KWin 5.24 has **no** Shake Cursor effect | Pointer-locate stays a preview feature; the real desktop needs a later decision |
| MacTahoe GTK theme source is present, MacTahoe icon theme is not | GTK theme is generated from source; icons are cloned (network is available) |
| Xephyr, Xvfb, `startplasma-x11`, `lookandfeeltool`, `sassc`, `fakeroot`, `dpkg-deb` all present | Nested testing and an unprivileged `.deb` build are possible |

### Defaults I used for the questions I could not ask
1. Real Plasma theme first, preview polish alternating.
2. Test in a nested session I can screenshot, with a throwaway HOME.
3. Top bar: three small Latte panels where possible; fall back to one transparent panel with pill-styled widgets.
4. GTK apps: recolour MacTahoe to the palette.

### Build order and what counts as done
| # | Piece | Done when |
|---|---|---|
| 1 | Preview: wallpaper from the vector logo, Praxis footer in the logo menu, shake-to-find pointer | visible in preview, screenshotted |
| 2 | Preview performance pass | `tools/perf.py` before/after table in the report, idle recalcs near zero |
| 3 | Nested Plasma harness | screenshot of a nested Plasma session with a throwaway HOME |
| 4 | Kvantum theme | `kvantumpreview` screenshot with the palette |
| 5 | Plasma desktop theme (panel, popups, tooltips) | applied in nested session |
| 6 | Window decoration (Aurorae, traffic lights, 18 px radius) | decorated window in nested session |
| 7 | KWin config (Magic Lamp, Present Windows, Desktop Grid, Slide, Blur) | script writes it, effects load |
| 8 | Look-and-feel package (defaults, panel layout, splash, lock screen) | `lookandfeeltool` applies it, greeter renders in `--testing` mode |
| 9 | Latte dock layout | dock with zoom in nested session (best effort) |
| 10 | GTK theme (MacTahoe recoloured) and icons | GTK app renders with palette |
| 11 | Plymouth boot theme | files built; **untested** (needs a reboot and root) |
| 12 | `.deb`, `install.sh` / `uninstall.sh` round trip, `scripts/morning.sh` | `.deb` builds, round trip leaves no residue |

Anything not finished is listed as such in the report, not hidden.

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
- [x] Phase 2: Plasma packages installed by the user
- [x] Browser preview of the whole UI (bar, dock, windows, motion, boot)
- [x] Real Plasma theme built and verified in a sandboxed Plasma session (see the build table above)
- [ ] First run on a real login (morning checklist in `docs/OVERNIGHT-REPORT.md`)
- [ ] macOS icon set, three-pill top bar, Control Center / to-do / logo-menu widgets

## Hyprland migration (decided 2026-10-27)
Plasma 5.24 could not float panels or place custom widgets, so the design in `preview/` was out of reach. Ubuntu was upgraded to 24.04.

| Area | Decision |
|---|---|
| Compositor | Hyprland built from source (no 24.04 package). Needs gcc 15 (ubuntu-toolchain-r PPA; g++-14 lacks C++23 library features) (`g++-14` from the repos) and the hypr* libraries |
| Shell | Quickshell (QML). Needs Qt 6.6+; 24.04 has 6.4.2, so Qt is installed per-user with `aqtinstall` |
| Motion | Option B: a C++ Hyprland plugin draws the real window through a genie mesh. Quickshell handles the dock spring, Mission Control and popovers. Shake-to-find is checked against the Hyprland source first |
| Scope | Three-pill bar, dock with zoom, Control Center, to-do, logo menu, launcher, hyprlock |
| Waybar | Dropped; Quickshell draws the bar |
| Removal | `scripts/remove-plasma.sh` purges parallax-desktop, Latte, Plasma and KDE packages. GNOME and GDM stay |

Risk accepted: the plugin uses Hyprland internals and will need rebuilding on Hyprland updates. Pin the Hyprland tag it was built against.

### Status at pause (2026-10-27)
Built and compiling, **never run**: the compositor has not been started with this config and the QML has only been syntax-linted (`qmllint`), not run in Quickshell.

| Piece | State |
|---|---|
| Hyprland 0.56.2, Quickshell 0.3.2, Qt 6.8.3, hyprlock 0.9.6, hyprbars v0.56.0 | built into `~/.local/parallax` by `tools/build-hyprland.sh` |
| `plugin/parallax-fx` (genie, scale minimise, restore, shake-to-find) | compiles; untested. Uses a snapshot framebuffer drawn as 28 axis-aligned strips |
| `shell/` (bar, popovers, dock, launcher, Mission Control, toast, wallpaper) | written, lint-clean, untested |
| `hypr/hyprland.lua`, `hypr/hyprlock.conf` | written; Lua syntax checked only against the shipped example |
| `bin/` (`parallax-session`, `-shell`, `-lock`, `-env`) | written, not installed |

Done since: `install.sh`, `uninstall.sh` (round trip verified in a throwaway `$HOME`: uninstall restores the original files byte for byte), `scripts/install-root.sh`, `scripts/uninstall-root.sh`, `bin/parallax-tty`.

Still not done: the first real run on the user's machine (GDM session or `parallax-tty`), then fixing whatever breaks.

### Risk check (static, against the Hyprland 0.56.2, hyprbars v0.56.0 and Quickshell 0.3.2 sources; nothing was run)
| Risk | Result |
|---|---|
| hyprbars button order with left alignment | OK: first button added is leftmost, so close, minimise, maximise |
| Config keys, colour formats, rule and animation fields in `hyprland.lua` | OK, all found in `ConfigValues.cpp` and the Lua bindings. Fixed `misc.background_color` (alpha was 0) |
| Lua dispatcher strings (`hl.dsp.window.move/close/fullscreen`, `hl.dsp.focus`, `hl.dsp.exit`, `window = "address:0x.."` selector) | OK in source. Quickshell sends them as raw `dispatch <expr>`, which Lua mode expects |
| Minimise parks the window in `special:minimized` | OK: a move with `follow = false` is silent, the special workspace is never shown. Restore moves it to the focused monitor's workspace id |
| `renderTexture` with custom UVs for genie strips | OK, but it only paints inside damage: **fixed**, the plugin now damages the animated area every tick and on finish |
| Plugin pass element placement | OK: `RENDER_POST_WINDOWS` fires before the pass is flushed, so the genie draws under the bar and dock |
| QML property and enum names for Quickshell services, layer shell, window | Checked against the installed qmltypes. **Fixed** three real bugs: `opacity` on a `PanelWindow` (not a property), `results.count` in the launcher, a fragile `parent.parent` in the battery glyph |
| Battery `percentage` range | OK: energy / capacity, a 0 to 1 fraction |
| Session start | Now uses `start-hyprland --path ... --` (the wrapper Hyprland asks for) |
| Dock icons | **Changed on request**: all dock and Launchpad icons now come from the recoloured MacTahoe icon theme (off-white, ink, red accent) with no tile behind them. The stroke glyphs remain for bar and popover chrome |
| Launch grow-from-icon animation | **Built** in `parallax-fx`: a new window with a known dock icon is hidden via its layout alpha while a reverse genie plays, then revealed. Compiles; runtime unverified |
| Mission Control | **Rebuilt per the design**: miniatures of every desktop's windows in the strip, desktop click stays in the overview, centred last row. Windows of other desktops are not thumbnailed (as in the design). Unverified at runtime |
| `hyprctl parallax ...`, genie drawing, shake cursor sizing, every QML popover | **Compile and lint clean only. Runtime behaviour is unverified** |

### Built after the pause (2026-10-27)
- Recoloured MacTahoe icon theme: `theme/icons/build.py` (copies MacTahoe's default variant itself rather than running its installer, then maps neutrals to the Praxis ramp and every saturated hue to the red ramp). Verified visually on a 10-icon sample. Installed by `install.sh`, used by the shell (`//@ pragma IconTheme Parallax`) and GTK.
- Mission Control rewrite, launch animation, "Recent Items" row in the logo menu, edge and corner window resizing (`resize_on_border`), optional Plymouth boot splash scripts, NOTICE rewritten for the Hyprland stack.
- Still intentionally static, as in the design: Control Center "Mirror" tile.
- Still unverified at runtime: everything listed above. The first real login is the test.

### Verification status (2026-10-27, evening)
Verified by running it: the whole QML shell loads in Quickshell (private Xvfb, private D-Bus, scratch runtime dir, fake home) with **no errors or warnings**, and `tools/qml-smoke.sh` drives 17 UI steps (all popovers, Control Center pages, Spotlight, Launchpad, Mission Control, to-do add/toggle/remove/clear, DND and Focus, a real notification over D-Bus) with no errors. Icons resolve from the recoloured Parallax theme. Install, config-name resolution and uninstall were checked in a fake home.
Bugs this found and fixed: `Theme.onAccent` was parsed as a signal handler (shell would not load), array-literal rows with a stray `;`, image paths outside the shell folder (blank logo and wallpaper), the plugin rejecting Quickshell's bare-hex window addresses, dock zoom collapsing outside the pill, Escape not closing Spotlight/Launchpad, global Ctrl keybinds stealing app shortcuts, and a global `LD_LIBRARY_PATH` that would have leaked private Qt into every launched app (now RPATH).
NOT verified (needs a real login): Hyprland running this config, hyprbars buttons, the genie, launch animation, shake-to-find and minimise/restore in the plugin, screen mirroring, hyprlock, and the PanelWindow layer-shell behaviour (stacking of bar, dock, Mission Control; input masks).

### 1.0 released (2026-10-27)

After the user's first full session on the rebuilt shell: display scale 1.25 to match GNOME; GNOME Settings failed to start
because it requires GNOME in `XDG_CURRENT_DESKTOP`, fixed for every app by `Hyprland:GNOME`; Hyprland runs no XDG autostart,
so `bin/parallax-autostart` starts a polkit agent, gnome-keyring and the autostart entries; `hypr/hyprland-portals.conf`
gives snaps and Flatpaks the GTK portal; the dock, Launchpad and Spotlight use the recoloured MacTahoe icons again.
Still open: screen sharing (needs xdg-desktop-portal-hyprland), hyprland-guiutils, XWayland apps are blurry at 1.25.
