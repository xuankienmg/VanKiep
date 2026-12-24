"""Vẽ biểu tượng Tạp khí trên vòng Bát Quái (nét phát sáng như sym_the/kiem/loi/dan, màu bạc xỉn vì ô này không bao giờ trúng).
Chạy từ thư mục gốc: python tools/make_tap_sym.py [file ra]   — cần numpy + pillow."""
import math
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SIZE, SS = 512, 3
CORE, EDGE, GLOW = (214, 221, 234), (124, 139, 168), (84, 100, 134)


def trace(x, y, deg, segs, step=1.0):
    """Đi theo độ cong: segs = [(dài, cong đầu, cong cuối)], độ cong > 0 rẽ lên trên."""
    a, pts = math.radians(deg), [(x, y)]
    for length, k0, k1 in segs:
        n = max(2, int(length / step))
        for i in range(n):
            a += (k0 + (k1 - k0) * i / n) * length / n
            x += math.cos(a) * length / n
            y -= math.sin(a) * length / n
            pts.append((x, y))
    return pts


def curl(r0, r1, turns, up=1):
    """Vòng xoắn thu từ bán kính r0 về r1."""
    return (4 * math.pi * turns / (1 / r0 + 1 / r1), up / r0, up / r1)


def gio():
    """Ba dải khí đục cuộn đầu, giữ ý ba nét sóng của ký hiệu ≋ cũ."""
    return [
        (trace(118, 196, 30, [(70, -.012, -.004), (62, .003, .008), curl(62, 15, 1.4)]), 20, 1),
        (trace(66, 300, 30, [(110, -.0105, -.003), (120, .001, .005), curl(82, 18, 1.45)]), 23, 1),
        (trace(78, 352, 26, [(90, -.0095, -.003), (62, .002, .003), curl(60, 15, 1.4, -1)]), 20, 1),
        (trace(96, 262, 28, [(60, -.0125, -.004), (62, .003, .008)]), 14, 0),
        (trace(92, 408, 24, [(44, -.012, -.004), (44, .003, .012)]), 13, 0),
    ]


def render(strokes):
    n = SIZE * SS
    m = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(m)
    for pts, w, knob in strokes:
        for i, (x, y) in enumerate(pts):
            u = i / (len(pts) - 1)
            k = min(1.0, u / 0.45) ** 0.8  # đuôi nhọn
            k *= 1 - 0.45 * max(0.0, (u - 0.6) / 0.4) if knob else min(1.0, (1 - u) / 0.45) ** 0.8
            r = max(0.8, w * k / 2) * SS
            d.ellipse((x * SS - r, y * SS - r, x * SS + r, y * SS + r), fill=255)
        if knob:  # đầu xoắn tròn
            (x, y), r = pts[-1], w * 0.42 * SS
            d.ellipse((x * SS - r, y * SS - r, x * SS + r, y * SS + r), fill=255)
    x0, y0, x1, y1 = m.getbbox()  # căn giữa, chừa lề cho quầng
    side = int(max(x1 - x0, y1 - y0) * 1.1)
    sq = Image.new("L", (side, side), 0)
    sq.paste(m.crop((x0, y0, x1, y1)), ((side - x1 + x0) // 2, (side - y1 + y0) // 2))
    sq = sq.resize((SIZE, SIZE), Image.LANCZOS)
    blur = lambda im, r: np.asarray(im.filter(ImageFilter.GaussianBlur(r)), float) / 255
    line, inner, near, wide = blur(sq, 0.6), blur(sq, 3.5), blur(sq, 6), blur(sq, 17)
    core = np.clip((inner - 0.5) / 0.32, 0, 1)[..., None]  # lõi sáng, mép xám xanh
    rgb = np.array(EDGE) * (1 - core) + np.array(CORE) * core
    halo = np.clip(near * 0.75 + wide * 0.55, 0, 0.8)
    a = line + halo * (1 - line)
    rgb = (rgb * line[..., None] + np.array(GLOW) * (halo * (1 - line))[..., None]) / np.maximum(a, 1e-4)[..., None]
    a[a < 0.02] = 0
    return Image.fromarray(np.dstack([rgb, a * 255]).clip(0, 255).astype("uint8"), "RGBA")


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "godot/assets/board/bat_quai/sym_tap.png"
    render(gio()).save(out)
