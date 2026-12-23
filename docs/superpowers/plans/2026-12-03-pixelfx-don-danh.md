# pixelfx cho đòn đánh Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Mọi đòn trong trận (đánh thường, hồi máu, thần thông, Vạn Kiếm/Thiên Lôi, yêu cào) hiển thị bằng sprite sheet pixelfx tô màu theo hành, thay nét vẽ tay (giữ nét vẽ tay làm dự phòng khi thiếu asset).

**Architecture:** Xuất sprite sheet `assets/fx/atk_<kind>_<hành>` bằng script có sẵn (thêm `--config/--prefix`). `battle.gd` gắn thêm `el` vào sự kiện vfx (không đổi luật). `skill_vfx.gd` thành lớp phát pixelfx chung (prefix, neo from/to, lật ngang). `battle_view.gd` chuyển vfx có sprite sang lớp đó và bỏ nét vẽ tay của chúng.

**Tech Stack:** Godot 4.7.2 / GDScript; Node (tools/*.mjs) + repo pixelfx ở `D:\projects\pixelfx`.

Spec: `docs/superpowers/specs/2026-12-03-pixelfx-don-danh-design.md`

Godot: `$g = "C:\Users\KienBui\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"`. Luôn chạy test với `--quit-after 100000` để lỗi biên dịch không làm treo: `& $g --headless --path godot --quit-after 100000 -s res://tests/<tên>.gd`.

Nhánh: tiếp tục trên `feature/linh-thach-thang-thua` (đã có các thay đổi kinh tế chưa merge).

---

### Task 1: Xuất sprite sheet `atk_*`

**Files:**
- Create: `tools/attack_fx_config.json`
- Modify: `tools/export_skill_fx.mjs` (đọc `--config`, `--prefix`; phần giấy phép)
- Modify: `godot/assets/MANIFEST.md`, `godot/assets/fx/LICENSE-pixelfx.txt` (do script sinh)
- Create: `godot/assets/fx/atk_*_{kim,moc,thuy,hoa,tho}.png/.json` (60 cặp file)

- [ ] **Step 1:** Tạo `tools/attack_fx_config.json`:

```json
{
  "the": "impacts/blunt-hit",
  "kiem": "melee/sword-slash",
  "dan": "arcane/mana-burst",
  "loi": "lightning/zap-hit",
  "heal": "holy/heal",
  "claw": "melee/claw-swipe",
  "act_the": "impacts/ground-slam",
  "act_kiem": "melee/heavy-cleave",
  "act_loi": "lightning/lightning-strike",
  "act_dan": "holy/blessing",
  "van_kiem": "melee/dagger-flurry",
  "thien_loi": "lightning/storm-cloud"
}
```

- [ ] **Step 2:** Sửa `tools/export_skill_fx.mjs`: lấy repo từ đối số vị trí đầu tiên; thêm tuỳ chọn `--config <file>` (mặc định `tools/skill_fx_config.json`) và `--prefix <p>` (mặc định `skill`); tên file ra `${prefix}_${kind}_${key}`. Phần ghi giấy phép: đọc file LICENSE-pixelfx.txt hiện có và giữ dòng `- summon_*` và dòng `- skill_*` (nếu prefix khác thì giữ nguyên dòng skill cũ), thêm/thay dòng `- ${prefix}_*: <các id>`. Chạy `node tools/export_skill_fx.mjs` không đối số phải in usage.

- [ ] **Step 3:** Cài phụ thuộc pixelfx nếu cần (`npm ci` trong `D:\projects\pixelfx`, chỉ khi `render.mjs` báo thiếu module), rồi chạy từ gốc dự án:

`node tools/export_skill_fx.mjs D:\projects\pixelfx --config tools/attack_fx_config.json --prefix atk`

Expected: 60 file `.png` + 60 `.json` mới `godot/assets/fx/atk_*`. Kiểm: `(Get-ChildItem godot/assets/fx -Filter 'atk_*.png').Count` = 60; mở 1–2 PNG bằng Read để xem hình hợp lý.

- [ ] **Step 4:** Nhập asset: `& $g --headless --path godot --import` (tạo `.png.import`).

- [ ] **Step 5:** `godot/assets/MANIFEST.md`: thêm mục `## fx/atk_* — hiệu ứng đòn đánh (pixelfx, MIT)` với câu lệnh xuất và bảng `| kind | effect pixelfx | dùng cho |` theo bảng của spec.

- [ ] **Step 6: Commit** — `git add tools/attack_fx_config.json tools/export_skill_fx.mjs godot/assets/MANIFEST.md godot/assets/fx/LICENSE-pixelfx.txt godot/assets/fx/atk_*` (gồm `.png.import` của atk_*; KHÔNG add các `skill_*.png.import` đang sửa sẵn). Message: `feat(fx): xuất sprite sheet pixelfx cho đòn đánh (atk_*)`.

---

### Task 2: `battle.gd` gắn hành vào vfx, Đan sư có kind `dan`

**Files:**
- Modify: `godot/scripts/battle.gd:160-161` (`add_vfx`), `:257`, `:271`, `:279`, `:290`, `:431`, `:441`, `:450`, `:457`, `:458`
- Test: `godot/tests/sim_test.gd` (thêm khối mới trước `print("== Tái lập")`)

- [ ] **Step 1: Test hỏng** — thêm:

```gdscript
	print("== Vfx đòn đánh")
	var gvx = Game.new(91)
	gvx.units.clear()
	var dvx: Dictionary = gvx.recruit("dan", 1, "Thủy")
	dvx.pos = 4.5
	var bvx = gvx.begin_battle()
	var seen_dan := false
	var seen_claw := false
	var dan_el_ok := true
	var claw_el_ok := true
	for i in 400:
		bvx.step()
		for v in bvx.vfx:
			if v.kind == "dan":
				seen_dan = true
				dan_el_ok = dan_el_ok and v.get("el", "") == "Thủy"
			if v.kind == "claw":
				seen_claw = true
				claw_el_ok = claw_el_ok and v.get("el", "") == "Mộc" # đợt 1: yêu lang Mộc
		if bvx.over != "":
			break
	check(seen_dan and dan_el_ok, "Đan sư đánh thường phát vfx 'dan' mang hành của Đan sư")
	check(seen_claw and claw_el_ok, "Yêu cào phát vfx 'claw' mang hành của yêu")
```

Run sim_test → Expected: 2 FAIL mới.

- [ ] **Step 2: Cài đặt**

```gdscript
func add_vfx(kind: String, from: float, to: float, col := Color.WHITE, dur := 0.3, fr := 1.0, tr := 1.0, el := "") -> void:
	vfx.append({"kind": kind, "from": from, "to": to, "col": col, "life": dur, "max": dur, "new": true, "fr": fr, "tr": tr, "el": el})
```

Các lời gọi (thêm đối số cuối `el`):
- 257: `add_vfx(u.sect, u.pos, in_r[0].pos, VK.EL_COLOR[u.el], 0.28, u.row, in_r[0].row, u.el)` (bỏ `"kiem" if u.sect == "dan"`)
- 271 `van_kiem`: `..., u.row, e.row, u.el)`
- 279 `thien_loi`: `..., e0.row, e0.row, u.el)`
- 290 `claw`: `..., e.row, b.row, e.el)`
- 431 `act_the`, 441 `act_kiem`, 450 `act_loi`, 457 `heal`, 458 `act_dan`: thêm `, u.el`

- [ ] **Step 3:** `battle_view.gd::_draw_vfx` có nhánh `"kiem"` vẽ tay; thêm `"dan"` dùng chung nhánh đó (`"kiem", "dan":`) để dự phòng không mất hình. `_vfx_sound`: nếu có `"kiem"` thì cho `"dan"` cùng âm (kiểm tra `match v.kind` ở ~dòng 197).

- [ ] **Step 4:** Chạy sim_test, passive_test → 0 FAIL. (`audio_test` cũng phải OK vì có thể liệt kê kind âm.)

- [ ] **Step 5: Commit** — `feat(battle): vfx mang hành người ra đòn, Đan sư đánh thường có kind riêng`.

---

### Task 3: Lớp phát pixelfx chung + chuyển đòn đánh sang pixelfx

**Files:**
- Modify: `godot/scripts/skill_vfx.gd`
- Modify: `godot/scripts/battle_view.gd` (~dòng 165–171 vòng vfx mới; `_draw_battle` ~712; `_draw_vfx`)
- Create: `godot/tests/fx_test.gd`

- [ ] **Step 1: Test hỏng** — `godot/tests/fx_test.gd`:

```gdscript
extends SceneTree
## Chạy: godot --headless --path godot -s res://tests/fx_test.gd
## Mọi đòn đánh có sprite sheet pixelfx đủ 5 hành.

const SkillVfx = preload("res://scripts/skill_vfx.gd")
const View = preload("res://scripts/battle_view.gd")
const VK = preload("res://scripts/data.gd")

var fails := 0


func check(cond: bool, name: String) -> void:
	if cond:
		print("  PASS ", name)
	else:
		fails += 1
		print("  FAIL ", name)


func _init() -> void:
	print("== Sprite sheet đòn đánh")
	check(View.ATTACK_FX.size() == 12, "Bảng ATTACK_FX có 12 đòn")
	for kind in View.ATTACK_FX:
		for el in SkillVfx.EL_KEY:
			var sh: Dictionary = SkillVfx.sheet(kind, el, "atk")
			check(not sh.is_empty() and int(sh.frames) > 0, "atk_%s_%s có sprite" % [kind, SkillVfx.EL_KEY[el]])
	check(View.ATTACK_FX.claw.flip and not View.ATTACK_FX.kiem.flip, "Chỉ đòn yêu (claw) lật ngang")
	check(not SkillVfx.sheet("sk_crit_hit", "Kim").is_empty(), "Sheet bị động skill_* vẫn đọc được")
	print("FAILS: ", fails)
	quit(1 if fails > 0 else 0)
```

Run → Expected: SCRIPT ERROR / FAIL (chưa có `ATTACK_FX`, `sheet` chưa nhận prefix).

- [ ] **Step 2: `skill_vfx.gd`**

- `const MAX_ITEMS := 40`
- `static func sheet(kind: String, el: String, prefix := "skill") -> Dictionary`: `var key := "%s_%s_%s" % [prefix, kind.trim_prefix("sk_"), EL_KEY.get(el, "kim")]`; `var base := "res://assets/fx/%s" % key` (cache theo key).
- `func play(v: Dictionary, prefix := "skill", anchor_from := false, on_enemy = null, flip := false) -> void`:

```gdscript
func play(v: Dictionary, prefix := "skill", anchor_from := false, on_enemy = null, flip := false) -> void:
	var sh := sheet(String(v.kind), String(v.get("el", "Kim")), prefix)
	if sh.is_empty():
		return
	while items.size() >= MAX_ITEMS:
		items.pop_front()
	var enemy: bool = bool(v.get("on_enemy", false)) if on_enemy == null else bool(on_enemy)
	items.append({
		"sh": sh, "t": 0.0,
		"pos": float(v.from if anchor_from else v.to),
		"row": float(v.get("fr", 1.0) if anchor_from else v.get("tr", 1.0)),
		"enemy": enemy, "flip": flip,
	})
```

- `_draw`: khi `it.flip`, vẽ lật ngang quanh chân neo:

```gdscript
		var rect := Rect2(foot - sh.pivot * s, Vector2(sh.fw, sh.fh) * s)
		if it.get("flip", false):
			draw_set_transform(Vector2(2.0 * foot.x, 0.0), 0.0, Vector2(-1, 1))
			draw_texture_rect_region(sh.tex, rect, src)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_texture_rect_region(sh.tex, rect, src)
```

(Lật quanh trục x = foot.x: x' = 2·foot.x − x.)

- [ ] **Step 3: `battle_view.gd`**

Hằng (gần đầu file):

```gdscript
## Đòn đánh phát bằng pixelfx (assets/fx/atk_<kind>_<hành>): neo "to" (đích) hay "from" (người tung), đích là yêu hay đệ tử, lật ngang.
const ATTACK_FX := {
	"the": {"from": false, "enemy": true, "flip": false},
	"kiem": {"from": false, "enemy": true, "flip": false},
	"dan": {"from": false, "enemy": true, "flip": false},
	"loi": {"from": false, "enemy": true, "flip": false},
	"heal": {"from": false, "enemy": false, "flip": false},
	"claw": {"from": false, "enemy": false, "flip": true},
	"act_the": {"from": true, "enemy": false, "flip": false},
	"act_kiem": {"from": false, "enemy": true, "flip": false},
	"act_loi": {"from": false, "enemy": true, "flip": false},
	"act_dan": {"from": true, "enemy": false, "flip": false},
	"van_kiem": {"from": false, "enemy": true, "flip": false},
	"thien_loi": {"from": false, "enemy": true, "flip": false},
}
```

Trong vòng `for v in battle.vfx: if v.new:` (sau `_vfx_sound(v)`):

```gdscript
				if String(v.kind).begins_with("sk_"):
					skill_vfx.play(v)
				elif ATTACK_FX.has(v.kind) and not SkillVfx.sheet(v.kind, String(v.get("el", "")), "atk").is_empty():
					var a: Dictionary = ATTACK_FX[v.kind]
					skill_vfx.play(v, "atk", a.from, a.enemy, a.flip)
					v.px = true # đã phát bằng pixelfx: _draw_vfx bỏ nét vẽ tay
```

Đầu `_draw_vfx(v)`: `if v.get("px", false): return`.

Lưu ý `el` rỗng (vfx cũ không có hành) → `sheet` trả theo `EL_KEY.get("", "kim")` = kim; chấp nhận.

- [ ] **Step 4:** Chạy `fx_test.gd` → `FAILS: 0`; chạy sim_test, passive_test, ui_test, audio_test → 0 FAIL.

- [ ] **Step 5: Kiểm bằng mắt** — `& $g --path godot --quit-after 100000 -s res://tests/shot.gd`; Read `%APPDATA%\Godot\app_userdata\Cultivation Slots\shot_battle.png` và `shot_hit.png`: thấy sprite pixelfx tại yêu/đệ tử, không còn nét vẽ tay của các đòn đó; cỡ không lấn át nhân vật. Nếu quá to/nhỏ: thêm `const ATK_SCALE := 0.8` riêng trong `skill_vfx.gd` (item mang `"k"` scale) và chỉnh; ghi lại giá trị.

- [ ] **Step 6: Commit** — `feat(fx): đòn đánh dùng pixelfx (atk_*), skill_vfx thành lớp phát chung; fx_test`.

---

### Task 4: Tài liệu

- [ ] `CLAUDE.md`: thêm lệnh `godot --headless --path godot -s res://tests/fx_test.gd   # mọi đòn đánh có sprite pixelfx đủ 5 hành`; dòng công cụ asset: `node tools/export_skill_fx.mjs <repo pixelfx> [--config tools/attack_fx_config.json --prefix atk]` (đòn đánh → `atk_*`); câu mô tả `skill_vfx.gd`: "phát pixelfx cho vfx `sk_*` (bị động) và đòn đánh trong `ATTACK_FX` của `battle_view.gd` (`atk_*`)". Ghi repo pixelfx clone ở `D:\projects\pixelfx`.
- [ ] Commit: `docs: pixelfx cho đòn đánh`.
