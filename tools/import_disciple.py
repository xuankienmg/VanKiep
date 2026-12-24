"""Nhập ảnh đệ tử mới (output/chibi_match/<tên>.png) → ảnh dùng trong game.

Lọc nhiễu alpha thấp quanh viền, thu nhỏ, đặt chân và chiều cao như ảnh cũ của môn (data/rigs/<tên>.json tính theo toạ độ
này). Chạy từ thư mục gốc: python tools/import_disciple.py dan_su|tran_su|ngu_thu|khoi_loi
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "godot/assets"
# thư mục nguồn, tâm hai chân trong ảnh nguồn (x), rồi trong ảnh 256: chân y, tâm chân x, chiều cao
SETS = {
    "dan_su": ("chibi_match", 633, 236, 135, 217),
    "tran_su": ("chibi_match", 625, 236, 135, 217),
    "ngu_thu": ("chibi_match", 647, 236, 135, 217),
    "khoi_loi": ("chibi_match", 655, 236, 135, 217),
}
# quầng sáng mờ quanh vật cầm trong chibi: (tâm x, y, bán kính giữ, bán kính hết) — quầng rộng bị viền tối của rối bám thành vệt bẩn
GLOW = {"tran_su": (945, 237, 107, 123)}
NAME = sys.argv[1]
SRC_DIR, SRC_X, FEET_Y, FEET_X, BODY_H = SETS[NAME]
SRC = ROOT / "output" / SRC_DIR


def clean(name):
    a = np.array(Image.open(SRC / name).convert("RGBA")).astype(np.float32)
    a[..., 3] = np.clip((a[..., 3] - 12) * 255 / 243, 0, 255)
    if name == "chibi.png" and NAME in GLOW:
        x, y, r0, r1 = GLOW[NAME]
        yy, xx = np.mgrid[: a.shape[0], : a.shape[1]]
        r = np.hypot(xx - x, yy - y)
        fade = np.clip((r1 - r) / (r1 - r0), 0, 1)
        solid = np.clip((a[..., 3] - 240) / 10, 0, 1)  # bàn tay (đục) giữ nguyên
        a[..., 3] *= np.where(r < 170, np.maximum(fade, solid), 1)
    return Image.fromarray(a.round().astype(np.uint8), "RGBA")


def place(im, k, x, y, size):
    small = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    out = Image.new("RGBA", (size, size))
    out.paste(small, (round(x), round(y)))
    return out


chibi = clean(f"{NAME}.png" if SRC_DIR == "chibi_match" else "chibi.png")
box = chibi.getchannel("A").point(lambda v: 255 * (v > 40)).getbbox()
k = BODY_H / (box[3] - box[1])
im = place(chibi, k, FEET_X - SRC_X * k, FEET_Y - box[3] * k, 256)
im.save(OUT / f"characters_chibi/{NAME}.png", optimize=True)
print("chibi", im.getbbox(), "k", round(k, 4))
if SRC_DIR != "chibi_match" and (SRC / "portrait.png").exists():  # không có thì giữ chân dung đang dùng
    port = place(clean("portrait.png"), 504 / 1254, 4, 8, 512)
    port.save(OUT / f"characters/portrait_{NAME}.png", optimize=True)
    print("portrait", port.getbbox())

if NAME != "dan_su":
    sys.exit()
# Relief (rg = pháp tuyến, b = AO) cho đường vẽ dự phòng dan_motion khi tắt rối xương.
a = np.asarray(im).astype(np.float32) / 255
al = Image.fromarray((a[..., 3] * 255).astype(np.uint8))
lum = Image.fromarray((a[..., :3].mean(-1) * a[..., 3] * 255).astype(np.uint8))
layers = [(al, 9, 14), (al, 3, 4), (lum, 1.5, 5)]
h = sum(w * np.asarray(m.filter(ImageFilter.GaussianBlur(r)), np.float32) / 255 for m, r, w in layers)
gy, gx = np.gradient(h)
nz = 1 / np.sqrt(gx**2 + gy**2 + 1)
rel = np.stack([-gx * nz * 0.5 + 0.5, -gy * nz * 0.5 + 0.5, np.ones_like(h)], -1)
Image.fromarray((rel * 255).round().clip(0, 255).astype(np.uint8)).save(OUT / "characters_pose/relief/dan_su.png", optimize=True)
