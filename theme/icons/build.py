#!/usr/bin/env python3
"""Generate the Parallax icon theme: MacTahoe, recoloured to off-white, ink neutrals and the single red accent.

  python3 theme/icons/build.py [--src DIR] [--out DIR]

  --src  a MacTahoe-icon-theme checkout   (default: ~/Documents/MacTahoe-icon-theme, else cloned into ~/.cache/parallax)
  --out  where the theme folder 'Parallax' goes   (default: theme/icons/out)

MacTahoe is GPL-3.0 (vinceliuice); the generated theme is a derivative and stays GPL-3.0.
This reproduces the copy steps of the project's install.sh (default variant) instead of running it, then recolours every SVG:
  - neutrals (greys, whites, blacks) are mapped onto the Praxis ramp by luminance (ink ... mute ... off-white)
  - every saturated hue becomes the red family: shadow red, the accent #C1121F, the accent-text red, and off-white highlights
Alpha, gradients and geometry are untouched, so shapes keep their MacTahoe depth.
"""
import argparse, colorsys, os, re, shutil, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
NEUTRAL = [(0.00, '#050506'), (0.12, '#0B0B0C'), (0.22, '#19191B'), (0.38, '#3A3A3D'), (0.55, '#8D8D92'),
           (0.72, '#B9B9BB'), (0.90, '#ECECE9'), (1.00, '#F4F1EE')]
RED = [(0.00, '#2A0508'), (0.25, '#6E0A12'), (0.45, '#C1121F'), (0.65, '#EF4A4A'), (0.85, '#F7A3A0'), (1.00, '#F4F1EE')]


def hex2rgb(h):
    h = h.lstrip('#')
    if len(h) == 3: h = ''.join(c * 2 for c in h)
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
def rgb2hex(c): return '#%02X%02X%02X' % tuple(max(0, min(255, round(v))) for v in c)
def ramp(stops, t):
    for (t0, c0), (t1, c1) in zip(stops, stops[1:]):
        if t <= t1:
            k = (t - t0) / (t1 - t0) if t1 > t0 else 0
            return rgb2hex(tuple(a + (b - a) * k for a, b in zip(hex2rgb(c0), hex2rgb(c1))))
    return stops[-1][1]


def remap(r, g, b):
    lum = (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255
    _, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    if s < 0.14 or v < 0.07:                      # grey, white, black
        return ramp(NEUTRAL, lum)
    # saturated: lightness picks the shade of red; highly saturated mid tones land on the accent itself
    return ramp(RED, min(1.0, lum * 1.15))


HEX = re.compile(r'#([0-9a-fA-F]{8}|[0-9a-fA-F]{6}|[0-9a-fA-F]{3})(?![0-9a-zA-Z])')
RGBF = re.compile(r'rgb\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*\)')
NAMED = {'white': (255, 255, 255), 'black': (0, 0, 0)}
NAMED_RE = re.compile(r'(?<=[:="\s])(white|black)(?=["\s;)])')


def recolour(text):
    def hx(m):
        v = m.group(1)
        if len(v) == 8:                           # keep an alpha suffix
            return remap(*hex2rgb(v[:6])) + v[6:]
        return remap(*hex2rgb(v))
    text = HEX.sub(hx, text)
    text = RGBF.sub(lambda m: remap(int(m.group(1)), int(m.group(2)), int(m.group(3))), text)
    return NAMED_RE.sub(lambda m: remap(*NAMED[m.group(1)]), text)


def overlay(srcdir, dstdir):
    # like `cp -r`: links replace whatever is already there
    for root, dirs, files in os.walk(srcdir):
        rel = os.path.relpath(root, srcdir)
        os.makedirs(os.path.join(dstdir, rel), exist_ok=True)
        for f in files + [d for d in dirs if os.path.islink(os.path.join(root, d))]:
            sp, dp = os.path.join(root, f), os.path.normpath(os.path.join(dstdir, rel, f))
            if os.path.lexists(dp): os.remove(dp)
            if os.path.islink(sp): os.symlink(os.readlink(sp), dp)
            else: shutil.copy2(sp, dp)


def find_src(arg):
    for c in [arg, os.path.expanduser('~/Documents/MacTahoe-icon-theme'), os.path.expanduser('~/.cache/parallax/MacTahoe-icon-theme')]:
        if c and os.path.isdir(os.path.join(c, 'src')):
            return c
    dest = os.path.expanduser('~/.cache/parallax/MacTahoe-icon-theme')
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    subprocess.run(['git', 'clone', '-q', '--depth', '1', 'https://github.com/vinceliuice/MacTahoe-icon-theme.git', dest], check=True)
    return dest


def main():
    ap = argparse.ArgumentParser(); ap.add_argument('--src'); ap.add_argument('--out', default=os.path.join(HERE, 'out')); ap.add_argument('--raw', action='store_true', help='skip recolouring (for comparison)')
    a = ap.parse_args()
    src = find_src(a.src)
    dest = os.path.join(a.out, 'Parallax')
    shutil.rmtree(dest, ignore_errors=True); os.makedirs(dest)
    for f in ('COPYING', 'AUTHORS'):
        shutil.copy(os.path.join(src, f), dest)
    idx = open(os.path.join(src, 'src', 'index.theme')).read()
    idx = idx.replace('Name=MacTahoe', 'Name=Parallax').replace('Comment=MacOSX Tahoe style icon theme for linux.', 'Comment=MacTahoe recoloured to off-white and the Parallax red accent.')
    idx = re.sub(r'^Inherits=.*$', 'Inherits=Yaru,Adwaita,hicolor', idx, flags=re.M)
    open(os.path.join(dest, 'index.theme'), 'w').write(idx)
    S = os.path.join(src, 'src')
    for d in ('actions', 'animations', 'apps', 'categories', 'devices', 'emotes', 'emblems', 'mimes', 'places', 'preferences'):
        shutil.copytree(os.path.join(S, d), os.path.join(dest, d), symlinks=True)
    os.makedirs(os.path.join(dest, 'status'))
    for d in ('16', '22', '24', '32', 'symbolic'):
        shutil.copytree(os.path.join(S, 'status', d), os.path.join(dest, 'status', d), symlinks=True)
    for d in ('actions', 'apps', 'categories', 'devices', 'emotes', 'emblems', 'mimes', 'places', 'status', 'preferences'):
        overlay(os.path.join(src, 'links', d), os.path.join(dest, d))
    for tr in ('user-trash-dark.svg', 'user-trash-full-dark.svg'):
        p = os.path.join(dest, 'places', 'scalable', tr)
        if os.path.lexists(p): os.remove(p)
    n = 0
    for root, _, files in ([] if a.raw else os.walk(dest)):
        for f in files:
            if not f.endswith('.svg'): continue
            p = os.path.join(root, f)
            if os.path.islink(p): continue
            t = open(p, encoding='utf-8', errors='ignore').read()
            u = recolour(t)
            if u != t:
                open(p, 'w', encoding='utf-8').write(u); n += 1
    print(f'recoloured {n} icons -> {dest}')


if __name__ == '__main__':
    sys.exit(main())
