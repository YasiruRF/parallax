# Overnight build log

Notes written as I work, newest last. Nothing here needs sudo; anything that does is queued in `scripts/morning.sh` (not run).

Rules for this run: no sudo, nothing written to the real `~/.config` or the GNOME session; Plasma is tested in a nested session with a throwaway HOME;
questions I could not ask are answered with my recommended default and listed in the final report.

| time | note |
|---|---|
| 04:06 | Run started. Suspend inhibitor taken (idle+sleep). Preview perf baseline recorded earlier; culprit found: per-frame custom property on dock icons (style 413 ms -> ~130 ms when written directly on the tooltip). |
| 04:07 | PLAN.md updated with the overnight plan, machine findings (no /etc/pam.d/kde, no Shake Cursor in 5.24) and defaults. perf.py and log.sh added. |
| 04:07 | Wallpaper rebuilt from the vector logo (assets/wallpapers/parallax-ink.webp, 11.8 KB, was 1.1 MB PNG baked with the old raster logo). Logo menu footer: MADE BY + Praxis logo/wordmark linking to praxiscompetitive.site. |
| 04:10 | Shake-to-find pointer added (preview/pointer.js): needs 3 reversals of 40 px in 500 ms and 650 px of travel, ignored while a button is held, switch in Control Center. Verified: no false triggers on sweeps/jitter/drag, peak 3.5x horizontal, settles in under 1.4 s. Native Plasma 5.24 has no Shake Cursor effect. |
| 04:22 | Performance pass done. Page weight 634 to 198 KB, idle recalcs 189 to 0, dock sweep 0 frames over 20 ms (was 26), no blur on always-visible chrome, fonts to WOFF2 subset (497 to 82 KB), genie 28 strips, MC without full-screen blur (worst frame 200 to 67 ms). Details in docs/performance.md. |
| 04:24 | Nested Plasma harness works (Xvfb + private dbus + throwaway HOME): full default Plasma 5.24 renders in 6 s and is screenshottable. Generators written for the Plasma desktop theme (theme/plasma/build.py) and Kvantum theme (recoloured KvMojave). install.sh / apply.sh / uninstall.sh rewritten with manifest and config backups. |
| 04:27 | Real theme running in the nested Plasma session: Kvantum (recoloured KvMojave) and the Praxis colour scheme apply to Qt apps (red selection/sliders/radios on Ink), generated Plasma panel frames work, wallpaper needed PNG because this Qt has no WebP plugin. apply.sh merges scheme values into kdeglobals (the name alone is not enough). |
| 04:31 | Window decoration (Aurorae SVG: 38 px titlebar, rounded corners, traffic lights, hairline) renders in nested KWin. Native Magic Lamp genie verified (needs KWIN_EFFECTS_FORCE_ANIMATIONS=1 only in this software-GL sandbox; real GPU supports it). Scripted effects use kwin4_effect_<name>Enabled keys, so squash had to be disabled that way. |
| 04:36 | CORRECTION: I had called the missing /etc/pam.d/kde critical. It is not: /etc/pam.d/other includes common-auth on this Ubuntu, so unknown services authenticate normally. Still to verify by hand: lock and unlock once. Leftover from the old niri package: /etc/pam.d/swaylock (to be removed in morning.sh). |
| 04:42 | Built parallax-desktop_0.1.0_all.deb (380 KB, root-owned, nothing in /etc, apt simulation: 1 new package). scripts/morning.sh written (install deb, remove old /etc/pam.d/swaylock, reset Bluetooth Experimental, optional Plymouth). Plymouth theme files built, untested. |
| 04:44 | Title text colour fixed (Aurorae reads ActiveTextColor/InactiveTextColor from its own rc, not the colour scheme). Draft OVERNIGHT-REPORT.md written with screenshots in docs/screens. |
| 04:49 | Panel work: my custom nine-patch panel frame stitched with stair-step edges, and its black fill came from Plasma rewriting the style block (fill must be inline). Switched to Plasma's own panel frame and one slim top bar (logo launcher, clock, desktops, tray); layout ships in the look-and-feel package and as parallax-layout. Launcher popup themed dark with the red mark. |
| 04:51 | Latte dock works in the nested session: layout generated from Latte's default (theme/latte/build.py), launchers filtered to installed apps at apply time, hover zoom with falloff verified by a real pointer move, KDE-only autostart so GNOME is unaffected. Cosmetic: icons sit slightly above the background strip. |
| 05:00 | GTK theme generated from MacTahoe and recoloured (theme/gtk/build.py), verified on GNOME Calculator in the nested session; shipped in the deb (496 KB). Clean-room round trip test: install --apply then uninstall leaves a fresh home byte-for-byte unchanged (found and fixed: fontconfig .uuid in the parent fonts folder, MacTahoe script writing helper files into HOME). |
