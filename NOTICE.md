# Third-party components

parallax configures, builds and themes existing software. Each component keeps its own license; verify the upstream
`LICENSE` before redistributing.

| Component | Upstream | License (verify upstream) | How it is used |
|---|---|---|---|
| Hyprland and the hypr* libraries (hyprutils, hyprlang, hyprcursor, hyprgraphics, hyprwire, aquamarine, hyprland-protocols) | https://github.com/hyprwm | BSD-3-Clause | the compositor, built from source |
| hyprlock | https://github.com/hyprwm/hyprlock | BSD-3-Clause | lock screen |
| hyprbars (hyprland-plugins) | https://github.com/hyprwm/hyprland-plugins | BSD-3-Clause | window title bars with traffic lights |
| Quickshell | https://github.com/quickshell-mirror/quickshell | LGPL-3.0 | the shell UI runtime |
| Qt 6 | https://www.qt.io | LGPL-3.0 / GPL | installed per user with aqtinstall |
| wayland, wayland-protocols, libinput, libxkbcommon, libdisplay-info | freedesktop.org | MIT | newer builds than Ubuntu 24.04 ships |
| Lua 5.5, glslang, sdbus-c++ | lua.org, KhronosGroup, Kistler-Group | MIT, BSD-3 / Apache-2.0, LGPL-2.1 | build dependencies of Hyprland and hyprlock |
| MacTahoe GTK theme | https://github.com/vinceliuice/MacTahoe-gtk-theme | GPL-3.0 | generated and recoloured into the Parallax GTK theme |
| MacTahoe icon theme | https://github.com/vinceliuice/MacTahoe-icon-theme | GPL-3.0 | generated and recoloured into the Parallax icon theme |
| macOS cursor theme (apple_cursor) | https://github.com/ful1e5/apple_cursor | GPL-3.0 | the pointer; downloaded (pinned v2.0.1, sha256-checked) by install.sh, not committed |
| Geist, Geist Mono | https://github.com/vercel/geist-font | OFL-1.1 | UI fonts |
| Barlow Condensed | https://github.com/jpt/barlow | OFL-1.1 | lock-screen time and large headings |

Theme files derived from MacTahoe are covered by its license (GPL-3.0). The generated GTK and icon themes are built at install time
and are not committed. No Apple artwork is used.
The Praxis colour palette is taken from the Praxis design guide in `docs/praxis-design/`; the Praxis logo is used with permission
of its owner in the logo menu footer.
