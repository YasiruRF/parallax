#!/usr/bin/env python3
"""Pre-render the preview's CSS box-shadows as 9-patch PNGs for shell/Shadow.qml (a BorderImage: no runtime blur).
  window: 0 24px 60px rgba(0,0,0,.55)   small: 0 8px 24px rgba(0,0,0,.45)"""
import math, os, struct, zlib
here = os.path.dirname(os.path.abspath(__file__))

def png(path, w, h, alpha):
    raw = b"".join(b"\x00" + bytes(v for a in alpha[y * w:(y + 1) * w] for v in (0, 0, 0, a)) for y in range(h))
    ch = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
    open(path, "wb").write(b"\x89PNG\r\n\x1a\n" + ch(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) + ch(b"IDAT", zlib.compress(raw, 9)) + ch(b"IEND", b""))

def shadow(name, dy, blur, a, R):
    s = blur / 2.0                      # CSS blur radius = 2 sigma
    pad = int(math.ceil(s * 3))
    inner = 2 * R + 2
    w = inner + 2 * pad
    h = inner + 2 * pad + 2 * abs(dy)
    # rounded rect mask, offset by dy
    m = [0.0] * (w * h)
    for y in range(h):
        for x in range(w):
            px, py = x - pad + 0.5, y - pad - abs(dy) - dy + 0.5
            qx = max(R - px, 0, px - (inner - R)); qy = max(R - py, 0, py - (inner - R))
            d = math.hypot(qx, qy) - R if (qx > 0 and qy > 0) else max(-px, px - inner, -py, py - inner)
            m[y * w + x] = min(1.0, max(0.0, 0.5 - d))
    k = [math.exp(-(i * i) / (2 * s * s)) for i in range(-pad, pad + 1)]; t = sum(k); k = [v / t for v in k]
    def conv(src, horiz):
        out = [0.0] * (w * h)
        for y in range(h):
            for x in range(w):
                acc = 0.0
                for i, kv in enumerate(k):
                    o = i - pad
                    xx, yy = (x + o, y) if horiz else (x, y + o)
                    if 0 <= xx < w and 0 <= yy < h: acc += src[yy * w + xx] * kv
                out[y * w + x] = acc
        return out
    b = conv(conv(m, True), False)
    # CSS draws an outer shadow only outside the element: cut the element's own rounded rect out (it sits dy above the shadow)
    for y in range(h):
        for x in range(w):
            px, py = x - pad + 0.5, y - pad - dy + 0.5
            qx = max(R - px, 0, px - (inner - R)); qy = max(R - py, 0, py - (inner - R))
            d = math.hypot(qx, qy) - R if (qx > 0 and qy > 0) else max(-px, px - inner, -py, py - inner)
            b[y * w + x] *= min(1.0, max(0.0, 0.5 + d))
    png(os.path.join(here, "../shell/img/shadow-%s-%d.png" % (name, R)), w, h, [int(round(min(1, v) * a * 255)) for v in b])

os.makedirs(os.path.join(here, "../shell/img"), exist_ok=True)
# element at (pad, pad + dy) in the image; Shadow.qml mirrors these numbers
for r in (14, 16, 18): shadow("window", 24, 60, 0.55, r)
for r in (10, 11, 14, 18, 22): shadow("small", 8, 24, 0.45, r)
