# Overnight report

Written while you slept. Honest status first, then what to do this morning. Live notes are in
[overnight-log.md](overnight-log.md); the measured numbers are in [performance.md](performance.md).

## The short version

- The **browser preview** has everything you asked for and is verified: new wallpaper from your vector logo, "Made by Praxis"
  in the logo menu, shake-to-find pointer, and a measured performance pass (page weight 634 KB to 198 KB, idle recalcs 189 to 0).
- The **real Plasma desktop theme** is built and runs in a sandboxed Plasma session on this machine, with screenshots below:
  palette, Qt widget style, panel frames, window decoration with traffic lights, lock screen, boot splash, and the native genie.
- It is packaged as a **`.deb`** that changes nothing for any user until you run one command. GNOME is untouched.
- **Not done:** the three-pill top bar, the Latte dock, the GTK theme, the macOS icon set, and custom widgets (Control Center,
  to-do, logo menu). Reasons and next steps are under "Not done".
- Nothing here has been run on your real session. Everything was tested in a throwaway Plasma session with its own home folder.

## Do this first (about 5 minutes)

```
cd ~/Documents/cosmoduck/cosmoduck-niri
sudo ./scripts/morning.sh          # installs the package, removes old niri leftovers, resets Bluetooth
parallax-apply                     # as YOUR user: switches your Plasma profile (backs up what it changes)
```
Then log out, pick **Plasma (X11)** at the login screen, and log in. **Before relying on it, lock and unlock once** (Super+L).
If unlock ever refuses: Ctrl+Alt+F3, log in, run `loginctl unlock-session`, then Ctrl+Alt+F1 to come back.
To go back: `parallax-restore`, or simply choose the **Ubuntu** session at login.

`sudo ./scripts/morning.sh --plymouth` also registers the boot splash. It is **untested** (needs a reboot), so leave it for later.

## What is built, and how sure I am

| Piece | Status | Evidence |
|---|---|---|
| Colour scheme (Praxis palette) | works, verified | [screens/real-window.jpg](screens/real-window.jpg) |
| Qt widget style (Kvantum, recoloured KvMojave; red selection, sliders, radios) | works, verified | same |
| Plasma panel/popup frames (rounded, generated) | works, verified (panel renders dark with hairline) | [screens/real-desktop.jpg](screens/real-desktop.jpg) |
| Window decoration (rounded titlebar, red/yellow/green buttons, glyphs on hover, centred title) | works, verified | [screens/real-window.jpg](screens/real-window.jpg) |
| Native genie (KWin Magic Lamp) | works, verified | [screens/real-genie.jpg](screens/real-genie.jpg) |
| Lock screen (Barlow Condensed time, Geist Mono date, red-focus password field) | renders, verified; **unlock not tested** (see below) | [screens/real-lockscreen.jpg](screens/real-lockscreen.jpg) |
| Boot splash for the Plasma session (QML) | renders, verified | [screens/real-splash.jpg](screens/real-splash.jpg) |
| Wallpaper (vector logo on Ink) | works, verified | [screens/real-desktop.jpg](screens/real-desktop.jpg) |
| Plymouth boot theme (before login) | files built, **untested** | needs a reboot and root |
| `.deb` package | builds, `apt` simulation passes (1 new package, nothing else) | `dist/parallax-desktop_0.1.0_all.deb` |
| `install.sh` / `uninstall.sh` / `parallax-apply` / `parallax-restore` | round trip tested in the sandbox home | log |
| Browser preview | verified, scripted tests pass | [performance.md](performance.md) |

## Things I got wrong or changed my mind about

- **PAM.** I first flagged the missing `/etc/pam.d/kde` as critical. That was wrong: on this Ubuntu, `/etc/pam.d/other` falls back
  to `common-auth`, so Plasma's lock screen should authenticate normally. I could not run a real unlock without root, which is
  why the lock-and-unlock check is first in the list above.
- **Genie in the real desktop is KWin's Magic Lamp, not my strip-sliced version.** The preview's genie is custom; Plasma ships its
  own and it is close but not identical. It needs OpenGL animations, which your Intel GPU supports (the sandbox's software GL needed a flag).
- **Rounded windows are approximate.** KWin 5.24 cannot clip an app's content to a rounded rectangle. The decoration rounds the
  titlebar corners and uses a 14 px bottom strip for the bottom corners; the sides are a 1 px hairline. True macOS-style rounding is not possible on this KWin.
- **WebP wallpapers do not work in Plasma here** (no Qt WebP plugin), so the desktop uses a 38 KB PNG while the preview uses WebP.
- **Leftovers from the old niri package** that purging did not remove: `/etc/pam.d/swaylock` and Bluetooth `Experimental = true`.
  `morning.sh` removes the first (only if it is exactly what the old package wrote) and resets the second.

## Not done, and why

| Item | Why | What it would take |
|---|---|---|
| Top bar as three floating pills | Plasma 5.24 has no floating panels; the preview's look needs either three Latte docks or a QML widget | decide the approach (see questions), then 1 to 2 hours |
| Latte dock with zoom | Latte layouts are large INI files; I did not want to hand-write one blind | configure once in Latte's UI, export the layout, commit it |
| GTK theme and macOS icons | not reached; `MacTahoe-gtk-theme` source is in `~/Documents`, the icon theme needs cloning | recolour via its sass, then install |
| Control Center, to-do pill, logo menu with stats, notification panel with calendar | no Plasma equivalents; they need QML plasmoids | a few hours each; Plasma's own Network, Volume, Battery, Calendar and Notifications popups can stand in meanwhile |
| Shake-to-find pointer | KWin 5.24 has no Shake Cursor effect | preview only until Plasma is newer |

## Decisions I made for you (change any of them)

1. Real Plasma theme first, preview polish alternating.
2. Tested in a nested session, not on your real login.
3. Dock/top-bar workarounds deferred rather than guessed.
4. GTK apps will recolour MacTahoe (not done yet).
5. Dark only, one red accent, Geist for UI, Barlow Condensed only for the lock-screen time and big headings.
6. Window buttons on the left in red/yellow/green; close/minimise/maximise only.

## UI questions I still have (I could not ask while you slept; my default in brackets)

1. Should the logo button open a custom menu (stats, power buttons) or Plasma's app launcher? [launcher first, custom menu later]
2. Do you want the to-do in the panel as a real widget? [yes, as a small QML plasmoid]
3. Should the dock auto-hide? [no]
4. Window title alignment: centred like macOS, or left? [centred]
5. Do you want window shadows? KWin draws them for most themes; mine currently has none. [yes, soft]
6. Notification position: top right, as in the preview? [yes]
7. Should apps open at the previous position or centred? [KWin default]
8. Anything in the preview you now want changed before I port it?

## Where everything is

- `theme/` generators: `plasma/`, `kvantum/`, `aurorae/`, `look-and-feel/`, `plymouth/`, `colors/`, `fonts/`
- `packaging/build-deb.sh`, `scripts/morning.sh`, `install.sh`, `uninstall.sh`
- `tools/`: `perf.py` (benchmark), `nested-plasma.sh` (sandbox session), `xinput.py` (inject input), `log.sh`
- `preview/`: the browser mock; `docs/`: this report, the plan, the log, screenshots
