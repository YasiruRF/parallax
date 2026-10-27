#!/usr/bin/env python3
"""Split assets/splash/parallax-splash.html into the layers shell/Splash.qml animates separately:
hook, stem, the two hook streaks, the mark silhouette (sheen mask), and the 8 wordmark letters. Plus the grain tile."""
import os, re, random, struct, zlib
here = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(here, "../assets/splash/parallax-splash.html")).read()
out = os.path.join(here, "../shell/img/splash"); os.makedirs(out, exist_ok=True)
defs = re.search(r"<defs>(.*?)</defs>", src, re.S).group(1)
defs = re.sub(r"<clipPath id=\"markClip\">.*?</clipPath>", "", defs, flags=re.S)
defs = re.sub(r"<linearGradient id=\"sheenG\".*?</linearGradient>", "", defs, flags=re.S)
hook = re.search(r'<g class="hook">(.*?)</g>', src, re.S).group(1)
stem = re.search(r'<g class="stem">(.*?)</g>', src, re.S).group(1)
streaks = re.findall(r'<rect class="streak"[^>]*/>', hook)
hook_body = re.sub(r'<rect class="streak"[^>]*/>', "", hook)
clip = re.search(r'<clipPath id="markClip">(.*?)</clipPath>', src, re.S).group(1)
def svg(name, vb, body, d=defs):
    open(os.path.join(out, name + ".svg"), "w").write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="%s"><defs>%s</defs>%s</svg>' % (vb, d, body))
VB = "726 344 220 152"
svg("hook", VB, hook_body); svg("stem", VB, stem)
for i, r in enumerate(streaks): svg("streak%d" % i, VB, r.replace(' class="streak"', ""))
svg("mask", VB, clip.replace("<path ", '<path fill="#fff" '), "")
word = re.search(r'<svg viewBox="608 538 461 30" aria-hidden="true">(.*?)</svg>', src, re.S).group(1)
wdefs = re.search(r"<defs>(.*?)</defs>", word, re.S).group(1)
g = re.search(r'<g clip-path="url\(#capClip\)"([^>]*)>', word).group(1)
for i, p in enumerate(re.findall(r'<path class="ltr"[^>]*/>', word)):
    p = re.sub(r' class="ltr" style="--i:\d+"', "", p)
    svg("l%d" % i, "608 538 461 30", '<g clip-path="url(#capClip)"%s>%s</g>' % (g, p), wdefs)
# grain: 160px fractal-ish noise, used at 7% opacity like the CSS feTurbulence tile
random.seed(7); W = 160
px = bytes(v for _ in range(W * W) for v in ((lambda n: (n, n, n, 255))(random.randint(104, 152))))
raw = b"".join(b"\x00" + px[y * W * 4:(y + 1) * W * 4] for y in range(W))
ch = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
open(os.path.join(out, "grain.png"), "wb").write(b"\x89PNG\r\n\x1a\n" + ch(b"IHDR", struct.pack(">IIBBBBB", W, W, 8, 6, 0, 0, 0)) + ch(b"IDAT", zlib.compress(raw, 9)) + ch(b"IEND", b""))
print(sorted(os.listdir(out)))
# the light sweep band (its own box, so it can slide across the mark)
sheen = re.search(r'<linearGradient id="sheenG".*?</linearGradient>', src, re.S).group(0)
svg("sheen", "567 330 185 180", '<path d="M720,330 L752,330 L599,510 L567,510 Z" fill="url(#sheenG)"/>', sheen)
