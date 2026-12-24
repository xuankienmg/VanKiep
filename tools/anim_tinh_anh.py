"""Ảnh tĩnh + hoạt ảnh cho Ảnh Báo, Chu Mẫu, U Minh Lộc, nhện con (biến dạng lưới từ một ảnh, chỉ cần Pillow).
Chạy từ gốc repo: python tools/anim_tinh_anh.py [tên …]. Nguồn: output/2026-12-24_yeu_moi/<tên>_goc_lon.png."""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).parent))
import make_anim as ma

SRC = ma.ROOT / 'output/2026-12-24_yeu_moi'
DEST = ma.ROOT / 'godot/assets/enemies_chibi'
# tên: (cạnh khung, tỉ lệ vùng chân, có scratch)
SPEC = {'anh_bao': (192, .35, True), 'chu_mau': (320, .45, False), 'u_minh_loc': (320, .38, False), 'nhen_con': (128, .45, True)}
# mẩu chân thừa giữa thân Chu Mẫu, toạ độ ảnh gốc lớn 782×658
ERASE = {'chu_mau': [(306, 506), (352, 508), (356, 560), (306, 560)]}

# trục chia chân trước / chân sau khi bước (tỉ lệ bề ngang khung), khai khi trục tự dò rơi trúng một bàn chân
WALK_SPINE = {'u_minh_loc': .4875}


def still(name: str, n: int) -> Image.Image:
    im = Image.open(SRC / f'{name}_goc_lon.png').convert('RGBA')
    if name in ERASE:
        ImageDraw.Draw(im).polygon(ERASE[name], fill=(0, 0, 0, 0))
    im = im.crop(im.getchannel('A').point(lambda v: 255 if v > 24 else 0).getbbox())
    z = .88 * n / max(im.size)
    im = im.convert('RGBa').resize((round(im.width * z), round(im.height * z)), Image.LANCZOS).convert('RGBA')
    out = Image.new('RGBA', (n, n))
    out.paste(im, ((n - im.width) // 2, round(.92 * n) - im.height))
    return out


def strike_offset(x, y, t, rig, amp):
    """Lùi lấy đà (t < 0,25), vồ tới (đỉnh 0,42–0,55), thu về."""
    hgt = rig['feet'] - rig['top']
    k = hgt / 217.0
    h = max((rig['feet'] - y) / hgt, 0.0)
    face = float(rig['facing'])
    fwd = (x - rig['spine']) / rig['half'] * face
    back = ma._smooth(0, .25, t) * (1 - ma._smooth(.25, .42, t))
    hit = ma._smooth(.25, .42, t) * (1 - ma._smooth(.55, 1, t))
    up = ma._smooth(.05, .7, h)
    dx = face * (amp['lunge'] * hit - amp['wind'] * back) * up
    dy = amp['crouch'] * back * up - amp['rise'] * hit * up * ma._smooth(0, .6, fwd)
    return dx * k, dy * k


STRIKE = {'lunge': 15.0, 'wind': 7.0, 'crouch': 8.0, 'rise': 3.0}
SCRATCH = {'lunge': 11.0, 'wind': 9.0, 'crouch': 10.0, 'rise': 12.0}
STRIKE_OF = {'anh_bao': {'lunge': 11.5}}  # hình gần kín khung: vồ ngắn hơn để không chạm mép


def build(name: str) -> None:
    n, legs, scratch = SPEC[name]
    im = still(name, n)
    im.save(DEST / f'{name}.png')
    rig = ma._rig(im.getchannel('A').point(lambda v: 255 if v >= 24 else 0))
    rig.update(facing=-1, legs=legs)

    def clip(kind, count, fps, amp, fn, loop, span, rig=rig):
        ma.write(f'{name}_{kind}', [ma._warp(im, rig, i / span, amp, offset=fn) for i in range(count)], fps, loop)

    clip('idle', 24, 12, ma.IDLE_AMP, ma._idle_offset, True, 24)
    walk_rig = dict(rig, spine=WALK_SPINE[name] * n) if name in WALK_SPINE else rig
    clip('walk', 32, 48, ma.WALK_AMP, ma._walk_offset, True, 32, walk_rig)
    clip('strike', 24, 54, STRIKE | STRIKE_OF.get(name, {}), strike_offset, False, 23)
    if scratch:
        clip('scratch', 24, 54, SCRATCH, strike_offset, False, 23)


if __name__ == '__main__':
    for nm in sys.argv[1:] or [k for k in SPEC if (SRC / f'{k}_goc_lon.png').exists()]:
        build(nm)
