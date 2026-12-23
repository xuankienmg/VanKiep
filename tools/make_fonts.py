"""Chỉnh font Alegreya / Alegreya Sans tải từ Google Fonts cho hợp giao diện game (OFL, không có Reserved Font Name).

  python tools/make_fonts.py <thư mục font gốc> [thư mục ra = godot/assets/fonts]

- Chữ số mặc định là số cao đều (lnum) thay cho số kiểu cổ, để mọi chỗ dùng font khỏi phải bật tính năng OpenType.
- Dấu cách rộng SPACE em: bản gốc 0,15–0,2 em làm chữ nhỏ dính nhau.
- Bỏ ◆ ◇ (bản gốc vẽ rất bé): Godot lấy hình từ font hệ thống như các ký hiệu khác.
Cần fonttools. File gốc: github.com/google/fonts ofl/alegreya (Alegreya[wght].ttf), ofl/alegreyasans.
"""
import sys
from pathlib import Path

from fontTools.ttLib import TTFont

FILES = ["AlegreyaSans-Medium.ttf", "AlegreyaSans-Bold.ttf", "Alegreya-Variable.ttf"]
SPACE = 0.23


def lining(font):
    gsub = font["GSUB"].table
    out = {}
    for rec in gsub.FeatureList.FeatureRecord:
        if rec.FeatureTag == "lnum":
            for i in rec.Feature.LookupListIndex:
                for st in gsub.LookupList.Lookup[i].SubTable:
                    out.update(getattr(st, "ExtSubTable", st).mapping)
    return out


def main(src, dst):
    for name in FILES:
        font = TTFont(src / name)
        cmap, sub = font.getBestCmap(), lining(font)
        digits = {c: sub.get(cmap[c], cmap[c]) for c in range(0x30, 0x3A)}
        assert all(digits[c] != cmap[c] for c in digits), f"{name}: thiếu số lnum"
        for table in font["cmap"].tables:
            if table.isUnicode():
                table.cmap.update(digits)
                for c in (0x25C6, 0x25C7):
                    table.cmap.pop(c, None)
        width = round(SPACE * font["head"].unitsPerEm)
        for c in (0x20, 0xA0):
            font["hmtx"][cmap[c]] = (width, 0)
        font.save(dst / name)
        print(name, "ok")


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2] if len(sys.argv) > 2 else "godot/assets/fonts"))
