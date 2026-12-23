"""Tạo sprite sheet hoạt ảnh nhân vật/yêu (idle…) cho Cultivation Slots.

Ba lệnh (chạy từ thư mục gốc, cần Pillow):

  python tools/make_anim.py split <ảnh.png> <thư mục ra>
      Tách các mảnh rời nhau theo alpha (vd kiếm bay tách khỏi thân) thành từng lớp cùng khung:
      body.png (mảnh lớn nhất), part1.png, part2.png…

  python tools/make_anim.py puppet <cấu hình.json>
      Ghép các lớp và cho mỗi lớp chuyển động tuần hoàn (nhấp nhô, lắc, thở) -> N khung lặp liền mạch.
      Mỗi lớp: file (hoặc files + hold), pivot [x, y], cycles, phase, bob (px), sway_deg, sway_lag,
      breath (tỉ lệ phồng dọc, neo ở pivot), drift (px ngang), bend (uốn mềm tóc/vải, xem _bend; một dict
      hoặc danh sách), show [chỉ số khung] = chỉ hiện ở các khung đó (lớp mắt nhắm để chớp mắt).
      Lớp sau vẽ đè lớp trước.

  python tools/make_anim.py auto <cấu hình.json>
      Idle kiểu Mfarn từ một ảnh chibi: biến dạng lưới toàn thân theo preset (thở, đầu gật trễ, đung đưa,
      tóc/tà áo hai bên lượn), mắt chớp (khai hộp mắt), đạo cụ bay tách rời nhấp nhô riêng. Xem auto().

  python tools/make_anim.py pack <thư mục khung> <tên> [--fps 12] [--loop 1]
      Đóng gói khung vẽ sẵn (vd Codex sinh: frame_00.png, frame_01.png…) thành sheet.

  python tools/make_anim.py import <sheet.png | thư mục khung> <tên> [--grid 9x14] [--count 120] [--step 4]
         [--loop 24 | --start 0 --end 120] [--fade 2] [--fps 12] [--size 256] [--feet 0.92] [--height 0.85]
      Nhập hoạt ảnh xuất từ công cụ ngoài (vd Mfarn): cắt sheet theo lưới (đoán từ tên "…_9x14_120f"),
      --loop N tự tìm đoạn N khung nối vòng ít giật nhất, --step lấy cách khung, --fade hoà mờ chỗ nối,
      rồi chuẩn hoá về canvas chibi (chân ở 92%, cả hình gộp mọi khung vừa khung).

Đầu ra (cùng tên): godot/assets/anim/<tên>.png (lưới ô vuông, mép ≤ 4096 px), <tên>.json
{fps, frames, cols, w, h, loop} — battle_view.gd đọc file này, và <tên>.tres (SpriteFrames dùng được với
AnimatedSprite2D). Thêm output/anim_preview/<tên>.gif để xem nhanh.

Quy ước: mỗi khung giữ đúng canvas của sprite tĩnh (chibi 256×256, chân ở ~92% chiều cao) để thay thế
trực tiếp mà không lệch chỗ đứng. Tên sheet idle: <tên file sprite tĩnh>_idle (vd kiem_tu_idle).
"""
import json
import math
import re
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageStat

ROOT = Path(__file__).resolve().parents[1]
ANIM_DIR = ROOT / 'godot/assets/anim'
PREVIEW_DIR = ROOT / 'output/anim_preview'
MAX_TEX = 4096
SS = 2  # siêu lấy mẫu khi biến đổi để mép mịn


# ---------------- split ----------------
def split(src: str, out_dir: str, thresh: int = 8, grow: int = 3) -> None:
    im = Image.open(src).convert('RGBA')
    w, h = im.size
    a = im.getchannel('A').load()
    lab = [[0] * w for _ in range(h)]
    comps = []  # (số px, nhãn)
    for y in range(h):
        for x in range(w):
            if a[x, y] >= thresh and not lab[y][x]:
                n = len(comps) + 1
                lab[y][x] = n
                st, cnt = [(x, y)], 0
                while st:
                    cx, cy = st.pop()
                    cnt += 1
                    for dx in (-1, 0, 1):
                        for dy in (-1, 0, 1):
                            nx, ny = cx + dx, cy + dy
                            if 0 <= nx < w and 0 <= ny < h and not lab[ny][nx] and a[nx, ny] >= thresh:
                                lab[ny][nx] = n
                                st.append((nx, ny))
                comps.append((cnt, n))
    comps.sort(reverse=True)
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    # Mặt nạ từng mảnh, nở thêm vài px để giữ viền mờ (alpha < ngưỡng) quanh mảnh đó.
    masks = []
    for _, n in comps:
        m = Image.new('L', (w, h), 0)
        mp = m.load()
        for y in range(h):
            row = lab[y]
            for x in range(w):
                if row[x] == n:
                    mp[x, y] = 255
        masks.append(m.filter(ImageFilter.MaxFilter(grow * 2 + 1)))
    taken = Image.new('L', (w, h), 0)
    # Mảnh nhỏ nhận viền trước, thân lấy phần còn lại -> không pixel nào bị nhân đôi.
    order = list(range(1, len(comps))) + [0]
    for i in order:
        m = ImageChops.subtract(masks[i], taken) if i else ImageChops.invert(taken)
        taken = ImageChops.lighter(taken, m)
        layer = im.copy()
        layer.putalpha(ImageChops.multiply(im.getchannel('A'), m))
        name = 'body.png' if i == 0 else f'part{i}.png'
        layer.save(out / name)
        print(f'{name}: {comps[i][0]} px, khung {layer.getchannel("A").getbbox()}')


# ---------------- puppet ----------------
def _wave(t: float, cycles: float, phase: float) -> float:
    return math.sin(2.0 * math.pi * (cycles * t + phase))


def _transform(layer: Image.Image, pivot, angle_deg: float, sx: float, sy: float, dx: float, dy: float) -> Image.Image:
    """Xoay quanh pivot, co giãn quanh pivot, rồi dịch (dx, dy) — trong không gian ảnh gốc."""
    w, h = layer.size
    big = layer.resize((w * SS, h * SS), Image.LANCZOS).convert('RGBa')  # nhân trước alpha: không quầng tối ở mép
    px, py = pivot[0] * SS, pivot[1] * SS
    th = math.radians(angle_deg)
    c, s = math.cos(th), math.sin(th)
    # Ánh xạ thuận: p' = R·S·(p - pivot) + pivot + d. Pillow cần ánh xạ ngược (đích -> nguồn).
    a, b = c / sx, s / sx
    d, e = -s / sy, c / sy
    ox, oy = px + dx * SS, py + dy * SS
    coeffs = (a, b, px - a * ox - b * oy, d, e, py - d * ox - e * oy)
    big = big.transform(big.size, Image.AFFINE, coeffs, resample=Image.BICUBIC)
    return big.convert('RGBA').resize((w, h), Image.LANCZOS)


def _bend(layer: Image.Image, spec: dict, t: float) -> Image.Image:
    """Uốn mềm như tóc/vải: điểm càng xa gốc càng lệch nhiều, sóng chạy dần từ gốc ra ngọn.
    spec: root [x, y] gốc; dir "left|right|up|down" = hướng ngọn tính từ gốc; length (px) = tới đâu thì lệch đủ amp;
    amp (px, lệch vuông góc hướng ngọn); wave = độ trễ pha ở ngọn (0,3 = ngọn chậm 30% chu kỳ); power = độ cong (1,5);
    cycles, phase như lớp; lock_y = từ dòng này xuống không uốn (giữ chân/giày đứng yên)."""
    w, h = layer.size
    rx, ry = spec['root']
    d = spec.get('dir', 'left')
    length, amp = float(spec['length']), float(spec['amp'])
    wave, power = float(spec.get('wave', 0.3)), float(spec.get('power', 1.5))
    cyc, ph = float(spec.get('cycles', 1)), float(spec.get('phase', 0.0))
    lock_y = spec.get('lock_y')

    def off(x, y):
        dist = {'left': rx - x, 'right': x - rx, 'up': ry - y, 'down': y - ry}[d]
        if dist <= 0:
            return 0.0, 0.0
        k = min(dist / length, 1.5) ** power
        if lock_y is not None:  # giữ chân đứng yên: từ lock_y xuống, độ lệch giảm dần về 0 trong 24 px
            k *= min(max((lock_y + 24.0 - y) / 24.0, 0.0), 1.0)
        v = amp * k * _wave(t, cyc, ph - wave * min(dist / length, 1.5))
        return (0.0, v) if d in ('left', 'right') else (v, 0.0)

    step = 8
    mesh = []
    for y0 in range(0, h, step):
        for x0 in range(0, w, step):
            x1, y1 = min(x0 + step, w), min(y0 + step, h)
            # Pillow MESH: ô đích -> 4 góc nguồn (lấy ngược độ lệch: đủ chính xác với biên độ vài px).
            q = []
            for (x, y) in ((x0, y0), (x0, y1), (x1, y1), (x1, y0)):
                ox, oy = off(x, y)
                q += [x - ox, y - oy]
            mesh.append(((x0, y0, x1, y1), tuple(q)))
    return layer.convert('RGBa').transform(layer.size, Image.MESH, mesh, resample=Image.BICUBIC).convert('RGBA')


def puppet(cfg_path: str) -> None:
    cfg_file = Path(cfg_path)
    cfg = json.loads(cfg_file.read_text(encoding='utf-8'))
    base = cfg_file.parent
    n = int(cfg['frames'])
    layers = []
    for L in cfg['layers']:
        # "file": một ảnh; "files": nhiều biến thể thay nhau mỗi "hold" khung (vd khí xoáy lập loè).
        files = L['files'] if 'files' in L else [L['file']]
        imgs = [Image.open((base / f).resolve()).convert('RGBA') for f in files]
        hold = int(L.get('hold', 2))
        if len(imgs) > 1 and n % (len(imgs) * hold):
            sys.exit(f'{files}: frames ({n}) phải chia hết cho số biến thể × hold ({len(imgs)}×{hold}) để lặp liền')
        layers.append((L, imgs, hold))
    size = layers[0][1][0].size
    frames = []
    for i in range(n):
        t = i / n  # t = 1 trùng t = 0 -> vòng lặp liền
        canvas = Image.new('RGBA', size, (0, 0, 0, 0))
        for L, imgs, hold in layers:
            if 'show' in L and i not in L['show']:
                continue  # lớp chỉ hiện ở vài khung (vd mắt nhắm khi chớp)
            img = imgs[(i // hold) % len(imgs)]
            for b in ([L['bend']] if isinstance(L.get('bend'), dict) else L.get('bend', [])):
                img = _bend(img, b, t)
            cyc, ph = float(L.get('cycles', 1)), float(L.get('phase', 0.0))
            wv = _wave(t, cyc, ph)
            breath = float(L.get('breath', 0.0)) * (wv * 0.5 + 0.5)  # chỉ phồng lên, không lún xuống dưới chân
            sy = 1.0 + breath
            sx = 1.0 - breath * 0.4
            ang = float(L.get('sway_deg', 0.0)) * _wave(t, cyc, ph + float(L.get('sway_lag', 0.0)))
            dy = -float(L.get('bob', 0.0)) * wv
            dx = float(L.get('drift', 0.0)) * _wave(t, cyc, ph + 0.25)
            pivot = L.get('pivot', [size[0] / 2, size[1] * 0.92])
            canvas.alpha_composite(_transform(img, pivot, ang, sx, sy, dx, dy))
        frames.append(canvas)
    write(cfg['name'], frames, float(cfg.get('fps', 12)), bool(cfg.get('loop', True)))


# ---------------- pack ----------------
def pack(frames_dir: str, name: str, fps: float = 12.0, loop: bool = True) -> None:
    files = sorted(p for p in Path(frames_dir).iterdir() if p.suffix.lower() == '.png')
    if not files:
        sys.exit(f'không có PNG trong {frames_dir}')
    frames = [Image.open(p).convert('RGBA') for p in files]
    size = frames[0].size
    for p, f in zip(files, frames):
        if f.size != size:
            sys.exit(f'{p.name}: {f.size} khác khung đầu {size}')
    write(name, frames, fps, loop)


# ---------------- auto: idle bằng biến dạng lưới toàn thân (không cần cắt lớp) ----------------
def _smooth(a: float, b: float, x: float) -> float:
    v = min(max((x - a) / (b - a), 0.0), 1.0)
    return v * v * (3 - 2 * v)


def _rig(alpha: Image.Image) -> dict:
    """Tự dò khung xương thô từ bóng: đường chân, đỉnh đầu, trục thân (giữa hai chân), nửa bề ngang."""
    x0, y0, x1, y1 = alpha.getbbox()
    foot = alpha.crop((0, round(y1 - (y1 - y0) * 0.1), alpha.width, y1)).getbbox()
    spine = (foot[0] + foot[2]) / 2 if foot else (x0 + x1) / 2
    return {'feet': y1, 'top': y0, 'spine': spine, 'half': max(spine - x0, x1 - spine)}


# Biên độ (px trên nhân vật cao ~217 px, tự co theo chiều cao thật). Chỉnh từng nhân vật bằng "amp" trong cấu hình.
IDLE_AMP = {'breath': 2.4, 'chest': 1.2, 'head': 1.2, 'sway': 1.6, 'flutter': 2.2}


def _idle_offset(x: float, y: float, t: float, rig: dict, amp: dict) -> tuple:
    hgt = rig['feet'] - rig['top']
    k = hgt / 217.0
    h = max((rig['feet'] - y) / hgt, 0.0)  # 0 ở chân (và dưới chân), 1 ở đỉnh đầu
    u = (x - rig['spine']) / rig['half']  # -1 trái … 1 phải
    au = min(abs(u), 1.3)
    tau = 2 * math.pi
    b = (1 - math.cos(tau * t)) / 2  # nhịp thở 0→1→0, hít chậm thở chậm
    dy = -amp['breath'] * _smooth(0.12, 0.6, h) * b  # thân trên dâng lên, chân đứng yên
    dx = amp['chest'] * max(min(u, 1.0), -1.0) * math.exp(-((h - 0.58) / 0.18) ** 2) * b  # ngực nở ngang
    dy -= amp['head'] * _smooth(0.66, 0.86, h) * (1 - math.cos(tau * (t - 0.1))) / 2  # đầu gật trễ nhịp
    dx += amp['sway'] * h ** 1.6 * math.sin(tau * t + 0.8)  # đung đưa quanh chân
    # Tóc / tà áo / ống tay ở hai bên: lượn nhịp đôi, càng xa trục càng trễ (sóng chạy ra ngọn).
    w = _smooth(0.42, 1.0, au) * _smooth(0.08, 0.35, h)
    ph = tau * 2 * t - 2.6 * au
    dy += amp['flutter'] * w * math.sin(ph)
    dx += 0.45 * amp['flutter'] * w * (1 if u > 0 else -1) * math.sin(ph + 1.1)
    for root_x, root_y, tip_x, tip_y, radius, amplitude, phase in rig.get('streamers', []):
        vx, vy = tip_x - root_x, tip_y - root_y
        length = math.hypot(vx, vy)
        along = min(1.0, max(0.0, ((x - root_x) * vx + (y - root_y) * vy) / length**2))
        distance = math.hypot(x - root_x - along * vx, y - root_y - along * vy)
        weight = along**1.6 * (1 - _smooth(0.25 * radius, radius, distance))
        if weight:
            delay = phase - 1.5 * along
            # A travelling bend normal to the strand. At the loop seam its shape is the source art.
            bend = amplitude * weight * (math.sin(tau * t + delay) - math.sin(delay))
            dx -= vy / length * bend
            dy += vx / length * bend
    return dx * k, dy * k


# Đi (yêu thú, quân lính): một chu kỳ = một bước đủ (chân trước + chân sau). facing = hướng mặt (-1 trái, 1 phải).
WALK_AMP = {'bob': 3.0, 'stride': 6.0, 'lift': 3.0, 'head': 1.6, 'flutter': 2.6, 'tilt': 1.0}


def _walk_offset(x: float, y: float, t: float, rig: dict, amp: dict) -> tuple:
    hgt = rig['feet'] - rig['top']
    k = hgt / 217.0
    h = max((rig['feet'] - y) / hgt, 0.0)
    face = float(rig.get('facing', -1))
    legs = float(rig.get('legs', 0.35))
    fwd = (x - rig['spine']) / rig['half'] * face  # >0 nửa phía trước (đầu), <0 nửa phía sau (đuôi)
    tau = 2 * math.pi
    dy = -amp['bob'] * _smooth(0.15, 0.5, h) * (1 - math.cos(2 * tau * t)) / 2  # nhún 2 lần mỗi bước
    dx = amp['tilt'] * h * math.sin(2 * tau * t) * face  # thân lao tới/lùi nhẹ theo nhịp nhún
    # Chân: vùng dưới `legs` lắc ngang quanh hông (bàn chân lệch nhiều nhất); chân trước và chân sau ngược pha;
    # chân đang đưa tới thì nhấc lên.
    if h < legs:
        f = _smooth(0.0, 1.0, (legs - h) / legs)
        wf = _smooth(-0.12, 0.12, fwd)  # 1 = chân trước, 0 = chân sau, chuyển mềm ở giữa
        for wgt, ph0 in ((wf, 0.0), (1 - wf, math.pi)):
            ph = tau * t + ph0
            dx += wgt * amp['stride'] * f * math.sin(ph) * face
            dy -= wgt * amp['lift'] * f * max(0.0, math.cos(ph))
    # Đầu (nửa trước, phía trên) gật theo nhịp nhún nhưng trễ một chút.
    wh = _smooth(0.0, 0.5, fwd) * _smooth(0.45, 0.8, h)
    dy += amp['head'] * wh * math.sin(2 * tau * t - 0.9)
    # Đuôi / bờm / tà áo phía sau và phía trên: lượn nhịp đôi, càng xa trục càng trễ.
    ab = min(abs(fwd), 1.3)
    wt = _smooth(0.35, 1.0, -fwd) * _smooth(0.2, 0.5, h) + 0.5 * _smooth(0.8, 1.0, h)
    ph = tau * 2 * t - 2.4 * ab
    dy += amp['flutter'] * wt * math.sin(ph)
    dx += 0.4 * amp['flutter'] * wt * math.sin(ph + 1.2) * -face
    return dx * k, dy * k


PRESETS = {'idle': (IDLE_AMP, _idle_offset), 'walk': (WALK_AMP, _walk_offset)}


def _warp(img: Image.Image, rig: dict, t: float, amp: dict, step: int = 6, offset=_idle_offset) -> Image.Image:
    w, h = img.size
    mesh = []
    for y0 in range(0, h, step):
        for x0 in range(0, w, step):
            x1, y1 = min(x0 + step, w), min(y0 + step, h)
            q = []
            for (x, y) in ((x0, y0), (x0, y1), (x1, y1), (x1, y0)):
                ox, oy = offset(x, y, t, rig, amp)
                q += [x - ox, y - oy]
            mesh.append(((x0, y0, x1, y1), tuple(q)))
    big = img.convert('RGBa')
    return big.transform(img.size, Image.MESH, mesh, resample=Image.BICUBIC).convert('RGBA')


def _close_eyes(img: Image.Image, eyes: list) -> Image.Image:
    """Vẽ mắt nhắm lên ảnh: phủ mí màu da (lấy ngay dưới mắt, tối hơn chút) và một nét mi cong khép."""
    out = img.copy()
    px = img.load()
    d = ImageDraw.Draw(out)
    for (x0, y0, x1, y1) in eyes:
        skin = [px[x, y] for x in range(x0, x1 + 1) for y in range(y1 + 2, y1 + 5) if px[x, y][3] > 200]
        if not skin:
            continue
        sk = tuple(sum(c[i] for c in skin) // len(skin) for i in range(3))
        lid = tuple(int(v * 0.88) for v in sk)
        d.ellipse((x0, y0, x1, y1), fill=lid + (255,))
        ly = y0 + (y1 - y0) * 0.68
        d.line([(x0, ly - 1), (x0 + (x1 - x0) * 0.3, ly), (x0 + (x1 - x0) * 0.7, ly), (x1, ly - 1.5)],
               fill=(48, 30, 26, 255), width=2)
    return out


def auto(cfg_path: str) -> None:
    """Cấu hình: name, src (ảnh chibi, đường dẫn từ gốc repo), preset "idle" (mặc định) | "walk", facing
    "right" | "left" (hướng mặt — yêu quay trái), legs (tỉ lệ chiều cao vùng chân, walk), frames, fps, eyes [[x0,y0,x1,y1]…] (hộp mắt
    để chớp), blink [chỉ số khung mắt nhắm], amp (nhân với IDLE_AMP / WALK_AMP),
    prop {bob, sway_deg} cho mảnh bay tách rời (kiếm…), rig {feet, top, spine, half} nếu muốn ghi đè."""
    cfg = json.loads(Path(cfg_path).read_text(encoding='utf-8'))
    src = Image.open(ROOT / cfg['src']).convert('RGBA')
    n = int(cfg.get('frames', 24))
    base_amp, offset = PRESETS[cfg.get('preset', 'idle')]
    amp = {k: v * float(cfg.get('amp', {}).get(k, 1.0)) for k, v in base_amp.items()}
    # Mảnh lớn nhất là thân (biến dạng), mảnh rời đủ lớn là đạo cụ bay (nhấp nhô riêng), vụn nhỏ đi theo thân.
    a = src.getchannel('A')
    lab_body, props = _components(src)
    body = src.copy()
    body.putalpha(ImageChops.multiply(a, lab_body))
    rig = _rig(body.getchannel('A').point(lambda v: 255 if v >= 24 else 0))
    rig.update(cfg.get('rig', {}))
    rig['facing'] = -1 if cfg.get('facing', 'right') == 'left' else 1
    rig['legs'] = float(cfg.get('legs', 0.35))
    closed = _close_eyes(body, cfg.get('eyes', []))
    blink = set(cfg.get('blink', [round(n * 0.7), round(n * 0.7) + 1]))
    pr = cfg.get('prop', {})
    frames = []
    for i in range(n):
        t = i / n
        if cfg.get('rest_cycle', False):
            # Start on the original sprite and ease back to it at the loop seam.
            if i == 0:
                frames.append(src.copy())
                continue
            strength = (1 - math.cos(2 * math.pi * t)) / 2
        else:
            strength = 1.0
        frame_amp = {key: value * strength for key, value in amp.items()}
        canvas = Image.new('RGBA', src.size, (0, 0, 0, 0))
        canvas.alpha_composite(_warp(closed if (i in blink and cfg.get('eyes')) else body, rig, t, frame_amp, offset=offset))
        for m in props:
            layer = src.copy()
            layer.putalpha(ImageChops.multiply(a, m))
            bx = m.getbbox()
            piv = ((bx[0] + bx[2]) / 2, (bx[1] + bx[3]) / 2)
            wv = _wave(t, 1, 0.15)
            canvas.alpha_composite(_transform(layer, piv, strength * float(pr.get('sway_deg', 3)) * _wave(t, 1, 0.35), 1, 1,
                                              0, -strength * float(pr.get('bob', 4)) * wv))
        frames.append(canvas)
    print(f"rig: chân {rig['feet']}, đỉnh {rig['top']}, trục {rig['spine']:.0f}, nửa ngang {rig['half']:.0f}; "
          f'{len(props)} đạo cụ bay')
    write(cfg['name'], frames, float(cfg.get('fps', 12)), True)


def _components(img: Image.Image, thresh: int = 8, grow: int = 3, min_prop: int = 400) -> tuple:
    """Trả (mặt nạ thân, [mặt nạ đạo cụ bay]) — mặt nạ 'L' 0/255, đã nở `grow` px để giữ viền mờ."""
    w, h = img.size
    a = img.getchannel('A').load()
    lab = [[0] * w for _ in range(h)]
    comps = []
    for y in range(h):
        for x in range(w):
            if a[x, y] >= thresh and not lab[y][x]:
                n = len(comps) + 1
                lab[y][x] = n
                st, pts = [(x, y)], []
                while st:
                    cx, cy = st.pop()
                    pts.append((cx, cy))
                    for dx in (-1, 0, 1):
                        for dy in (-1, 0, 1):
                            nx, ny = cx + dx, cy + dy
                            if 0 <= nx < w and 0 <= ny < h and not lab[ny][nx] and a[nx, ny] >= thresh:
                                lab[ny][nx] = n
                                st.append((nx, ny))
                comps.append(pts)
    comps.sort(key=len, reverse=True)
    masks = []
    for pts in comps:
        if pts is not comps[0] and len(pts) < min_prop:
            continue
        m = Image.new('L', (w, h), 0)
        mp = m.load()
        for (x, y) in pts:
            mp[x, y] = 255
        masks.append(m.filter(ImageFilter.MaxFilter(grow * 2 + 1)))
    props = masks[1:]
    body = Image.new('L', (w, h), 255)
    for m in props:
        body = ImageChops.subtract(body, m)
    return body, props


# ---------------- import (sheet/khung từ công cụ ngoài, vd Mfarn) ----------------
def _load_source(src: str, grid: str | None, count: int | None) -> list:
    p = Path(src)
    if p.is_dir():
        files = sorted(f for f in p.iterdir() if f.suffix.lower() == '.png')
        return [Image.open(f).convert('RGBA') for f in files]
    im = Image.open(p).convert('RGBA')
    if grid is None:  # đoán từ tên file kiểu "..._9x14_120f.png" = 9 hàng × 14 cột, 120 khung
        m = re.search(r'(\d+)x(\d+)(?:_(\d+)f)?', p.stem)
        if not m:
            sys.exit('không đoán được lưới từ tên file — thêm --grid HÀNGxCỘT')
        grid = f'{m.group(1)}x{m.group(2)}'
        count = count or (int(m.group(3)) if m.group(3) else None)
    rows, cols = (int(v) for v in grid.lower().split('x'))
    cw, ch = im.width // cols, im.height // rows
    n = count or rows * cols
    return [im.crop(((i % cols) * cw, (i // cols) * ch, (i % cols + 1) * cw, (i // cols + 1) * ch)) for i in range(n)]


def _diff(a: Image.Image, b: Image.Image) -> float:
    sa, sb = a.resize((64, 64)), b.resize((64, 64))
    return sum(ImageStat.Stat(ImageChops.difference(sa, sb)).mean)


def import_anim(src: str, name: str, opts: dict) -> None:
    frames = _load_source(src, opts.get('grid'), int(opts['count']) if 'count' in opts else None)
    step = int(opts.get('step', 1))
    if 'loop' in opts:
        # Chọn đoạn dài `loop` khung (sau khi lấy cách `step`) có khung đầu giống khung ngay sau khung cuối nhất
        # -> nối vòng ít giật nhất.
        L = int(opts['loop']) * step
        best = min(range(0, len(frames) - L), key=lambda s: _diff(frames[s], frames[s + L]))
        print(f'đoạn lặp tốt nhất: khung {best}…{best + L - 1} (lệch nối {_diff(frames[best], frames[best + L]):.1f}, '
              f'2 khung liền nhau ~{_diff(frames[best], frames[best + step]):.1f})')
        frames = frames[best:best + L]
    else:
        frames = frames[int(opts.get('start', 0)):int(opts.get('end', len(frames)))]
    frames = frames[::step]
    fade = int(opts.get('fade', 0))
    if fade:  # hoà mờ `fade` khung cuối vào `fade` khung đầu rồi bỏ phần đầu -> nối vòng mềm
        n = len(frames)
        for j in range(fade):
            w = (j + 1) / (fade + 1)
            frames[n - fade + j] = Image.blend(frames[n - fade + j], frames[j], w)
        frames = frames[fade:]
    # Chuẩn hoá về canvas của sprite chibi: chân ở `feet` chiều cao khung, hình (mọi khung gộp) cao `height`
    # khung như sprite tĩnh. Đạo cụ/hiệu ứng lan ngang (khói…) không được ép nhân vật nhỏ lại: khung rộng
    # thêm (bội 8), chân luôn ở giữa ngang -> battle_view vẽ khung rộng theo tỉ lệ w/h, vẫn đứng đúng chỗ.
    T = int(opts.get('size', 256))
    feet = float(opts.get('feet', 0.92))
    height = float(opts.get('height', 0.85))
    alpha = [f.getchannel('A').point(lambda v: 255 if v >= 24 else 0) for f in frames]
    boxes = [b for b in (a.getbbox() for a in alpha) if b]
    x0, y0 = min(b[0] for b in boxes), min(b[1] for b in boxes)
    x1, y1 = max(b[2] for b in boxes), max(b[3] for b in boxes)
    scale = min(height, feet - 0.02) * T / (y1 - y0)
    # Tâm chân = giữa phần hình ở 10% dưới cùng (khung đầu).
    foot = alpha[0].crop((0, round(y1 - (y1 - y0) * 0.1), alpha[0].width, y1)).getbbox()
    fc = (foot[0] + foot[2]) / 2 if foot else (x0 + x1) / 2
    half = max(fc - x0, x1 - fc) * scale
    W = max(T, math.ceil((2 * half + 8) / 8) * 8)
    out = []
    for f in frames:
        c = f.crop((x0, y0, x1, y1)).convert('RGBa')
        c = c.resize((round(c.width * scale), round(c.height * scale)), Image.LANCZOS).convert('RGBA')
        canvas = Image.new('RGBA', (W, T), (0, 0, 0, 0))
        canvas.alpha_composite(c, (round(W / 2 - (fc - x0) * scale), round(feet * T) - c.height))
        out.append(canvas)
    print(f'{len(frames)} khung, hình gộp {x1 - x0}×{y1 - y0} px -> ×{scale:.3f}, khung {W}×{T}')
    write(name, out, float(opts.get('fps', 12)), opts.get('noloop') is None)


# ---------------- ghi sheet ----------------
def write(name: str, frames: list, fps: float, loop: bool) -> None:
    n = len(frames)
    w, h = frames[0].size
    cols = min(math.ceil(math.sqrt(n)), MAX_TEX // w)
    rows = math.ceil(n / cols)
    if rows * h > MAX_TEX:
        sys.exit(f'{n} khung {w}×{h} không vừa {MAX_TEX}px — giảm số khung hoặc thu nhỏ ô')
    sheet = Image.new('RGBA', (cols * w, rows * h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        sheet.paste(f, ((i % cols) * w, (i // cols) * h))
    ANIM_DIR.mkdir(parents=True, exist_ok=True)
    sheet.save(ANIM_DIR / f'{name}.png', optimize=True)
    meta = {'fps': fps, 'frames': n, 'cols': cols, 'w': w, 'h': h, 'loop': loop}
    (ANIM_DIR / f'{name}.json').write_text(json.dumps(meta, indent=1) + '\n', encoding='utf-8')
    _write_tres(name, n, cols, w, h, fps, loop)
    PREVIEW_DIR.mkdir(parents=True, exist_ok=True)
    gif = []
    for f in frames:  # nền màu cỏ sân đấu, phóng 2× cho dễ nhìn
        bg = Image.new('RGBA', (w, h), (185, 160, 127, 255))
        bg.alpha_composite(f)
        gif.append(bg.convert('RGB').resize((w * 2, h * 2), Image.NEAREST))
    gif[0].save(PREVIEW_DIR / f'{name}.gif', save_all=True, append_images=gif[1:],
                duration=round(1000 / fps), loop=0 if loop else 1)
    print(f'{name}: {n} khung {w}×{h}, lưới {cols}×{rows} = {sheet.size[0]}×{sheet.size[1]} px, {fps:g} fps')


def _write_tres(name: str, n: int, cols: int, w: int, h: int, fps: float, loop: bool) -> None:
    out = [f'[gd_resource type="SpriteFrames" load_steps={n + 2} format=3]', '',
           f'[ext_resource type="Texture2D" path="res://assets/anim/{name}.png" id="1_tex"]', '']
    for i in range(n):
        out += [f'[sub_resource type="AtlasTexture" id="AtlasTexture_{i}"]', 'atlas = ExtResource("1_tex")',
                f'region = Rect2({(i % cols) * w}, {(i // cols) * h}, {w}, {h})', '']
    fr = ', '.join('{\n"duration": 1.0,\n"texture": SubResource("AtlasTexture_%d")\n}' % i for i in range(n))
    out += ['[resource]', 'animations = [{', f'"frames": [{fr}],', f'"loop": {str(loop).lower()},',
            '"name": &"default",', f'"speed": {fps:g}.0' if fps == int(fps) else f'"speed": {fps},', '}]', '']
    (ANIM_DIR / f'{name}.tres').write_text('\n'.join(out), encoding='utf-8')


if __name__ == '__main__':
    args = sys.argv[1:]
    if not args:
        sys.exit(__doc__)
    cmd, rest = args[0], args[1:]
    opts = {}
    while len(rest) >= 2 and rest[-2].startswith('--'):
        opts[rest[-2][2:]] = rest[-1]
        rest = rest[:-2]
    if 'out' in opts:  # --out <thư mục>: ghi sheet + gif vào đó thay vì godot/assets/anim (để thử)
        ANIM_DIR = PREVIEW_DIR = Path(opts['out'])
    if cmd == 'split':
        split(*rest)
    elif cmd == 'puppet':
        puppet(*rest)
    elif cmd == 'pack':
        pack(rest[0], rest[1], float(opts.get('fps', 12)), opts.get('loop', '1') != '0')
    elif cmd == 'auto':
        auto(*rest)
    elif cmd == 'import':
        import_anim(rest[0], rest[1], opts)
    else:
        sys.exit(__doc__)
