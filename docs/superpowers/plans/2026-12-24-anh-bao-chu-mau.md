# Ảnh Báo, Chu Mẫu, U Minh Lộc Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Thêm ba loài yêu (Ảnh Báo nhảy ra sau, Chu Mẫu gọi nhện con giữa đội, U Minh Lộc lập trận chậm hồi tuyệt kĩ) và nhện con, có đòn thường riêng, hình, chữ và lịch xuất hiện từ đợt 5.

**Architecture:** Luật nằm ở file mới `scripts/yeu_skills.gd` (hàm static nhận `b` = Battle, như `actives.gd`), `battle.gd` chỉ gọi. Trạng thái giữ ngay trên dict yêu/đệ tử. Hình nền sân và dấu trạng thái ở file mới `scripts/elite_fx.gd`; vệt đòn thường thêm vào `scripts/yeu_fx.gd`.

**Tech Stack:** Godot 4.7 / GDScript, Python 3.12 + Pillow (không cần OpenCV).

Thiết kế: `docs/superpowers/specs/2026-12-24-anh-bao-chu-mau-design.md`.

---

## Quy ước chung

- **Không commit** cho tới khi người dùng yêu cầu. Cây làm việc có thay đổi của người khác (`battle.gd`, `vi.po`, `en.po`, `CLAUDE.md`, `docs/balance.md`, `ui_board.gd`, `dial_*.gd`…): không hoàn tác, không định dạng lại, đọc lại file ngay trước khi sửa.
- Tuyệt đối không chạy `balance.gd`, `tree_ablation.gd`, `passive_power.gd`, `VK_FULL=1`.
- Mọi lệnh chạy từ `D:\projects\VanKiep` bằng Bash, timeout 180 giây:

```bash
GD="/c/Users/KienBui/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"
PY=/c/Users/KienBui/AppData/Local/Programs/Python/Python312/python.exe
t() { timeout 180 "$GD" --headless --path godot -s "res://tests/$1.gd"; }
```

## Bản đồ file

| File | Việc |
|---|---|
| `tools/anim_tinh_anh.py` (mới) | Xuất ảnh tĩnh + sheet `idle/walk/strike/scratch` |
| `godot/scripts/yeu_skills.gd` (mới) | Luật nhảy, gọi con, lập trận, hiệu ứng đòn thường |
| `godot/scripts/elite_fx.gd` (mới) | Vẽ vệt báo, đất nứt, trận, khói, dấu trạng thái |
| `godot/tests/elite_test.gd` (mới) | Test luật bốn loài |
| `godot/scripts/data.gd` | `ENEMY`, `ENEMY_ROLE`, `WAVES`, `group_count` |
| `godot/scripts/battle.gd` | Điểm gọi `YeuSkills`, `_enemy_target`, `_lose`, `tame` |
| `godot/scripts/battle_view.gd` | Lật mặt, cung nhảy, âm, gọi `EliteFx` |
| `godot/scripts/yeu_fx.gd` | Mã đòn thường 9–12 |
| `godot/locale/vi.po`, `en.po` | Tên, mô tả, nhật ký |
| `godot/tests/sim_test.gd`, `fx_test.gd` | Bài "không nhảy", bảng loài, mã đòn |

So với thiết kế, hai chỗ gọn hơn: bước đi dùng một sheet `walk` (khai `"gait": "walk"` như `bang_lang`) thay cho cả `walk` và `move`; test luật nằm ở `elite_test.gd` để `sim_test.gd` không phình thêm.

---

### Task 1: Ảnh tĩnh và hoạt ảnh

**Files:**
- Create: `tools/anim_tinh_anh.py`
- Create: `godot/assets/enemies_chibi/{anh_bao,chu_mau,u_minh_loc}.png`, `godot/assets/anim/<tên>_{idle,walk,strike,scratch}.png/.json`

- [ ] **Step 1: Viết công cụ**

```python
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


def build(name: str) -> None:
    n, legs, scratch = SPEC[name]
    im = still(name, n)
    im.save(DEST / f'{name}.png')
    rig = ma._rig(im.getchannel('A').point(lambda v: 255 if v >= 24 else 0))
    rig.update(facing=-1, legs=legs)

    def clip(kind, count, fps, amp, fn, loop, span):
        ma.write(f'{name}_{kind}', [ma._warp(im, rig, i / span, amp, offset=fn) for i in range(count)], fps, loop)

    clip('idle', 24, 12, ma.IDLE_AMP, ma._idle_offset, True, 24)
    clip('walk', 32, 48, ma.WALK_AMP, ma._walk_offset, True, 32)
    clip('strike', 24, 54, STRIKE, strike_offset, False, 23)
    if scratch:
        clip('scratch', 24, 54, SCRATCH, strike_offset, False, 23)


if __name__ == '__main__':
    for nm in sys.argv[1:] or [k for k in SPEC if (SRC / f'{k}_goc_lon.png').exists()]:
        build(nm)
```

- [ ] **Step 2: Chạy và xem ảnh**

Run: `$PY tools/anim_tinh_anh.py`
Expected: 10 dòng `<tên>_<kiểu>: … khung`. Mở `godot/assets/enemies_chibi/chu_mau.png` và ba sheet `*_strike.png`: không còn mẩu chân thừa giữa thân, hình không chạm mép khung.

- [ ] **Step 3: Import có mipmap**

```bash
"$GD" --headless --path godot --import
for n in anh_bao chu_mau u_minh_loc; do
  sed -i 's#mipmaps/generate=false#mipmaps/generate=true#' godot/assets/enemies_chibi/$n.png.import godot/assets/anim/${n}_*.png.import
done
"$GD" --headless --path godot --import
grep -L "mipmaps/generate=true" godot/assets/enemies_chibi/{anh_bao,chu_mau,u_minh_loc}.png.import godot/assets/anim/{anh_bao,chu_mau,u_minh_loc}_*.png.import
```

Expected: lệnh cuối không in gì.

---

### Task 2: Dữ liệu loài, số lượng cố định, chữ

**Files:**
- Create: `godot/tests/elite_test.gd`, `godot/scripts/yeu_skills.gd`
- Modify: `godot/scripts/data.gd` (`ENEMY`, `ENEMY_ROLE`, `group_count`), `godot/scripts/yeu_fx.gd:28`, `godot/locale/vi.po`, `godot/locale/en.po`

- [ ] **Step 1: Viết test thất bại**

`godot/tests/elite_test.gd`:

```gdscript
extends SceneTree
## Yêu mới: Ảnh Báo, Chu Mẫu, U Minh Lộc, nhện con.
## Chạy: godot --headless --path godot -s res://tests/elite_test.gd

const VK = preload("res://scripts/data.gd")
const Game = preload("res://scripts/game.gd")
const Battle = preload("res://scripts/battle.gd")
const YS = preload("res://scripts/yeu_skills.gd")

var fails := 0
var VERBOSE := OS.get_environment("VK_VERBOSE") != ""


func check(cond: bool, name: String) -> void:
	if cond:
		if VERBOSE: print("  PASS ", name)
	else:
		fails += 1
		print("  FAIL ", name)


## Trận trống: n Thể tu không bị động đứng ở pos 1,0 / 2,5 / 4,0…, không gây sát thương, máu rất nhiều.
func arena(n := 3) -> Object:
	var g = Game.new(900)
	g.wave = 16
	g.veins = 99
	g.units.clear()
	for i in n:
		var u = g.make_unit("the")
		u.skills = {}
		u.pos = 1.0 + 1.5 * i
		u.row = 1.0
		g.units.append(u)
	var b = g.begin_battle()
	b.q.clear()
	for u in b.units:
		u.dmg = 0.0
		u.hp = 1e6
		u.max_hp = 1e6
	return b


func put(b, type: String, pos: float, el := "Mộc", row := 1.0) -> Dictionary:
	return b.spawn({"type": type, "el": el, "row": row}, pos)


func test_data() -> void:
	print("== Dữ liệu")
	for t in ["anh_bao", "chu_mau", "u_minh_loc", "nhen_con"]:
		check(VK.ENEMY.has(t) and VK.ENEMY_ROLE.has(t), "%s có chỉ số và vai trò" % t)
		check(VK.tex(VK.enemy_tex(t)) != null, "%s có ảnh" % t)
		check(VK.enemy_name(t) != "" and VK.enemy_desc(t) != "", "%s có tên và mô tả" % t)
	for t in ["chu_mau", "u_minh_loc"]:
		check(VK.group_count([t, "Thổ", 2], 28, 1.6) == 2, "%s không nhân số lượng" % t)
	check(VK.group_count(["anh_bao", "Mộc", 1], 26) == 5, "Ảnh Báo nhân số lượng như yêu thường")


func _init() -> void:
	Game.STAT_ROLL = false
	Game.BOON_ON = false
	Battle.TK_ON = false
	Battle.HURT_CDR = 0.0
	test_data()
	print("XONG elite_test: ", "ĐẠT" if fails == 0 else "%d FAIL" % fails)
	quit(1 if fails > 0 else 0)
```

`godot/scripts/yeu_skills.gd` (khung tối thiểu để test nạp được):

```gdscript
extends RefCounted
## Luật riêng của Ảnh Báo (nhảy ra sau), Chu Mẫu (gọi nhện con), U Minh Lộc (trận chậm hồi tuyệt kĩ), nhện con.
## Hàm static nhận b = Battle; trạng thái giữ trên dict yêu / đệ tử. Tất định.

const VK = preload("res://scripts/data.gd")
const Txt = preload("res://scripts/text.gd")
const Actives = preload("res://scripts/actives.gd")
const EPS := 1e-6
```

- [ ] **Step 2: Chạy, xác nhận thất bại**

Run: `t elite_test`
Expected: nhiều dòng FAIL hoặc lỗi thiếu khoá `anh_bao`.

- [ ] **Step 3: Thêm dữ liệu**

`data.gd`, chèn vào `ENEMY` ngay sau dòng `"vu"`:

```gdscript
	# 2026-12-24: luật ở yeu_skills.gd. "fixed" = số lượng không nhân theo đợt / yêu triều. nhen_con chỉ do Chu Mẫu gọi.
	"anh_bao": {"hp": 14.0, "sp": 2.2, "dmg": 5.0, "aspd": 1.1, "range": 0.8, "gait": "walk", "attack": "strike", "tex": A + "enemies_chibi/anh_bao.png", "size": 64.0, "leap": true},
	"chu_mau": {"hp": 130.0, "sp": 0.6, "dmg": 5.0, "aspd": 0.5, "range": 3.0, "gait": "walk", "attack": "strike", "tex": A + "enemies_chibi/chu_mau.png", "size": 120.0, "gap": 1.0, "ai": "range", "fixed": true, "brood": true},
	"u_minh_loc": {"hp": 100.0, "sp": 0.7, "dmg": 4.0, "aspd": 0.5, "range": 2.8, "gait": "walk", "attack": "strike", "tex": A + "enemies_chibi/u_minh_loc.png", "size": 150.0, "gap": 1.0, "ai": "range", "fixed": true, "array": true},
	"nhen_con": {"hp": 5.0, "sp": 1.8, "dmg": 2.0, "aspd": 1.0, "range": 0.8, "gait": "walk", "attack": "strike", "tex": A + "enemies_chibi/nhen_con.png", "size": 36.0, "alt": "chu_mau"},
```

`ENEMY_ROLE`, trước dòng boss:

```gdscript
	"anh_bao": "nhanh", "chu_mau": "ho_tro", "u_minh_loc": "ho_tro", "nhen_con": "chu_luc",
```

`group_count`, thay điều kiện đầu:

```gdscript
	if is_boss(g[0]) or bool(ENEMY[g[0]].get("fixed", false)):
		return int(g[2])
```

`yeu_fx.gd` dòng `ATK`, thêm vào cuối dict (hình riêng làm ở Task 9; trước đó `fx_test` cần khoá có mặt): `, "anh_bao": 0, "chu_mau": 5, "u_minh_loc": 5, "nhen_con": 0`.

- [ ] **Step 4: Thêm chữ**

`vi.po`: mỗi khoá đặt cạnh nhóm cùng tiền tố (`enemy.vu`, `name.enemy.vu`, `log.boss_summon`).

```po
msgid "enemy.anh_bao"
msgstr "Tới gần đội thì thu mình 0,5 giây rồi nhảy qua hàng trước, vồ người đứng sau cùng (150% công) và bám đánh người đó. Mỗi con nhảy một lần; choáng, khiêu khích hoặc giam giữ lúc thu mình sẽ chặn cú nhảy. Đòn thường: Song Ảnh Trảo, hai nhát."

msgid "enemy.chu_mau"
msgstr "Tinh anh, đứng xa. Cứ 6 giây gọi 2 nhện con chui lên giữa đội hình, tối đa 4 con còn sống mỗi mẹ. Làm choáng lúc đang gọi thì hủy lượt. Mẹ chết, nhện con vẫn sống. Đòn thường: Triền Ti, giảm 15% tốc đánh trong 2 giây."

msgid "enemy.u_minh_loc"
msgstr "Tinh anh, đứng xa. Cứ 8 giây lập trận U Minh Tỏa Linh giữa đội hình: đệ tử trong trận hồi tuyệt kĩ chậm hơn 40%. Làm choáng thì trận tắt tạm, hạ nó thì trận tan. Đòn thường: U Hỏa, lùi tuyệt kĩ đang hồi 0,3 giây."

msgid "enemy.nhen_con"
msgstr "Do Chu Mẫu gọi lên. Đòn thường: Độc Nha, gây độc 20% công mỗi giây trong 2 giây."

msgid "name.enemy.anh_bao"
msgstr "Ảnh Báo"

msgid "name.enemy.chu_mau"
msgstr "Chu Mẫu"

msgid "name.enemy.u_minh_loc"
msgstr "U Minh Lộc"

msgid "name.enemy.nhen_con"
msgstr "Nhện con"

msgid "log.chu_mau_brood"
msgstr "{enemy} gọi nhện con chui lên giữa đội hình."

msgid "log.minh_tran"
msgstr "{enemy} lập trận U Minh Tỏa Linh."

msgid "log.anh_leap"
msgstr "{enemy} nhảy ra sau đội hình."
```

`en.po`, cùng khoá và vị trí:

```po
msgid "enemy.anh_bao"
msgstr "Near your team it crouches for 0.5s, then leaps over the front line onto the rearmost disciple (150% ATK) and keeps attacking them. Each leaps once; a stun, taunt or confinement while it crouches stops the leap. Basic attack: Twin Shadow Claws, two strikes."

msgid "enemy.chu_mau"
msgstr "Elite that stays at range. Every 6s it calls 2 spiderlings up into the middle of your formation, up to 4 alive per mother. A stun during the call cancels it. Spiderlings survive their mother. Basic attack: Binding Silk, -15% attack speed for 2s."

msgid "enemy.u_minh_loc"
msgstr "Elite that stays at range. Every 8s it lays the Netherworld Array in the middle of your formation: disciples inside recharge their ultimate 40% slower. A stun suspends the array, killing it breaks the array. Basic attack: Nether Flame, delays a recharging ultimate by 0.3s."

msgid "enemy.nhen_con"
msgstr "Called by the Spider Matriarch. Basic attack: Venom Fang, poison for 20% ATK per second over 2s."

msgid "name.enemy.anh_bao"
msgstr "Shadow Leopard"

msgid "name.enemy.chu_mau"
msgstr "Spider Matriarch"

msgid "name.enemy.u_minh_loc"
msgstr "Netherworld Stag"

msgid "name.enemy.nhen_con"
msgstr "Spiderling"

msgid "log.chu_mau_brood"
msgstr "{enemy} calls spiderlings up into your formation."

msgid "log.minh_tran"
msgstr "{enemy} lays the Netherworld Array."

msgid "log.anh_leap"
msgstr "{enemy} leaps behind your formation."
```

- [ ] **Step 5: Chạy lại**

Run: `t elite_test; t fx_test`
Expected: cả hai không FAIL. `locale_test` lúc này còn báo ba khoá `log.*` thừa, hết ở Task 5.

---

### Task 3: Ảnh Báo nhảy

**Files:**
- Modify: `godot/scripts/yeu_skills.gd`, `godot/scripts/battle.gd` (`spawn`, `_enemy_target`, `step`, `tame`), `godot/tests/elite_test.gd`, `godot/tests/sim_test.gd:51-90`

- [ ] **Step 1: Test thất bại**

Thêm vào `elite_test.gd`, gọi `test_leap()` trong `_init` sau `test_data()`:

```gdscript
func test_leap() -> void:
	print("== Ảnh Báo nhảy")
	var b = arena()
	var e = put(b, "anh_bao", 9.0)
	var jumps := 0
	var was := 0
	var tg = null
	var land_ok := false
	for i in 120:
		b.step()
		if int(e.leap) == 2 and was != 2:
			jumps += 1
			tg = YS.rearmost(b.units)
			check(int(e.leap_tg) == int(tg.ord), "Nhắm người sau cùng")
		if int(e.leap) == 3 and was == 2:
			land_ok = float(e.pos) <= float(tg.pos) + 1e-6
		was = int(e.leap)
	check(jumps == 1, "Nhảy đúng một lần (%d)" % jumps)
	check(land_ok, "Đáp sau lưng mục tiêu")
	check(tg != null and b._enemy_target(e, b.units).ord == tg.ord, "Đáp xong bám đúng người đó")
	tg.alive = false
	YS.tick_leap(b, b.units, [e])
	check(int(e.leap_tg) == -1 and b._enemy_target(e, b.units).ord != tg.ord, "Mục tiêu gục: về nhắm người gần nhất")
	for how in ["stun", "taunt", "confine"]:
		var c = arena()
		var x = put(c, "anh_bao", 6.0)
		YS.tick_leap(c, c.units, [x])
		check(int(x.leap) == 1, "Trong 2,5 ô thì thu mình (%s)" % how)
		match how:
			"stun": x.stun_t = 1.0
			"taunt":
				c.units[1].taunt_t = 3.0
				c.units[1].taunt_dur = 3.0
				c.units[1].taunt_r = 9.0
			"confine": c.zones.append({"confine": true, "pos": 6.0, "row": 1.0, "r": 1.0})
		YS.tick_leap(c, c.units, [x])
		check(int(x.leap) == 3 and int(x.leap_tg) == -1, "Hủy nhảy: %s" % how)
	# sát thương lúc đáp = LEAP_MULT × công
	var d = arena(1)
	var y = put(d, "anh_bao", 1.0)
	y.leap_hit = true
	y.leap_tg = d.units[0].ord
	var h0: float = d.units[0].hp
	d.hit(y, d.units[0], y.dmg)
	var one: float = h0 - d.units[0].hp
	var ev: Array = []
	YS.tick_ev(d, ev)
	check(ev.size() == 1 and is_equal_approx(ev[0][2], y.dmg * YS.LEAP_MULT) and one > 0.0, "Đòn đáp 150% công")
	# thuần phục giữa lúc thu mình
	y.leap = 1
	d.tame(d.units[0], y, 3.0)
	check(int(y.leap) == 3, "Thuần phục: hết lượt nhảy")
```

- [ ] **Step 2: Chạy, xác nhận thất bại**

Run: `t elite_test`
Expected: lỗi `leap` / `rearmost` chưa có.

- [ ] **Step 3: Luật trong `yeu_skills.gd`**

```gdscript
## Ảnh Báo
static var LEAP_TRIGGER := 2.5
static var LEAP_WINDUP := 0.5
static var LEAP_AIR := 0.4
static var LEAP_MULT := 1.5


## Trường trạng thái cho mọi yêu, battle.spawn gọi. leap: 0 chờ · 1 thu mình · 2 đang bay · 3 hết lượt / loài khác.
static func init_enemy(e: Dictionary) -> void:
	var d: Dictionary = VK.ENEMY[e.type]
	e.leap = 0 if d.get("leap", false) else 3
	e.leap_t = 0.0
	e.leap_tg = -1 # ord đệ tử đang nhắm
	e.leap_from = Vector2.ZERO
	e.leap_hit = false
	e.leap_n = -1 # bước vừa đáp (chỉ để vẽ nốt cung)
	e.face = -1.0 # hướng mặt, chỉ để vẽ


## Đứng yên, không đánh: thu mình, đang bay.
static func busy(e) -> bool:
	return int(e.get("leap", 3)) in [1, 2]


static func airborne(e) -> bool:
	return int(e.get("leap", 3)) == 2


## Bỏ mọi chiêu đang dở (bị thuần phục).
static func interrupt(e) -> void:
	e.leap = 3
	e.leap_tg = -1
	e.leap_hit = false


static func by_ord(pool: Array, o: int):
	for u in pool:
		if u.alive and int(u.ord) == o:
			return u
	return null


## Đệ tử còn sống đứng sau cùng (pos nhỏ nhất; hoà: ord nhỏ).
static func rearmost(pool: Array):
	var best = null
	for u in pool:
		if not u.alive:
			continue
		if best == null or float(u.pos) < float(best.pos) - EPS or (absf(float(u.pos) - float(best.pos)) <= EPS and u.ord < best.ord):
			best = u
	return best


static func confined(b, e) -> bool:
	for z in b.zones:
		if z.get("confine", false) and Vector2(float(e.pos) - float(z.pos), float(e.row) - float(z.row)).length() <= float(z.r) + EPS:
			return true
	return false


## Mỗi bước, trước khi yêu di chuyển.
static func tick_leap(b, pool: Array, foes: Array) -> void:
	for e in foes:
		match int(e.get("leap", 3)):
			0, 1:
				if e.stun_t > 0.0 or Actives.taunter(b, e, pool) != null or confined(b, e):
					e.leap = 3
					continue
				if int(e.leap) == 0:
					var near = b.nearest(e, pool)
					if near != null and b.dist(e, near) <= LEAP_TRIGGER + EPS:
						e.leap = 1
						e.leap_t = LEAP_WINDUP
					continue
				e.leap_t -= b.DT
				if e.leap_t > EPS:
					continue
				var tg = rearmost(pool)
				if tg == null:
					e.leap = 3
					continue
				e.leap = 2
				e.leap_t = LEAP_AIR
				e.leap_tg = int(tg.ord)
				e.leap_from = Vector2(e.pos, e.row)
				e.leap_to = e.leap_from
				b.add_vfx("anh_leap", e.pos, tg.pos, VK.EL_COLOR[e.el], 0.4, e.row, tg.row, e.el)
				b.note(Txt.t("log.anh_leap", {"enemy": e.name}))
			2:
				var tg = by_ord(pool, int(e.leap_tg))
				if tg != null: # bám theo mục tiêu; mục tiêu gục giữa chừng thì đáp ở chỗ cuối cùng
					e.leap_to = Vector2(maxf(0.0, float(tg.pos) - b.eff_gap(e)), float(tg.row))
				e.leap_t -= b.DT
				var k := clampf(1.0 - e.leap_t / LEAP_AIR, 0.0, 1.0)
				var p: Vector2 = (e.leap_from as Vector2).lerp(e.leap_to, k)
				e.pos = p.x
				e.row = p.y
				if e.leap_t <= EPS:
					e.leap = 3
					e.leap_hit = true
					e.leap_n = b.n
					b.add_vfx("anh_land", e.pos, e.pos, VK.EL_COLOR[e.el], 0.4, e.row, e.row, e.el)
			3:
				if int(e.get("leap_tg", -1)) >= 0 and by_ord(pool, int(e.leap_tg)) == null:
					e.leap_tg = -1


## Đầu lượt đánh của yêu: đòn chờ sẵn (đáp đất).
static func tick_ev(b, ev: Array) -> void:
	for e in b.enemies:
		if e.get("leap_hit", false):
			e.leap_hit = false
			var tg = by_ord(b.units, int(e.leap_tg))
			if e.alive and tg != null and b.dist(e, tg) <= float(e.range) + EPS:
				ev.append([e, tg, e.dmg * LEAP_MULT])
				e.cd = 1.0 / float(e.aspd)
```

- [ ] **Step 4: Nối vào `battle.gd`**

Sau dòng preload `Actives`:

```gdscript
const YeuSkills = preload("res://scripts/yeu_skills.gd")
```

`spawn`, ngay trước `ord += 1`: `YeuSkills.init_enemy(e)`.

`_enemy_target`, ngay sau khối `if tn != null: return tn`:

```gdscript
	if int(e.get("leap_tg", -1)) >= 0: # Ảnh Báo đã đáp: bám người bị vồ tới khi gục
		var prey = YeuSkills.by_ord(pool, int(e.leap_tg))
		if prey != null:
			return prey
```

`step`, thay dòng giảm choáng (đang bay thì choáng chờ đáp mới tính giờ):

```gdscript
		if not YeuSkills.airborne(e):
			e.stun_t = maxf(0.0, e.stun_t - DT)
```

`step`, trước `for e in alive_e:` của phần di chuyển: `YeuSkills.tick_leap(self, alive_u, alive_e)`; dòng `continue` đầu vòng đó thêm điều kiện `or YeuSkills.busy(e)`. Một bước vừa đáp vẫn có thể bước tiếp, không sao vì đã sát mục tiêu.

`step`, thay `separate(alive_e)` tới `confine_enemies`:

```gdscript
	var ground := alive_e.filter(func(e): return not YeuSkills.airborne(e) and int(e.get("leap_n", -1)) != n)
	separate(ground)
	keep_gap(alive_u, ground)
	Actives.confine_enemies(zones, ground)
```

`step`, trước `for e in alive_e:` của phần đánh: `YeuSkills.tick_ev(self, ev)`; trong vòng, sau kiểm tra choáng:

```gdscript
		if YeuSkills.busy(e):
			continue
```

Cũng trong vòng, ngay sau `var b = _enemy_target(e, units)`:

```gdscript
		if b != null and not e.boss and absf(float(b.pos) - float(e.pos)) > 0.05:
			e.face = 1.0 if float(b.pos) > float(e.pos) else -1.0 # chỉ để vẽ
```

`tame`, dòng đầu: `YeuSkills.interrupt(e)`.

- [ ] **Step 5: Bài "không nhảy" trong `sim_test.gd`**

Đổi `for w in [10, 20, 30]:` thành `for w in [10, 20, 23, 30]:`, và thay khối `var k := int(e.ord)` … `last[k] = e.pos`:

```gdscript
					var k := int(e.ord)
					var air: bool = int(e.leap) == 2 or int(e.leap_n) == b.n - 1 # Ảnh Báo đang bay / vừa đáp ở bước này
					if last.has(k) and not air:
						var over: float = float(last[k]) - float(e.pos) - (float(e.sp) * Battle.DT + Battle.KEEP_GAP_STEP + Battle.SEP_STEP + 0.1)
						if over > worst:
							worst = over
							worst_txt = "seed %d đợt %d t=%.1f %s %.2f → %.2f" % [500 + sd, w, b.t, e.type, last[k], e.pos]
					last[k] = e.pos
```

(`leap_n` ghi `b.n` lúc đang chạy bước, sau `step()` thì `n` đã tăng 1.)

- [ ] **Step 6: Chạy**

Run: `t elite_test; t sim_test`
Expected: không FAIL.

---

### Task 4: Chu Mẫu gọi nhện con

**Files:**
- Modify: `godot/scripts/yeu_skills.gd`, `godot/scripts/battle.gd` (`step`, `_lose`), `godot/tests/elite_test.gd`

- [ ] **Step 1: Test thất bại** (gọi `test_brood()` trong `_init`)

```gdscript
func kids(b, mom) -> Array:
	return b.enemies.filter(func(e): return e.alive and int(e.mom) == int(mom.ord))


func test_brood() -> void:
	print("== Chu Mẫu")
	var b = arena()
	var e = put(b, "chu_mau", 9.0)
	var c: Vector2 = YS.center(b.units)
	check(is_equal_approx(c.x, 2.5) and is_equal_approx(c.y, 1.0), "Tâm đội = trung bình pos / row")
	for i in 29:
		YS.tick_elite(b)
	check(float(e.brood_c) <= 0.0, "Chưa gọi trước 3 giây")
	YS.tick_elite(b)
	check(float(e.brood_c) > 0.0 and YS.busy(e), "Giây 3: bắt đầu gọi, đứng yên")
	b.units[0].pos = 5.0 # đội dời đi, chỗ gọi không đổi
	for i in 10:
		YS.tick_elite(b)
	var k := kids(b, e)
	check(k.size() == 2 and k.all(func(o): return is_equal_approx(o.pos, 2.5) and o.el == e.el), "Hết 1 giây: 2 nhện con cùng hành tại chỗ đã chốt")
	check(is_equal_approx(absf(k[0].row - k[1].row), 0.8), "Lệch hàng ±0,4")
	for i in 50:
		YS.tick_elite(b)
	check(kids(b, e).size() == 2 and float(e.brood_c) > 0.0, "Lượt kế sau 6 giây")
	for i in 200:
		YS.tick_elite(b)
	check(kids(b, e).size() == YS.BROOD_CAP, "Trần 4 con mỗi mẹ")
	kids(b, e)[0].alive = false
	for i in 11:
		YS.tick_elite(b)
	check(kids(b, e).size() == YS.BROOD_CAP, "Thiếu 1 thì chỉ gọi 1")
	# choáng
	var s = arena()
	var m = put(s, "chu_mau", 9.0)
	for i in 31:
		YS.tick_elite(s)
	m.stun_t = 0.5
	YS.tick_elite(s)
	check(float(m.brood_c) <= 0.0 and is_equal_approx(m.brood_t, YS.BROOD_EVERY) and kids(s, m).is_empty(), "Choáng: hủy lượt, tính lại 6 giây")
	# mẹ chết
	for e2 in b.enemies:
		if int(e2.ord) != int(e.ord) and e2.alive:
			e2.hp = 1e6
	e.hp = 0.0
	b.step()
	check(not e.alive and kids(b, e).size() == YS.BROOD_CAP and b.over == "", "Mẹ chết: con còn sống, trận chưa thắng")
	var v0: int = b.g.veins
	b._lose()
	check(b.g.veins == v0, "Thua: nhện con không trừ linh mạch")
```

- [ ] **Step 2: Chạy, xác nhận thất bại**

Run: `t elite_test`
Expected: lỗi `center` / `tick_elite` chưa có.

- [ ] **Step 3: Luật**

Thêm vào `yeu_skills.gd`:

```gdscript
## Chu Mẫu
static var BROOD_FIRST := 3.0
static var BROOD_EVERY := 6.0
static var BROOD_WINDUP := 1.0
static var BROOD_N := 2
static var BROOD_CAP := 4


## Trung bình pos / row của đệ tử còn sống.
static func center(pool: Array) -> Vector2:
	var s := Vector2.ZERO
	var k := 0
	for u in pool:
		if u.alive:
			s += Vector2(float(u.pos), float(u.row))
			k += 1
	return s / k if k > 0 else Vector2(2.5, 1.0)


## Cuối mỗi bước (sau khi xử lý chết): gọi con, lập trận.
static func tick_elite(b) -> void:
	for e in b.enemies.duplicate():
		if e.alive and e.get("brood", false):
			_brood(b, e)


static func _brood(b, e) -> void:
	if e.stun_t > 0.0:
		if e.brood_c > 0.0:
			e.brood_c = 0.0
			e.brood_t = BROOD_EVERY
		return
	e.brood_t -= b.DT
	var alive: int = b.enemies.filter(func(o): return o.alive and int(o.get("mom", -1)) == int(e.ord)).size()
	if e.brood_c > 0.0:
		e.brood_c -= b.DT
		if e.brood_c > EPS:
			return
		e.brood_c = 0.0
		var num := mini(BROOD_N, BROOD_CAP - alive)
		for i in num:
			var side := 0.0 if num == 1 else lerpf(-0.4, 0.4, float(i) / (num - 1))
			var kid = b.spawn({"type": "nhen_con", "el": e.el, "row": clampf(e.brood_at.y + side, 0.0, 2.0)}, e.brood_at.x)
			kid.mom = int(e.ord)
		b.add_vfx("brood_out", e.brood_at.x, e.brood_at.x, VK.EL_COLOR[e.el], 0.5, e.brood_at.y, e.brood_at.y, e.el)
		return
	if e.brood_t > EPS or alive >= BROOD_CAP or not b.units.any(func(u): return u.alive):
		return
	e.brood_t = BROOD_EVERY
	e.brood_c = BROOD_WINDUP
	e.brood_at = center(b.units)
	b.add_vfx("brood_dig", e.brood_at.x, e.brood_at.x, VK.EL_COLOR[e.el], BROOD_WINDUP, e.brood_at.y, e.brood_at.y, e.el)
	b.note(Txt.t("log.chu_mau_brood", {"enemy": e.name}))
```

`init_enemy`, thêm cuối:

```gdscript
	e.mom = -1 # ord của Chu Mẫu đã gọi con này
	e.brood = bool(d.get("brood", false))
	e.brood_t = BROOD_FIRST
	e.brood_c = 0.0
	e.brood_at = Vector2.ZERO
```

`busy` thành `return int(e.get("leap", 3)) in [1, 2] or float(e.get("brood_c", 0.0)) > 0.0`; `interrupt` thêm `e.brood_c = 0.0`.

`battle.gd`: sau `_vu_heal()` trong `step` thêm `YeuSkills.tick_elite(self)`. Trong `_lose`, vòng yêu còn sống:

```gdscript
		if e.alive or e.get("tamed", false):
			survivors += 1
			if int(e.get("mom", -1)) < 0: # nhện con không trừ linh mạch: số con phụ thuộc trận kéo dài bao lâu
				loss += VK.BOSS_LOSS if e.boss else 1
```

- [ ] **Step 4: Chạy**

Run: `t elite_test`
Expected: không FAIL.

---

### Task 5: Trận U Minh Tỏa Linh

**Files:**
- Modify: `godot/scripts/yeu_skills.gd`, `godot/scripts/battle.gd` (`_enemy_dead`), `godot/tests/elite_test.gd`

- [ ] **Step 1: Test thất bại** (gọi `test_array()` trong `_init`)

```gdscript
func test_array() -> void:
	print("== U Minh Lộc")
	var b = arena()
	b.units[0].pos = 0.0
	b.units[1].pos = 2.5
	b.units[2].pos = 5.0 # tâm 2,5; hai người ngoài cách 2,5 > 1,8
	for u in b.units:
		u["act_next"] = 50.0
	var e = put(b, "u_minh_loc", 9.0)
	for i in 30:
		YS.tick_elite(b)
	check(float(e.array_c) > 0.0 and not e.array_on, "Giây 3: giậm móng, trận chưa mở")
	for i in 10:
		YS.tick_elite(b)
	check(e.array_on, "Hết 1 giây: trận mở")
	b.units[1].act_next = 50.0
	for i in 10:
		YS.tick_elite(b)
	check(is_equal_approx(b.units[1].act_next, 50.4), "Trong trận: 1 giây lùi 0,4 giây")
	check(is_equal_approx(b.units[0].act_next, 50.0) and is_equal_approx(b.units[2].act_next, 50.0), "Ngoài trận không đổi")
	var e2 = put(b, "u_minh_loc", 9.0)
	e2.array_on = true
	e2.array_pos = Vector2(2.5, 1.0)
	b.units[1].act_next = 50.0
	YS.slow_tk(b)
	check(is_equal_approx(b.units[1].act_next, 50.04), "Hai trận không cộng dồn")
	e2.alive = false
	e.stun_t = 1.0
	b.units[1].act_next = 50.0
	YS.slow_tk(b)
	check(is_equal_approx(b.units[1].act_next, 50.0), "Choáng: trận tắt tạm")
	e.stun_t = 0.0
	b.units[1].act_next = 0.0
	YS.slow_tk(b)
	check(is_equal_approx(b.units[1].act_next, 0.0), "Tuyệt kĩ đã hồi xong thì không lùi")
	e.array_c = 0.5
	e.stun_t = 1.0
	YS.tick_elite(b)
	check(float(e.array_c) <= 0.0 and is_equal_approx(e.array_t, YS.ARRAY_EVERY), "Choáng khi giậm: hủy lượt, tính lại 8 giây")
	e.stun_t = 0.0
	b.tame(b.units[0], e, 3.0)
	check(not e.array_on, "Thuần phục: trận tan")
	e.alive = true
	e.array_on = true
	e.hp = 0.0
	b.companions.clear()
	b.step()
	check(not e.alive and not YS.in_array(b, b.units[1]), "Chết: trận tan")
```

- [ ] **Step 2: Chạy, xác nhận thất bại**

Run: `t elite_test`
Expected: lỗi `array_c` / `slow_tk` chưa có.

- [ ] **Step 3: Luật**

```gdscript
## U Minh Lộc
static var ARRAY_FIRST := 3.0
static var ARRAY_EVERY := 8.0
static var ARRAY_WINDUP := 1.0
static var ARRAY_R := 1.8
static var ARRAY_SLOW := 0.4 # mỗi giây trong trận, tuyệt kĩ đang hồi lùi thêm chừng này giây


static func _array(b, e) -> void:
	if e.stun_t > 0.0:
		if e.array_c > 0.0:
			e.array_c = 0.0
			e.array_t = ARRAY_EVERY
		return
	e.array_t -= b.DT
	if e.array_c > 0.0:
		e.array_c -= b.DT
		if e.array_c <= EPS:
			e.array_c = 0.0
			e.array_on = true
			e.array_pos = e.array_at # trận mới thay trận cũ
			b.add_vfx("minh_tran", e.array_at.x, e.array_at.x, VK.EL_COLOR[e.el], 0.5, e.array_at.y, e.array_at.y, e.el)
			b.note(Txt.t("log.minh_tran", {"enemy": e.name}))
		return
	if e.array_t > EPS or not b.units.any(func(u): return u.alive):
		return
	e.array_t = ARRAY_EVERY
	e.array_c = ARRAY_WINDUP
	e.array_at = center(b.units)


## Trận của e đang có tác dụng.
static func array_live(e) -> bool:
	return e.alive and e.get("array_on", false) and e.stun_t <= 0.0


static func in_array(b, u) -> bool:
	for e in b.enemies:
		if array_live(e) and Vector2(float(u.pos), float(u.row)).distance_to(e.array_pos) <= ARRAY_R + EPS:
			return true
	return false


static func slow_tk(b) -> void:
	for u in b.units:
		if u.alive and float(u.get("act_next", -1.0)) > b.t + EPS and in_array(b, u):
			u.act_next = float(u.act_next) + b.DT * ARRAY_SLOW


## Yêu vừa gục (battle._enemy_dead): trận tan.
static func on_dead(b, e) -> void:
	if e.get("array_on", false):
		e.array_on = false
		b.add_vfx("minh_tan", e.array_pos.x, e.array_pos.x, VK.EL_COLOR[e.el], 0.6, e.array_pos.y, e.array_pos.y, e.el)
```

`tick_elite` thành:

```gdscript
static func tick_elite(b) -> void:
	for e in b.enemies.duplicate():
		if e.alive and e.get("brood", false):
			_brood(b, e)
		if e.alive and e.get("array", false):
			_array(b, e)
	slow_tk(b)
```

`init_enemy`, thêm cuối:

```gdscript
	e.array = bool(d.get("array", false))
	e.array_t = ARRAY_FIRST
	e.array_c = 0.0
	e.array_at = Vector2.ZERO
	e.array_pos = Vector2.ZERO
	e.array_on = false
```

`busy` thêm `or float(e.get("array_c", 0.0)) > 0.0`; `interrupt` thêm `e.array_c = 0.0` và `e.array_on = false`. `battle._enemy_dead`, dòng đầu: `YeuSkills.on_dead(self, e)`.

- [ ] **Step 4: Chạy**

Run: `t elite_test; t locale_test`
Expected: không FAIL.

---

### Task 6: Đòn đánh thường

**Files:**
- Modify: `godot/scripts/yeu_skills.gd`, `godot/scripts/battle.gd` (`hit`, `step`), `godot/tests/elite_test.gd`

- [ ] **Step 1: Test thất bại** (gọi `test_basic()` và `test_same()` trong `_init`)

```gdscript
func test_basic() -> void:
	print("== Đòn thường")
	var b = arena(1)
	var u = b.units[0]
	var e = put(b, "anh_bao", 1.6)
	e.leap = 3
	var h: float = u.hp
	b.hit(e, u, e.dmg)
	var full: float = h - u.hp
	h = u.hp
	for i in 4: # nhỏ hơn một nhịp đánh (1/1,1 s)
		b.step()
	check(absf((h - u.hp) - full) < 0.01, "Song Ảnh Trảo: hai nhát đủ 100%% công (%.2f / %.2f)" % [h - u.hp, full])
	# Triền Ti
	var c = put(b, "chu_mau", 9.0)
	u.inv_t = 1.0
	b.hit(c, u, c.dmg, false, -1, true)
	check(is_equal_approx(YS.web_k(u), 1.0), "Miễn / né thì không dính tơ")
	u.inv_t = 0.0
	b.hit(c, u, c.dmg, false, -1, true)
	b.hit(c, u, c.dmg, false, -1, true)
	check(is_equal_approx(YS.web_k(u), 0.85), "Triền Ti −15% tốc đánh, không cộng dồn")
	for i in 20:
		YS.tick_status(b)
	check(is_equal_approx(YS.web_k(u), 1.0), "Hết sau 2 giây")
	# U Hỏa
	var d = put(b, "u_minh_loc", 9.0)
	u["act_next"] = b.t + 20.0
	var a0: float = u.act_next
	b.hit(d, u, d.dmg, false, -1, true)
	b.hit(d, u, d.dmg, false, -1, true)
	check(is_equal_approx(u.act_next, a0 + 0.3), "U Hỏa lùi 0,3 giây, tối đa một lần mỗi giây")
	u["act_next"] = b.t
	u.uh_last = -9.0
	b.hit(d, u, d.dmg, false, -1, true)
	check(is_equal_approx(u.act_next, b.t), "Tuyệt kĩ đã sẵn sàng thì không lùi")
	# Độc Nha
	var k = put(b, "nhen_con", 9.0)
	b.hit(k, u, k.dmg, false, -1, true)
	b.hit(k, u, k.dmg, false, -1, true)
	h = u.hp
	for i in 30:
		YS.tick_status(b)
	check(absf((h - u.hp) - 2.0 * YS.VEN_PCT * k.dmg) < 0.01, "Độc 20% công mỗi giây trong 2 giây, không cộng dồn")


func test_same() -> void:
	print("== Tất định")
	var sig := []
	for r in 2:
		var b = arena(4)
		for s in [["anh_bao", 0.0], ["chu_mau", 1.0], ["u_minh_loc", 2.0]]:
			put(b, s[0], 9.0, "Thủy", s[1])
		for i in 250:
			b.step()
		sig.append(str(b.enemies.map(func(e): return [e.type, e.pos, e.row, e.hp])) + str(b.units.map(func(u): return [u.pos, u.hp])))
	check(sig[0] == sig[1], "Cùng trận hai lần cho kết quả giống nhau")
```

- [ ] **Step 2: Chạy, xác nhận thất bại**

Run: `t elite_test`
Expected: lỗi `web_k` / `tick_status` chưa có.

- [ ] **Step 3: Luật**

```gdscript
## Hiệu ứng kèm đòn thường
static var CLAW_GAP := 0.1 # giây giữa hai nhát Song Ảnh Trảo
static var WEB_SLOW := 0.15
static var WEB_DUR := 2.0
static var FLAME_DELAY := 0.3
static var FLAME_CD := 1.0
static var VEN_PCT := 0.2
static var VEN_DUR := 2.0


## Đòn thường của yêu e lên b (battle.step). Ảnh Báo tách làm hai nhát 50%.
static func basic(e, tgt, ev: Array) -> void:
	if e.type == "anh_bao":
		ev.append([e, tgt, e.dmg * 0.5, false, -1, true])
		e.claw2 = tgt
		e.claw2_t = CLAW_GAP
	else:
		ev.append([e, tgt, e.dmg, false, -1, true])


## Đòn thường trúng thật đệ tử u (đã qua né, miễn, giáp), battle.hit gọi.
static func on_basic_hit(b, e, u) -> void:
	match String(e.type):
		"chu_mau":
			u.web_t = WEB_DUR
		"u_minh_loc":
			if float(u.get("act_next", -1.0)) > b.t + EPS and b.t - float(u.get("uh_last", -9.0)) >= FLAME_CD - EPS:
				u.act_next = float(u.act_next) + FLAME_DELAY
				u.uh_last = b.t
		"nhen_con":
			if float(u.get("ven_t", 0.0)) <= EPS:
				u.ven_next = 1.0 # đang độc thì chỉ kéo dài, giữ nhịp trừ máu
			u.ven_t = VEN_DUR
			u.ven_ps = e.dmg * VEN_PCT
			u.ven_src = e


## Hệ số tốc đánh của đệ tử u do Triền Ti.
static func web_k(u) -> float:
	return 1.0 - WEB_SLOW if float(u.get("web_t", 0.0)) > EPS else 1.0


## Mỗi bước: đếm giờ tơ, trừ máu độc theo nhịp 1 giây (không hiện số).
static func tick_status(b) -> void:
	for u in b.units:
		if not u.alive:
			continue
		u.web_t = maxf(0.0, float(u.get("web_t", 0.0)) - b.DT)
		if float(u.get("ven_t", 0.0)) <= EPS:
			continue
		u.ven_next = float(u.ven_next) - b.DT
		if u.ven_next <= EPS:
			u.ven_next += 1.0
			b._unit_take(u.ven_src, u, float(u.ven_ps))
		u.ven_t = maxf(0.0, float(u.ven_t) - b.DT)
```

`tick_ev`, trong vòng `for e in b.enemies`, thêm:

```gdscript
		if e.get("claw2") != null:
			e.claw2_t -= b.DT
			if e.claw2_t <= EPS:
				if e.alive and e.stun_t <= 0.0 and e.claw2.alive:
					ev.append([e, e.claw2, e.dmg * 0.5, false, -1, true])
				e.claw2 = null
```

`init_enemy` thêm `e.claw2 = null` và `e.claw2_t = 0.0`; `interrupt` thêm `e.claw2 = null`.

`battle.gd`:
- `hit`, trong nhánh `if tgt.is_unit:` sau `d = dd`:

```gdscript
		if basic and not src.is_unit:
			YeuSkills.on_basic_hit(self, src, tgt)
```

- `step`, lượt đánh của yêu: thay `ev.append([e, b, e.dmg])` bằng `YeuSkills.basic(e, b, ev)`; ngay trước `YeuSkills.tick_ev(self, ev)` thêm `YeuSkills.tick_status(self)`.
- `step`, tốc đánh đệ tử: dòng `u[ck] = 1.0 / (…)` nhân thêm `* YeuSkills.web_k(u)` vào trong ngoặc mẫu số; dòng `u.cd = HEAL_CD / (…)` cũng vậy.

- [ ] **Step 4: Chạy**

Run: `t elite_test; t sim_test; t passive_test; t active_test`
Expected: không FAIL.

---

### Task 7: Lịch xuất hiện

**Files:**
- Modify: `godot/scripts/data.gd` (`WAVES` và chú thích phía trên), `godot/tests/elite_test.gd`

- [ ] **Step 1: Test thất bại** (gọi `test_waves()` trong `_init`)

```gdscript
func test_waves() -> void:
	print("== Lịch xuất hiện")
	var at := {}
	for w in range(1, VK.WAVES.size() + 1):
		var types: Array = VK.WAVES[w - 1].map(func(g): return g[0])
		check(types.size() <= 3, "Đợt %d tối đa 3 nhóm" % w)
		for t in ["anh_bao", "chu_mau", "u_minh_loc"]:
			if types.has(t):
				at.get_or_add(t, []).append(w)
				check(not types.has("vu") and not types.any(func(x): return VK.is_boss(x)), "Đợt %d: không chung Yêu Vu / boss" % w)
		check(not types.has("nhen_con"), "Nhện con không xếp vào đợt")
	check(at == {"anh_bao": [5, 9, 16, 23, 26], "u_minh_loc": [7, 13, 18, 25], "chu_mau": [11, 21, 28]}, "Đúng lịch: %s" % at)
	check(VK.wave_els(9) == ["Kim"], "Đợt 9 vẫn đơn hành Kim")
```

- [ ] **Step 2: Chạy, xác nhận thất bại**

Run: `t elite_test`
Expected: FAIL "Đúng lịch".

- [ ] **Step 3: Sửa `WAVES`** (thay đúng 12 dòng, giữ các dòng khác)

```gdscript
	[["quy", "Thổ", 2], ["ho", "Hỏa", 3, 1], ["anh_bao", "Mộc", 1, 1]], # 5: dạy Ảnh Báo
	[["ngoc_quy", "Mộc", 2], ["u_minh_loc", "Thủy", 1], ["lang", "Hỏa", 3, 1]], # 7: dạy U Minh Lộc
	[["lang", "Kim", 6], ["kim_ho", "Kim", 3, 1], ["anh_bao", "Kim", 1, 1]], # 9 ★ đơn hành Kim
	[["hoa_ho", "Hỏa", 5], ["quy", "Thủy", 2], ["chu_mau", "Thổ", 1]], # 11: dạy Chu Mẫu
	[["quy", "Kim", 4], ["hoa_ho", "Hỏa", 4], ["u_minh_loc", "Thổ", 1]], # 13
	[["ho", "Mộc", 6], ["ngoc_quy", "Thổ", 3, 1], ["anh_bao", "Mộc", 1, 1]], # 16
	[["ho", "Mộc", 6], ["nha", "Kim", 3], ["u_minh_loc", "Thổ", 1]], # 18
	[["quy", "Thủy", 4], ["tu_lang", "Kim", 5], ["chu_mau", "Thủy", 1]], # 21
	[["tu_lang", "Hỏa", 6], ["nha", "Kim", 4, 1], ["anh_bao", "Kim", 1, 1]], # 23
	[["ho", "Thổ", 7], ["ngoc_quy", "Mộc", 4], ["u_minh_loc", "Thủy", 1]], # 25
	[["tu_lang", "Kim", 6], ["thi", "Thủy", 4, 1], ["anh_bao", "Thủy", 1, 1]], # 26
	[["bang_lang", "Thủy", 7], ["nha", "Thổ", 4, 1], ["chu_mau", "Thủy", 2]], # 28
```

Số ở đầu chú thích là số đợt. Chú thích phía trên `WAVES` thêm: `## 2026-12-24: Ảnh Báo từ đợt 5, U Minh Lộc từ 7, Chu Mẫu từ 11; hai loài sau không đi cùng Yêu Vu.`

- [ ] **Step 4: Chạy**

Run: `t elite_test; t sim_test; t ui_test; t wiki_test`
Expected: không FAIL. Bài cũ nào so sánh thành phần của một trong 12 đợt trên thì sửa số mong đợi theo bảng mới, không nới điều kiện.

---

### Task 8: Hình trên sân

**Files:**
- Create: `godot/scripts/elite_fx.gd`
- Modify: `godot/scripts/yeu_skills.gd` (`arc`), `godot/scripts/battle_view.gd` (`_draw_enemy`, chỗ gọi `_yeu.draw_floor`, chỗ gọi `_draw_tk_bar`, bảng âm quanh dòng 598), `godot/tests/elite_test.gd`

- [ ] **Step 1: Test cung nhảy** (gọi `test_arc()` trong `_init`)

```gdscript
func test_arc() -> void:
	print("== Cung nhảy (chỉ hình)")
	var e := {"leap": 2, "leap_t": 0.2, "leap_n": -1}
	check(is_equal_approx(YS.arc(e, 10, 1.0), 1.0), "Giữa đường bay: cao nhất")
	e.leap = 3
	e.leap_t = 0.0
	e.leap_n = 9
	check(YS.arc(e, 10, 0.0) > 0.0 and is_zero_approx(YS.arc(e, 10, 1.0)), "Bước vừa đáp vẽ nốt phần rơi")
	check(is_zero_approx(YS.arc(e, 11, 0.0)), "Sau đó đứng đất")
```

Run: `t elite_test`. Expected: lỗi `arc` chưa có.

- [ ] **Step 2: Thêm vào `yeu_skills.gd`**

```gdscript
## Độ cao cú nhảy 0..1 để vẽ; bn = battle.n (đã tăng sau step), alpha = nội suy giữa hai bước.
static func arc(e, bn: int, alpha: float) -> float:
	if int(e.get("leap", 3)) != 2 and int(e.get("leap_n", -1)) != bn - 1:
		return 0.0
	return sin(PI * clampf((LEAP_AIR - float(e.leap_t) - 0.1 * (1.0 - alpha)) / LEAP_AIR, 0.0, 1.0))
```

- [ ] **Step 3: `elite_fx.gd`**

```gdscript
extends RefCounted
## Hình trên mặt sân và dấu trạng thái của Ảnh Báo / Chu Mẫu / U Minh Lộc. Chỉ đọc trạng thái trận, không sửa.
## v = battle_view (đang trong _draw).

const YS = preload("res://scripts/yeu_skills.gd")
const NETHER := Color("35e6c8")
const BROOD := Color("b06bff")
const INK := Color(0.07, 0.06, 0.12)


## Vòng elip bán kính r ô trên mặt sân.
static func _ring(v, p: Vector2, r: float, col: Color, w: float, spin := 0.0, dash := 0) -> void:
	var c := Vector2(v.xp(p.x), v.gy(p.y))
	var k := Vector2(76.0 * r, (v.gy(1.5) - v.gy(0.5)) * r)
	if dash == 0:
		var pts := PackedVector2Array()
		for i in 65:
			pts.append(c + k * Vector2.from_angle(i * TAU / 64.0))
		v.draw_polyline(pts, col, w, true)
		return
	for j in dash:
		var pts := PackedVector2Array()
		for i in 7:
			pts.append(c + k * Vector2.from_angle(spin + (j + i / 6.0 * 0.6) * TAU / dash))
		v.draw_polyline(pts, col, w, true)


static func _disc(v, p: Vector2, r: float, col: Color) -> void:
	var c := Vector2(v.xp(p.x), v.gy(p.y))
	var k := Vector2(76.0 * r, (v.gy(1.5) - v.gy(0.5)) * r)
	var pts := PackedVector2Array()
	for i in 48:
		pts.append(c + k * Vector2.from_angle(i * TAU / 48.0))
	v.draw_colored_polygon(pts, col)


static func draw_floor(v) -> void:
	v._xf(Vector2.ZERO)
	var b = v.battle
	for e in b.enemies:
		if not e.alive:
			continue
		if int(e.get("leap", 3)) == 1: # vệt báo dưới chân người sắp bị vồ
			var tg = YS.rearmost(b.units)
			if tg != null:
				var f := 1.0 - clampf(float(e.leap_t) / YS.LEAP_WINDUP, 0.0, 1.0)
				_disc(v, Vector2(tg.pos, tg.row), 0.42, Color(INK, 0.35 * f))
				_ring(v, Vector2(tg.pos, tg.row), lerpf(0.9, 0.42, f), Color(0.95, 0.35, 0.3, 0.9), 2.5)
		if float(e.get("brood_c", 0.0)) > 0.0:
			var f := 1.0 - float(e.brood_c) / YS.BROOD_WINDUP
			_disc(v, e.brood_at, 0.55 * f, Color(BROOD, 0.28))
			var c := Vector2(v.xp(e.brood_at.x), v.gy(e.brood_at.y))
			for i in 7: # vết nứt gãy khúc toả ra
				var d := Vector2.from_angle(i * TAU / 7.0 + 0.3) * Vector2(1.0, 0.38)
				var mid := c + d * 24.0 * f + Vector2(4.0 if i % 2 else -4.0, 2.0)
				var line := PackedVector2Array([c, mid, c + d * 50.0 * f])
				v.draw_polyline(line, Color(INK, 0.9), 5.0, true)
				v.draw_polyline(line, Color(BROOD, 0.5 + 0.5 * f), 2.0, true)
		if float(e.get("array_c", 0.0)) > 0.0:
			_ring(v, e.array_at, YS.ARRAY_R, Color(NETHER, 0.25 + 0.4 * (1.0 - float(e.array_c) / YS.ARRAY_WINDUP)), 2.0, v.clock * 0.6, 12)
		if e.get("array_on", false):
			var a := 1.0 if e.stun_t <= 0.0 else 0.25
			_disc(v, e.array_pos, YS.ARRAY_R, Color(NETHER, 0.10 * a))
			_ring(v, e.array_pos, YS.ARRAY_R, Color(NETHER, 0.8 * a), 2.5)
			_ring(v, e.array_pos, YS.ARRAY_R * 0.86, Color(NETHER, 0.6 * a), 3.0, v.clock * 0.5, 16)
			_ring(v, e.array_pos, YS.ARRAY_R * 0.5, Color(NETHER, 0.5 * a), 2.0, -v.clock * 0.8, 6)
	for x in b.vfx: # khói nhảy / đáp, đất tung, trận mở / vỡ
		var kd := String(x.kind)
		if not kd in ["anh_leap", "anh_land", "brood_out", "minh_tran", "minh_tan"]:
			continue
		var f := clampf(1.0 - float(x.life) / float(x.max), 0.0, 1.0)
		var p := Vector2(float(x.from), float(x.fr))
		if kd == "minh_tran":
			_ring(v, p, YS.ARRAY_R * f, Color(NETHER, 1.0 - f), 5.0)
			continue
		var wide := YS.ARRAY_R * 76.0 if kd == "minh_tan" else 34.0
		var col: Color = NETHER if kd == "minh_tan" else (BROOD.darkened(0.45) if kd == "brood_out" else INK)
		var c := Vector2(v.xp(p.x), v.gy(p.y))
		for i in 14:
			var d := Vector2.from_angle(i * 2.4) * Vector2(1.0, 0.36) * wide * (0.6 + 0.4 * sin(i * 7.0))
			var q := c + d * (1.0 if kd == "minh_tan" else sqrt(f)) - Vector2(0, 26.0 * f)
			v.draw_circle(q, (3.0 + i % 4) * (1.0 - f) + 0.5, Color(col, 0.75 * (1.0 - f)), true, -1.0, true)


## Dấu cạnh thanh máu đệ tử: tơ (dính Triền Ti), giọt độc (Độc Nha), xích trên thanh hồi tuyệt kĩ (trong trận).
static func unit_marks(v, u, track: Rect2, a: float) -> void:
	if not u.alive:
		return
	var p := Vector2(track.end.x + 7.0, track.get_center().y)
	if float(u.get("web_t", 0.0)) > 0.0:
		for i in 3:
			var d := Vector2.from_angle(i * PI / 3.0) * 4.5
			v.draw_line(p - d, p + d, Color(0.93, 0.87, 1.0, a), 1.2, true)
		v.draw_arc(p, 3.0, 0, TAU, 12, Color(0.93, 0.87, 1.0, a), 1.0, true)
		p.x += 11.0
	if float(u.get("ven_t", 0.0)) > 0.0:
		v.draw_circle(p + Vector2(0, 1), 3.0, Color(0.72, 0.35, 1.0, a), true, -1.0, true)
		v.draw_colored_polygon(PackedVector2Array([p + Vector2(-2.4, 0), p + Vector2(0, -5), p + Vector2(2.4, 0)]), Color(0.72, 0.35, 1.0, a))
	if YS.in_array(v.battle, u):
		var y := track.end.y + 3.5
		for i in 5:
			v.draw_arc(Vector2(lerpf(track.position.x + 4.0, track.end.x - 4.0, i / 4.0), y), 3.0, 0, TAU, 10, Color(NETHER, 0.85 * a), 1.2, true)
```

- [ ] **Step 4: Nối vào `battle_view.gd`**

Khai cạnh các preload khác: `const EliteFx = preload("res://scripts/elite_fx.gd")` và `const YeuSkills = preload("res://scripts/yeu_skills.gd")`.

Sau `_yeu.draw_floor(self)`: `EliteFx.draw_floor(self)`. Sau dòng gọi `_draw_tk_bar(u, hp_track…)`: `EliteFx.unit_marks(self, u, hp_track, a)`.

`_draw_enemy`:

```gdscript
	# ngay sau var by := gy(depth)
	var face: float = float(e.get("face", -1.0)) if not e.boss else -1.0 # sprite gốc nhìn trái
	# thay cx -= 14.0 * reach
			cx += 14.0 * reach * face
	# thay hai dòng "if e.alive: cx += _spawn_dx(...)"
	if e.alive and int(e.get("mom", -1)) >= 0: # nhện con trồi lên từ đất
		sz *= lerpf(0.25, 1.0, clampf(sa / 0.3, 0.0, 1.0))
	elif e.alive:
		cx += _spawn_dx(e, sa, sz, cx) # chạy vào từ ngoài mép phải
	# ngay sau khối if d.has("gait"): _rot += … (trước var howl)
	lift += YeuSkills.arc(e, battle.n, alpha) * 78.0 * s
	if int(e.get("leap", 3)) == 1: # thu mình
		_sq *= Vector2(1.10, 0.80)
	if face > 0.0:
		_sq.x = -_sq.x
		_rot = -_rot
```

Bảng âm (cạnh `"thi_boom":`):

```gdscript
		"anh_leap": snd("claw", 0.6, -4.0)
		"anh_land": snd("punch", 0.9, -4.0)
		"brood_dig": snd("hit_row", 0.5, -6.0)
		"brood_out": snd("claw", 1.4, -4.0)
		"minh_tran": snd("ult", 0.6, -6.0)
		"minh_tan": snd("zap", 0.6, -6.0)
```

- [ ] **Step 5: Kiểm tra**

Run: `for f in elite_fx battle_view; do "$GD" --headless --path godot --check-only -s res://scripts/$f.gd; done; t elite_test; t fx_test; t audio_test`
Expected: không lỗi cú pháp, không FAIL.

---

### Task 9: Vệt đòn thường

**Files:**
- Modify: `godot/scripts/yeu_fx.gd` (`ATK`, `ATK_COL`, `ATK_W`, `_item`, `_place_impacts`, `_draw_atk`), `godot/tests/fx_test.gd`

- [ ] **Step 1: Test thất bại**

`fx_test.gd`, sau vòng `for t in VK.ENEMY: check(YeuFx.ATK.has(t)…`:

```gdscript
	check([YeuFx.ATK.anh_bao, YeuFx.ATK.chu_mau, YeuFx.ATK.u_minh_loc, YeuFx.ATK.nhen_con] == [9, 10, 11, 12], "Bốn loài mới có mã đòn riêng")
	check(YeuFx.ATK_COL.size() == 13 and YeuFx.ATK_W.size() == 13 and YeuFx.SH_KIND.size() == 13, "Bảng màu / khung / shader đủ 13 mã đòn")
	for kd in YeuFx.RANGED:
		check(YeuFx.MUZZLE.has(kd), "Mã %d bắn xa có điểm phát" % kd)
```

Run: `t fx_test`. Expected: lỗi `SH_KIND` chưa có.

- [ ] **Step 2: Bảng**

`ATK`: đổi bốn mục tạm thành `"anh_bao": 9, "chu_mau": 10, "u_minh_loc": 11, "nhen_con": 12`. Thêm cuối `ATK_COL`: `, Color("c9d4ea"), Color("d9c2ff"), Color("35e6c8"), Color("b45cff")`. Thêm cuối `ATK_W`: `, 190.0, 200.0, 210.0, 150.0`. Dưới đó:

```gdscript
const SH_KIND := [0, 1, 2, 3, 4, 5, 6, 7, 8, 4, 3, 5, 0] # mã đòn → kiểu trong yeu_impact.gdshader
const RANGED := [3, 5, 10, 11]
## Điểm phát so với chân yêu (px demo, khung ATK_W): mỏ, gậy, miệng nhện, giữa hai sừng.
const MUZZLE := {3: Vector2(-92, -92), 5: Vector2(-83, -124), 10: Vector2(-40, -78), 11: Vector2(-43, -160)}
```

- [ ] **Step 3: `_item`, nhánh `"claw", "enemy_bolt"`**

```gdscript
			var kd: int = ATK[String(e.type)]
			if e.get("scratch", false) and kd < 9: # loài mới giữ hình riêng cả khi cào
				kd = 4
			var k: float = 88.0 * view.sc(tr) / 151.0
			var b := Vector2(view.ux(float(v.to)), view.gy(tr)) / k - Vector2(0, 63)
			var side := -1.0 if float(v.from) < float(v.to) else 1.0 # yêu đứng sau lưng: lật hướng
			var it := {"s": 100 + kd, "u": u, "k": k, "b": b, "d": side}
			if kd in RANGED:
				var sz: float = float(view.VK.ENEMY[e.type].size) * view.sc(fr)
				var off: Vector2 = MUZZLE[kd] * Vector2(side, 1.0)
				it.o = (Vector2(view.ex(float(v.from)), view.gy(fr)) + off * sz / ATK_W[kd]) / k
			return it
```

- [ ] **Step 4: `_place_impacts` và `_draw_atk`**

`_place_impacts`: `var ranged := kd in RANGED`; `m.set_shader_parameter("kind", SH_KIND[kd])`.

`_draw_atk`: `var ranged := kd in RANGED`; dòng `_burst(center, …)` thay cả hai chỗ `kd >= 6` bằng `kd in [6, 7, 8]`. Cuối nhánh `if ranged:` thêm:

```gdscript
		if kd == 10 and u >= 0.0: # búi tơ bung thành mạng
			var g := 1.0 - pow(1.0 - clampf(u / 0.22, 0.0, 1.0), 3.0)
			var fade := 1.0 - smoothstep(0.25, 0.5, u)
			for i in 8:
				_stroke(b, b + Vector2.from_angle(i * PI / 4.0) * Vector2(66, 74) * g, Vector2.ZERO, 5, _c, fade)
			for r in [0.45, 0.85]:
				_arc(b, Vector2(66, 74) * g * r, 0.0, TAU, 4, fade)
		elif kd == 11 and u >= 0.0: # vành lửa ma
			for i in 9:
				var q := b + Vector2.from_angle(i * TAU / 9.0 + u * 3.0) * Vector2(52, 58) * sqrt(f)
				_stroke(q, q - Vector2(0, 34.0 * (1.0 - f)), Vector2(6, 0), 12, _c, 1.0 - f)
```

Trước nhánh `else:` cuối:

```gdscript
	elif kd == 9: # Song Ảnh Trảo: hai vệt bắt chéo, lệch 0,1 s
		var d: float = it.d
		for j in [-1, 1]:
			var w := u - (0.1 if j > 0 else 0.0)
			var g := smoothstep(-0.1, 0.05, w)
			var hh := smoothstep(-0.1, 0.0, w) * (1.0 - smoothstep(0.05, 0.24, w))
			var p := b + Vector2(76 * d, 54 * j)
			var q := p.lerp(b + Vector2(-76 * d, -54 * j), g)
			_stroke(p, q, Vector2(0, -16 * j), 30, Color(0.1, 0.09, 0.16), hh * 0.8)
			_stroke(p, q, Vector2(0, -16 * j), 14, _c, hh)
	elif kd == 12: # Độc Nha: hai nanh cắm xuống, bọt độc nổi lên
		for j in [-1, 1]:
			var p := b + Vector2(16 * j, -44)
			_stroke(p, p.lerp(b + Vector2(7 * j, 14), smoothstep(-0.1, 0.02, u)), Vector2(8 * j, 0), 13, _c, h)
		if u >= 0.0:
			for i in 6:
				_arc(b + Vector2(28 * sin(i * 2.4), 10.0 - f * (24.0 + 9.0 * i)), Vector2.ONE * (4.0 + i % 3 * 2.0), 0.0, TAU, 3, 1.0 - f)
```

- [ ] **Step 5: Kiểm tra**

Run: `"$GD" --headless --path godot --check-only -s res://scripts/yeu_fx.gd; t fx_test`
Expected: không FAIL.

---

### Task 10: Xem thật, tài liệu, wiki

**Files:**
- Create: `godot/tests/elite_shot.gd`
- Modify: `godot/tests/sim_test.gd:164-172`, `CLAUDE.md`, `docs/balance.md`, `docs/sprite-dong.md`, `godot/assets/MANIFEST.md`, `wiki/` (sinh ra)

- [ ] **Step 1: Bảng loài trong `sim_test.gd`**

Sau vòng `for species in ["bang_lang", …]`:

```gdscript
	for species in ["anh_bao", "chu_mau", "u_minh_loc"]:
		var acts := ["idle", "walk", "strike"]
		if species == "anh_bao":
			acts.append("scratch")
		for action in acts:
			check(not VK.anim(VK.enemy_tex(species), action).is_empty(), "%s có hoạt ảnh %s" % [species, action])
```

- [ ] **Step 2: Cảnh chụp**

```gdscript
extends SceneTree
## Chụp yêu mới trong trận: godot --path godot --resolution 1920x1080 -s res://tests/elite_shot.gd → user://elite_*.png

const SNAPS := [60, 130, 200, 250, 290, 330, 420, 520]
var main
var f := 0


func _initialize() -> void:
	preload("res://scripts/game.gd").STARTER_UNIT = true
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.run_path = "" # không đụng bản lưu ván thật


func _process(_d: float) -> bool:
	f += 1
	if f == 10:
		main.run_path = ""
		main.start_run()
		var G = main.G
		for s in ["kiem", "loi", "dan"]:
			var u = G.make_unit(s)
			var sp: Vector2 = G.free_spot()
			u.pos = sp.x
			u.row = sp.y
			G.units.append(u)
		G.wave = 16
		main.start_battle()
		var b = main.bview.battle
		b.q.clear()
		for u in b.units:
			u.hp = 1e6
			u.max_hp = 1e6
			u.dmg = 0.1
		b.spawn({"type": "anh_bao", "el": "Mộc", "row": 0.0}, 10.0)
		b.spawn({"type": "chu_mau", "el": "Thổ", "row": 1.0}, 10.0)
		b.spawn({"type": "u_minh_loc", "el": "Thủy", "row": 2.0}, 10.0)
	if f in SNAPS:
		root.get_texture().get_image().save_png("user://elite_%d.png" % f)
	if f > SNAPS[-1]:
		quit()
	return false
```

- [ ] **Step 3: Xem ảnh**

Run: `timeout 120 "$GD" --path godot --resolution 1920x1080 -s res://tests/elite_shot.gd`, rồi mở các ảnh trong `%APPDATA%\Godot\app_userdata\Vận Kiếp Demo\`.
Kiểm: Ảnh Báo bay theo cung và quay mặt sang phải khi ở sau lưng; đất nứt rồi nhện con trồi lên giữa đội; vòng trận dưới chân người; xích trên thanh hồi; tơ/độc cạnh thanh máu; U Minh Lộc không bị cắt sừng ở hàng trên cùng.

- [ ] **Step 4: Tài liệu**

- `CLAUDE.md`: thêm dòng lệnh `elite_test.gd` và dòng bảng chọn test (`yeu_skills.gd` → `elite_test`, `sim_test`); một gạch đầu dòng ở Kiến trúc cho `yeu_skills.gd` / `elite_fx.gd` (núm `LEAP_*`, `BROOD_*`, `ARRAY_*`, `WEB_*`, `FLAME_*`, `VEN_*`; `"fixed"`; `mom` không trừ linh mạch; `e.face` lật mặt); ghi `tools/anim_tinh_anh.py` ở Công cụ asset.
- `docs/balance.md`: mục "Yêu mới (2026-12-24, chưa đo)": ba loài, 12 đợt đổi, tổng máu gốc đợt 5 / 7 / 11 trước và sau, cần đo lại.
- `docs/sprite-dong.md`: cách dùng `tools/anim_tinh_anh.py`.
- `godot/assets/MANIFEST.md`: ba ảnh chibi (Magnific, 2026-12-24; U Minh Lộc dựng bằng `output/2026-12-24_yeu_moi/dung_u_minh_loc.py`) và các sheet.

- [ ] **Step 5: Wiki và chạy tổng**

```bash
"$GD" --headless --path godot -s res://tools/export_wiki.gd
for s in elite_test sim_test passive_test active_test ui_test fx_test audio_test locale_test wiki_test; do echo "== $s"; t $s | tail -3; done
git status --short
```

Expected: chín bộ không FAIL; `git status` chỉ thêm file trong Bản đồ file, asset, wiki và tài liệu.

---

### Task 11: Hình nhện con (sau 7:00 ngày 2026-12-25)

Tới lúc đó `nhen_con` mượn ảnh Chu Mẫu thu nhỏ qua `"alt"`, game vẫn chạy đủ.

**Files:**
- Create: `output/2026-12-24_yeu_moi/nhen_con_goc_lon.png`, `godot/assets/enemies_chibi/nhen_con.png`, `godot/assets/anim/nhen_con_*.png/.json`
- Modify: `godot/tests/sim_test.gd`, `godot/assets/MANIFEST.md`

- [ ] **Step 1: Tạo hình** bằng Magnific (chỉ gửi prompt chữ, không tải ảnh dự án lên), rồi tách nền:

> Full-body chibi baby spider monster, game sprite sticker, real beast spider, eight short legs, oversized round fluffy head, two large glowing violet eyes, two tiny ivory fangs, dark ink-purple fur with cream leg bands, one small gold swirl mark on the abdomen, facing left, three-quarter view, bold ink outline, clean 2D cel shading, plain white background, no shadow, no text.

Lưu thành `nhen_con_goc_lon.png` (nền trong suốt) và cho người dùng xem trước khi dùng.

- [ ] **Step 2: Xuất và import**

```bash
$PY tools/anim_tinh_anh.py nhen_con
"$GD" --headless --path godot --import
sed -i 's#mipmaps/generate=false#mipmaps/generate=true#' godot/assets/enemies_chibi/nhen_con.png.import godot/assets/anim/nhen_con_*.png.import
"$GD" --headless --path godot --import
```

- [ ] **Step 3: Test và wiki**

Trong `sim_test.gd` (Task 10 Step 1) đổi danh sách thành `["anh_bao", "chu_mau", "u_minh_loc", "nhen_con"]` và điều kiện scratch thành `if species in ["anh_bao", "nhen_con"]:`.

Run: `t sim_test; t fx_test; "$GD" --headless --path godot -s res://tools/export_wiki.gd; t wiki_test`
Expected: không FAIL.

---

## Sau khi xong

Báo người dùng là độ khó từ đợt 5 đã đổi và hỏi có chạy `balance.gd` không. Không tự chạy.
