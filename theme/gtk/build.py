#!/usr/bin/env python3
"""Generate the Parallax GTK theme by building MacTahoe (dark, solid, red accent) and recolouring it onto the palette.

  python3 theme/gtk/build.py [--src DIR] [--out DIR]

  --src  a MacTahoe-gtk-theme checkout   (default: ~/Documents/MacTahoe-gtk-theme, else cloned into the cache)
  --out  where the theme folder 'Parallax' goes   (default: theme/gtk/out)

MacTahoe is GPL-3.0 (vinceliuice); the generated theme is a derivative and stays GPL-3.0. Needs sassc.
Mapping: neutral greys -> Praxis neutrals by luminance; reds, oranges-as-accent and blues -> the single red accent;
window-control icons (traffic lights) are left untouched.
"""
import argparse, colorsys, os, re, shutil, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
STOPS = [(0x00, '#050506'), (0x1e, '#0B0B0C'), (0x26, '#111113'), (0x31, '#19191B'), (0x46, '#222226'), (0x5f, '#3A3A3D'),
         (0x8c, '#8D8D92'), (0xaf, '#A9A9AC'), (0xdc, '#ECECE9'), (0xff, '#F4F1EE')]
ACCENT_H = 355 / 360
KEEP = re.compile(r'(close|minimi[sz]e|maximi[sz]e|restore|titlebutton|window-)', re.I)   # window controls keep their own colours


def hex2rgb(h): h = h.lstrip('#'); return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
def rgb2hex(c): return '#%02X%02X%02X' % tuple(max(0, min(255, round(v))) for v in c)
def lerp(a, b, t): return tuple(x + (y - x) * t for x, y in zip(a, b))


def neutral(lum):
    for (l0, c0), (l1, c1) in zip(STOPS, STOPS[1:]):
        if lum <= l1:
            return rgb2hex(lerp(hex2rgb(c0), hex2rgb(c1), (lum - l0) / (l1 - l0) if l1 > l0 else 0))
    return STOPS[-1][1]


def remap(h):
    r, g, b = hex2rgb(h)
    hh, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    if s < 0.12:
        return neutral(0.2126 * r + 0.7152 * g + 0.0722 * b)
    deg = hh * 360
    if deg < 20 or deg > 335:                                   # the theme's red accent and its tints/shades
        nr, ng, nb = colorsys.hsv_to_rgb(ACCENT_H, min(1, s * 1.5), v * 0.82)
        return rgb2hex((nr * 255, ng * 255, nb * 255))
    if 190 < deg < 260:                                         # blue (links, focus): the accent text colour
        return '#EF4A4A'
    return h                                                    # orange/green/yellow: semantic (warnings), keep


HEX = re.compile(r'#[0-9a-fA-F]{6}\b')
recolour = lambda text: HEX.sub(lambda m: remap(m.group(0)), text)


def main():
    ap = argparse.ArgumentParser(); ap.add_argument('--src'); ap.add_argument('--out', default=os.path.join(HERE, 'out'))
    a = ap.parse_args()
    src = a.src or os.path.expanduser('~/Documents/MacTahoe-gtk-theme')
    tmp = tempfile.mkdtemp(prefix='parallax-gtk-')
    if not os.path.isdir(src):
        src = os.path.join(tmp, 'src'); subprocess.run(['git', 'clone', '--depth', '1', 'https://github.com/vinceliuice/MacTahoe-gtk-theme', src], check=True)
    work = os.path.join(tmp, 'work'); shutil.copytree(src, work)            # never build inside the user's checkout
    built = os.path.join(tmp, 'built')
    fake_home = os.path.join(tmp, 'home'); os.makedirs(fake_home)           # MacTahoe's script drops helper files into $HOME; keep them out of the real one
    subprocess.run(['./install.sh', '-d', built, '-n', 'Parallax', '-o', 'solid', '-c', 'dark', '-t', 'red'], cwd=work, check=True, capture_output=True,
                   env=dict(os.environ, HOME=fake_home, XDG_DATA_HOME=os.path.join(fake_home, '.local/share'), XDG_CONFIG_HOME=os.path.join(fake_home, '.config')))
    folder = os.path.join(built, 'Parallax-Dark-solid-red')                  # the standard (laptop-size) variant
    n = 0
    for root, _, files in os.walk(folder):
        rel = os.path.relpath(root, folder)
        if rel.split(os.sep)[0] not in ('gtk-2.0', 'gtk-3.0', 'gtk-4.0', 'index.theme') and not rel == '.':
            continue
        for f in files:
            p = os.path.join(root, f)
            is_text = f.endswith(('.css', '.rc', '.theme')) or f == 'gtkrc'
            is_svg = f.endswith('.svg') and not KEEP.search(f) and 'windows-assets' not in root
            if is_text or is_svg:
                t = open(p, encoding='utf-8', errors='ignore').read(); new = recolour(t)
                if new != t: open(p, 'w', encoding='utf-8').write(new); n += 1
    for drop in ('cinnamon', 'gnome-shell', 'metacity-1', 'plank', 'unity', 'xfwm4'):   # other desktops' pieces are not needed
        shutil.rmtree(os.path.join(folder, drop), ignore_errors=True)
    idx = os.path.join(folder, 'index.theme')
    if os.path.exists(idx):
        t = open(idx).read(); t = re.sub(r'^Name=.*$', 'Name=Parallax', t, flags=re.M); open(idx, 'w').write(t)
    dest = os.path.join(a.out, 'Parallax')
    shutil.rmtree(dest, ignore_errors=True); os.makedirs(a.out, exist_ok=True); shutil.copytree(folder, dest)
    shutil.rmtree(tmp, ignore_errors=True)
    print(f'wrote {dest} ({n} files recoloured, {sum(len(f) for _, _, f in os.walk(dest))} files)')


if __name__ == '__main__':
    main()
