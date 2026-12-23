# Phẩm chất đệ tử chiêu mộ — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Đệ tử chiêu mộ trên vòng Bát Quái mang phẩm chất (Phàm/Linh/Địa/Thiên) nhân công/máu/hồi; tỉ lệ phẩm cao tăng theo số cung cùng môn trên bàn, 9 cung = chắc Thiên.

**Architecture:** Luật nằm ở `game.gd` (núm `static var Q_MULT`/`Q_WEIGHTS`, `q_rng` riêng để không lệch luồng bàn, khoá `q` trên đệ tử). Dữ liệu hiển thị (tên, màu) ở `VK.QUALITY`. UI chỉ đọc `u.q`. Cân bằng: mốc nền đo khi tắt phẩm, có phẩm được lệch lên tới trần 28% / 70%.

**Tech Stack:** Godot 4.7 / GDScript; test là `SceneTree` script với `check(cond, name)`.

**Spec:** `docs/superpowers/specs/2026-12-07-pham-chat-de-tu-design.md`

**Lệnh Godot:** Godot không có trong PATH — thay `godot` bằng đường dẫn binary Godot 4.7 (xem memory `godot-binary-path`). Mọi lệnh chạy từ thư mục gốc repo.

**Git:** đang ở `main` với nhiều thay đổi chưa commit của người dùng. Trước Task 1 tạo nhánh `feat/pham-chat` (`git switch -c feat/pham-chat`); mỗi commit chỉ `git add` đúng file của task, đừng `git add -A`.

---

## File chạm tới

| File | Vai trò trong việc này |
|---|---|
| `godot/scripts/data.gd` | `VK.QUALITY` (tên, màu) |
| `godot/scripts/game.gd` | núm `Q_MULT`, `Q_WEIGHTS`; `q_rng`; `roll_quality`, `q_mult`; `q` trong `make_unit`/`recruit`/`_resolve`; nhân chỉ số; `merge_preview`; `stats.q_counts` |
| `godot/scripts/play_ui.gd` | tooltip đệ tử có tên phẩm |
| `godot/scripts/ui/ui_play.gd` | panel Nhân vật: nhãn phẩm màu |
| `godot/scripts/battle_view.gd` | vòng màu phẩm dưới chân (chuẩn bị + trong trận) |
| `godot/scripts/ui/ui_board.gd` | chớp + âm khi ra Địa/Thiên phẩm |
| `godot/tests/sim_test.gd` | khối `== Phẩm chất` |
| `godot/tests/ui_test.gd` | tooltip có phẩm |
| `godot/tests/balance.gd` | biến thể tắt phẩm + tách tỉ lệ thắng theo may mắn |
| `docs/balance.md`, `van-kiep-dac-ta.md`, `docs/ban-chieu-mo.md`, `CLAUDE.md` | tài liệu |

---

### Task 1: Dữ liệu phẩm + hệ số chỉ số

**Files:**
- Modify: `godot/scripts/data.gd` (sau `const SECT_KEYS`, ~dòng 23)
- Modify: `godot/scripts/game.gd` (`make_unit` ~148, `pts_mult` ~243, `u_max_hp`/`u_dmg`/`u_heal` ~250–277)
- Test: `godot/tests/sim_test.gd`

- [ ] **Step 1: Viết test hỏng**

Thêm hàm vào `godot/tests/sim_test.gd` (cạnh các `func test_*`), và gọi `test_pham_chat()` ở cuối `_init()` ngay trước dòng in tổng kết:

```gdscript
func test_pham_chat() -> void:
	print("== Phẩm chất")
	check(VK.QUALITY.size() == 4 and Game.Q_MULT.size() == 4, "4 bậc phẩm")
	var g = Game.new(91)
	g.units.clear()
	var a: Dictionary = g.recruit("kiem", 3, "Kim")
	check(int(a.get("q", -1)) == 0, "Đệ tử mặc định Phàm phẩm")
	var b: Dictionary = g.recruit("dan", 3, "Kim")
	var dmg0: float = g.u_dmg(a)
	var hp0: float = g.u_max_hp(a)
	var heal0: float = g.u_heal(b)
	var aspd0: float = g.u_aspd(a)
	a.q = 2
	b.q = 2
	check(is_equal_approx(g.u_dmg(a), dmg0 * Game.Q_MULT[2]) and is_equal_approx(g.u_max_hp(a), hp0 * Game.Q_MULT[2]), "Địa phẩm nhân công và máu")
	check(is_equal_approx(g.u_heal(b), heal0 * Game.Q_MULT[2]), "Địa phẩm nhân hồi máu")
	check(is_equal_approx(g.u_aspd(a), aspd0), "Phẩm không đổi tốc đánh")
	a.erase("q")
	check(is_equal_approx(g.u_dmg(a), dmg0), "Thiếu khoá q coi là Phàm")
```

- [ ] **Step 2: Chạy test, xác nhận hỏng**

Run: `godot --headless --path godot -s res://tests/sim_test.gd`
Expected: lỗi parse/FAIL vì `VK.QUALITY`, `Game.Q_MULT` chưa có.

- [ ] **Step 3: Cài đặt**

`godot/scripts/data.gd`, sau `const SECT_KEYS := [...]`:

```gdscript
## Phẩm chất đệ tử (chỉ dữ liệu hiển thị; hệ số ở Game.Q_MULT). Chỉ số = q (0..3).
const QUALITY := [
	{"name": "Phàm phẩm", "short": "Phàm", "color": Color("9aa0a6")},
	{"name": "Linh phẩm", "short": "Linh", "color": Color("4fa3ff")},
	{"name": "Địa phẩm", "short": "Địa", "color": Color("b46cff")},
	{"name": "Thiên phẩm", "short": "Thiên", "color": Color("ffc83d")},
]
```

`godot/scripts/game.gd`, ngay trên `static var PTS_SOFT := 11`:

```gdscript
## Phẩm chất: hệ số công/máu/hồi theo q (0 Phàm → 3 Thiên). Núm cân bằng.
static var Q_MULT := [1.0, 1.15, 1.35, 1.7]
## Trọng số rút phẩm [Phàm, Linh, Địa, Thiên] theo n = số cung cùng môn với đường trúng (6 dùng cho 6–8). Núm cân bằng.
static var Q_WEIGHTS := {
	3: [70, 24, 5, 1],
	4: [50, 35, 12, 3],
	5: [30, 42, 22, 6],
	6: [10, 45, 33, 12],
	9: [0, 0, 0, 100],
}


func q_mult(u) -> float:
	return float(Q_MULT[clampi(int(u.get("q", 0)), 0, Q_MULT.size() - 1)])
```

Trong `make_unit`, thêm `"q": 0` vào dict `u` (sau `"pts": 1`):

```gdscript
	var u := {"id": nid, "sect": sect, "el": el, "realm": 0, "pts": 1, "q": 0, "skills": {passive: 1}, "choice": [], "swap": [], "pending": false, "pos": -1.0, "row": 1.0, "starter": false}
```

Nhân hệ số:

```gdscript
func u_max_hp(u) -> float:
	var h: float = VK.SECT[u.sect].hp + float(skill_bonus(u, "hp")) + sect_stat(u, "hp") + all_stat("hp")
	h *= pts_mult(u) * q_mult(u)
	if u.realm >= 2:
		h *= 1.25
	return h * (1.0 + shop.eff("hp_pct", u.sect) / 100.0) * (1.0 + all_stat("hp_pct") / 100.0)


func u_dmg(u) -> float:
	var d: float = VK.SECT[u.sect].dmg + float(skill_bonus(u, "atk")) + sect_stat(u, "atk")
	return d * pts_mult(u) * q_mult(u) * (1.0 + shop.eff("atk_pct", u.sect) / 100.0) * (1.0 + all_stat("atk_pct") / 100.0)
```

```gdscript
func u_heal(u) -> float:
	var raw_heal := VK.DAN_HEAL_BASE + float(skill_bonus(u, "heal")) + sect_stat(u, "heal")
	return raw_heal * pts_mult(u) * q_mult(u) * (1.0 + shop.eff("heal_pct") / 100.0) * VK.DAN_HEAL_MULT
```

Lưu ý: `merge_preview` dựng `sim` không có khoá `q` → `q_mult` dùng `u.get("q", 0)` nên không lỗi (Task 3 sửa cho đúng số).

- [ ] **Step 4: Chạy test, xác nhận qua**

Run: `godot --headless --path godot -s res://tests/sim_test.gd` và `godot --headless --path godot -s res://tests/passive_test.gd`
Expected: không FAIL; tổng kết 0 lỗi (q mặc định 0 nên test cũ không đổi).

- [ ] **Step 5: Commit**

```bash
git add godot/scripts/data.gd godot/scripts/game.gd godot/tests/sim_test.gd
git commit -m "feat: phẩm chất đệ tử — dữ liệu và hệ số chỉ số"
```

---

### Task 2: Rút phẩm khi chiêu mộ trên bàn

**Files:**
- Modify: `godot/scripts/game.gd` (biến `rng` ~10, `stats` ~87, `_init` ~98, `_resolve` ~520, `recruit` ~559)
- Test: `godot/tests/sim_test.gd` (`test_pham_chat`)

- [ ] **Step 1: Viết test hỏng** — nối vào cuối `test_pham_chat()`:

```gdscript
	# rút phẩm theo n
	var gq = Game.new(92)
	check(gq.roll_quality(9) == 3, "9 cung cùng môn → chắc Thiên phẩm")
	var keep: Dictionary = Game.Q_WEIGHTS.duplicate(true)
	Game.Q_WEIGHTS[3] = [0, 100, 0, 0]
	check(gq.roll_quality(3) == 1, "Trọng số ép n=3 → Linh phẩm")
	Game.Q_WEIGHTS = keep
	# bàn 9 cung một môn: mọi đệ tử bước đầu ra Thiên phẩm
	var g9 = Game.new(93)
	g9._resolve(["kiem", "kiem", "kiem", "kiem", "kiem", "kiem", "kiem", "kiem", "kiem"])
	var all_thien := true
	for id in g9.steps[0].recruit_ids:
		all_thien = all_thien and int(g9.get_unit(int(id)).q) == 3
	check(g9.steps[0].recruit_ids.size() == 8 and all_thien, "Bàn 9 cung Kiếm: 8 đệ tử Thiên phẩm")
	check(int(g9.stats.q_counts[3]) >= 8, "stats.q_counts đếm Thiên phẩm")
	# phẩm không làm lệch luồng bàn: cùng seed, tắt phẩm vs bật phẩm → cùng bàn, cùng linh căn
	var keep2: Dictionary = Game.Q_WEIGHTS.duplicate(true)
	var ga = Game.new(94)
	for k in Game.Q_WEIGHTS:
		Game.Q_WEIGHTS[k] = [100, 0, 0, 0]
	var gb = Game.new(94)
	Game.Q_WEIGHTS = keep2
	ga.stones = 9999
	gb.stones = 9999
	var same := true
	for i in 6:
		ga.spin()
		Game.Q_WEIGHTS = {3: [100, 0, 0, 0], 4: [100, 0, 0, 0], 5: [100, 0, 0, 0], 6: [100, 0, 0, 0], 9: [100, 0, 0, 0]}
		gb.spin()
		Game.Q_WEIGHTS = keep2
		same = same and ga.grid == gb.grid and ga.els == gb.els
	var ea := ga.units.map(func(u): return [u.sect, u.el, u.skills.keys()])
	var eb := gb.units.map(func(u): return [u.sect, u.el, u.skills.keys()])
	check(same and ea == eb, "Phẩm dùng luồng riêng: bàn/linh căn/bị động không đổi")
	# nguồn khác luôn Phàm
	var gs = Game.new(95, {"start_unit": 1})
	var all_pham := true
	for u in gs.units:
		all_pham = all_pham and int(u.q) == 0
	check(all_pham, "Đệ tử khởi đầu và Thu Đồ là Phàm phẩm")
	var bought: Dictionary = gs.recruit("the", 3, "Thổ")
	check(int(bought.q) == 0, "recruit không truyền q (Phường Thị) → Phàm phẩm")
```

- [ ] **Step 2: Chạy test, xác nhận hỏng**

Run: `godot --headless --path godot -s res://tests/sim_test.gd`
Expected: lỗi vì `roll_quality`, `stats.q_counts` chưa có.

- [ ] **Step 3: Cài đặt** trong `godot/scripts/game.gd`

Sau `var skill_rng := ...` (dòng ~11):

```gdscript
var q_rng := RandomNumberGenerator.new() # luồng riêng rút phẩm chất: không làm lệch luồng của bàn quay
```

Trong `stats`, thêm khoá:

```gdscript
	"q_counts": [0, 0, 0, 0], # số đệ tử chiêu mộ trên bàn theo phẩm (Phàm..Thiên)
```

Trong `_init`, sau `skill_rng.seed = s ^ 0x5EED`:

```gdscript
	q_rng.seed = s ^ 0x9A11
```

Dưới `q_mult` (Task 1):

```gdscript
## Rút phẩm (0..3) theo n = số cung cùng môn với đường trúng; luôn rút đúng một lần trên q_rng.
func roll_quality(n: int) -> int:
	var key := 9 if n >= 9 else (6 if n >= 6 else maxi(3, n))
	var w: Array = Q_WEIGHTS[key]
	var total := 0
	for x in w:
		total += int(x)
	var r := q_rng.randi_range(1, maxi(1, total))
	for i in w.size():
		r -= int(w[i])
		if r <= 0:
			return i
	return 0
```

`recruit` thêm tham số `q` (cuối danh sách, mặc định 0 để Phường Thị/Thu Đồ không đổi):

```gdscript
func recruit(sect: String, pts := 1, el := "", r: RandomNumberGenerator = null, board_el := "", q := 0) -> Dictionary:
	var u := make_unit(sect, r)
	u.q = q
```

và đổi dòng log cuối:

```gdscript
	var qn: String = (VK.QUALITY[q].name + " ") if q > 0 else ""
	add_log("Chiêu mộ %s%s linh căn %s (%s) → ra sân." % [qn, VK.SECT[sect].name, u.el, realm_name(u)])
```

Trong `_resolve`, vòng tạo đệ tử:

```gdscript
	for st in steps:
		for li in st.hits:
			var s: String = st.grid[LINES[li][0]]
			var n: int = st.grid.count(s) # số cung cùng môn ở bước rơi này
			var q := roll_quality(n)
			stats.q_counts[q] += 1
			var nu := recruit(s, 1, "", null, line_el(li, els) if els.size() == 9 else "", q)
			st.recruits.append(s)
			st.recruit_ids.append(nu.id)
```

- [ ] **Step 4: Chạy test, xác nhận qua**

Run: `godot --headless --path godot -s res://tests/sim_test.gd`
Expected: 0 FAIL.

- [ ] **Step 5: Commit**

```bash
git add godot/scripts/game.gd godot/tests/sim_test.gd
git commit -m "feat: rút phẩm chất khi chiêu mộ theo số cung cùng môn"
```

---

### Task 3: Hợp thành giữ phẩm người nhận

**Files:**
- Modify: `godot/scripts/game.gd` (`merge_preview`, dòng `var sim := {...}` ~854)
- Test: `godot/tests/sim_test.gd`

- [ ] **Step 1: Viết test hỏng** — nối vào `test_pham_chat()`:

```gdscript
	# hợp thành: người nhận giữ phẩm, preview khớp
	var gm = Game.new(96)
	gm.units.clear()
	var t: Dictionary = gm.recruit("kiem", 2, "Kim", null, "", 1)
	var d: Dictionary = gm.recruit("kiem", 2, "Kim", null, "", 3)
	var pv: Dictionary = gm.merge_preview(t.id, d.id)
	gm.merge(t.id, d.id)
	check(int(t.q) == 1, "Hợp thành: người nhận giữ phẩm của mình (Linh, không lấy Thiên)")
	check(is_equal_approx(pv.atk_to, gm.u_dmg(t)) and int(pv.hp_to) == ceili(gm.u_max_hp(t)), "merge_preview tính cả hệ số phẩm")
```

- [ ] **Step 2: Chạy test** — Expected: FAIL "merge_preview tính cả hệ số phẩm" (sim thiếu q).

- [ ] **Step 3: Cài đặt** — trong `merge_preview`:

```gdscript
	var sim := {"sect": t.sect, "skills": after, "pts": pts_to, "realm": realm_to, "q": int(t.get("q", 0))}
```

(`merge` không đổi: không động tới `t.q`.)

- [ ] **Step 4: Chạy test** — `sim_test.gd` Expected: 0 FAIL.

- [ ] **Step 5: Commit**

```bash
git add godot/scripts/game.gd godot/tests/sim_test.gd
git commit -m "feat: hợp thành giữ phẩm người nhận, preview tính phẩm"
```

---

### Task 4: Tooltip và panel Nhân vật

**Files:**
- Modify: `godot/scripts/play_ui.gd` (`unit_tip` ~75)
- Modify: `godot/scripts/ui/ui_play.gd` (~1117, sau `name_row.add_child(el_pill(u.el, 11))`)
- Test: `godot/tests/ui_test.gd`

- [ ] **Step 1: Viết test hỏng** — trong `godot/tests/ui_test.gd`, cạnh các check `unit_tip` hiện có (~dòng 73), thêm:

```gdscript
	var gq = Game.new(5)
	var uq: Dictionary = gq.recruit("kiem", 1, "Kim", null, "", 2)
	check(PlayUI.unit_tip(gq, uq)[0].contains("Địa phẩm"), "Tooltip hiện tên phẩm khi q > 0")
	var up: Dictionary = gq.recruit("kiem", 1, "Kim")
	check(not PlayUI.unit_tip(gq, up)[0].contains("phẩm"), "Phàm phẩm không ghi phẩm")
```

(Nếu `ui_test.gd` dùng tên preload khác cho `Game`/`PlayUI`, dùng đúng tên đó.)

- [ ] **Step 2: Chạy** `godot --headless --path godot -s res://tests/ui_test.gd` — Expected: FAIL.

- [ ] **Step 3: Cài đặt**

`play_ui.gd` `unit_tip`, dòng đầu:

```gdscript
	var q := int(u.get("q", 0))
	var lines := [
		"%s · %s%s" % [VK.SECT[u.sect].name, u.el, (" · " + VK.QUALITY[q].name) if q > 0 else ""],
		"%s · tu vi %d" % [Game.realm_name(u), int(u.pts)],
	]
```

`ui_play.gd`, sau `name_row.add_child(el_pill(u.el, 11))`:

```gdscript
	var uq := int(u.get("q", 0))
	if uq > 0:
		name_row.add_child(rich("[color=#%s]%s[/color]" % [VK.QUALITY[uq].color.to_html(false), VK.QUALITY[uq].name], 12))
```

(Nếu `rich` trong HBox co về 0 rộng, đặt `fit_content = true` và `custom_minimum_size.x = 80` cho label đó.)

- [ ] **Step 4: Chạy** `ui_test.gd` + `godot --headless --path godot --check-only -s res://scripts/ui/ui_play.gd` — Expected: 0 FAIL, không lỗi parse.

- [ ] **Step 5: Commit**

```bash
git add godot/scripts/play_ui.gd godot/scripts/ui/ui_play.gd godot/tests/ui_test.gd
git commit -m "feat: hiện phẩm chất trong tooltip và panel Nhân vật"
```

---

### Task 5: Vòng phẩm dưới chân + hiệu ứng chiêu mộ

**Files:**
- Modify: `godot/scripts/battle_view.gd` (`foot` ~679, `_draw_unit_prep` ~1033, `_draw_battle_unit` ~1179)
- Modify: `godot/scripts/ui/ui_board.gd` (vòng `for k in st.recruit_ids.size()` ~214)

- [ ] **Step 1: Thêm hàm vẽ** — `battle_view.gd`, ngay dưới `func foot(...)`:

```gdscript
## Vòng màu phẩm chất dưới chân (chỉ Linh phẩm trở lên); Thiên phẩm nhấp nháy nhẹ.
func q_ring(u, c: Vector2, s: float, alpha := 1.0) -> void:
	var q := int(u.get("q", 0))
	if q <= 0:
		return
	var col: Color = VK.QUALITY[q].color
	var pulse := 0.85 + 0.15 * sin(clock * 4.0) if q == 3 else 1.0
	draw_set_transform(c + _shake_off, 0.0, Vector2(1.0, 0.28))
	draw_arc(Vector2.ZERO, 30.0 * s, 0.0, TAU, 48, Color(col, (0.5 + 0.15 * q) * alpha * pulse), 1.5 + 0.6 * q)
	draw_set_transform(_shake_off, 0.0, Vector2.ONE)
```

- [ ] **Step 2: Gọi hàm** — trong `_draw_unit_prep`, ngay sau dòng `foot(Vector2(x, g), 48 * s, Color(VK.EL_COLOR[u.el], alpha))`:

```gdscript
	q_ring(u, Vector2(x, g), s, alpha)
```

Trong `_draw_battle_unit`, ngay sau `foot(Vector2(cx, g), 48 * s, VK.EL_COLOR[u.el])`:

```gdscript
	q_ring(u.u, Vector2(cx, g), s, a)
```

- [ ] **Step 3: Hiệu ứng chiêu mộ** — `ui_board.gd`, trong vòng `for k in st.recruit_ids.size():`, sau `bview.summon_fx.spawn(...)`:

```gdscript
			var nq := int(nu.get("q", 0))
			if nq >= 2:
				dial.flash_el(nu.el)
				sfx.play("unlock" if nq == 3 else "recruit", 1.2 if nq == 3 else 1.1)
				_banner("%s %s!" % [VK.QUALITY[nq].name.to_upper(), VK.SECT[nu.sect].name], VK.QUALITY[nq].color, 30 if nq == 3 else 24)
```

Lưu ý: banner gộp "Chiêu mộ …" phía dưới sẽ đè banner này cùng bước; nếu đè mất thì chuyển khối trên xuống **sau** `_banner(txt, ...)` của bước đó và thêm `await _wait(0.35)` trước nó (kiểm tra `if G != run_g: return` sau await như code xung quanh).

- [ ] **Step 4: Kiểm tra**

Run:
```
godot --headless --path godot --check-only -s res://scripts/battle_view.gd
godot --headless --path godot --check-only -s res://scripts/ui/ui_board.gd
godot --headless --path godot -s res://tests/audio_test.gd
godot --path godot -s res://tests/shot.gd
```
Expected: không lỗi parse; audio_test 0 FAIL (chỉ dùng âm có sẵn `unlock`, `recruit`). Mở ảnh `%APPDATA%\Godot\app_userdata\Cultivation Slots\shot_*.png` màn chơi: vòng phẩm hiện dưới chân (nếu ảnh chụp không có đệ tử phẩm > 0, tạm đặt `Game.Q_WEIGHTS[3] = [0,0,0,100]` trong shot để thấy rồi bỏ).

- [ ] **Step 5: Commit**

```bash
git add godot/scripts/battle_view.gd godot/scripts/ui/ui_board.gd
git commit -m "feat: vòng phẩm dưới chân và hiệu ứng ra Địa/Thiên phẩm"
```

---

### Task 6: `balance.gd` đo mốc nền và độ lệch do may mắn

**Files:**
- Modify: `godot/tests/balance.gd`

- [ ] **Step 1: Thêm cột phẩm vào VARIANTS** — mỗi biến thể thêm phần tử thứ 7 `q_on` (bool). Thay mảng:

```gdscript
const VARIANTS := [
	# tên, HP yêu, sát thương yêu, thưởng gốc, thưởng mỗi đợt, cây đầy?, phẩm bật?
	["Nền (tắt phẩm), cây trống", 3.25, 1.0, 15, 4, false, false],
	["Nền (tắt phẩm), cây đầy", 3.25, 1.0, 15, 4, true, false],
	["Có phẩm, cây trống", 3.25, 1.0, 15, 4, false, true],
	["Có phẩm, cây đầy", 3.25, 1.0, 15, 4, true, true],
]
```

- [ ] **Step 2: Bật/tắt phẩm và tách tỉ lệ thắng** — trong `_init`, trước vòng `for v in VARIANTS:` lưu `var q_keep: Dictionary = Game.Q_WEIGHTS.duplicate(true)`. Đầu mỗi biến thể:

```gdscript
		Game.Q_WEIGHTS = q_keep.duplicate(true)
		if not v[6]:
			for k in Game.Q_WEIGHTS:
				Game.Q_WEIGHTS[k] = [100, 0, 0, 0]
		var luck := {"thien": [0, 0], "dia": [0, 0], "thuong": [0, 0]} # nhóm → [số ván, thắng]
```

Trong vòng ván, sau `var G = Bot.play(...)`:

```gdscript
			var qc: Array = G.stats.q_counts
			var grp := "thien" if int(qc[3]) > 0 else ("dia" if int(qc[2]) > 0 else "thuong")
			luck[grp][0] += 1
			if G.result == "win":
				luck[grp][1] += 1
```

Sau dòng `print(...)` của biến thể:

```gdscript
		if v[6]:
			for grp in ["thien", "dia", "thuong"]:
				var nn: int = luck[grp][0]
				print("    %-28s %4d ván  thắng %5.1f%%" % [{"thien": "≥1 Thiên phẩm", "dia": "≥1 Địa (không Thiên)", "thuong": "chỉ Phàm/Linh"}[grp], nn, 100.0 * luck[grp][1] / maxi(1, nn)])
```

Cuối `_init` (trước khối "Skill (cây trống)") khôi phục `Game.Q_WEIGHTS = q_keep`.

- [ ] **Step 3: Kiểm tra cú pháp** — `godot --headless --path godot --check-only -s res://tests/balance.gd` → không lỗi.

- [ ] **Step 4: Commit**

```bash
git add godot/tests/balance.gd
git commit -m "test: balance.gd đo mốc nền tắt phẩm và tỉ lệ thắng theo may mắn"
```

---

### Task 7: Chạy cân bằng và chỉnh núm phẩm

Dùng skill `balancing-van-kiep`. Chỉ chỉnh `Game.Q_WEIGHTS` / `Game.Q_MULT`; **không** đổi sức yêu, không sửa cây kĩ năng.

- [ ] **Step 1: Chạy** `godot --headless --path godot -s res://tests/sim_test.gd` (0 FAIL) rồi `godot --headless --path godot -s res://tests/balance.gd` (chạy nền, chậm). Ghi lại bảng.

- [ ] **Step 2: Đối chiếu tiêu chí**
  - Nền (tắt phẩm): ~17–20% / ~60% (phải khớp số hiện tại 17,3% / 61,0% vì luật nền không đổi; lệch nhiều là có lỗi — dừng, điều tra).
  - Có phẩm: cây trống ≤ 28%, cây đầy ≤ 70%.
  - Nhóm "≥1 Thiên phẩm" thắng rõ hơn nhóm "chỉ Phàm/Linh"; nhóm "chỉ Phàm/Linh" không thấp hơn mốc nền quá ~3 điểm %.

- [ ] **Step 3: Nếu vượt trần** — giảm dần (một núm mỗi lần, chạy lại): trước hết hạ trọng số Địa/Thiên ở `n = 3` và `n = 4`; nếu vẫn vượt thì hạ `Q_MULT` (vd `[1.0, 1.1, 1.25, 1.6]`). Nếu dưới trần nhiều và nhóm Thiên không khác biệt rõ → có thể tăng `Q_MULT[3]`.

- [ ] **Step 4: Đưa số cho người dùng duyệt** — trình bảng trước/sau + bộ núm đề xuất; **chờ người dùng duyệt** rồi mới chốt vào `game.gd`.

- [ ] **Step 5: Commit**

```bash
git add godot/scripts/game.gd
git commit -m "balance: chốt núm phẩm chất (Q_WEIGHTS/Q_MULT)"
```

---

### Task 8: Tài liệu

**Files:** `docs/balance.md`, `van-kiep-dac-ta.md`, `docs/ban-chieu-mo.md`, `CLAUDE.md`

- [ ] **Step 1:** `docs/balance.md` — mục mới ngày 2026-12-07 "Phẩm chất đệ tử": bảng mốc nền (tắt phẩm) và có phẩm, ba nhóm may mắn, bộ núm đã chốt, quy tắc "phẩm được lệch lên tới 28% / 70%, không bù bằng sức yêu".
- [ ] **Step 2:** `van-kiep-dac-ta.md` — mục "Phẩm chất đệ tử": 4 bậc, hệ số, bảng tỉ lệ theo n, nguồn khác Phàm, hợp thành giữ phẩm người nhận.
- [ ] **Step 3:** `docs/ban-chieu-mo.md` — thêm dòng: "Mỗi đệ tử của đường trúng rút phẩm trên `q_rng` riêng theo n = số cung cùng môn ở bước rơi (`roll_quality`); 9 cung → Thiên phẩm."
- [ ] **Step 4:** `CLAUDE.md` — trong danh sách núm thêm `Game.Q_MULT` / `Game.Q_WEIGHTS` (hệ số và tỉ lệ phẩm chất); trong mục `game.gd` của Kiến trúc thêm "phẩm chất (`q`, `roll_quality`, `q_mult`)"; cập nhật dòng số cân bằng hiện tại nếu Task 7 đổi.
- [ ] **Step 5: Commit**

```bash
git add docs/balance.md van-kiep-dac-ta.md docs/ban-chieu-mo.md CLAUDE.md
git commit -m "docs: phẩm chất đệ tử"
```

---

## Kiểm tra cuối

- `sim_test.gd`, `passive_test.gd`, `ui_test.gd`, `audio_test.gd` đều 0 FAIL.
- Chạy game (`godot --path godot`), chiêu mộ vài lần: thấy tên phẩm trong panel, vòng màu dưới chân, banner khi ra Địa/Thiên.
