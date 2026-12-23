"""Vẽ hoa văn vòng Bát Quái (bàn chiêu mộ) thành tranh khắc nổi kim loại -> godot/assets/board/bat_quai/dial_*.png

    python tools/make_dial_art.py [thư mục xuất]

Bốn lớp cùng khổ, cùng tâm (ui/bat_quai_dial.gd xếp chồng và xoay từng lớp):
  dial_base  mặt trận đứng yên: đĩa sơn mài, trận đồ hai hình vuông + sao tám cánh, tám quẻ Hậu Thiên, khung bát giác
  dial_son   vành 24 sơn của la bàn, xoay chậm
  dial_loi   vành lôi văn + chuỗi hạt, xoay ngược
  dial_taiji Thái Cực dưới trung cung, xoay
Đơn vị vẽ = px của vòng (R = 112 là vòng cung), khớp hằng trong bat_quai_dial.gd.
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HALF = 172.0  # = BAKE_H
K = 2  # px xuất cho một đơn vị (2: thu đúng nửa ở 1440×810 nên nét sắc)
SS = 3  # vẽ to hơn rồi thu lại để khử răng cưa
U = K * SS
N = int(HALF * 2 * U)
R = 112.0
FONT = "C:/Windows/Fonts/simsun.ttc"
TRIGRAMS = [(0, 1, 0), (0, 0, 1), (1, 0, 0), (0, 1, 1), (1, 0, 1), (0, 0, 0), (1, 1, 0), (1, 1, 1)]  # Khảm (Bắc) theo kim đồng hồ, hào trong -> ngoài
SON = "子癸丑艮寅甲卯乙辰巽巳丙午丁未坤申庚酉辛戌乾亥壬"  # 24 sơn từ Bắc theo kim đồng hồ

GOLD = [(0.0, (38, 20, 8)), (0.28, (112, 68, 26)), (0.52, (196, 138, 60)), (0.76, (248, 208, 122)), (1.0, (255, 246, 208))]
BRONZE = [(0.0, (16, 9, 5)), (0.4, (52, 31, 15)), (0.7, (98, 61, 28)), (1.0, (176, 122, 62))]

yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)
X = (xx + 0.5) / U - HALF
Y = (yy + 0.5) / U - HALF
RAD = np.hypot(X, Y)


def pol(r, deg):
    a = math.radians(deg)
    return (HALF + math.sin(a) * r) * U, (HALF - math.cos(a) * r) * U


class Mask:
    def __init__(self):
        self.im = Image.new("L", (N, N), 0)
        self.d = ImageDraw.Draw(self.im)

    def line(self, pts, w, v=255):
        self.d.line(pts, fill=v, width=max(1, round(w * U)), joint="curve")
        r = w * U / 2
        for x, y in (pts[0], pts[-1]):
            self.d.ellipse((x - r, y - r, x + r, y + r), fill=v)

    def taper(self, pts, w0, w1):
        """Nét bút thon dần theo đường pts."""
        n = len(pts) - 1
        for i in range(n):
            (x0, y0), (x1, y1) = pts[i], pts[i + 1]
            m = max(1, int(math.hypot(x1 - x0, y1 - y0) / 1.5))
            for j in range(m):
                f = (i + j / m) / n
                r = (w0 + (w1 - w0) * f) * U / 2
                x, y = x0 + (x1 - x0) * j / m, y0 + (y1 - y0) * j / m
                self.d.ellipse((x - r, y - r, x + r, y + r), fill=255)

    def ring(self, r, w):
        self.add(np.clip((w / 2 - np.abs(RAD - r)) * U + 0.5, 0, 1))

    def disc(self, cx, cy, r, v=255):
        self.d.ellipse((cx - r * U, cy - r * U, cx + r * U, cy + r * U), fill=v)

    def add(self, arr):
        a = np.maximum(np.asarray(self.im, np.float32) / 255, arr)
        self.im = Image.fromarray((a * 255).astype(np.uint8))
        self.d = ImageDraw.Draw(self.im)


def blur(arr, units):
    im = Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(units * U)), np.float32) / 255


def ramp(t, stops):
    p = [s[0] for s in stops]
    return np.stack([np.interp(t, p, [s[1][c] / 255 for s in stops]) for c in range(3)], -1).astype(np.float32)


class Canvas:
    """RGBA nhân sẵn alpha."""

    def __init__(self):
        self.rgb = np.zeros((N, N, 3), np.float32)
        self.a = np.zeros((N, N), np.float32)

    def over(self, rgb, a):
        a = np.clip(a, 0, 1).astype(np.float32)
        self.rgb = rgb * a[..., None] + self.rgb * (1 - a[..., None])
        self.a = a + self.a * (1 - a)

    def shade(self, mask, k, spread, off=(0.0, 0.0)):
        m = blur(mask, spread)
        m = np.roll(m, (round(off[1] * U), round(off[0] * U)), (0, 1))
        self.over(np.zeros(3, np.float32), m * k)

    def relief(self, mask, stops=GOLD, bevel=0.55, lit=True, gain=1.0, shadow=0.85):
        """Khắc nổi: độ cao từ mask làm mờ, sáng theo đèn trên trái (lit) hoặc theo độ cao (lớp sẽ xoay)."""
        m = np.asarray(mask.im, np.float32) / 255 if isinstance(mask, Mask) else mask
        if shadow:
            self.shade(m, shadow, 0.7, (0.35, 0.6) if lit else (0, 0))
        h = blur(m, bevel)
        if lit:
            gy, gx = np.gradient(h)
            s = bevel * U * 1.5
            nx, ny = -gx * s, -gy * s
            t = 0.5 + (-0.55 * nx - 0.83 * ny) * 0.85
            # vệt sáng rộng chạy chéo như kim loại đánh bóng
            t += 0.13 * np.cos((X * 0.6 + Y * 0.8) / 17.0)
        else:
            t = np.interp(h, [0.45, 1.0], [0.42, 0.95])
        self.over(ramp(np.clip(t * gain, 0, 1), stops), m)

    def save(self, path):
        a = np.dstack([self.rgb, self.a])
        a = a.reshape(N // SS, SS, N // SS, SS, 4).mean((1, 3))  # thu nhỏ khi còn nhân alpha
        al = a[..., 3:]
        rgb = np.where(al > 1e-4, a[..., :3] / np.maximum(al, 1e-4), 0)
        out = (np.clip(np.concatenate([rgb, al], -1), 0, 1) * 255 + 0.5).astype(np.uint8)
        Image.fromarray(out, "RGBA").save(path, optimize=True)


def band(r0, r1):
    return np.clip((np.minimum(RAD - r0, r1 - RAD)) * U + 0.5, 0, 1)


def star(verts, step, r, off):
    return [(pol(r, off + 360 / verts * i), pol(r, off + 360 / verts * (i + step))) for i in range(verts)]


def base():
    c = Canvas()
    rng = np.random.default_rng(8)
    # đĩa sơn mài: nâu đen, vân mài đồng tâm, sáng nhẹ quanh tâm
    grain = np.interp(RAD, np.arange(0, 180, 0.25), blur1(rng.random(720), 2))
    lac = np.array([0.028, 0.017, 0.015]) * (0.75 + 0.5 * grain[..., None])
    lac = lac + np.array([0.03, 0.016, 0.006]) * np.exp(-((RAD - 66) / 26) ** 2)[..., None]
    c.over(lac.astype(np.float32), band(-9, R + 38))
    # trận đồ: sao {8/3} nét mảnh dưới cùng, hai hình vuông lồng nhau nét kép ở trên; đỉnh ở giữa hai cung
    m = Mask()
    for a, b in star(8, 3, R + 19, 22.5):
        m.line([a, b], 0.8)
    c.relief(m, BRONZE, 0.3, gain=1.2, shadow=0.5)
    for sq in (0, 1):
        edge, core = Mask(), Mask()
        for i in range(4):
            a, b = 22.5 + sq * 45 + 90 * i, 22.5 + sq * 45 + 90 * (i + 1)
            edge.line([pol(R + 19, a), pol(R + 19, b)], 4.2)
            core.line([pol(R + 19, a), pol(R + 19, b)], 1.9)
        e = np.asarray(edge.im, np.float32) / 255
        k = np.asarray(core.im, np.float32) / 255
        c.relief(k, BRONZE, 0.5, shadow=0)
        c.relief(np.clip(e - k, 0, 1), GOLD, 0.35)
    # vòng cung chính (các cung nằm trên)
    m = Mask()
    m.ring(R, 0.8)
    c.relief(m, GOLD, 0.3, gain=0.8)
    # mặt quẻ: đĩa đồng lõm ở giữa hai cung
    for i in range(8):
        deg = i * 45 + 22.5
        x, y = pol(R + 1, deg)
        d = np.hypot(xx - x, yy - y) / U
        plate = np.clip((11.6 - d) * U, 0, 1)
        c.shade(plate, 0.9, 1.2)
        c.over(ramp(np.clip(0.26 - 0.014 * d, 0, 1), BRONZE), plate)
        rim = np.clip((0.9 - np.abs(d - 11.4)) * U, 0, 1)
        c.relief(rim, GOLD, 0.4)
        a = math.radians(deg)
        n, t = (math.sin(a), -math.cos(a)), (math.cos(a), math.sin(a))
        bars = Mask()
        for h, solid in enumerate(TRIGRAMS[i]):
            v = (h - 1) * 4.7
            for u0, u1 in (((-7.0, 7.0),) if solid else ((-7.0, -1.5), (1.5, 7.0))):
                q = []
                for u, w in ((u0, -1.4), (u1, -1.4), (u1, 1.4), (u0, 1.4)):
                    q.append((x + (t[0] * u + n[0] * (v + w)) * U, y + (t[1] * u + n[1] * (v + w)) * U))
                bars.d.polygon(q, fill=255)
        c.relief(bars, GOLD, 0.4, gain=1.45)
    # rãnh vành 24 sơn và vành lôi văn (chữ nằm ở lớp xoay)
    for r0, r1 in ((R + 21, R + 36), (74.5, 87)):
        g = band(r0, r1)
        c.over(ramp(np.clip(0.13 + 0.09 * np.cos((RAD - (r0 + r1) / 2) / (r1 - r0) * math.pi), 0, 1), BRONZE), g)
        inner = np.clip(1 - np.minimum(RAD - r0, r1 - RAD) / 2.2, 0, 1) * g
        c.over(np.zeros(3, np.float32), inner * 0.6)
    m = Mask()
    for r, w in ((R + 36.4, 2.6), (R + 21, 1.7), (87.4, 1.2), (74.2, 1.2)):
        m.ring(r, w)
    c.relief(m, GOLD, 0.6)
    # lòng trận: khung bát giác kép + tia nối, đinh ở tám đỉnh
    m = Mask()
    for r, w in ((55.5, 1.3), (52.0, 0.55)):
        for a, b in star(8, 1, r, 22.5):
            m.line([a, b], w)
    for i in range(8):
        m.taper([pol(55, i * 45 + 22.5), pol(73.5, i * 45 + 22.5)], 1.2, 0.35)
    c.relief(m, GOLD, 0.35, gain=0.95)
    m = Mask()
    for i in range(8):
        m.disc(*pol(55.5, i * 45 + 22.5), 1.9)
        for sd in (-1, 1):  # mây như ý ở mỗi cạnh bát giác
            pts = []
            for k in range(41):
                f = k / 40
                th, q = -math.pi * 0.5 + math.pi * 2.4 * f, 3.0 * (1 - 0.8 * f)
                pts.append(pol(46 + math.sin(th) * q, i * 45 + sd * math.degrees((3.7 + math.cos(th) * q) / 46)))
            m.taper(pts, 1.5, 0.9)
            m.taper([pol(43, i * 45 + sd * math.degrees(3.7 / 46)), pol(43.2, i * 45 + sd * 9), pol(45, i * 45 + sd * 15)], 1.4, 0.5)
    c.relief(m, GOLD, 0.4)
    m = Mask()
    m.ring(39.6, 1.6)
    c.relief(m, GOLD, 0.5)
    return c


def blur1(a, n):
    return np.convolve(a, np.ones(n * 2 + 1) / (n * 2 + 1), "same")


def son():
    c = Canvas()
    font = ImageFont.truetype(FONT, int(12.4 * U))
    m = Mask()
    for i, ch in enumerate(SON):
        deg = i * 15
        g = Image.new("L", (int(16 * U), int(16 * U)), 0)
        ImageDraw.Draw(g).text((8 * U, 8 * U), ch, font=font, fill=255, anchor="mm", stroke_width=round(0.34 * U), stroke_fill=255)
        g = g.rotate(-deg, Image.BICUBIC)
        x, y = pol(R + 28.6, deg)
        m.im.paste(255, (round(x - 8 * U), round(y - 8 * U)), g)
        a = [pol(R + 25.5, deg + 7.5), pol(R + 31.7, deg + 7.5)]
        m.line(a, 0.8)
        m.disc(*pol(R + 28.6, deg + 7.5), 1.3)
    c.relief(m, GOLD, 0.3, lit=False)
    return c


def loi():
    c = Canvas()
    m = Mask()
    n = 32
    key = [(0, 0), (0, 1), (.8, 1), (.8, .3), (.36, .3), (.36, .66), (.56, .66)]
    for k in range(n):
        m.line([pol(78.0 + 5.6 * b, 360 * (k + a * 0.92) / n) for a, b in key], 1.15)
        m.line([pol(78.0, 360 * k / n), pol(78.0, 360 * (k + 0.5) / n), pol(78.0, 360 * (k + 1) / n)], 1.15)
    c.relief(m, GOLD, 0.3, lit=False)
    m = Mask()
    for k in range(80):
        m.disc(*pol(91.2, k * 4.5), 1.6 if k % 5 == 0 else 0.8)
    c.relief(m, GOLD, 0.35, lit=False)
    return c


def taiji():
    """Thái Cực trầm màu: nền của trung cung, biểu tượng môn vẽ đè lên."""
    c = Canvas()
    r = 37.4
    disc = band(-9, r)
    dn, ds = np.hypot(X, Y + r / 2), np.hypot(X, Y - r / 2)
    yang = np.where(dn < r / 2, 1.0, np.where(ds < r / 2, 0.0, (X > 0) * 1.0)).astype(np.float32)
    eye = r * 0.15
    yang = np.where(dn < eye, 0.0, np.where(ds < eye, 1.0, yang)).astype(np.float32)
    soft = blur(yang, 0.12)
    dark = ramp(np.clip(0.08 + 0.05 * np.cos(RAD / 9), 0, 1), BRONZE)
    light = ramp(np.clip(0.7 - RAD / 160, 0, 1), BRONZE)
    c.over(dark * (1 - soft[..., None]) + light * soft[..., None], disc)
    edge = np.clip(blur(yang, 0.28) * (1 - blur(yang, 0.28)) * 4.4, 0, 1) * disc
    c.over(ramp(np.full((N, N), 0.62, np.float32), GOLD), edge * 0.9)
    return c


if __name__ == "__main__":
    out = Path(sys.argv[1] if len(sys.argv) > 1 else "godot/assets/board/bat_quai")
    for name, f in (("dial_base", base), ("dial_son", son), ("dial_loi", loi), ("dial_taiji", taiji)):
        f().save(out / (name + ".png"))
        print(name)
