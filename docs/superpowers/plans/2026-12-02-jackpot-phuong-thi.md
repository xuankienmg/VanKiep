# Jackpot + Phường Thị Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ván 6 đợt khá khó; người chơi thắng nhờ jackpot khai quẻ, tính toán hợp tướng, hoặc mua item ở Phường Thị (spec: `docs/superpowers/specs/2026-12-02-jackpot-phuong-thi-design.md`).

**Architecture:** Kinh tế + jackpot sửa trong `game.gd`. Item là dữ liệu (`data/items.json`); module thuần logic mới `scripts/shop.gd` giữ hàng bán, túi đan, món đang hiệu lực và tổng hiệu ứng `eff(stat, sect)`; `game.gd` đọc `eff` khi tính chỉ số, trọng số bàn quay, giá quay, khí vận, thưởng đợt. Hệ cổ vật cũ (`relics`, `pick_relic`, `VK.RELICS`, phase `relic`) bị thay bằng item. Bot dùng chung tách ra `tests/bot.gd`.

**Tech Stack:** Godot 4.7.2 / GDScript, test là SceneTree script in `PASS/FAIL` (không framework).

---

## Quy ước chạy lệnh (PowerShell, từ `D:\VanKiep`)

```powershell
$G="C:\Users\Lenovo\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
```

- Test luật: `& $G --headless --quit-after 300 --path godot -s res://tests/sim_test.gd 2>&1 | Select-String "FAIL|ERROR|SCRIPT"`
- Test UI thuần: `& $G --headless --quit-after 300 --path godot -s res://tests/ui_test.gd 2>&1 | Select-String "FAIL|ERROR|SCRIPT"`
- `--quit-after 300` bắt buộc: lỗi script trong `_init` làm SceneTree không gọi `quit()` và treo mãi.
- Kết quả mong đợi khi xanh: chỉ một dòng `FAILS: 0`.
- **Không stage** các file `godot/assets/**/*.import` (Godot 4.7.2 tự ghi lại khi import, không thuộc thay đổi này).
- GDScript: không dùng `:=` khi vế phải là `Dictionary.get()`/phần tử mảng không định kiểu (lỗi "Cannot infer the type"); dùng `var x: int = ...` hoặc `var x = ...`.

## Bản đồ file

| File | Trách nhiệm |
|---|---|
| `godot/tests/bot.gd` (mới) | bot dùng chung: mua hàng, khai quẻ, hợp thành, đánh |
| `godot/data/items.json` (mới) | danh sách item |
| `godot/scripts/shop.gd` (mới) | Phường Thị: rút hàng, làm mới, mua, túi đan, thời hạn, `eff` |
| `godot/scripts/game.gd` | kinh tế, jackpot (`jackpot_pts`, `set_pts`, `recruit(sect, pts, el)`), `sym_weights`, nối `shop` vào chỉ số / giá / khí vận / thưởng; bỏ hệ cổ vật cũ |
| `godot/scripts/data.gd` | bỏ `RELICS` |
| `godot/scripts/play_ui.gd` | `roll_odds`/`hit_chance` nhận bảng trọng số |
| `godot/scripts/main.gd` | ô Phường Thị, túi đan, thanh hiệu lực, banner JACKPOT, bỏ overlay chọn cổ vật, nút Phế bỏ hiện đúng giá |
| `godot/tests/sim_test.gd`, `ui_test.gd`, `balance.gd` | test mới + dùng `bot.gd` |
| `CLAUDE.md`, spec | cập nhật mô tả |

---

### Task 1: Tách bot dùng chung

**Files:**
- Create: `godot/tests/bot.gd`
- Modify: `godot/tests/sim_test.gd` (hàm `play` cuối file + 3 lời gọi `play(...)` trong khối "Tái lập" / "Bot đơn giản")
- Modify: `godot/tests/balance.gd` (hàm `play`)

- [ ] **Step 1: Tạo `godot/tests/bot.gd`**

```gdscript
extends RefCounted
## Bot dùng chung cho sim_test và balance: (mua hàng) → khai quẻ hết tiền → hợp thành → đánh.
## Tất định: chỉ dùng luồng ngẫu nhiên của Game.

const Game = preload("res://scripts/game.gd")


static func play(s: int, m: Dictionary, do_merge := true):
	var G = Game.new(s, m)
	var guard := 0
	while G.phase != "end" and guard < 50:
		guard += 1
		if G.phase == "relic":
			for r in ["tu", "luyen", "bat"]:
				if not G.relics.has(r):
					G.pick_relic(r)
					break
			continue
		while G.stones >= G.spin_cost() and G.stones > 0:
			G.spin()
		if do_merge:
			merge_all(G)
		var bt = G.begin_battle()
		bt.run_to_end()
		G.finish_wave(bt.over)
	return G


## Hợp người tu vi thấp vào người tu vi cao hơn cho tới khi hết cặp.
static func merge_all(G) -> void:
	var merged := true
	while merged:
		merged = false
		for u in G.units:
			for o in G.units:
				if u.id != o.id and G.can_merge(u.id, o.id) and u.pts >= o.pts:
					G.merge(u.id, o.id)
					merged = true
					break
			if merged:
				break
```

- [ ] **Step 2: sim_test dùng bot**

Trong `godot/tests/sim_test.gd`: thêm sau dòng `const Meta = preload("res://scripts/meta.gd")`:

```gdscript
const Bot = preload("res://tests/bot.gd")
```

Xoá toàn bộ hàm `func play(s: int, m: Dictionary):` ở cuối file (từ dòng `## Bot đơn giản: khai quẻ hết linh thạch...` tới hết file). Thay mọi lời gọi `play(` trong `_init` bằng `Bot.play(` (4 chỗ: `var r1 = play(42, {})`, `var r2 = play(42, {})`, `var r = play(s, {})`, `if play(s, full.mods()).result == "win":`).

- [ ] **Step 3: balance dùng bot**

Trong `godot/tests/balance.gd`: thêm `const Bot = preload("res://tests/bot.gd")` sau `const Meta = ...`. Xoá hàm `func play(s: int, do_merge: bool, md: Dictionary):` cuối file. Đổi dòng `var G = play(s, v[6], full_mods if v[8] else {})` thành:

```gdscript
			var G = Bot.play(s, full_mods if v[8] else {}, v[6])
```

- [ ] **Step 4: Chạy test**

Run: lệnh test luật. Expected: `FAILS: 0`.

- [ ] **Step 5: Commit**

```powershell
git add godot/tests/bot.gd godot/tests/sim_test.gd godot/tests/balance.gd
git commit -m "test: tách bot dùng chung ra tests/bot.gd"
```

---

### Task 2: Kinh tế mới

**Files:**
- Modify: `godot/scripts/game.gd` (hằng gần `TAM_TAI_LINES`; vòng `spin`; `tan_cong`; `finish_wave`)
- Modify: `godot/scripts/data.gd` (mô tả `RELICS.tu`)
- Modify: `godot/scripts/main.gd:954` (nhãn nút Phế bỏ)
- Test: `godot/tests/sim_test.gd`

- [ ] **Step 1: Viết test (thêm trước dòng `print("== Hợp thành & cảnh giới")`)**

```gdscript
	print("== Kinh tế")
	var ge = Game.new(50)
	ge.wave = 1
	var s0: int = ge.stones
	ge.finish_wave("win")
	check(ge.stones == s0 + 12, "Thắng đợt 1: +12 (10 + 2×1)")
	ge.wave = 5
	s0 = ge.stones
	ge.finish_wave("win")
	check(ge.stones == s0 + 20, "Thắng đợt 5: +20 (10 + 2×5)")
	var gd2 = Game.new(51)
	var dz = gd2.recruit("kiem")
	dz.pts = 3
	s0 = gd2.stones
	gd2.tan_cong(dz.id)
	check(gd2.stones == s0 + 6, "Phế bỏ: +2 × tu vi")
	var tam_ok := true
	var tam_seen := false
	for sd in range(1, 400):
		var gt3 = Game.new(sd)
		gt3.stones = 999
		var before: int = gt3.stones
		var cost: int = gt3.spin_cost()
		gt3.spin()
		var n_tam := 0
		for st in gt3.steps:
			if st.hits.size() >= Game.TAM_TAI_LINES:
				n_tam += 1
		if n_tam > 0:
			tam_seen = true
			if gt3.stones != before - cost + Game.TAM_TAI_STONES * n_tam:
				tam_ok = false
	check(tam_seen and tam_ok, "Tam Tài: +5 mỗi bước rơi trúng ≥3 đường")
```

- [ ] **Step 2: Chạy test, xác nhận FAIL**

Run: lệnh test luật. Expected: FAIL ở "Thắng đợt 1", "Phế bỏ", và lỗi `TAM_TAI_STONES` không tồn tại (SCRIPT ERROR).

- [ ] **Step 3: Cài đặt**

`godot/scripts/game.gd` — thay khối:

```gdscript
## Số đường trúng cùng lúc để được Tam Tài Hội Tụ (+2 linh thạch).
const TAM_TAI_LINES := 3
```

bằng:

```gdscript
## Số đường trúng cùng lúc (trong một bước rơi) để được Tam Tài Hội Tụ.
const TAM_TAI_LINES := 3
## Núm kinh tế (static var để bot cân bằng chỉnh thử).
static var TAM_TAI_STONES := 5
static var WAVE_REWARD_BASE := 10
static var WAVE_REWARD_PER := 2
static var DISCARD_PER_PTS := 2
```

Trong `spin()`, thay:

```gdscript
		if h.size() >= TAM_TAI_LINES:
			stones += 2
			add_log("Tam Tài Hội Tụ! +2 linh thạch.")
```

bằng:

```gdscript
		if h.size() >= TAM_TAI_LINES:
			stones += TAM_TAI_STONES
			add_log("Tam Tài Hội Tụ! +%d linh thạch." % TAM_TAI_STONES)
```

Thay hàm `tan_cong`:

```gdscript
func tan_cong(id: int) -> void:
	var u = get_unit(id)
	if u == null:
		return
	remove_unit(id)
	var gain: int = discard_value(u)
	stones += gain
	add_log("Phế bỏ %s (%s): +%d linh thạch." % [VK.SECT[u.sect].name, u.el, gain])


## Linh thạch nhận khi phế bỏ u.
static func discard_value(u) -> int:
	return DISCARD_PER_PTS * int(u.pts)


## Thưởng vượt đợt hiện tại.
func wave_reward() -> int:
	return WAVE_REWARD_BASE + WAVE_REWARD_PER * wave + (3 if relics.has("tu") else 0)
```

Trong `finish_wave`, thay:

```gdscript
	if res == "win":
		var reward := 5 if relics.has("tu") else 4
		stones += reward
```

bằng:

```gdscript
	if res == "win":
		var reward := wave_reward()
		stones += reward
```

`godot/scripts/data.gd`: đổi `"tu": ["Tụ Linh Trận", "Thưởng vượt đợt tăng từ 4 lên 5 linh thạch"],` thành `"tu": ["Tụ Linh Trận", "Thưởng vượt đợt +3 linh thạch"],`.

`godot/scripts/main.gd` — nút Phế bỏ (khoảng dòng 954): đổi `var tc := btn("Phế bỏ +1 ◆", func():` thành:

```gdscript
	var tc := btn("Phế bỏ +%d ◆" % Game.discard_value(u), func():
```

- [ ] **Step 4: Chạy test**

Run: lệnh test luật + test UI. Expected: `FAILS: 0` cả hai.

- [ ] **Step 5: Commit**

```powershell
git add godot/scripts/game.gd godot/scripts/data.gd godot/scripts/main.gd godot/tests/sim_test.gd
git commit -m "feat: kinh tế mới — thưởng đợt 10+2w, Tam Tài +5, phế bỏ +2×tu vi"
```

---

### Task 3: Jackpot khai quẻ

**Files:**
- Modify: `godot/scripts/game.gd` (`recruit`, thêm `jackpot_pts`/`set_pts`, vòng lặp trong `spin`)
- Modify: `godot/scripts/main.gd` (đoạn hiển thị bước rơi, khoảng dòng 1408–1429)
- Test: `godot/tests/sim_test.gd` (thay test "Mỗi đường trúng chiêu mộ đúng một đệ tử")

- [ ] **Step 1: Viết test**

Trong `sim_test.gd`, thay khối từ `gl.stones = 999` tới hết dòng `check(multi_ok and gl.units.size() > u0, "Mỗi đường trúng chiêu mộ đúng một đệ tử")` bằng:

```gdscript
	print("== Jackpot")
	check(Game.jackpot_pts(1) == 1 and Game.jackpot_pts(2) == 3 and Game.jackpot_pts(3) == Game.TRUC_CO_PTS and Game.jackpot_pts(4) == Game.TRUC_CO_PTS and Game.jackpot_pts(5) == Game.KET_DAN_PTS and Game.jackpot_pts(8) == Game.KET_DAN_PTS, "Bảng jackpot: 1/2/3/4/5+ đường → tu vi 1/3/6/6/11")
	check(Game.jackpot_pts(1, true) == Game.KET_DAN_PTS, "Cả bàn cùng môn → Kết Đan")
	var gj = Game.new(60)
	var uj = gj.recruit("kiem", Game.TRUC_CO_PTS)
	check(uj.realm == 1 and uj.skills.has("kiem.a") and uj.skills.has("kiem.b"), "Đệ tử Trúc Cơ từ jackpot có đủ bị động môn mình")
	var uk = gj.recruit("loi", Game.KET_DAN_PTS)
	check(uk.realm == 2 and gj.stats.ket_dan.size() == 1, "Đệ tử Kết Đan từ jackpot tính vào thống kê Kết Đan")
	var jp_ok := true
	var multi_seen := false
	for k in 300:
		var gm = Game.new(1000 + k)
		gm.units.clear()
		gm.stones = 999
		var before: int = gm.units.size()
		gm.spin()
		var count := {}
		var full := {}
		var n_rec := 0
		for st in gm.steps:
			if st.recruits.size() != st.recruit_ids.size():
				jp_ok = false
			n_rec += st.recruits.size()
			for li in st.hits:
				var s: String = st.grid[Game.LINES[li][0]]
				count[s] = int(count.get(s, 0)) + 1
			if st.hits.size() == 8:
				full[st.grid[0]] = true
		if gm.units.size() - before != count.size() or n_rec != count.size():
			jp_ok = false
		for s in count:
			if int(count[s]) >= 2:
				multi_seen = true
			var nu = gm.units.filter(func(x): return x.sect == s)
			if nu.size() != 1 or int(nu[0].pts) != Game.jackpot_pts(int(count[s]), full.has(s)):
				jp_ok = false
	check(jp_ok, "Mỗi môn trúng ra đúng 1 đệ tử, tu vi theo tổng số đường (tính combo)")
	check(multi_seen, "Trong 300 lần quay có môn trúng ≥2 đường")
```

(`gm.units.clear()` cần vì `sim_test` đặt `Game.STARTER_UNIT = true` từ đầu; Thể tu có sẵn sẽ làm sai phép đếm theo môn.)

- [ ] **Step 2: Chạy test, xác nhận FAIL**

Run: lệnh test luật. Expected: SCRIPT ERROR `jackpot_pts` không tồn tại.

- [ ] **Step 3: Cài đặt `jackpot_pts`, `set_pts`, `recruit` mới**

Trong `game.gd`, thay hàm `recruit` bằng:

```gdscript
## Chiêu mộ: đệ tử mới ra sân ngay ở chỗ trống đầu tiên. pts > 1: vào thẳng tu vi đó (jackpot, cửa hàng).
## el khác rỗng: dùng linh căn này (cửa hàng bán đệ tử thấy trước linh căn). Trả về đệ tử đó.
func recruit(sect: String, pts := 1, el := "") -> Dictionary:
	var u := make_unit(sect)
	if el != "":
		u.el = el
	if pts > 1:
		set_pts(u, pts)
	stats.recruited += 1
	if wave <= 2:
		stats.early += 1
	var sp := free_spot()
	u.pos = sp.x
	u.row = sp.y
	units.append(u)
	sel = u.id
	add_log("Chiêu mộ %s linh căn %s (%s) → ra sân." % [VK.SECT[sect].name, u.el, realm_name(u)])
	return u


## Tu vi đệ tử nhận từ khai quẻ khi một môn trúng n đường trong cả lần quay (tính combo).
## full: có bước rơi cả 9 ô cùng môn đó.
static func jackpot_pts(n: int, full := false) -> int:
	if full or n >= JACKPOT_LINES:
		return KET_DAN_PTS
	if n >= 3:
		return TRUC_CO_PTS
	if n == 2:
		return 3
	return 1


## Đặt tu vi cho u (jackpot, đan dược): cập nhật cảnh giới; từ Trúc Cơ có đủ bị động môn mình;
## lần đầu tới Kết Đan thì ghi thống kê.
func set_pts(u: Dictionary, pts: int) -> void:
	var old_realm: int = int(u.realm)
	u.pts = pts
	u.realm = realm_for(pts)
	if int(u.realm) >= 1:
		for k in ["a", "b"]:
			var id: String = u.sect + "." + k
			if not u.skills.has(id):
				u.skills[id] = 1
	if int(u.realm) == 2 and old_realm < 2:
		stats.ket_dan.append(VK.SECT[u.sect].ult[0])
```

Thêm hằng cạnh `TAM_TAI_LINES`:

```gdscript
## Số đường cùng môn trong một lần quay để ra thẳng Kết Đan (JACKPOT).
const JACKPOT_LINES := 5
```

- [ ] **Step 4: Gộp đường theo môn trong `spin()`**

Trong `spin()`, thay đoạn từ `var h: Array = []` tới hết vòng `while true:` (trước `if not any_hit:`) bằng:

```gdscript
	var h: Array = []
	var cells: Array = []
	var count := {} # môn → tổng số đường trúng cả lần quay
	var full := {} # môn → có bước cả 9 ô cùng môn
	var first_step := {} # môn → chỉ số bước đầu tiên trúng (để hiệu ứng triệu hồi)
	while true:
		h = line_hits(cur)
		cells = line_cells(h)
		for li in h:
			var a: String = cur[LINES[li][0]]
			count[a] = int(count.get(a, 0)) + 1
			if not first_step.has(a):
				first_step[a] = steps.size()
		if h.size() == LINES.size():
			full[cur[0]] = true
		if h.size() >= TAM_TAI_LINES:
			stones += TAM_TAI_STONES
			add_log("Tam Tài Hội Tụ! +%d linh thạch." % TAM_TAI_STONES)
		if combo > 0 and not h.is_empty():
			stats.combos += 1
			add_log("Combo ×%d!" % (combo + 1))
		steps.append({"grid": cur.duplicate(), "hits": h.duplicate(), "cells": cells.duplicate(), "recruits": [], "recruit_ids": []})
		if h.is_empty():
			break
		any_hit = true
		if combo >= MAX_COMBO:
			break
		combo += 1
		var ng: Array = cur.duplicate()
		for c in 3:
			var surv: Array = []
			for r in 3:
				if not cells.has(r * 3 + c):
					surv.append(cur[r * 3 + c])
			var col: Array = []
			for k in 3 - surv.size():
				col.append(roll_sym())
			col.append_array(surv)
			for r in 3:
				ng[r * 3 + c] = col[r]
		cur = ng
	# mỗi môn trúng ra đúng 1 đệ tử, tu vi theo tổng số đường (JACKPOT khi đủ JACKPOT_LINES hoặc cả bàn)
	for s in VK.SECT_KEYS:
		if not count.has(s):
			continue
		var pts := jackpot_pts(int(count[s]), full.has(s))
		var nu := recruit(s, pts)
		var st0: Dictionary = steps[int(first_step[s])]
		st0.recruits.append(s)
		st0.recruit_ids.append(nu.id)
		if pts >= KET_DAN_PTS:
			add_log("JACKPOT! %s Kết Đan." % VK.SECT[s].name)
```

(Dòng `var recs`/`rec_ids` và lời gọi `recruit(a)` trong vòng cũ bị bỏ.)

- [ ] **Step 5: Banner JACKPOT trong main.gd**

Trong `main.gd`, đoạn hiển thị bước rơi: thay

```gdscript
		var names := []
		for sym in st.recruits:
			names.append(VK.SECT[sym].name)
		var txt := "Chiêu mộ %s!" % ", ".join(names)
		var tam_tai: bool = hits.size() >= Game.TAM_TAI_LINES
		if tam_tai:
			txt = "TAM TÀI HỘI TỤ! %d đường" % hits.size()
			sfx.play("tam_tai")
		else:
			sfx.play("hit_row", 1.0 + 0.12 * si)
		if si > 0:
			txt = "COMBO ×%d!  %s" % [si + 1, txt]
		_banner(txt, Color(1, 0.85, 0.45) if si > 0 or tam_tai else Color(0.94, 0.79, 0.42), 30 if si > 0 else 26)
```

bằng

```gdscript
		var names := []
		var jackpot := false
		for k in st.recruit_ids.size():
			var nu2 = run_g.get_unit(int(st.recruit_ids[k]))
			if nu2 == null:
				continue
			names.append("%s (%s)" % [VK.SECT[nu2.sect].name, Game.realm_name(nu2)])
			if int(nu2.pts) >= Game.KET_DAN_PTS:
				jackpot = true
		var txt := "Chiêu mộ %s!" % ", ".join(names) if not names.is_empty() else "Trúng %d đường" % hits.size()
		var tam_tai: bool = hits.size() >= Game.TAM_TAI_LINES
		if jackpot:
			txt = "JACKPOT! %s" % ", ".join(names)
			sfx.play("ult")
		elif tam_tai:
			txt = "TAM TÀI HỘI TỤ! %d đường" % hits.size()
			sfx.play("tam_tai")
		else:
			sfx.play("hit_row", 1.0 + 0.12 * si)
		if si > 0 and not jackpot:
			txt = "COMBO ×%d!  %s" % [si + 1, txt]
		_banner(txt, Color(1, 0.85, 0.45) if si > 0 or tam_tai or jackpot else Color(0.94, 0.79, 0.42), 34 if jackpot else (30 if si > 0 else 26))
```

- [ ] **Step 6: Chạy test**

Run: test luật + test UI. Expected: `FAILS: 0`. Nếu "Trong 40 lần khai quẻ có ít nhất một lần trúng" hỏng do đổi thứ tự rút, kiểm tra lại logic chứ không đổi seed.

- [ ] **Step 7: Commit**

```powershell
git add godot/scripts/game.gd godot/scripts/main.gd godot/tests/sim_test.gd
git commit -m "feat: jackpot — đường cùng môn gộp thành 1 đệ tử tu vi cao"
```

---

### Task 4: items.json + shop.gd (thuần logic)

**Files:**
- Create: `godot/data/items.json`
- Create: `godot/scripts/shop.gd`
- Test: `godot/tests/sim_test.gd`

- [ ] **Step 1: Tạo `godot/data/items.json`**

```json
{
  "items": [
    {"id": "tu_linh_tran", "name": "Tụ Linh Trận", "kind": "co_vat", "rarity": "hiem", "price": 25, "duration": {"type": "forever"}, "effects": [{"stat": "wave_reward_add", "value": 3}], "desc": "+3 linh thạch thưởng mỗi đợt"},
    {"id": "luyen_hu_dinh", "name": "Luyện Hư Đỉnh", "kind": "co_vat", "rarity": "hiem", "price": 25, "duration": {"type": "forever"}, "effects": [{"stat": "qi_need_minus", "value": 1}], "desc": "Khí vận chỉ cần 1 lần trượt"},
    {"id": "bat_quai_la_ban", "name": "Bát Quái La Bàn", "kind": "co_vat", "rarity": "hiem", "price": 30, "duration": {"type": "forever"}, "effects": [{"stat": "spin_discount_pct", "value": 30}], "desc": "−30% giá khai quẻ"},
    {"id": "huyen_thiet_lenh", "name": "Huyền Thiết Lệnh", "kind": "co_vat", "rarity": "hiem", "price": 25, "duration": {"type": "forever"}, "effects": [{"stat": "atk_pct", "value": 10}], "desc": "+10% công cả đội"},
    {"id": "thanh_moc_tam", "name": "Thanh Mộc Tâm", "kind": "co_vat", "rarity": "hiem", "price": 25, "duration": {"type": "forever"}, "effects": [{"stat": "hp_pct", "value": 15}], "desc": "+15% máu cả đội"},
    {"id": "kiem_y_phu", "name": "Kiếm Ý Phù", "kind": "bua", "rarity": "thuong", "price": 18, "duration": {"type": "forever"}, "effects": [{"stat": "aspd_pct", "value": 20, "sect": "kiem"}], "desc": "+20% tốc đánh Kiếm tu"},
    {"id": "kim_cang_phu", "name": "Kim Cang Phù", "kind": "bua", "rarity": "thuong", "price": 18, "duration": {"type": "forever"}, "effects": [{"stat": "hp_pct", "value": 25, "sect": "the"}], "desc": "+25% máu Thể tu"},
    {"id": "loi_an", "name": "Lôi Ấn", "kind": "bua", "rarity": "thuong", "price": 15, "duration": {"type": "forever"}, "effects": [{"stat": "range_add", "value": 1, "sect": "loi"}], "desc": "+1 tầm Lôi phù sư"},
    {"id": "dan_huong_phu", "name": "Đan Hương Phù", "kind": "bua", "rarity": "thuong", "price": 15, "duration": {"type": "forever"}, "effects": [{"stat": "heal_pct", "value": 30}], "desc": "+30% hồi máu của Đan sư"},
    {"id": "cuong_phong_phu", "name": "Cuồng Phong Phù", "kind": "bua", "rarity": "thuong", "price": 12, "duration": {"type": "waves", "n": 2}, "effects": [{"stat": "aspd_pct", "value": 25}], "desc": "+25% tốc đánh cả đội trong 2 trận"},
    {"id": "huyet_chien_phu", "name": "Huyết Chiến Phù", "kind": "bua", "rarity": "thuong", "price": 12, "duration": {"type": "waves", "n": 2}, "effects": [{"stat": "atk_pct", "value": 30}], "desc": "+30% công cả đội trong 2 trận"},
    {"id": "tu_khi_phu", "name": "Tụ Khí Phù", "kind": "bua", "rarity": "thuong", "price": 10, "duration": {"type": "spins", "n": 3}, "effects": [{"stat": "tap_weight_pct", "value": -50}], "desc": "−50% Tạp khí trong 3 lần khai quẻ"},
    {"id": "nhat_mon_phu", "name": "Nhất Môn Phù", "kind": "bua", "rarity": "thuong", "price": 12, "sect_pick": true, "duration": {"type": "spins", "n": 3}, "effects": [{"stat": "sect_weight_pct", "value": 100, "sect": "*"}], "desc": "Môn này ×2 tỉ lệ trên bàn trong 3 lần khai quẻ"},
    {"id": "hoi_linh_dan", "name": "Hồi Linh Đan", "kind": "dan", "rarity": "thuong", "price": 8, "duration": {"type": "once"}, "effects": [{"stat": "veins_add", "value": 2}], "desc": "+2 máu tông môn"},
    {"id": "tay_tuy_dan", "name": "Tẩy Tủy Đan", "kind": "dan", "rarity": "thuong", "price": 12, "duration": {"type": "once"}, "effects": [{"stat": "pts_add", "value": 1}], "desc": "+1 tu vi cho đệ tử đang chọn"},
    {"id": "cuong_bao_dan", "name": "Cuồng Bạo Đan", "kind": "dan", "rarity": "thuong", "price": 6, "duration": {"type": "once"}, "use_waves": 1, "effects": [{"stat": "atk_pct", "value": 30}], "desc": "+30% công cả đội trận kế"},
    {"id": "ho_the_dan", "name": "Hộ Thể Đan", "kind": "dan", "rarity": "thuong", "price": 6, "duration": {"type": "once"}, "use_waves": 1, "effects": [{"stat": "hp_pct", "value": 30}], "desc": "+30% máu cả đội trận kế"},
    {"id": "de_tu_luyen_khi", "name": "Đệ tử Luyện Khí", "kind": "de_tu", "rarity": "thuong", "price": 15, "pts": 1, "sect_pick": true, "duration": {"type": "once"}, "effects": [], "desc": "Nhận ngay 1 đệ tử tu vi 1"},
    {"id": "de_tu_tu_vi_3", "name": "Đệ tử tu vi 3", "kind": "de_tu", "rarity": "hiem", "price": 35, "pts": 3, "sect_pick": true, "duration": {"type": "once"}, "effects": [], "desc": "Nhận ngay 1 đệ tử tu vi 3"}
  ]
}
```

(Khác spec ở 3 chỗ, được cập nhật lại vào spec ở Task 9: `qi_need_minus` thay `qi_need_set`; `sect_weight_pct` (+100% = ×2) thay `sect_weight_mul`; đan buff trận kế dùng `use_waves: 1` + chỉ số thường thay cho `next_battle_*`.)

- [ ] **Step 2: Viết test (thêm trước `print("== Hợp thành & cảnh giới")`)**

```gdscript
	print("== Phường Thị")
	var Shop = load("res://scripts/shop.gd")
	check(Shop.items().size() == 19 and Shop.item("kiem_y_phu").price == 18, "Nạp items.json")
	var sa = Shop.new(77)
	sa.restock()
	var sb = Shop.new(77)
	sb.restock()
	check(sa.slots.size() == Shop.SLOTS and JSON.stringify(sa.slots) == JSON.stringify(sb.slots), "Cùng seed cùng hàng, đủ 4 ô")
	check(sa.slots.all(func(x): return Shop.item(x.id).kind != "de_tu" or (x.sect != "" and x.el != "")), "Hàng đệ tử có sẵn môn và linh căn")
	var gs1 = Game.new(70)
	gs1.units.clear()
	var sh = Shop.new(70)
	sh.slots = [{"id": "kiem_y_phu", "sect": "", "el": "", "sold": false}, {"id": "hoi_linh_dan", "sect": "", "el": "", "sold": false}, {"id": "de_tu_tu_vi_3", "sect": "loi", "el": "Thủy", "sold": false}, {"id": "cuong_phong_phu", "sect": "", "el": "", "sold": false}]
	gs1.stones = 20
	check(sh.buy(gs1, 0) and gs1.stones == 2 and sh.slots[0].sold, "Mua trừ đúng linh thạch, ô đánh dấu đã bán")
	check(not sh.buy(gs1, 0), "Ô đã bán không mua lại được")
	check(not sh.buy(gs1, 2), "Thiếu linh thạch không mua được")
	check(is_equal_approx(sh.eff("aspd_pct", "kiem"), 20.0) and is_equal_approx(sh.eff("aspd_pct", "the"), 0.0), "Bùa theo môn chỉ cộng cho môn đó")
	gs1.stones = 100
	check(sh.buy(gs1, 2) and gs1.units.size() == 1 and gs1.units[0].sect == "loi" and gs1.units[0].el == "Thủy" and int(gs1.units[0].pts) == 3, "Mua đệ tử: đúng môn, linh căn, tu vi, ra sân")
	check(sh.buy(gs1, 1) and sh.bag.size() == 1, "Đan dược vào túi")
	sh.bag = [{"id": "hoi_linh_dan"}, {"id": "hoi_linh_dan"}, {"id": "hoi_linh_dan"}]
	sh.slots[1].sold = false
	check(not sh.buy(gs1, 1), "Túi đan tối đa 3")
	gs1.veins = 5
	check(sh.use_pill(gs1, 0) and gs1.veins == 7 and sh.bag.size() == 2, "Hồi Linh Đan +2 máu tông môn")
	check(sh.buy(gs1, 3) and is_equal_approx(sh.eff("aspd_pct", "the"), 25.0), "Bùa cả đội cộng cho mọi môn")
	sh.on_wave_end()
	check(sh.has_active("cuong_phong_phu"), "Bùa 2 trận: còn sau trận 1")
	sh.on_wave_end()
	check(not sh.has_active("cuong_phong_phu") and sh.has_active("kiem_y_phu"), "Bùa 2 trận hết sau trận 2; bùa vĩnh viễn còn")
	sh.grant("tu_khi_phu")
	for i in 2:
		sh.on_spin()
	check(sh.has_active("tu_khi_phu"), "Bùa 3 lần quay: còn sau 2 lần")
	sh.on_spin()
	check(not sh.has_active("tu_khi_phu"), "Bùa 3 lần quay: hết sau lần 3")
	sh.bag = [{"id": "tay_tuy_dan"}, {"id": "cuong_bao_dan"}]
	check(not sh.use_pill(gs1, 0, -1) and sh.bag.size() == 2, "Tẩy Tủy Đan cần đệ tử, không có thì không mất đan")
	check(sh.use_pill(gs1, 0, gs1.units[0].id) and int(gs1.units[0].pts) == 4, "Tẩy Tủy Đan +1 tu vi")
	check(sh.use_pill(gs1, 0) and is_equal_approx(sh.eff("atk_pct"), 30.0), "Cuồng Bạo Đan: +30% công")
	sh.on_wave_end()
	check(is_equal_approx(sh.eff("atk_pct"), 0.0), "Cuồng Bạo Đan chỉ có hiệu lực 1 trận")
	var sr = Shop.new(5)
	sr.restock()
	var gr2 = Game.new(5)
	gr2.stones = 100
	var c1: int = sr.refresh_cost()
	sr.refresh(gr2)
	var c2: int = sr.refresh_cost()
	sr.refresh(gr2)
	check(c1 == 3 and c2 == 5 and sr.refresh_cost() == 7 and gr2.stones == 92, "Làm mới 3 → 5 → 7")
	sr.restock()
	check(sr.refresh_cost() == 3, "Sang đợt mới giá làm mới về 3")
	var sx = Shop.new(9)
	sx.grant("kiem_y_phu")
	var never := true
	for i in 60:
		sx.restock()
		if sx.slots.any(func(x): return x.id == "kiem_y_phu"):
			never = false
	check(never, "Bùa vĩnh viễn đã có không bày bán lại")
```

- [ ] **Step 3: Chạy test, xác nhận FAIL**

Run: test luật. Expected: SCRIPT ERROR không nạp được `res://scripts/shop.gd`.

- [ ] **Step 4: Tạo `godot/scripts/shop.gd`**

```gdscript
extends RefCounted
## Phường Thị: hàng bán mỗi pha chuẩn bị, túi đan, các món đang có hiệu lực và tổng hiệu ứng eff().
## Thuần logic (không Node, không UI). Luồng ngẫu nhiên riêng nên không làm lệch bàn quay.

const VK = preload("res://scripts/data.gd")
const ITEMS_PATH := "res://data/items.json"
const SLOTS := 4
const BAG_MAX := 3
const REFRESH_BASE := 3
const REFRESH_STEP := 2
const RARITY_WEIGHT := {"thuong": 3, "hiem": 1}

static var _items: Dictionary = {}

var rng := RandomNumberGenerator.new()
## Ô hàng: {"id", "sect", "el", "sold"}. sect gán khi rút với món sect_pick (Nhất Môn Phù, đệ tử).
var slots: Array = []
## Món đang hiệu lực: {"id", "sect", "dur": forever|waves|spins, "left"}; left = -1 với vĩnh viễn.
var active: Array = []
## Đan dược chưa dùng: {"id"}.
var bag: Array = []
var refreshes := 0


static func items() -> Dictionary:
	if _items.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string(ITEMS_PATH))
		for it in j.items:
			_items[it.id] = it
	return _items


static func item(id: String) -> Dictionary:
	return items()[id]


func _init(seed_val: int) -> void:
	rng.seed = seed_val * 7919 + 17


func has_active(id: String) -> bool:
	return active.any(func(a): return a.id == id)


## Món có thể bày bán: bỏ cổ vật/bùa đang hiệu lực (trừ món gán môn như Nhất Môn Phù).
func _eligible() -> Array:
	var out := []
	for id in items():
		var it: Dictionary = items()[id]
		if (it.kind == "co_vat" or it.kind == "bua") and not it.get("sect_pick", false) and has_active(id):
			continue
		out.append(id)
	return out


## Hàng mới cho đợt mới: rút lại 4 ô, giá làm mới về REFRESH_BASE.
func restock() -> void:
	refreshes = 0
	_roll()


func _roll() -> void:
	slots = []
	var pool := _eligible()
	for i in SLOTS:
		if pool.is_empty():
			break
		var total := 0
		for id in pool:
			total += int(RARITY_WEIGHT[item(id).rarity])
		var r := rng.randi_range(0, total - 1)
		var pick: String = pool[0]
		for id in pool:
			r -= int(RARITY_WEIGHT[item(id).rarity])
			if r < 0:
				pick = id
				break
		pool.erase(pick)
		var it := item(pick)
		var s := {"id": pick, "sect": "", "el": "", "sold": false}
		if it.get("sect_pick", false):
			s.sect = VK.SECT_KEYS[rng.randi_range(0, 3)]
		if it.kind == "de_tu":
			s.el = VK.ELS[rng.randi_range(0, 4)]
		slots.append(s)


func refresh_cost() -> int:
	return REFRESH_BASE + REFRESH_STEP * refreshes


func refresh(g) -> bool:
	var c := refresh_cost()
	if g.stones < c:
		return false
	g.stones -= c
	refreshes += 1
	_roll()
	return true


func can_buy(g, idx: int) -> bool:
	if idx < 0 or idx >= slots.size() or slots[idx].sold or g.phase != "prep":
		return false
	var it := item(slots[idx].id)
	if g.stones < int(it.price):
		return false
	return it.kind != "dan" or bag.size() < BAG_MAX


func buy(g, idx: int) -> bool:
	if not can_buy(g, idx):
		return false
	var s: Dictionary = slots[idx]
	var it := item(s.id)
	g.stones -= int(it.price)
	s.sold = true
	match it.kind:
		"dan":
			bag.append({"id": s.id})
		"de_tu":
			g.recruit(s.sect, int(it.pts), s.el)
		_:
			grant(s.id, s.sect)
	g.add_log("Mua %s (−%d linh thạch)." % [it.name, int(it.price)])
	return true


## Thêm món vào danh sách hiệu lực (mua, hoặc Trấn Sơn Chi Bảo tặng lúc vào ván).
func grant(id: String, sect := "") -> void:
	var d: Dictionary = item(id).duration
	var left := -1
	if d.type == "waves" or d.type == "spins":
		left = int(d.n)
	active.append({"id": id, "sect": sect, "dur": d.type, "left": left})


func pill_needs_target(bag_idx: int) -> bool:
	return item(bag[bag_idx].id).effects.any(func(e): return e.stat == "pts_add")


## Dùng đan trong pha chuẩn bị. Tẩy Tủy Đan cần target_id hợp lệ, thiếu thì không mất đan.
func use_pill(g, bag_idx: int, target_id := -1) -> bool:
	if bag_idx < 0 or bag_idx >= bag.size() or g.phase != "prep":
		return false
	var it := item(bag[bag_idx].id)
	var target = g.get_unit(target_id)
	if pill_needs_target(bag_idx) and target == null:
		return false
	if it.has("use_waves"):
		active.append({"id": it.id, "sect": "", "dur": "waves", "left": int(it.use_waves)})
	else:
		for e in it.effects:
			match e.stat:
				"veins_add":
					g.veins = mini(g.vein_max, g.veins + int(e.value))
				"pts_add":
					g.set_pts(target, int(target.pts) + int(e.value))
	bag.remove_at(bag_idx)
	g.add_log("Dùng %s." % it.name)
	return true


## Tổng giá trị hiệu ứng stat từ các món đang hiệu lực. sect rỗng: chỉ tính hiệu ứng cả đội;
## sect có giá trị: tính hiệu ứng cả đội + hiệu ứng riêng của môn đó.
func eff(stat: String, sect := "") -> float:
	var tot := 0.0
	for a in active:
		for e in item(a.id).effects:
			if e.stat != stat:
				continue
			var es: String = e.get("sect", "")
			if es == "*":
				es = a.sect
			if es == "" or es == sect:
				tot += float(e.value)
	return tot


func on_wave_end() -> void:
	_tick("waves")
	restock()


func on_spin() -> void:
	_tick("spins")


func _tick(kind: String) -> void:
	for a in active:
		if a.dur == kind:
			a.left -= 1
	active = active.filter(func(a): return a.left != 0)
```

- [ ] **Step 5: Chạy test**

Run: test luật. Expected: `FAILS: 0`. (Test "Mua đệ tử" dùng `g.recruit(sect, pts, el)` từ Task 3; "Tẩy Tủy Đan" dùng `set_pts`.)

- [ ] **Step 6: Commit**

```powershell
git add godot/data/items.json godot/scripts/shop.gd godot/tests/sim_test.gd
git commit -m "feat: Phường Thị — items.json và shop.gd (thuần logic)"
```

---

### Task 5: Nối shop vào game, bỏ hệ cổ vật cũ

**Files:**
- Modify: `godot/scripts/game.gd`
- Modify: `godot/scripts/data.gd` (xoá `RELICS`)
- Modify: `godot/scripts/main.gd` (`p_relics` dòng ~1096, `_render_overlay` dòng ~1277)
- Modify: `godot/tests/bot.gd`, `godot/tests/sim_test.gd` (dòng `g5.relics.append("luyen")`)
- Test: `godot/tests/sim_test.gd`

- [ ] **Step 1: Viết test (thêm cuối khối "== Phường Thị")**

```gdscript
	var gw2 = Game.new(80)
	gw2.units.clear()
	var ku = gw2.recruit("kiem")
	var base_dmg: float = gw2.u_dmg(ku)
	var base_hp: float = gw2.u_max_hp(ku)
	var base_as: float = gw2.u_aspd(ku)
	var base_rg: float = gw2.u_range(ku)
	gw2.shop.grant("huyen_thiet_lenh")
	gw2.shop.grant("thanh_moc_tam")
	gw2.shop.grant("kiem_y_phu")
	check(is_equal_approx(gw2.u_dmg(ku), base_dmg * 1.1) and is_equal_approx(gw2.u_max_hp(ku), base_hp * 1.15) and is_equal_approx(gw2.u_aspd(ku), base_as * 1.2), "Item cộng vào công / máu / tốc đánh")
	var lu = gw2.recruit("loi")
	var lr: float = gw2.u_range(lu)
	gw2.shop.grant("loi_an")
	check(is_equal_approx(gw2.u_range(lu), lr + 1.0) and is_equal_approx(gw2.u_range(ku), base_rg), "Lôi Ấn chỉ cộng tầm cho Lôi phù sư")
	var gsp = Game.new(81)
	var c0: int = gsp.spin_cost()
	gsp.shop.grant("bat_quai_la_ban")
	check(c0 == 10 and gsp.spin_cost() == 7, "Bát Quái La Bàn: −30% giá quay (10 → 7)")
	check(gsp.qi_need() == 2, "Khí vận mặc định 2")
	gsp.shop.grant("luyen_hu_dinh")
	check(gsp.qi_need() == 1, "Luyện Hư Đỉnh: khí vận 1")
	var w0: Dictionary = gsp.sym_weights()
	gsp.shop.active.append({"id": "nhat_mon_phu", "sect": "kiem", "dur": "spins", "left": 3})
	gsp.shop.grant("tu_khi_phu")
	var w1: Dictionary = gsp.sym_weights()
	check(w1.kiem == w0.kiem * 2 and w1.the == w0.the and w1.tap == w0.tap / 2, "Nhất Môn Phù ×2 môn đó, Tụ Khí Phù −50% Tạp khí")
	gsp.stones = 999
	gsp.spin()
	check(gsp.shop.active.filter(func(a): return a.id == "tu_khi_phu")[0].left == 2, "Khai quẻ trừ lượt bùa bàn quay")
	var gtr = Game.new(82)
	gtr.shop.grant("tu_linh_tran")
	gtr.wave = 1
	var st_tr: int = gtr.stones
	gtr.finish_wave("win")
	check(gtr.stones == st_tr + 15 and gtr.phase == "prep", "Tụ Linh Trận +3 thưởng đợt; không còn màn chọn cổ vật")
	var gsb = Game.new(83, {"start_relic": 1})
	check(gsb.shop.active.size() == 1 and Shop.item(gsb.shop.active[0].id).kind == "co_vat", "Trấn Sơn Chi Bảo: vào ván có 1 cổ vật")
	var ghp = Game.new(84)
	ghp.wave = 2
	var slots_before := JSON.stringify(ghp.shop.slots)
	ghp.finish_wave("win")
	check(JSON.stringify(ghp.shop.slots) != slots_before, "Sang đợt mới cửa hàng đổi hàng")
```

Đổi dòng `g5.relics.append("luyen")` (khối "Tông Môn Chiêu Mộ") thành `g5.shop.grant("luyen_hu_dinh")`.

- [ ] **Step 2: Chạy test, xác nhận FAIL**

Run: test luật. Expected: SCRIPT ERROR `shop` không có trong Game.

- [ ] **Step 3: game.gd — thêm shop, bỏ relics**

Đầu file thêm `const Shop = preload("res://scripts/shop.gd")` sau `const Battle = ...`. Xoá `var discount_used := false` và `var relics: Array = []`; thêm:

```gdscript
var shop # Phường Thị của ván (shop.gd)
```

Đổi comment `var phase := "prep" # prep | battle | relic | end` thành `# prep | battle | end`.

Trong `_init`, ngay sau `mods = m` thêm `shop = Shop.new(s)`; thay khối `for i in int(mods.get("start_relic", 0)):` … (5 dòng) bằng:

```gdscript
	for i in int(mods.get("start_relic", 0)):
		var pool := Shop.items().keys().filter(func(id): return Shop.item(id).kind == "co_vat" and not shop.has_active(id))
		if not pool.is_empty():
			var r: String = pool[shop.rng.randi_range(0, pool.size() - 1)]
			shop.grant(r)
			add_log("Trấn Sơn Chi Bảo: khởi đầu với %s." % Shop.item(r).name)
	shop.restock()
```

Thay `qi_need`, `spin_cost`, `roll_sym`:

```gdscript
func qi_need() -> int:
	return maxi(1, 2 - int(shop.eff("qi_need_minus")))


func spin_cost() -> int:
	if bool(mods.get("first_spin_free", false)) and stats.spins == 0:
		return 0
	var base := SPIN_BASE + SPIN_STEP * paid_spins
	return maxi(1, roundi(base * (1.0 - shop.eff("spin_discount_pct") / 100.0)))


## Trọng số rút mỗi ô: môn phái SECT_WEIGHT (× bùa Nhất Môn), Tạp khí TAP_WEIGHT + cây kĩ năng (× bùa Tụ Khí).
func sym_weights() -> Dictionary:
	var w := {}
	for k in VK.SECT_KEYS:
		w[k] = maxi(0, roundi(SECT_WEIGHT * (1.0 + shop.eff("sect_weight_pct", k) / 100.0)))
	var tap := maxi(0, TAP_WEIGHT + int(mods.get("tap_weight", 0)))
	w["tap"] = maxi(0, roundi(tap * (1.0 + shop.eff("tap_weight_pct") / 100.0)))
	return w


func roll_sym() -> String:
	var w := sym_weights()
	var total := 0
	for k in w:
		total += int(w[k])
	var r := rng.randi_range(0, total - 1)
	for k in VK.SECT_KEYS + ["tap"]:
		if r < int(w[k]):
			return k
		r -= int(w[k])
	return "tap"
```

(Không có item thì trọng số 22/22/22/22/24 như cũ, thứ tự the→kiem→loi→dan→tap như cũ ⇒ cùng seed cùng bàn.)

Trong `spin()` thay:

```gdscript
	stones -= cost
	if cost >= SPIN_BASE:
		paid_spins += 1
	elif relics.has("bat") and cost > 0:
		discount_used = true
```

bằng:

```gdscript
	stones -= cost
	if cost > 0:
		paid_spins += 1
```

và cuối `spin()` (sau `hit_cells = cells`) thêm `shop.on_spin()`.

Chỉ số đệ tử — thay 5 hàm:

```gdscript
func u_max_hp(u) -> float:
	var h: float = VK.SECT[u.sect].hp + float(skill_bonus(u, "hp"))
	if u.sect == "the":
		h += float(mods.get("the_hp", 0.0))
	h *= pts_mult(u)
	if u.realm >= 2:
		h *= 1.25
	return h * (1.0 + shop.eff("hp_pct", u.sect) / 100.0)


func u_dmg(u) -> float:
	var d: float = VK.SECT[u.sect].dmg + float(skill_bonus(u, "atk"))
	if u.sect == "kiem":
		d += float(mods.get("kiem_dmg", 0.0))
	return d * pts_mult(u) * (1.0 + shop.eff("atk_pct", u.sect) / 100.0)


## Tốc đánh: số đòn mỗi giây (Đan sư: cả nhịp hồi máu).
func u_aspd(u) -> float:
	return float(VK.SECT[u.sect].aspd) * (1.0 + shop.eff("aspd_pct", u.sect) / 100.0)


## Tầm đánh (ô trên sân, đo theo khoảng cách thẳng cả ngang lẫn độ sâu).
func u_range(u) -> float:
	return float(VK.SECT[u.sect].range) + shop.eff("range_add", u.sect)


func u_heal(u) -> float:
	var lv: int = skill_level(u, "dan.a") if u.sect == "dan" else 0
	return (VK.DAN_HEAL_BASE + VK.DAN_HEAL_PER_LV * float(lv) + float(mods.get("dan_heal", 0.0))) * pts_mult(u) * (1.0 + shop.eff("heal_pct") / 100.0)
```

`wave_reward` đổi phần cổ vật: `+ (3 if relics.has("tu") else 0)` → `+ int(shop.eff("wave_reward_add"))`.

Xoá hàm `pick_relic`. Trong `finish_wave`, thay phần cuối:

```gdscript
	var w := wave
	wave += 1
	discount_used = false
	grid = []
	hits = []
	hit_cells = []
	qi = false
	phase = "relic" if (w == 2 or w == 4) and relics.size() < VK.RELICS.size() else "prep"
```

bằng:

```gdscript
	wave += 1
	grid = []
	hits = []
	hit_cells = []
	qi = false
	shop.on_wave_end()
	phase = "prep"
```

- [ ] **Step 4: data.gd / main.gd / bot.gd**

`data.gd`: xoá khối `const RELICS := { ... }` (4 dòng).

`main.gd` dòng `p_relics.text = ...` thay bằng:

```gdscript
	p_relics.text = " · ".join(G.shop.active.map(func(a): return _active_label(a)))
```

và thêm hàm (cạnh `_battle_status_text`):

```gdscript
## "Kiếm Ý Phù", "Cuồng Phong Phù (2 trận)", "Nhất Môn Phù · Kiếm (3 lần quay)".
func _active_label(a: Dictionary) -> String:
	var it: Dictionary = Shop.item(a.id)
	var t: String = it.name
	if a.sect != "":
		t += " · " + VK.SECT[a.sect].short
	if a.dur == "waves":
		t += " (%d trận)" % a.left
	elif a.dur == "spins":
		t += " (%d lần quay)" % a.left
	return t
```

Thêm `const Shop = preload("res://scripts/shop.gd")` cạnh các preload đầu `main.gd`. Trong `_render_overlay`, xoá nhánh `if screen == "play" and G != null and G.phase == "relic": ...` (giữ `overlay.visible = false` khi không có modal khác) — kết quả:

```gdscript
func _render_overlay() -> void:
	clear(modal_box)
	overlay.visible = false
```

`tests/bot.gd`: xoá khối `if G.phase == "relic": ... continue` trong `play`.

- [ ] **Step 5: Chạy test**

Run: test luật + test UI. Expected: `FAILS: 0`. Kiểm tra thêm không còn tham chiếu cũ:

```powershell
Select-String -Path godot\scripts\*.gd,godot\tests\*.gd -Pattern "relics|RELICS|pick_relic|discount_used|\"relic\""
```

Expected: không có dòng nào.

- [ ] **Step 6: Commit**

```powershell
git add godot/scripts/game.gd godot/scripts/data.gd godot/scripts/main.gd godot/tests/bot.gd godot/tests/sim_test.gd
git commit -m "feat: nối Phường Thị vào chỉ số, bàn quay, giá quay; bỏ màn chọn cổ vật"
```

---

### Task 6: Tỉ lệ bàn quay trên UI theo trọng số thật

**Files:**
- Modify: `godot/scripts/play_ui.gd` (`roll_odds`, `hit_chance`)
- Modify: `godot/scripts/main.gd` (render_play, 2 dòng gọi)
- Test: `godot/tests/ui_test.gd` (khối "== Tỉ lệ khai quẻ")

- [ ] **Step 1: Viết test** — thay khối "== Tỉ lệ khai quẻ" trong `ui_test.gd` bằng:

```gdscript
	print("== Tỉ lệ khai quẻ")
	var gw = Game.new(1)
	var od: Dictionary = PlayUI.roll_odds(gw.sym_weights())
	var sum := 0.0
	for k in od:
		sum += float(od[k])
	check(is_equal_approx(sum, 1.0) and is_equal_approx(float(od.kiem), 22.0 / 112.0) and is_equal_approx(float(od.tap), 24.0 / 112.0), "mỗi ô: môn phái ~20%, Tạp khí ~21%")
	check(float(PlayUI.roll_odds({"the": 22, "kiem": 22, "loi": 22, "dan": 22, "tap": 0}).tap) == 0.0, "không còn Tạp khí → 0%")
	var hc: float = PlayUI.hit_chance(gw.sym_weights())
	check(hc > 0.0 and hc < 1.0 and hc > PlayUI.hit_chance({"the": 22, "kiem": 22, "loi": 22, "dan": 22, "tap": 36}), "xác suất trúng nằm trong (0,1), nhiều Tạp khí thì thấp hơn")
	print("  (tham khảo) trúng ≥1 đường: ", snappedf(hc, 0.001))
```

- [ ] **Step 2: Chạy, xác nhận FAIL** — test UI. Expected: SCRIPT ERROR sai kiểu tham số `roll_odds`.

- [ ] **Step 3: Cài đặt** — trong `play_ui.gd` thay `roll_odds` và đầu `hit_chance`:

```gdscript
## Tỉ lệ (0..1) mỗi ô ra từng biểu tượng, từ bảng trọng số Game.sym_weights().
static func roll_odds(w: Dictionary) -> Dictionary:
	var total := 0.0
	for k in w:
		total += float(w[k])
	var out := {}
	for k in VK.SECT_KEYS + ["tap"]:
		out[k] = float(w.get(k, 0)) / total
	return out


static var _hit_cache := {}


## Xác suất một lần khai quẻ (bàn mới, chưa tính combo/Khí vận) trúng ít nhất một đường.
## Ước lượng Monte Carlo với luồng ngẫu nhiên riêng (không đụng luồng của bàn), seed cố định, có cache.
static func hit_chance(w: Dictionary, trials := 20000) -> float:
	var key := "%s|%d|%s" % [JSON.stringify(w), trials, Game.ONLY_ROWS]
	if _hit_cache.has(key):
		return _hit_cache[key]
	var odds := roll_odds(w)
```

(phần còn lại của `hit_chance` giữ nguyên). Trong `main.gd` `render_play`, đổi hai dòng:

```gdscript
	var odds: Dictionary = PlayUI.roll_odds(G.sym_weights())
```

```gdscript
	var hit_pct := roundi(PlayUI.hit_chance(G.sym_weights()) * 100.0)
```

- [ ] **Step 4: Chạy test** — test UI + test luật. Expected: `FAILS: 0`.

- [ ] **Step 5: Commit**

```powershell
git add godot/scripts/play_ui.gd godot/scripts/main.gd godot/tests/ui_test.gd
git commit -m "feat: tỉ lệ bàn quay trên UI tính cả bùa"
```

---

### Task 7: Giao diện Phường Thị và túi đan

**Files:**
- Modify: `godot/scripts/main.gd` (khai báo biến; `_build_play` sau `bp.add_child(spin_btn)`; `render_play`)

- [ ] **Step 1: Khai báo biến** (cạnh `var spin_btn`):

```gdscript
var shop_list: VBoxContainer # các ô hàng Phường Thị
var shop_refresh: Button
var bag_row: HBoxContainer # túi đan
```

- [ ] **Step 2: Dựng ô Phường Thị** — trong `_build_play`, ngay sau `bp.add_child(spin_btn)` (và trước `left_lock = ...`) thêm:

```gdscript
	# Phường Thị: dưới bàn quay, cuộn được khi cột trái thấp
	var shop_scroll := ScrollContainer.new()
	shop_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	shop_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(shop_scroll)
	var spp := panel(shop_scroll, "")
	spp.get_parent().size_flags_horizontal = SIZE_EXPAND_FILL
	var shead := HBoxContainer.new()
	spp.add_child(shead)
	var sh_t := heading("Phường Thị")
	sh_t.size_flags_horizontal = SIZE_EXPAND_FILL
	shead.add_child(sh_t)
	shop_refresh = btn("", func(): act(func(): G.shop.refresh(G)))
	shead.add_child(shop_refresh)
	shop_list = VBoxContainer.new()
	shop_list.add_theme_constant_override("separation", 4)
	spp.add_child(shop_list)
	spp.add_child(label("Túi đan", 12, Color(0.66, 0.6, 0.54)))
	bag_row = HBoxContainer.new()
	bag_row.add_theme_constant_override("separation", 4)
	spp.add_child(bag_row)
```

(`panel(parent, title)` trả về VBox bên trong PanelContainer — cùng cách dùng với `var bp := panel(left, "")`.)

- [ ] **Step 3: Vẽ hàng** — thêm hàm vào `main.gd` (cạnh `render_play`):

```gdscript
func _render_shop() -> void:
	if shop_list == null:
		return
	clear(shop_list)
	clear(bag_row)
	var sh = G.shop
	shop_refresh.text = "Làm mới · %d◆" % sh.refresh_cost()
	shop_refresh.disabled = G.stones < sh.refresh_cost() or G.phase != "prep" or rolling
	for i in sh.slots.size():
		var s: Dictionary = sh.slots[i]
		var it: Dictionary = Shop.item(s.id)
		var row := HBoxContainer.new()
		shop_list.add_child(row)
		var name: String = it.name
		if s.sect != "":
			name += " · " + VK.SECT[s.sect].name
		if s.el != "":
			name += " · " + s.el
		var info := rich("[b]%s[/b]\n[color=%s][font_size=11]%s[/font_size][/color]" % [name, MUTED, it.desc], 12)
		info.size_flags_horizontal = SIZE_EXPAND_FILL
		info.fit_content = true
		row.add_child(info)
		var idx := i
		var b := btn("Đã mua" if s.sold else "%d◆" % int(it.price), func(): act(func(): G.shop.buy(G, idx)))
		b.custom_minimum_size.x = 64
		b.disabled = s.sold or not sh.can_buy(G, i) or rolling
		row.add_child(b)
	if sh.bag.is_empty():
		bag_row.add_child(label("(trống)", 11, Color(0.5, 0.45, 0.4)))
	for i in sh.bag.size():
		var pit: Dictionary = Shop.item(sh.bag[i].id)
		var bi := i
		var pb := btn(pit.name, func(): act(func(): G.shop.use_pill(G, bi, G.sel)))
		pb.tooltip_text = pit.desc + ("\nChọn một đệ tử trước khi dùng." if sh.pill_needs_target(i) else "")
		pb.disabled = G.phase != "prep" or rolling or (sh.pill_needs_target(i) and G.get_unit(G.sel) == null)
		bag_row.add_child(pb)
```

Trong `render_play`, ngay trước `_render_bar()` thêm `_render_shop()`.

(Nếu tên biến `name` trùng thuộc tính `Node.name` gây cảnh báo shadowing, đổi thành `title`.)

- [ ] **Step 4: Chạy test + chụp màn**

Run: test luật + test UI (`FAILS: 0`), rồi:

```powershell
& $G --quit-after 400 --resolution 1600x900 --path godot -s res://tests/shot.gd 2>&1 | Select-String "SCRIPT ERROR|Parse"
```

Expected: không có `Parse Error` / lỗi từ `main.gd`. Mở `%APPDATA%\Godot\app_userdata\Cultivation Slots\shot_prep.png` và nhìn: cột trái có bàn quay, nút Khai quẻ, dưới là "Phường Thị" với 4 dòng hàng có nút giá, nút "Làm mới · 3◆", dòng "Túi đan (trống)". Không chồng chữ, không tràn ra ngoài cột.

- [ ] **Step 5: Thử tay**

Chạy `& ($G -replace "_console","") --path godot`, vào ván: mua 1 món (linh thạch giảm đúng giá, nút thành "Đã mua"), làm mới (giá 3 → 5), mua đan rồi bấm dùng; thanh trên hiện tên bùa/cổ vật đang hiệu lực.

- [ ] **Step 6: Commit**

```powershell
git add godot/scripts/main.gd
git commit -m "feat: giao diện Phường Thị, túi đan, thanh hiệu lực"
```

---

### Task 8: Bot mua hàng + cân bằng tới mục tiêu

**Files:**
- Modify: `godot/tests/bot.gd`
- Modify: `godot/tests/balance.gd`
- Modify (giá trị mặc định sau khi chỉnh): `godot/scripts/battle.gd` (`ENEMY_HP_MULT`, `ENEMY_DMG_MULT`), `godot/scripts/game.gd` (`WAVE_REWARD_BASE`…), `godot/data/items.json` (giá)

- [ ] **Step 1: Bot mua hàng** — trong `bot.gd`, thêm tham số và gọi `shop_turn` trước vòng khai quẻ:

```gdscript
static func play(s: int, m: Dictionary, do_merge := true, do_shop := true):
	var G = Game.new(s, m)
	var guard := 0
	while G.phase != "end" and guard < 50:
		guard += 1
		if do_shop:
			shop_turn(G)
		while G.stones >= G.spin_cost() and G.stones > 0:
			G.spin()
		if do_merge:
			merge_all(G)
		var bt = G.begin_battle()
		bt.run_to_end()
		G.finish_wave(bt.over)
	return G


## Luật mua đơn giản: dùng đan có sẵn; mua món đắt nhất còn giữ được tiền cho 1 lần quay;
## đệ tử chỉ mua khi đội < 3 người; Hồi Linh Đan chỉ khi máu ≤ 6; bùa theo môn chỉ khi có người môn đó.
static func shop_turn(G) -> void:
	var Shop = G.shop
	for i in range(Shop.bag.size() - 1, -1, -1):
		var best = null
		for u in G.units:
			if best == null or int(u.pts) > int(best.pts):
				best = u
		Shop.use_pill(G, i, best.id if best != null else -1)
	var bought := true
	while bought:
		bought = false
		var order := range(Shop.slots.size())
		order.sort_custom(func(a, b): return int(G.shop.item(Shop.slots[a].id).price) > int(G.shop.item(Shop.slots[b].id).price))
		for i in order:
			var s: Dictionary = Shop.slots[i]
			if s.sold:
				continue
			var it: Dictionary = G.shop.item(s.id)
			if it.kind == "de_tu" and G.units.size() >= 3:
				continue
			if s.id == "hoi_linh_dan" and G.veins > 6:
				continue
			var sect_need := ""
			for e in it.effects:
				if e.has("sect") and e.sect != "*":
					sect_need = e.sect
			if sect_need != "" and not G.units.any(func(u): return u.sect == sect_need):
				continue
			if G.stones - int(it.price) < G.spin_cost() and it.kind != "de_tu":
				continue
			if Shop.buy(G, i):
				bought = true
				break
```

(`G.shop.item` gọi hàm static qua instance — hợp lệ trong GDScript.)

- [ ] **Step 2: balance.gd theo núm mới** — thay `VARIANTS` và vòng chính:

```gdscript
const VARIANTS := [
	# tên, HP yêu, sát thương yêu, thưởng đợt cơ bản, cây đầy?
	["Mặc định, cây trống", 1.0, 1.0, 10, false],
	["Mặc định, cây đầy", 1.0, 1.0, 10, true],
	["Yêu ×1,3 / ×1,2, cây trống", 1.3, 1.2, 10, false],
	["Yêu ×1,3 / ×1,2, cây đầy", 1.3, 1.2, 10, true],
	["Yêu ×0,8 / ×0,9, cây trống", 0.8, 0.9, 10, false],
	["Yêu ×0,8 / ×0,9, cây đầy", 0.8, 0.9, 10, true],
]
```

Trong vòng `for v in VARIANTS:` thay 5 dòng gán `Game.PTS_BONUS…Battle.ENEMY_DMG_MULT` bằng:

```gdscript
		Battle.ENEMY_HP_MULT = v[1]
		Battle.ENEMY_DMG_MULT = v[2]
		Game.WAVE_REWARD_BASE = v[3]
```

và lời gọi bot: `var G = Bot.play(s, full_mods if v[4] else {})`. Thêm cột "Mua/ván" nếu muốn theo dõi (không bắt buộc).

- [ ] **Step 3: Chạy balance**

```powershell
& $G --headless --quit-after 100000 --path godot -s res://tests/balance.gd
```

(Chạy vài phút; dùng `run_in_background` nếu cần.) Ghi lại cột "Thắng" từng dòng.

- [ ] **Step 4: Chỉnh tới mục tiêu**

Mục tiêu: cây trống **18–22%**, cây đầy **55–65%**. Thứ tự núm: (1) `ENEMY_HP_MULT`/`ENEMY_DMG_MULT` — quyết định chung; (2) `WAVE_REWARD_BASE` — nới khoảng cách cây trống/đầy ít; (3) giá item trong `items.json` nếu bot mua quá nhiều/ít. Mỗi vòng: sửa `VARIANTS` quanh giá trị đang thử, chạy lại Step 3. Dừng khi một biến thể đạt cả hai mục tiêu.

- [ ] **Step 5: Ghi giá trị mặc định**

Đặt giá trị tìm được làm mặc định: `static var ENEMY_HP_MULT := <x>` / `ENEMY_DMG_MULT := <y>` trong `battle.gd`, `WAVE_REWARD_BASE` trong `game.gd`, giá đã chỉnh trong `items.json`. Sửa `VARIANTS` để dòng đầu là "Mặc định" với đúng các giá trị này. Chạy lại test luật + UI (`FAILS: 0`) — test kinh tế dùng `Game.WAVE_REWARD_BASE` nên nếu đổi giá trị thì sửa test "Thắng đợt 1: +12" thành `ge.stones == s0 + Game.WAVE_REWARD_BASE + Game.WAVE_REWARD_PER * 1`, tương tự đợt 5.

- [ ] **Step 6: Commit**

```powershell
git add godot/tests/bot.gd godot/tests/balance.gd godot/scripts/battle.gd godot/scripts/game.gd godot/data/items.json godot/tests/sim_test.gd
git commit -m "balance: bot mua hàng, chỉnh độ khó tới ~20% / ~60%"
```

---

### Task 9: Tài liệu

**Files:**
- Modify: `docs/superpowers/specs/2026-12-02-jackpot-phuong-thi-design.md` (bảng stat phần 4)
- Modify: `CLAUDE.md` (mục Kiến trúc + núm chỉnh)

- [ ] **Step 1: Spec** — trong bảng `effects[].stat`: đổi `sect_weight_mul` → `sect_weight_pct` ("+% tỉ lệ một môn trên bàn, +100 = ×2"); `qi_need_set` → `qi_need_minus` ("bớt số lần trượt cần cho khí vận, tối thiểu 1"); xoá dòng `next_battle_atk_pct, next_battle_hp_pct`, thêm câu: "Đan buff trận kế có `use_waves: 1` và dùng chỉ số thường (`atk_pct`, `hp_pct`)". Ghi tỉ lệ thắng thật đo được ở Task 8 vào bảng mục tiêu.

- [ ] **Step 2: CLAUDE.md** — trong danh sách Kiến trúc thêm:

```markdown
- `scripts/shop.gd` + `data/items.json` — Phường Thị: hàng bán mỗi pha chuẩn bị (4 ô, luồng ngẫu nhiên riêng), túi đan, món đang hiệu lực; `eff(stat, sect)` là nguồn duy nhất của hiệu ứng item, `game.gd` đọc khi tính chỉ số/bàn quay/giá quay/thưởng đợt.
- `tests/bot.gd` — bot dùng chung cho `sim_test.gd` và `balance.gd`.
```

và trong dòng núm chỉnh thử thêm `Game.WAVE_REWARD_BASE`, `Game.WAVE_REWARD_PER`, `Game.TAM_TAI_STONES`, `Game.DISCARD_PER_PTS`.

- [ ] **Step 3: Commit**

```powershell
git add docs/superpowers/specs/2026-12-02-jackpot-phuong-thi-design.md CLAUDE.md
git commit -m "docs: cập nhật spec và CLAUDE.md cho Phường Thị"
```
