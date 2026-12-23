"""Gộp nguon.html + ảnh/font thành design/demo-tran-do.html (một file, mở thẳng). Chạy: python design/tran-do/build.py"""
import base64, io, re, json
from pathlib import Path
from PIL import Image

HERE = Path(__file__).resolve().parent
ASSETS = HERE.parents[1] / "godot" / "assets"
BIG = {"backgrounds/forest/ink.png": 2000, "shop/items.png": 1402, "shop/relics.png": 1254, "skills/passive_icons.png": 1254, "ui/deco_mountains.png": 1024, "ui/deco_bamboo.png": 512, "ui/header_line.png": 1024, "shop/relics_2.png": 1448, "shop/relics_3.png": 1448, "board/bat_quai/dial_base.png": 688}


def uri(path: Path, rel: str) -> str:
    ext = path.suffix
    if ext == ".png":
        im = Image.open(path)
        n = BIG.get(rel, 400)
        im.thumbnail((n, n), Image.LANCZOS)
        buf = io.BytesIO()
        im.save(buf, "WEBP", quality=86)
        raw, mime = buf.getvalue(), "image/webp"
    else:
        raw = path.read_bytes()
        mime = {".svg": "image/svg+xml", ".ttf": "font/ttf", ".jpg": "image/jpeg"}[ext]
    return f"data:{mime};base64,{base64.b64encode(raw).decode()}"


s = (HERE / "nguon.html").read_text(encoding="utf8")
js = {}
for g in ["characters/portrait_*.png", "characters_chibi/*.png", "enemies_chibi/*.png", "board/bat_quai/sym_*.png"]:
    for p in ASSETS.glob(g):
        rel = p.relative_to(ASSETS).as_posix()
        if "ho_vuong_hu" not in rel and "_co." not in rel and "_dan.png" not in rel.replace("sym_dan", ""):
            js[rel] = uri(p, rel)
for rel in re.findall(r"a\(['`]([\w/]+\.(?:png|svg))['`]\)", s):
    js[rel] = uri(ASSETS / rel, rel)
for j in HERE.glob("*.jpg"):
    js[j.name] = uri(j, j.name)
s = re.sub(r"\.\./\.\./godot/assets/([\w/.-]+\.(?:png|svg|ttf))", lambda m: uri(ASSETS / m[1], m[1]), s)
s = s.replace("/*MAP*/", "const MAP=" + json.dumps(js) + ";")
out = HERE.parent / "demo-tran-do.html"
out.write_text(s, encoding="utf8")
print(out, round(out.stat().st_size / 1e6, 1), "MB")
