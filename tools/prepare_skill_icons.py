"""Ghi ánh xạ và prompt sinh biểu tượng theo từng nhánh, không vẽ hình bằng mã."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'output/2026-12-05_skill_icons'
tree = json.loads((ROOT / 'godot/data/skill_tree.json').read_text(encoding='utf-8'))
# tên và mô tả nằm ở file dịch godot/locale/vi.po; bản đã xuất cho wiki có sẵn
texts = {n['id']: n for n in json.loads((ROOT / 'wiki/data/skill_tree.json').read_text(encoding='utf-8'))['nodes']}
subjects = json.loads((ROOT / 'tools/skill_icon_subjects.json').read_text(encoding='utf-8'))
nodes = [n for n in tree['nodes'] if n['id'] != 'goc']
assert set(subjects) == {n['icon'] for n in nodes}
OUT.mkdir(parents=True, exist_ok=True)
sheets = []
for reg in tree['regions']:
    group = [n for n in nodes if n['region'] == reg['id']]
    if not group:
        continue
    cols = 4 if len(group) > 3 else 3
    rows = (len(group) + cols - 1) // cols
    # Tấm vuông luôn chia đều; các ô dư để trống.
    rows = max(rows, cols) if cols == 4 else 1
    prompt = f'''Create ONE production-ready game UI ICON SPRITE SHEET, {cols} columns by {rows} rows, equal cells, perfectly regular grid. Exactly {len(group)} distinct isolated icons in reading order, left to right then top to bottom. Remaining cells must be completely empty.
STYLE: extremely simplified Chinese xianxia talisman pictograms, bold compact silhouettes, restrained hand-painted ivory and muted {reg['color']} accents. Smooth clean 2D game art with only two or three broad tonal areas per shape, thick readable forms. Readable at 40 pixels. NOT detailed illustrations. NO scenery, NO background ornaments, NO round medallions, NO circular frames, NO elaborate engravings, NO text or numbers, NO grid lines, NO labels, NO cast shadows on background, NO decorative particles.
BACKGROUND: one perfectly flat saturated magenta #FF00FF chroma-key background across the whole sheet, including enclosed holes. Never use magenta or pink in the foreground. No checkerboard. All icons entirely separated by ample magenta empty space.
LAYOUT: center each icon at its exact cell center. Each icon occupies at most 65 percent of the cell width AND height. Do not overlap cells. Keep consistent visual weight. Front or slight three-quarter view, single primary object per cell. Use strong ivory highlights so the silhouette reads on a dark game UI. Simplify any little detail aggressively.
CELL CONTENTS (reading order):
'''
    entries = []
    for i, n in enumerate(group):
        prompt += f"Cell row {i // cols + 1}, column {i % cols + 1}: {subjects[n['icon']]}.\n"
        entries.append(dict(id=n['id'], name=texts[n['id']]['name'], icon=n['icon'], desc=texts[n['id']]['desc'], subject=subjects[n['icon']], row=i // cols, col=i % cols))
    target = OUT / f"{reg['id']}.txt"
    target.write_text(prompt, encoding='utf-8')
    sheets.append(dict(region=reg['id'], color=reg['color'], rows=rows, cols=cols, prompt=str(target), entries=entries))
(OUT / 'mapping.json').write_text(json.dumps(sheets, ensure_ascii=False, indent=2), encoding='utf-8')
print(f'{len(nodes)} biểu tượng, {len(sheets)} tấm: ' + ', '.join(f"{s['region']} {s['rows']}x{s['cols']}" for s in sheets))
