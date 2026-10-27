# Overnight report

Written while you slept. Honest status first, then what to do this morning.
Live notes: [overnight-log.md](overnight-log.md). Measured numbers: [performance.md](performance.md).

## The short version

- The **browser preview** has everything you asked for and is verified: wallpaper from your vector logo, "Made by Praxis" in the
  logo menu, the shake-to-find pointer, and a measured performance pass (page 634 KB to 198 KB, idle style recalcs 189 to 0).
- The **real Plasma desktop** is built and runs in a **sandboxed Plasma session** on this machine (its own home folder, nothing
  touching your login). Palette, Qt and GTK styles, window decoration with traffic lights, top bar, dock with hover zoom, lock screen,
  boot splash and the native genie all render. Screenshots are below.
- It is packaged as a **`.deb`** that changes nothing for any user until you run `parallax-apply`. GNOME is untouched.
- **Not done:** the macOS icon set, the three-pill top bar (a single bar instead), the custom widgets (Control Center, to-do,
  logo menu), and a real unlock test. Reasons are under "Not done".
- **Nothing has been run on your real session.** Everything was tested in the sandbox with software OpenGL.

## Do this first (about 5 minutes)

```
cd parallax                      # the repo checkout
sudo ./scripts/morning.sh        # installs the package, removes old niri leftovers, resets Bluetooth
parallax-apply                   # as YOUR user (not root): switches your Plasma profile, backing up what it changes
```
Log out, pick **Plasma (X11)** at the login screen, log in. Then, in this order:

1. **Lock and unlock once** (Super+L, then your password). If unlock ever refuses: Ctrl+Alt+F3, log in, run
   `loginctl unlock-session`, then Ctrl+Alt+F1 to come back.
2. Minimise a window: you should see the genie (KWin's Magic Lamp).
3. Move the pointer along the dock: icons should zoom.
4. Click the logo at the top left: the launcher opens.

To go back: `parallax-restore`, or choose the **Ubuntu** session at login. `sudo ./scripts/morning.sh --plymouth` also registers the boot
splash; it is **untested** (needs a reboot), so leave it for later.

## What is built, and how sure I am

| Piece | Status | Evidence |
|---|---|---|
| Colour scheme and Qt style (Kvantum, recoloured KvMojave): red selection, sliders, radios on Ink | works, verified | [real-window](screens/real-window.jpg) |
| Window decoration: rounded titlebar, red/yellow/green buttons on the left (glyphs on hover), centred title | works, verified | [real-window](screens/real-window.jpg) |
| Top bar: logo launcher, clock, desktops, tray (one slim panel) | works, verified | [real-desktop](screens/real-desktop.jpg), [real-launcher](screens/real-launcher.jpg) |
| Dock (Latte): hover zoom with falloff, launchers filtered to installed apps | works, verified with a real pointer | [real-dock](screens/real-dock.jpg) |
| GTK theme (recoloured MacTahoe), buttons on the left | works, verified on GNOME Calculator | [real-gtk](screens/real-gtk.jpg) |
| Native genie (KWin Magic Lamp) | works, verified | [real-genie](screens/real-genie.jpg) |
| Lock screen: Barlow Condensed time, Geist Mono date, password field with red focus | renders, verified; **unlock not tested** | [real-lockscreen](screens/real-lockscreen.jpg) |
| Session splash (QML) | renders, verified | [real-splash](screens/real-splash.jpg) |
| Plymouth boot theme (before login) | files built, **untested** | needs reboot and root |
| `.deb` (496 KB, root-owned, nothing under /etc) | builds; `apt` simulation passes (1 new package) | `dist/parallax-desktop_0.1.0_all.deb` |
| Install, apply, uninstall, restore | clean-room round trip passes: a fresh home folder is byte-for-byte unchanged | `tools/roundtrip-test.sh` |
| Browser preview and its scripted tests | verified | [performance.md](performance.md) |

## Things I got wrong, changed my mind about, or that were blocked

- **PAM.** I first called the missing `/etc/pam.d/kde` critical. That was wrong: on this Ubuntu `/etc/pam.d/other` falls back to
  `common-auth`, so Plasma's lock screen should authenticate normally. I could not run a real unlock without root, which is why
  lock-and-unlock is step 1 above.
- **The top bar is one bar, not three pills.** Plasma 5.24 cannot float panels. My custom pill frame stitched with stair-step
  edges, so I used Plasma's own panel frame and one slim bar. The preview still shows the pill design.
- **Rounded windows are approximate.** KWin 5.24 cannot clip app content to a rounded rectangle, so the decoration rounds the
  titlebar corners and uses a 14 px bottom strip; the sides are a 1 px hairline.
- **Genie on the real desktop is KWin's Magic Lamp**, not my strip-sliced version. Similar, not identical. The sandbox needed
  `KWIN_EFFECTS_FORCE_ANIMATIONS=1` because software OpenGL disables animations; your Intel GPU should not.
- **Plasma cannot read WebP here** (no Qt WebP plugin), so the desktop uses a 38 KB PNG wallpaper; the preview uses WebP.
- **The icon set was blocked.** I cloned `MacTahoe-icon-theme` from GitHub and tried to run its installer; the safety check
  refused to run downloaded code I had not reviewed, and I did not work around it. See "Not done".
- **A cleanup `rm -rf` was blocked** (it used a variable path); I removed the need for it instead of forcing it.
- **Old niri leftovers** the purge did not remove: `/etc/pam.d/swaylock` and Bluetooth `Experimental = true`. `morning.sh`
  removes the first only if it is exactly what the old package wrote, and resets the second.
- Earlier tonight, before the sandbox existed, `install.sh` put the fonts and the colour scheme under `~/.local/share` of your real
  account. They are passive (nothing selects them) and `./uninstall.sh` removes them.

## Not done, and why

| Item | Why | What it takes |
|---|---|---|
| macOS icon theme | running MacTahoe's downloaded installer was blocked | you review `github.com/vinceliuice/MacTahoe-icon-theme` and run `./install.sh -t red` yourself, or tell me to copy its files by hand |
| Three floating pills at the top | no floating panels in Plasma 5.24 | decide: three Latte docks (heavier) or accept one bar |
| Control Center, to-do pill, logo menu with stats and power row, notification panel with calendar | no Plasma equivalents; they need QML plasmoids | a few hours each; Plasma's own network, volume, battery, calendar and notification popups cover the basics meanwhile |
| Real unlock test | needs your password on the real session | morning step 1 |
| Shake-to-find on the real desktop | KWin 5.24 has no Shake Cursor effect | preview only until Plasma is newer |
| Dock background alignment | the icons sit slightly above the background strip | tune Latte's margin and panel size once, in its UI |

## Decisions I made for you (change any)

1. Real Plasma theme first; Plasma tested in a sandbox, not on your login.
2. GTK apps recolour MacTahoe; dark only, one red accent; Geist for UI; Barlow Condensed only for the lock-screen time and big headings.
3. Window buttons on the left in red/yellow/green: close, minimise, maximise.
4. Latte autostarts in Plasma sessions only (`OnlyShowIn=KDE`), so GNOME never starts it.
5. `parallax-apply` backs up every config file it touches; `parallax-restore` and `uninstall.sh` put them back.

## UI questions I still have (I could not ask while you slept; my default in brackets)

1. Should the logo button open a custom menu (stats, power buttons) or Plasma's launcher? [launcher now, custom menu later]
2. Build the to-do as a real Plasma widget (QML)? [yes]
3. Dock auto-hide? [no]
4. Window title centred like macOS, or left? [centred, as built]
5. Window shadows? KWin draws them for most themes; mine has none yet. [soft]
6. Do you want the icons accent-tinted red or neutral? [neutral with red only for selection]
7. Is one top bar acceptable, or is the three-pill look worth heavier machinery? [one bar]
8. Anything in the preview you want changed before more is ported?

## Where everything is

- `theme/`: `plasma/`, `kvantum/`, `aurorae/`, `gtk/`, `look-and-feel/`, `latte/`, `layout/`, `plymouth/`, `colors/`, `fonts/`
- `packaging/build-deb.sh`, `scripts/morning.sh`, `install.sh`, `uninstall.sh`
- `tools/`: `perf.py`, `nested-plasma.sh`, `xinput.py`, `roundtrip-test.sh`, `log.sh`
- `preview/` the browser mock; `docs/` this report, the plan, the log, screenshots
