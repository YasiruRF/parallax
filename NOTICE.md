# Third-party components

parallax configures and themes existing software. Each component keeps its own license; verify the upstream
`LICENSE` before redistributing.

| Component | Upstream | License (verify upstream) | How it is used |
|---|---|---|---|
| KDE Plasma, KWin (Magic Lamp, Present Windows, Desktop Grid, Slide) | https://kde.org | GPL-2.0-or-later and others | the desktop itself |
| Latte Dock | https://github.com/KDE/latte-dock | GPL-2.0-or-later | the dock; layout generated from Latte's default |
| Kvantum | https://github.com/tsujan/Kvantum | GPL-3.0-or-later | Qt widget style |
| KvMojave (Kvantum theme) | Tsu Jan, shipped with Kvantum | GPL-3.0 | recoloured into the Parallax Kvantum theme |
| Breeze look-and-feel (lock screen, components) | KDE Visual Design Group | LGPL-2.0-or-later / GPL-2.0-or-later | lock screen logic copied, clock restyled |
| MacTahoe GTK theme | https://github.com/vinceliuice/MacTahoe-gtk-theme | GPL-3.0 | generated and recoloured into the Parallax GTK theme |
| Geist, Geist Mono | https://github.com/vercel/geist-font | OFL-1.1 | UI fonts (full and Latin-subset WOFF2) |
| Barlow Condensed | https://github.com/jpt/barlow | OFL-1.1 | lock-screen time and large headings |

Theme files derived from KvMojave, MacTahoe or Breeze are covered by those components' licenses (GPL-3.0 or compatible).
The Praxis colour palette is taken from the Praxis design guide in `docs/praxis-design/`; the Praxis logo is used with permission
of its owner in the logo menu footer of the preview.

## Icons
`theme/icons/build.py` generates the Parallax icon theme from vinceliuice's MacTahoe-icon-theme (GPL-3.0) by recolouring it to the Parallax palette.
The generated theme is a derivative and stays GPL-3.0. The icons are not committed; they are built at install time. No Apple artwork is used.
