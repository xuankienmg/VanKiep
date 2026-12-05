"""Tách tranh AI, chuẩn hóa alpha bằng generate2dsprite và xuất cặp biểu tượng thường/khóa."""
import concurrent.futures
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'output/2026-12-05_skill_icons'
ASSETS = ROOT / 'godot/assets/skills'
PROCESSOR = Path.home() / '.codex/skills/generate2dsprite/scripts/generate2dsprite.py'


def process(entry):
    icon = entry['icon']
    source = OUT / 'cells' / f'{icon}.png'
    # Cache gắn với nội dung ô: sửa ranh giới không tái dùng kết quả cắt cũ.
    fingerprint = hashlib.sha256(source.read_bytes()).hexdigest()[:10]
    dest = OUT / 'processed' / f'{icon}-{fingerprint}'
    if not (dest / 'pipeline-meta.json').exists():
        cmd = [sys.executable, str(PROCESSOR), 'process', '--input', str(source),
               '--target', 'asset', '--mode', 'single', '--background-mode', 'native_alpha',
               '--fit-scale', '0.72', '--align', 'center', '--single-size', '256',
               '--min-component-area', '8', '--output-dir', str(dest), '--strict-qc']
        result = subprocess.run(cmd, capture_output=True, text=True, encoding='utf-8')
        if result.returncode:
            raise RuntimeError(f'{icon}: {result.stdout}\n{result.stderr}')
    meta = json.loads((dest / 'pipeline-meta.json').read_text(encoding='utf-8'))
    if meta['qa']['status'] != 'pass':
        raise RuntimeError(f"{icon}: {json.dumps(meta['qa'], ensure_ascii=False)}")
    normal = Image.open(dest / 'clean.png').convert('RGBA')
    alpha = normal.getchannel('A')
    assert normal.size == (256, 256) and alpha.getextrema() == (0, 255), icon
    assert not alpha.crop((0, 0, 256, 8)).getbbox(), icon
    shutil.copy2(dest / 'clean.png', ASSETS / f'{icon}.png')
    locked = ImageOps.colorize(ImageOps.grayscale(normal), '#514c44', '#b5aea0').convert('RGBA')
    locked.putalpha(alpha)
    locked.save(ASSETS / f'{icon}_locked.png', optimize=True)
    return dict(icon=icon, qa=meta['qa'], size=list(normal.size),
                bbox=alpha.point(lambda p: 255 if p > 16 else 0).getbbox(),
                sha256=hashlib.sha256((ASSETS / f'{icon}.png').read_bytes()).hexdigest())


def main():
    sheets = json.loads((OUT / 'mapping.json').read_text(encoding='utf-8'))
    entries = []
    (OUT / 'cells').mkdir(exist_ok=True)
    for sheet in sheets:
        im = Image.open(OUT / 'raw' / sheet['region'] / 'generated.png').convert('RGBA')
        for e in sheet['entries']:
            # Làm tròn ranh giới từng ô: không giả định model trả kích thước chia hết.
            x, y = e['col'], e['row']
            row_edges = [round(k * im.height / sheet['rows']) for k in range(sheet['rows'] + 1)]
            col_edges = [round(k * im.width / sheet['cols']) for k in range(sheet['cols'] + 1)]
            # Tấm Tông Môn có khoảng cách hàng lệch khỏi prompt; cắt tại dải alpha trống đã kiểm tra.
            if sheet['region'] == 'tong_mon':
                row_edges = [0, 350, 675, 1000, im.height]
            if sheet['region'] == 'ho_son':
                col_edges = [0, 331, 633, 922, im.width]
            box = (col_edges[x], row_edges[y], col_edges[x + 1], row_edges[y + 1])
            im.crop(box).save(OUT / 'cells' / f"{e['icon']}.png")
            entries.append(e)
    reports = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        for result in pool.map(process, entries):
            reports.append(result)
            if len(reports) % 12 == 0:
                print(f"Đã xuất {len(reports)}/{len(entries)} biểu tượng", flush=True)
    (OUT / 'qa.json').write_text(json.dumps(reports, ensure_ascii=False, indent=2), encoding='utf-8')

    # Bảng đối chiếu ở đúng cỡ game: mỗi hình thường/khóa 60 px, thêm một nền sáng thử alpha.
    w, h = 864, ((len(entries) + 5) // 6) * 116 + 54
    preview = Image.new('RGB', (w, h), '#15120f')
    draw = ImageDraw.Draw(preview)
    font = ImageFont.truetype(str(ROOT / 'godot/assets/fonts/BeVietnamPro-Regular.ttf'), 10)
    title = ImageFont.truetype(str(ROOT / 'godot/assets/fonts/BeVietnamPro-Bold.ttf'), 18)
    draw.text((18, 14), 'BIỂU TƯỢNG CÂY KỸ NĂNG · THƯỜNG / KHÓA · 60 PX', font=title, fill='#eddfc3')
    for i, e in enumerate(entries):
        x, y = (i % 6) * 144, 54 + (i // 6) * 116
        for dx, suffix in [(10, ''), (76, '_locked')]:
            draw.ellipse((x + dx, y, x + dx + 60, y + 60), fill='#201b15', outline='#5a4b36', width=1)
            icon = Image.open(ASSETS / f"{e['icon']}{suffix}.png").convert('RGBa').resize((60, 60), Image.Resampling.LANCZOS).convert('RGBA')
            preview.paste(icon, (x + dx, y), icon)
        name = e['name'].replace('Truyền: ', '')
        if len(name) > 23:
            words = name.split()
            half = (len(words) + 1) // 2
            name = ' '.join(words[:half]) + '\n' + ' '.join(words[half:])
        draw.multiline_text((x + 72, y + 68), name, font=font, fill='#d3c7b4', anchor='ma', align='center', spacing=2)
    preview.save(OUT / 'preview.png')
    print(f"PASS: {len(reports)} ảnh thường + {len(reports)} ảnh khóa; QA strict pass; preview.png", flush=True)


if __name__ == '__main__':
    main()
