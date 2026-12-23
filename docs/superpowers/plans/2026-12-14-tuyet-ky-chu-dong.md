# Tuyệt kĩ chủ động — Kế hoạch triển khai

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Mỗi đệ tử có 1 tuyệt kĩ chủ động (rút trong 3 chiêu của môn, cấp 1–5) tự dùng theo hồi chiêu riêng, vfx `tk_*` tách khỏi đánh thường.

**Architecture:** Bảng `VK.ACTIVES` (dữ liệu) + module thuần `scripts/actives.gd` (kho, cấp, hợp thành, chữ, và phần trong trận `cast`/`tick` với mảng `battle.zones`). `battle.gd` chỉ gọi `Actives.try_cast` / `Actives.tick` và vài móc (khiêu khích, debuff, buff). Lớp hiển thị đọc vfx `tk_*` qua bảng `ACTIVE_FX` trong `battle_view.gd`, sheet pixelfx `assets/fx/tk_<kind>_<hành>`.

**Tech Stack:** Godot 4.7 / GDScript, test là `SceneTree` script (`check(cond, name)`), node cho công cụ xuất pixelfx.

**Spec:** `docs/superpowers/specs/2026-12-14-tuyet-ky-chu-dong-design.md`

**Quy ước chạy lệnh** (Git Bash, từ `D:\projects\VanKiep`):

```bash
GODOT="/c/Users/KienBui/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"
timeout 180 "$GODOT" --headless --path godot -s res://tests/<file>.gd 2>&1 | grep -E "FAIL|SCRIPT ERROR|Parse Error|Kết quả|FAILS"
```

Mọi test có timeout 180 s. Không chạy `balance.gd` / `tree_ablation.gd` / `passive_power.gd`.

---

## Bản đồ file

| File | Việc |
|---|---|
| `godot/scripts/data.gd` | Thêm `TK_MAX_LV`, `ACTIVES`; bỏ khoá `active` khỏi `SECT`; bỏ `DAN_LO_HPS`, `DAN_LO_DUR` (giữ `DAN_LO_RADIUS` cho Bạo Khí Đan Hương) |
| `godot/scripts/actives.gd` (mới) | Hàm thuần + `cast`/`tick` từng kiểu chiêu |
| `godot/scripts/game.gd` | `tk_rng`, `make_unit` gán `tk`/`tk_lv`, `merge`, `merge_preview(_lines)`, log đột phá |
| `godot/scripts/battle.gd` | Gắn trạng thái, `TK_ON`, `zones`, gọi `try_cast`/`tick`, khiêu khích, debuff, tốc đánh buff; xoá `_cast_active` |
| `godot/scripts/passive_fx.gd` | `strike` cộng buff Đại Hoàn Đan; sửa comment lò |
| `godot/scripts/skill_vfx.gd` | Tiền tố `tk`: tên sheet, thời lượng |
| `godot/scripts/battle_view.gd` | `ACTIVE_FX`, phát `tk_*`, âm, vẽ tay (sóng âm, kiếm rơi, trận đồ sét, dự phòng), vòng hồi chiêu; bỏ `act_*` |
| `godot/scripts/ui/ui_base.gd`, `ui_play.gd`, `ui_board.gd` | Dòng tuyệt kĩ ở panel Nhân vật, banner chiêu mộ, bỏ tên chủ động lúc đột phá |
| `tools/active_fx_config.json` (mới), `tools/attack_fx_config.json` | Config xuất sheet `tk_*`; bỏ 4 dòng `act_*` |
| `godot/assets/fx/tk_*` (mới), `godot/assets/fx/atk_act_*` (xoá), `godot/assets/MANIFEST.md` | Sheet và ghi nguồn |
| `godot/tests/active_test.gd` (mới) | Test tuyệt kĩ |
| `godot/tests/passive_test.gd`, `sim_test.gd`, `fx_test.gd` | Sửa chỗ dùng thần thông cũ |
| `CLAUDE.md` | Kiến trúc + lệnh test mới + núm `Battle.TK_ON` |

---

### Task 0: Nhánh làm việc

- [ ] **Step 1:** Cây làm việc đang có 2 thay đổi chưa commit từ trước (bỏ công/máu phẳng của bị động; quay chiêu mộ chậm lại). Hỏi người dùng có commit chúng riêng trước không. Sau đó tạo nhánh:

```bash
git checkout -b feat/tuyet-ky-chu-dong
```

Mọi bước "Commit" bên dưới chỉ làm khi người dùng đã đồng ý commit trên nhánh này.

---

### Task 1: Dữ liệu `ACTIVES` + hàm thuần trong `actives.gd`

**Files:**
- Modify: `godot/scripts/data.gd` (sau khối `SECT`, khoảng dòng 61)
- Create: `godot/scripts/actives.gd`
- Create: `godot/tests/active_test.gd`

- [ ] **Step 1: Viết test hỏng** — tạo `godot/tests/active_test.gd`:

```gdscript
extends SceneTree
## Chạy: godot --headless --path godot -s res://tests/active_test.gd
## Tuyệt kĩ chủ động: dữ liệu, cấp, hợp thành, chữ mô tả, nhịp dùng trong trận, tác dụng từng kiểu chiêu.

const VK = preload("res://scripts/data.gd")
const Game = preload("res://scripts/game.gd")
const Battle = preload("res://scripts/battle.gd")
const Actives = preload("res://scripts/actives.gd")
const PassiveFx = preload("res://scripts/passive_fx.gd")

var fails := 0
## Mặc định chỉ in FAIL + tổng kết; đặt VK_VERBOSE=1 để in cả PASS.
var VERBOSE := OS.get_environment("VK_VERBOSE") != ""


func check(cond: bool, name: String) -> void:
	if cond:
		if VERBOSE: print("  PASS ", name)
	else:
		fails += 1
		print("  FAIL ", name)


func _init() -> void:
	test_data()
	print("== Kết quả: %d FAIL" % fails)
	quit(1 if fails > 0 else 0)


func test_data() -> void:
	print("== Dữ liệu tuyệt kĩ")
	check(VK.ACTIVES.size() == 12, "12 tuyệt kĩ")
	var kinds := {}
	for sect in VK.SECT_KEYS:
		check(Actives.pool(sect).size() == 3, "Môn %s có 3 tuyệt kĩ" % sect)
	for id in VK.ACTIVES:
		var a: Dictionary = VK.ACTIVES[id]
		kinds[a.kind] = true
		check(a.has("name") and float(a.cd) > 0.0 and float(a.first) > 0.0 and String(id).begins_with(String(a.sect) + "."), "%s đủ trường name/cd/first, id theo môn" % id)
	check(kinds.size() == 12, "12 kiểu chiêu khác nhau")
	check(Actives.pool("kiem") == ["kiem.luu_tinh", "kiem.dai_canh", "kiem.luc_mach"], "Kho Kiếm đúng thứ tự khai báo")
	print("== Cấp và hồi chiêu")
	check(is_equal_approx(Actives.power(1), 1.0) and is_equal_approx(Actives.power(5), 1.8), "Sức mạnh Lv1 = 1, Lv5 = 1,8")
	check(is_equal_approx(Actives.cd("kiem.luu_tinh", 1), 6.0) and is_equal_approx(Actives.cd("kiem.luu_tinh", 5), 4.8), "CD Lv1 = 6s, Lv5 = 4,8s (−5%/cấp)")
	check(is_equal_approx(Actives.power(9), 1.8), "Cấp vượt 5 tính như 5")
	print("== Hợp thành")
	var a1 := {"sect": "kiem", "tk": "kiem.dai_canh", "tk_lv": 2}
	check(Actives.merged(a1, {"sect": "kiem", "tk": "kiem.dai_canh", "tk_lv": 1}) == ["kiem.dai_canh", 3], "Cùng chiêu: lên 1 cấp từ cấp cao hơn")
	check(Actives.merged({"sect": "kiem", "tk": "kiem.dai_canh", "tk_lv": 5}, {"sect": "kiem", "tk": "kiem.dai_canh", "tk_lv": 5}) == ["kiem.dai_canh", 5], "Trần Lv5")
	check(Actives.merged(a1, {"sect": "kiem", "tk": "kiem.luc_mach", "tk_lv": 3}) == ["kiem.luc_mach", 3], "Khác chiêu: giữ chiêu cấp cao hơn")
	check(Actives.merged(a1, {"sect": "kiem", "tk": "kiem.luc_mach", "tk_lv": 2}) == ["kiem.dai_canh", 2], "Khác chiêu bằng cấp: giữ của người nhận")
	check(Actives.unit_tk({"sect": "loi"}) == "loi.tich_ta" and Actives.unit_lv({"sect": "loi"}) == 1, "Đệ tử không có trường tk: chiêu đầu kho, Lv1")
	print("== Chữ mô tả")
	var all_text := true
	for id in VK.ACTIVES:
		for lv in range(1, 6):
			if Actives.effect_text(id, lv) == "" or not Actives.text(id, lv).begins_with("CD "):
				all_text = false
	check(all_text, "Mọi tuyệt kĩ có mô tả ở mọi cấp")
	check(Actives.effect_text("dan.dai_hoan", 1).contains("+30% công") and Actives.effect_text("dan.dai_hoan", 5).contains("+54% công"), "Mô tả nhân sức mạnh theo cấp")
	check(Actives.text("kiem.luu_tinh", 3).begins_with("CD 5,4s"), "Chữ CD dùng dấu phẩy thập phân")
	var tip: String = Actives.tooltip("loi.loi_tran", 2)
	check(tip.contains("▸ Lv2") and tip.contains("Lv5") and tip.begins_with("Lôi Trận"), "Tooltip: tên + Lv1–5, đánh dấu cấp hiện tại")
```

- [ ] **Step 2: Chạy test, phải hỏng**

Run: `timeout 180 "$GODOT" --headless --path godot -s res://tests/active_test.gd 2>&1 | grep -E "FAIL|SCRIPT ERROR|Parse Error|Kết quả"`
Expected: lỗi nạp `res://scripts/actives.gd` (chưa có file).

- [ ] **Step 3: Thêm dữ liệu vào `data.gd`** — chèn ngay sau dấu `}` đóng `const SECT := {...}` (trước dòng `## Hồi máu mỗi nhịp lấy nền...`):

```gdscript
## ---- Tuyệt kĩ chủ động (spec docs/superpowers/specs/2026-12-14-tuyet-ky-chu-dong-design.md) ----
## Mỗi đệ tử có 1 tuyệt kĩ (u.tk, cấp u.tk_lv 1..TK_MAX_LV) rút trong 3 chiêu của môn lúc chiêu mộ; trong trận tự dùng
## lần đầu sau `first` giây rồi mỗi Actives.cd(id, lv) giây. Sát thương / hồi / giáp / % buff, debuff nhân Actives.power(lv).
## Thứ tự khai báo = thứ tự kho (Actives.pool); chiêu đầu kho là mặc định cho đệ tử không có trường tk.
## Tham số theo kind — xem actives.gd (_roar, _guard, ...). dmg = sát thương phẳng × hệ số tu vi; mult = × công.
const TK_MAX_LV := 5
const ACTIVES := {
	"the.su_tu_hong": {"name": "Sư Tử Hống", "sect": "the", "kind": "roar", "cd": 7.0, "first": 3.0, "r": 2.0, "dmg": 10.0, "stun": 0.8, "push": 0.4},
	"the.minh_vuong": {"name": "Bất Động Minh Vương", "sect": "the", "kind": "guard", "cd": 10.0, "first": 2.0, "dur": 4.0, "shield": 0.30, "dr": 0.30, "r": 2.0},
	"the.khang_long": {"name": "Kháng Long Hữu Hối", "sect": "the", "kind": "dash", "cd": 9.0, "first": 3.0, "reach": 3.0, "mult": 2.5, "push": 0.8, "boss_push": 0.3, "pierce": 0.5, "pierce_r": 1.0},
	"kiem.luu_tinh": {"name": "Lưu Tinh Nhất Kiếm", "sect": "kiem", "kind": "sky_strike", "cd": 6.0, "first": 2.0, "mult": 3.0},
	"kiem.dai_canh": {"name": "Đại Canh Kiếm Trận", "sect": "kiem", "kind": "sword_array", "cd": 8.0, "first": 3.0, "r": 1.5, "dur": 3.0, "every": 0.3, "mult": 0.5, "slow": 0.3},
	"kiem.luc_mach": {"name": "Lục Mạch Thần Kiếm", "sect": "kiem", "kind": "six_beams", "cd": 10.0, "first": 4.0, "n": 6, "every": 0.1, "mult": 0.6, "extra": 1.0, "pierce": 0.5, "pierce_r": 1.0},
	"loi.tich_ta": {"name": "Tịch Tà Thần Lôi", "sect": "loi", "kind": "net", "cd": 7.0, "first": 3.0, "n": 3, "dmg": 12.0, "slow": 0.5, "slow_dur": 2.0, "ranged": 1.5},
	"loi.loi_tran": {"name": "Lôi Trận", "sect": "loi", "kind": "field", "cd": 9.0, "first": 3.0, "r": 1.2, "dur": 4.0, "every": 0.5, "dmg": 3.0, "slow": 0.4, "slow_dur": 0.6},
	"loi.ngu_loi": {"name": "Ngự Lôi Chân Quyết", "sect": "loi", "kind": "smite", "cd": 12.0, "first": 4.0, "windup": 0.5, "extra": 1.0, "mult": 4.0, "stun": 1.0, "splash": 0.5, "splash_r": 1.0},
	"dan.dai_hoan": {"name": "Đại Hoàn Đan", "sect": "dan", "kind": "buff", "cd": 10.0, "first": 3.0, "n": 3, "r": 3.0, "dur": 5.0, "atk": 0.30, "aspd": 0.25},
	"dan.tu_linh": {"name": "Tụ Linh Trận", "sect": "dan", "kind": "heal_array", "cd": 9.0, "first": 4.0, "r": 2.5, "dur": 5.0, "every": 0.5, "hps": 3.0},
	"dan.nhuyen_can": {"name": "Thập Hương Nhuyễn Cân Tán", "sect": "dan", "kind": "debuff", "cd": 9.0, "first": 3.0, "r": 1.5, "dur": 5.0, "amt": 0.30, "cap": 0.6},
}
```

- [ ] **Step 4: Tạo `godot/scripts/actives.gd`** (phần thuần; phần trong trận thêm ở Task 3):

```gdscript
extends RefCounted
## Tuyệt kĩ chủ động (spec docs/superpowers/specs/2026-12-14-tuyet-ky-chu-dong-design.md).
## Phần thuần: kho chiêu, cấp, hợp thành, chữ mô tả. Phần trong trận (cast / tick) ở cuối file — battle.gd chỉ gọi.

const VK = preload("res://scripts/data.gd")
const PassiveFx = preload("res://scripts/passive_fx.gd")
const EPS := 1e-6
const C_HEAL := Color(0.45, 1.0, 0.6) # = Battle.C_HEAL


## Id tuyệt kĩ của môn, đúng thứ tự khai báo trong VK.ACTIVES.
static func pool(sect: String) -> Array:
	var out: Array = []
	for id in VK.ACTIVES:
		if VK.ACTIVES[id].sect == sect:
			out.append(id)
	return out


## Rút 1 tuyệt kĩ của môn bằng luồng r (Game.tk_rng — không đụng luồng bàn quay).
static func roll(sect: String, r: RandomNumberGenerator) -> String:
	var p: Array = pool(sect)
	return p[r.randi_range(0, p.size() - 1)]


## Tuyệt kĩ của đệ tử u; đệ tử dựng tay (test) không có "tk" thì lấy chiêu đầu kho của môn.
static func unit_tk(u) -> String:
	var id := String(u.get("tk", ""))
	return id if VK.ACTIVES.has(id) else String(pool(String(u.sect))[0])


static func unit_lv(u) -> int:
	return clampi(int(u.get("tk_lv", 1)), 1, VK.TK_MAX_LV)


static func tk_name(id: String) -> String:
	return String(VK.ACTIVES[id].name)


## Hệ số sức mạnh theo cấp: +20% mỗi cấp trên 1.
static func power(lv: int) -> float:
	return 1.0 + 0.2 * float(clampi(lv, 1, VK.TK_MAX_LV) - 1)


## Hồi chiêu theo cấp: −5% mỗi cấp trên 1.
static func cd(id: String, lv: int) -> float:
	return float(VK.ACTIVES[id].cd) * (1.0 - 0.05 * float(clampi(lv, 1, VK.TK_MAX_LV) - 1))


## Tuyệt kĩ sau khi d hợp vào t: [id, cấp]. Cùng chiêu → lên 1 cấp từ cấp cao hơn (trần TK_MAX_LV);
## khác chiêu → giữ chiêu cấp cao hơn, bằng cấp giữ của người nhận t.
static func merged(t, d) -> Array:
	var ta: String = unit_tk(t)
	var la: int = unit_lv(t)
	var tb: String = unit_tk(d)
	var lb: int = unit_lv(d)
	if ta == tb:
		return [ta, mini(VK.TK_MAX_LV, maxi(la, lb) + 1)]
	if lb > la:
		return [tb, lb]
	return [ta, la]


## Số gọn kiểu Việt: 3.0 → "3", 5.4 → "5,4".
static func num(x: float) -> String:
	if is_equal_approx(x, round(x)):
		return str(int(round(x)))
	return str(snappedf(x, 0.01)).replace(".", ",")


static func _pct(x: float) -> String:
	return "%d%%" % roundi(x * 100.0)


## Hiệu ứng của tuyệt kĩ id ở cấp lv (một câu, số đã nhân sức mạnh).
static func effect_text(id: String, lv: int) -> String:
	var a: Dictionary = VK.ACTIVES[id]
	var pw := power(lv)
	match String(a.kind):
		"roar":
			return "Gầm vang: yêu trong bán kính %s chịu %s sát thương (× hệ số tu vi), choáng %ss (boss nửa), đẩy lùi yêu thường" % [num(a.r), num(a.dmg * pw), num(a.stun)]
		"guard":
			return "Pháp tướng %ss: giáp %s máu tối đa, giảm %s sát thương nhận, yêu trong bán kính %s buộc đánh mình" % [num(a.dur), _pct(a.shield * pw), _pct(a.dr), num(a.r)]
		"dash":
			return "Lao tới yêu gần nhất trong %s ô: %s× công, đẩy lùi; yêu cùng hàng ngay phía sau chịu %s" % [num(a.reach), num(a.mult * pw), _pct(a.pierce)]
		"sky_strike":
			return "Một kiếm từ trời giáng xuống yêu gần tông môn nhất toàn sân: %s× công" % num(a.mult * pw)
		"sword_array":
			return "Kiếm trận bán kính %s trong %ss: mỗi %ss chém 1 yêu %s× công, yêu trong trận chậm %s" % [num(a.r), num(a.dur), num(a.every), num(a.mult * pw), _pct(a.slow)]
		"six_beams":
			return "%d đạo kiếm khí liên tiếp vào yêu trong tầm + %s, mỗi đạo %s× công, xuyên thêm 1 yêu phía sau (%s)" % [int(a.n), num(a.extra), num(a.mult * pw), _pct(a.pierce)]
		"net":
			return "Kim lôi đánh tối đa %d yêu trong tầm: %s sát thương (× hệ số tu vi), chậm %s trong %ss; yêu đánh xa chịu ×%s" % [int(a.n), num(a.dmg * pw), _pct(a.slow), num(a.slow_dur), num(a.ranged)]
		"field":
			return "Trận sét bán kính %s trong %ss: mỗi %ss %s sát thương (× hệ số tu vi), chậm %s" % [num(a.r), num(a.dur), num(a.every), num(a.dmg * pw), _pct(a.slow)]
		"smite":
			return "Dẫn lôi %ss rồi giáng yêu nhiều máu nhất trong tầm + %s: %s× công, choáng %ss (boss nửa), lan %s sang yêu kề bên" % [num(a.windup), num(a.extra), num(a.mult * pw), num(a.stun), _pct(a.splash)]
		"buff":
			return "Đan cho %d đồng đội công cao nhất trong bán kính %s: +%s công, +%s tốc đánh trong %ss" % [int(a.n), num(a.r), _pct(a.atk * pw), _pct(a.aspd * pw), num(a.dur)]
		"heal_array":
			return "Trận bán kính %s trong %ss: đồng đội đứng trong trận hồi %s máu/giây (× hệ số tu vi)" % [num(a.r), num(a.dur), num(a.hps * pw)]
		"debuff":
			return "Hương mê bán kính %s: yêu −%s công, tốc chạy, tốc đánh trong %ss (boss nửa)" % [num(a.r), _pct(minf(float(a.cap), a.amt * pw)), num(a.dur)]
	return ""


## "CD 7,6s · <hiệu ứng>".
static func text(id: String, lv: int) -> String:
	return "CD %ss · %s" % [num(cd(id, lv)), effect_text(id, lv)]


## Tooltip: tên, rồi từng cấp Lv1–5 (▸ đánh dấu cấp hiện tại).
static func tooltip(id: String, lv: int) -> String:
	var lines := [tk_name(id)]
	for l in range(1, VK.TK_MAX_LV + 1):
		lines.append("%s Lv%d: %s" % ["▸" if l == lv else "  ", l, text(id, l)])
	return "\n".join(lines)
```

- [ ] **Step 5: Chạy test, phải qua**

Run: `timeout 180 "$GODOT" --headless --path godot -s res://tests/active_test.gd 2>&1 | grep -E "FAIL|SCRIPT ERROR|Parse Error|Kết quả"`
Expected: `== Kết quả: 0 FAIL`

- [ ] **Step 6: Commit**

```bash
git add godot/scripts/data.gd godot/scripts/actives.gd godot/tests/active_test.gd
git commit -m "feat(tuyệt kĩ): bảng ACTIVES 12 chiêu và hàm thuần actives.gd"
```

---

### Task 2: Đệ tử mang tuyệt kĩ — `game.gd`

**Files:**
- Modify: `godot/scripts/game.gd` (khai báo rng dòng 10–12, `_init` dòng 121–126, `make_unit` dòng 172–182, `merge_preview` dòng 938–1006, `merge_preview_lines` dòng 1009–1040, `merge` sau dòng `t.skills = after`, log đột phá dòng ~1086)
- Modify: `godot/scripts/ui/ui_board.gd:362-363`
- Modify: `godot/tests/sim_test.gd:947,956`
- Test: `godot/tests/active_test.gd`

- [ ] **Step 1: Viết test hỏng** — thêm vào `active_test.gd`, gọi `test_game()` trong `_init` sau `test_data()`:

```gdscript
func test_game() -> void:
	print("== Chiêu mộ có tuyệt kĩ")
	var g0 = Game.new(77)
	var st0 = g0.rng.state
	var u0 = g0.make_unit("kiem")
	var r := RandomNumberGenerator.new()
	r.state = st0
	r.randi_range(0, 4) # linh căn
	r.randi_range(0, VK.pool("kiem", "luyen_khi").size() - 1) # bị động
	check(g0.rng.state == r.state, "Rút tuyệt kĩ không làm lệch luồng ngẫu nhiên của bàn quay")
	check(Actives.pool("kiem").has(u0.tk) and u0.tk_lv == 1, "Đệ tử mới có tuyệt kĩ Lv1 thuộc kho môn")
	var ga = Game.new(5)
	var gb = Game.new(5)
	var same := true
	var seen := {}
	for i in 30:
		var ua = ga.make_unit("loi")
		var ub = gb.make_unit("loi")
		same = same and ua.tk == ub.tk
		seen[ua.tk] = true
	check(same, "Cùng seed → cùng chuỗi tuyệt kĩ")
	check(seen.size() == 3, "30 lần rút ra đủ 3 tuyệt kĩ của môn")
	print("== Hợp thành tuyệt kĩ")
	var gm = Game.new(3)
	var t = gm.make_unit("kiem")
	var d = gm.make_unit("kiem")
	t.tk = "kiem.dai_canh"
	t.tk_lv = 1
	d.tk = "kiem.dai_canh"
	d.tk_lv = 2
	t.pos = 3.0
	d.pos = 4.0
	gm.units.append_array([t, d])
	var pre: Dictionary = gm.merge_preview(t.id, d.id)
	check(pre.tk_to == "kiem.dai_canh" and int(pre.tk_lv_to) == 3, "Xem trước: Đại Canh Kiếm Trận lên Lv3")
	check(Game.merge_preview_lines(pre).has("Tuyệt kĩ Đại Canh Kiếm Trận → Lv3"), "Xem trước có dòng tuyệt kĩ lên cấp")
	gm.merge(t.id, d.id)
	check(t.tk == "kiem.dai_canh" and int(t.tk_lv) == 3, "Hợp thành thật: tuyệt kĩ Lv3")
	var u2 = gm.make_unit("kiem")
	u2.tk = "kiem.luc_mach"
	u2.tk_lv = 1
	u2.pos = 5.0
	gm.units.append(u2)
	var pre2: Dictionary = gm.merge_preview(t.id, u2.id)
	check(pre2.tk_to == "kiem.dai_canh" and not "\n".join(Game.merge_preview_lines(pre2)).contains("Tuyệt kĩ"), "Khác chiêu cấp thấp hơn: giữ nguyên, không có dòng tuyệt kĩ")
	check(not pre2.has("learn_active"), "Bỏ khoá learn_active")
```

- [ ] **Step 2: Chạy test, phải hỏng**

Run: như Task 1 Step 5. Expected: `FAIL` ở các dòng tuyệt kĩ (u0 không có `tk`) hoặc `SCRIPT ERROR` truy cập `tk`.

- [ ] **Step 3: Sửa `game.gd`**

3a. Thêm preload cạnh các preload đầu file (cùng khối với `const Passives = ...`):

```gdscript
const Actives = preload("res://scripts/actives.gd")
```

3b. Sau dòng `var q_rng := RandomNumberGenerator.new() ...` (dòng 12) thêm:

```gdscript
var tk_rng := RandomNumberGenerator.new() # luồng riêng rút tuyệt kĩ khi chiêu mộ: không làm lệch luồng của bàn quay
```

3c. Trong `_init`, sau `q_rng.seed = s ^ 0x9A11` thêm:

```gdscript
	tk_rng.seed = s ^ 0x7C1D
```

3d. Trong `make_unit`, thay dòng tạo `var u := {...}` bằng (chỉ thêm 2 khoá `tk`, `tk_lv`):

```gdscript
	# tk / tk_lv: tuyệt kĩ chủ động (VK.ACTIVES) và cấp 1..TK_MAX_LV, rút bằng tk_rng.
	var u := {"id": nid, "sect": sect, "el": el, "realm": 0, "pts": 1, "q": 0, "skills": {passive: 1}, "choice": [], "swap": [], "pending": false, "pos": -1.0, "row": 1.0, "starter": false,
		"tk": Actives.roll(sect, tk_rng), "tk_lv": 1}
```

3e. Trong `merge()`, ngay sau dòng `t.skills = after` thêm:

```gdscript
	var tk: Array = Actives.merged(t, d)
	t.tk = tk[0]
	t.tk_lv = tk[1]
```

3f. Trong `merge_preview`: trước `return {` thêm

```gdscript
	var tk: Array = Actives.merged(t, d)
```

và trong dict trả về, **xoá** dòng `"learn_active": ...`, thêm:

```gdscript
		"tk_from": Actives.unit_tk(t), "tk_lv_from": Actives.unit_lv(t), "tk_to": tk[0], "tk_lv_to": tk[1],
```

Sửa doc comment phía trên: thay `learn_active (tên chủ động mở), ` bằng `tk_from/tk_lv_from, tk_to/tk_lv_to (tuyệt kĩ trước/sau), `.

3g. Trong `merge_preview_lines`: xoá 2 dòng

```gdscript
		if p.learn_active != "":
			t += " · mở %s" % p.learn_active
```

và ngay sau khối `if p.realm_to > p.realm_from: ... else: lines.append(p.name_to)` (trước `var owner := ...`) thêm:

```gdscript
	var tk_to := String(p.get("tk_to", ""))
	if tk_to != "" and (tk_to != String(p.tk_from) or int(p.tk_lv_to) != int(p.tk_lv_from)):
		if tk_to == String(p.tk_from):
			lines.append("Tuyệt kĩ %s → Lv%d" % [Actives.tk_name(tk_to), int(p.tk_lv_to)])
		else:
			lines.append("Tuyệt kĩ đổi: %s Lv%d" % [Actives.tk_name(tk_to), int(p.tk_lv_to)])
```

3h. Log đột phá (dòng ~1086) thay bằng:

```gdscript
		add_log("%s đột phá %s!" % [VK.SECT[t.sect].name, VK.REALMS[t.realm]])
```

- [ ] **Step 4: `ui_board.gd:362-363`** — thay 2 dòng `var extra_txt ...` và `_field_banner(... extra_txt ...)` bằng:

```gdscript
		_field_banner("%s đột phá %s!" % [VK.SECT[t.sect].name, VK.REALMS[t.realm]], Color(1, 0.85, 0.45))
```

- [ ] **Step 5: `sim_test.gd`** — dòng 947 bỏ đoạn ` and pre.learn_active == ""`; dòng 956 thay bằng:

```gdscript
	check(pre2.realm_to == 1 and Game.merge_preview_lines(pre2)[1].begins_with("Đột phá Trúc Cơ"), "Xem trước báo đột phá Trúc Cơ")
```

- [ ] **Step 6: Chạy test** (`VK.SECT.active` vẫn còn nên battle chưa hỏng)

Run: `active_test` và `--check-only -s res://scripts/ui/ui_board.gd`
Expected: `0 FAIL`, check-only không lỗi.

- [ ] **Step 7: Commit**

```bash
git add godot/scripts/game.gd godot/scripts/ui/ui_board.gd godot/tests/active_test.gd godot/tests/sim_test.gd
git commit -m "feat(tuyệt kĩ): đệ tử rút tuyệt kĩ khi chiêu mộ, hợp thành lên cấp"
```

---

### Task 3: Khung trong trận — `try_cast`, `tick`, `zones`, móc trong `battle.gd`

**Files:**
- Modify: `godot/scripts/actives.gd` (thêm cuối file)
- Modify: `godot/scripts/battle.gd` (preload dòng 9–11; biến; `_init` dòng 122–131; `spawn` dòng 184–196; `_enemy_target` 205; `hit` 553–554; `step` 639, 658, 669–671, 700, 775; xoá `_cast_active` 859–903)
- Modify: `godot/scripts/passive_fx.gd:33,156-157`
- Modify: `godot/scripts/data.gd` (bỏ `active` trong `SECT`, bỏ `DAN_LO_HPS`, `DAN_LO_DUR`)
- Test: `godot/tests/active_test.gd`

- [ ] **Step 1: Viết test hỏng** — thêm helper và `test_timing()` vào `active_test.gd` (gọi trong `_init` sau `test_game()`):

```gdscript
## Trận thử: specs = [[môn, id tuyệt kĩ, pos, row], ...]; hàng đợi yêu trống.
func arena(specs: Array):
	var g = Game.new(1)
	for s in specs:
		var u = g.make_unit(s[0])
		u.skills = {}
		u.el = "Thổ"
		u.tk = s[1]
		u.tk_lv = int(s[4]) if s.size() > 4 else 1
		u.pos = float(s[2])
		u.row = float(s[3])
		g.units.append(u)
	var b = g.begin_battle()
	b.q.clear()
	return b


## Yêu đứng im, không đánh, máu khổng lồ (cùng hành Thổ với đệ tử: không khắc).
func dummy(b, pos: float, row := 1.0, boss := false):
	var e = b.spawn({"type": "quy", "el": "Thổ", "row": row}, pos)
	e.hp = 1e9
	e.max_hp = 1e9
	e.dmg = 0.0
	e.sp = 0.0
	e.boss = boss
	return e


## Áp các đòn trong ev như battle.step.
func resolve(b, ev: Array) -> void:
	for x in ev:
		b.hit(x[0], x[1], x[2])
	ev.clear()


## Chạy riêng phần tuyệt kĩ n bước 0,1 s (yêu không đi, không đánh) — đo tác dụng vùng/hàng đợi.
func ticks(b, n: int, ev: Array) -> void:
	for i in n:
		Actives.tick(b, ev, 0.1)
		b.t = snappedf(b.t + 0.1, 0.001)


func lost(e) -> float:
	return 1e9 - float(e.hp)


func vfx_n(b, kind: String) -> int:
	return b.vfx.filter(func(v): return v.kind == kind).size()


## Thời điểm (giây) các lần vfx kind xuất hiện khi chạy step() tới max_t.
func cast_times(b, kind: String, max_t: float) -> Array:
	var times := []
	var seen := 0
	while b.t < max_t and b.over == "":
		b.step()
		var c := vfx_n(b, kind)
		if c > seen: # step() đặt t = n/10 ở đầu bước và giữ nguyên sau bước: b.t là lúc vừa dùng
			times.append(snappedf(b.t, 0.01))
			seen = c
	return times


func test_timing() -> void:
	print("== Nhịp dùng tuyệt kĩ")
	var b1 = arena([["kiem", "kiem.luu_tinh", 1.0, 1.0]])
	dummy(b1, 9.0)
	var t1: Array = cast_times(b1, "tk_luu_tinh", 9.0)
	check(t1.size() == 2 and is_equal_approx(t1[0], 2.0) and is_equal_approx(t1[1], 8.0), "Lv1: dùng ở giây 2 (first) rồi 8 (+CD 6): %s" % str(t1))
	var b3 = arena([["kiem", "kiem.luu_tinh", 1.0, 1.0, 3]])
	dummy(b3, 9.0)
	var t3: Array = cast_times(b3, "tk_luu_tinh", 8.0)
	check(t3.size() == 2 and is_equal_approx(t3[1], 7.4), "Lv3: CD 5,4s → lần hai ở giây 7,4: %s" % str(t3))
	Battle.TK_ON = false
	var b0 = arena([["kiem", "kiem.luu_tinh", 1.0, 1.0]])
	dummy(b0, 9.0)
	check(cast_times(b0, "tk_luu_tinh", 5.0).is_empty(), "Battle.TK_ON = false: không dùng tuyệt kĩ")
	Battle.TK_ON = true
	var bn = arena([["the", "the.su_tu_hong", 1.0, 1.0]])
	dummy(bn, 9.0)
	var ev: Array = []
	check(not Actives.cast(bn, bn.units[0], ev) and ev.is_empty() and vfx_n(bn, "tk_su_tu_hong") == 0, "Không có yêu trong bán kính: bỏ lượt, không hình")
	check(Actives.taunter(bn, bn.enemies[0], bn.units) == null and is_equal_approx(Actives.weak(bn.enemies[0]), 0.0) and is_equal_approx(Actives.haste(bn.units[0]), 0.0), "Trạng thái tuyệt kĩ mặc định rỗng")
```

- [ ] **Step 2: Chạy test, phải hỏng** — Expected: `SCRIPT ERROR` (`Actives.cast`/`tick` chưa có) hoặc FAIL nhịp dùng.

- [ ] **Step 3: Thêm phần trong trận vào cuối `actives.gd`** (các hàm từng kiểu chiêu viết ở Task 4–7; ở bước này `cast` gọi tới chúng nên thêm sẵn khung `_roar` … `_debuff` trả `false` để file biên dịch, Task 4–7 thay thân hàm):

```gdscript
# ======================================================================
# Trong trận. b = Battle (RefCounted), u = đệ tử trong trận (dict), ev = [[nguồn, đích, sát thương], ...]
# (battle.step áp qua hit(): ngũ hành, né, giáp, credit đều tính). Tất định: không dùng ngẫu nhiên.
# ======================================================================

## Gắn trạng thái tuyệt kĩ vào đệ tử f khi vào trận (battle._init).
static func setup_unit(f, u) -> void:
	f["tk"] = unit_tk(u)
	f["tk_lv"] = unit_lv(u)
	f["act_next"] = float(VK.ACTIVES[f.tk].first) # thời điểm dùng kế tiếp
	f["taunt_t"] = 0.0  # Bất Động Minh Vương: khiêu khích còn bao lâu
	f["taunt_r"] = 0.0
	f["tk_sh"] = 0.0    # phần giáp do Minh Vương cấp (hết giờ thì mất phần còn lại)
	f["tk_sh_t"] = 0.0
	f["dh_t"] = 0.0     # Đại Hoàn Đan: buff công / tốc đánh
	f["dh_atk"] = 0.0
	f["dh_aspd"] = 0.0


## Mức debuff Nhuyễn Cân đang có trên yêu e (0 nếu hết hạn).
static func weak(e) -> float:
	return float(e.get("nc_amt", 0.0)) if float(e.get("nc_t", 0.0)) > 0.0 else 0.0


## % tốc đánh cộng thêm từ Đại Hoàn Đan.
static func haste(u) -> float:
	return float(u.get("dh_aspd", 0.0)) if float(u.get("dh_t", 0.0)) > 0.0 else 0.0


## % công cộng thêm từ Đại Hoàn Đan (PassiveFx.strike đọc).
static func might(u) -> float:
	return float(u.get("dh_atk", 0.0)) if float(u.get("dh_t", 0.0)) > 0.0 else 0.0


## Đệ tử đang khiêu khích yêu e (Minh Vương còn hạn, e trong bán kính), gần nhất; null nếu không có.
static func taunter(b, e, pool: Array):
	var best = null
	var bd := INF
	for u in pool:
		if not u.alive or float(u.get("taunt_t", 0.0)) <= 0.0:
			continue
		var d: float = b.dist(u, e)
		if d > float(u.taunt_r) + EPS:
			continue
		if d < bd - EPS or (absf(d - bd) <= EPS and best != null and u.ord < best.ord):
			best = u
			bd = d
	return best


## Tới lượt thì dùng tuyệt kĩ (battle.step gọi cho mỗi đệ tử còn sống, sau đòn thường). Không có mục tiêu: mất lượt.
static func try_cast(b, u, ev: Array) -> void:
	if b.t < float(u.act_next) - EPS:
		return
	u.act_next = float(u.act_next) + cd(String(u.tk), int(u.tk_lv))
	cast(b, u, ev)


## Thi triển tuyệt kĩ của u ngay. Trả false nếu không có mục tiêu (không hình, không tác dụng).
static func cast(b, u, ev: Array) -> bool:
	var a: Dictionary = VK.ACTIVES[String(u.tk)]
	var pw: float = power(int(u.tk_lv))
	var ok := false
	match String(a.kind):
		"roar": ok = _roar(b, u, a, pw, ev)
		"guard": ok = _guard(b, u, a, pw, ev)
		"dash": ok = _dash(b, u, a, pw, ev)
		"sky_strike": ok = _sky_strike(b, u, a, pw, ev)
		"sword_array": ok = _sword_array(b, u, a, pw, ev)
		"six_beams": ok = _six_beams(b, u, a, pw, ev)
		"net": ok = _net(b, u, a, pw, ev)
		"field": ok = _field(b, u, a, pw, ev)
		"smite": ok = _smite(b, u, a, pw, ev)
		"buff": ok = _buff(b, u, a, pw, ev)
		"heal_array": ok = _heal_array(b, u, a, pw, ev)
		"debuff": ok = _debuff(b, u, a, pw, ev)
	if ok:
		_vfx(b, "charge", u, u, String(u.el), 0.3)
		_callout(b, u, String(a.name))
		u.atk_t = 0.28
	return ok


## Mỗi bước: đếm giờ trạng thái, chạy các vùng / hàng đợi trong b.zones (sát thương thêm vào ev).
static func tick(b, ev: Array, dt: float) -> void:
	for u in b.units:
		u.taunt_t = maxf(0.0, float(u.get("taunt_t", 0.0)) - dt)
		u.dh_t = maxf(0.0, float(u.get("dh_t", 0.0)) - dt)
		if float(u.get("tk_sh_t", 0.0)) > 0.0:
			u.tk_sh_t = maxf(0.0, float(u.tk_sh_t) - dt)
			if u.tk_sh_t <= 0.0: # hết pháp tướng: mất phần giáp Minh Vương còn lại
				u.shield = maxf(0.0, float(u.shield) - minf(float(u.tk_sh), float(u.shield)))
				u.tk_sh = 0.0
	for e in b.enemies:
		e.nc_t = maxf(0.0, float(e.get("nc_t", 0.0)) - dt)
	var keep: Array = []
	for z in b.zones:
		if _zone(b, z, ev, dt):
			keep.append(z)
	b.zones = keep


## Một mục trong b.zones; trả true nếu còn giữ.
static func _zone(b, z: Dictionary, ev: Array, dt: float) -> bool:
	var u = z.src
	match String(z.kind):
		"beams": # Lục Mạch Thần Kiếm: mỗi `every` giây một đạo
			if not u.alive:
				return false
			if b.t >= float(z.next) - EPS:
				z.next = float(z.next) + float(z.every)
				_beam_shot(b, z, ev)
				z.shots = int(z.shots) - 1
			return int(z.shots) > 0
		"smite": # Ngự Lôi Chân Quyết: tụ lôi rồi giáng
			z.left = float(z.left) - dt
			if float(z.left) > EPS:
				return true
			if u.alive:
				_smite_fire(b, u, z.a, float(z.pw), ev)
			return false
	# vùng có nhịp: Đại Canh Kiếm Trận, Lôi Trận, Tụ Linh Trận
	if b.t >= float(z.next) - EPS:
		z.next = float(z.next) + float(z.every)
		_pulse(b, z, ev)
	z.left = float(z.left) - dt
	return float(z.left) > EPS


## Yêu (trong tầm reach của u) có nhiều yêu còn sống trong bán kính r quanh nó nhất; hoà: gần u hơn. null nếu không có.
static func _crowd(b, u, reach: float, r: float):
	var best = null
	var bn := -1
	for e in b.in_range(u, b.enemies, reach):
		var n := 0
		for o in b.enemies:
			if o.alive and b.dist(o, e) <= r + EPS:
				n += 1
		if n > bn:
			best = e
			bn = n
	return best


## Yêu cùng hàng (lệch độ sâu ≤ 0,5) ngay phía sau tg (xa tông môn hơn) trong khoảng r; null nếu không có.
static func _behind(b, tg, r: float):
	var best = null
	for o in b.enemies:
		if not o.alive or o == tg or absf(float(o.row) - float(tg.row)) > 0.5 + EPS:
			continue
		var dx: float = float(o.pos) - float(tg.pos)
		if dx < -EPS or dx > r + EPS:
			continue
		if best == null or float(o.pos) < float(best.pos) - EPS or (absf(float(o.pos) - float(best.pos)) <= EPS and o.ord < best.ord):
			best = o
	return best


static func _stun(e, s: float) -> void:
	e.stun_t = maxf(float(e.stun_t), s * (0.5 if e.boss else 1.0))


## Phát vfx "tk_<kind>" cho lớp hiển thị (from/to: người, yêu hoặc tâm vùng {pos,row}). hold: lặp suốt dur; ent: bám theo người này.
static func _vfx(b, kind: String, from, to, el: String, dur: float, hold := false, ent = null) -> Dictionary:
	b.add_vfx("tk_" + kind, float(from.pos), float(to.pos), VK.EL_COLOR.get(el, Color.WHITE), dur, float(from.row), float(to.row), el)
	var v: Dictionary = b.vfx[b.vfx.size() - 1]
	v["on_enemy"] = not bool(to.get("is_unit", false))
	if hold:
		v["hold"] = dur
	if ent != null:
		v["ent"] = ent
	return v


## Tên tuyệt kĩ nổi trên đầu người ra chiêu (nét bút như bị động: battle_view._draw_callout đọc f.skill).
static func _callout(b, u, name: String) -> void:
	b.add_fx(u.pos, name, VK.EL_COLOR[u.el], -6.0, true, true, u.row)
	var f: Dictionary = b.fx[b.fx.size() - 1]
	var n := 0 # trùng lúc với tên bị động: xếp tầng như PassiveFx.callout
	for o in b.fx:
		if not is_same(o, f) and o.get("skill", false) and o.life > 0.6 and absf(float(o.pos) - float(u.pos)) < 0.5 and absf(float(o.row) - float(u.row)) < 0.5:
			n += 1
	f.skill = true
	f.life = 1.5
	f.jx = 0.0
	f.dy = -6.0 - 40.0 * n
	f.dy0 = f.dy


# ---- từng kiểu chiêu (Task 4–7 viết thân hàm) ----
static func _roar(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	return false


static func _guard(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	return false


static func _dash(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	return false


static func _sky_strike(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	return false


static func _sword_array(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	return false


static func _six_beams(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	return false


static func _beam_shot(b, z: Dictionary, ev: Array) -> void:
	pass


static func _net(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	return false


static func _field(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	return false


static func _smite(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	return false


static func _smite_fire(b, u, a: Dictionary, pw: float, ev: Array) -> void:
	pass


static func _buff(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	return false


static func _heal_array(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	return false


static func _debuff(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	return false


static func _pulse(b, z: Dictionary, ev: Array) -> void:
	pass
```

Task 4 viết thân `_sky_strike` ngay (để test nhịp qua) — làm luôn ở bước này:

```gdscript
## Lưu Tinh Nhất Kiếm: kiếm từ trời giáng xuống yêu gần tông môn nhất toàn sân (pos nhỏ nhất; hoà: thứ tự tạo).
static func _sky_strike(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var tg = null
	for e in b.enemies:
		if e.alive and (tg == null or float(e.pos) < float(tg.pos) - EPS or (absf(float(e.pos) - float(tg.pos)) <= EPS and e.ord < tg.ord)):
			tg = e
	if tg == null:
		return false
	ev.append([u, tg, float(u.dmg) * float(a.mult) * pw])
	var v: Dictionary = _vfx(b, "luu_tinh", u, tg, String(u.el), 0.6)
	v["fall"] = true # lớp vẽ: kiếm rơi từ trên cao trước khi nổ
	return true
```

- [ ] **Step 4: Móc trong `battle.gd`**

4a. Thêm preload sau `const PassiveFx = ...`:

```gdscript
const Actives = preload("res://scripts/actives.gd")
```

4b. Sau `static var HEAL_CD := 2.0` thêm:

```gdscript
## Bật tuyệt kĩ chủ động (Actives). Test đo bị động / số liệu cũ tắt để khỏi lệch (passive_test).
static var TK_ON := true
```

và sau `var dmg_by := {}` thêm:

```gdscript
## Vùng / hàng đợi tuyệt kĩ đang hiệu lực (Actives.tick chạy mỗi bước).
var zones: Array = []
```

4c. Trong `_init`, dict `f`: **xoá** `"act": u.realm >= 1, "act_next": float(VK.SECT[u.sect].active.first), ` (giữ `"pm": g.pts_mult(u),`). Sau dòng `PassiveFx.setup(f, Passives.effects(u))` thêm:

```gdscript
		Actives.setup_unit(f, u)
```

4d. Trong `spawn`, dict `e`: thêm vào dòng cuối (sau `"vu_cd": 0.0,`):

```gdscript
		"nc_t": 0.0, "nc_amt": 0.0, # Thập Hương Nhuyễn Cân Tán (Actives.weak)
```

4e. `_enemy_target`: chèn ở đầu thân hàm:

```gdscript
	var tn = Actives.taunter(self, e, pool) # Bất Động Minh Vương khiêu khích
	if tn != null:
		return tn
```

4f. `hit`, sau dòng `d *= PassiveFx.weaken_mult(self, src) # Bách Hoa Mê Hương` thêm:

```gdscript
		d *= 1.0 - Actives.weak(src) # Thập Hương Nhuyễn Cân Tán
```

4g. `step`, di chuyển yêu (dòng 639) thay bằng:

```gdscript
			var factor: float = ((1.0 - e.slow_amt) if e.slow_t > 0.0 else 1.0) * (1.0 - Actives.weak(e))
```

4h. `step`, nhịp đánh đệ tử (dòng 658) thay bằng:

```gdscript
			u[ck] = 1.0 / (u.aspd * (1.0 + float(u.aura_aspd) + Actives.haste(u)))
```

4i. `step`, thay 3 dòng thần thông cũ

```gdscript
		if u.act and t >= u.act_next - EPS:
			u.act_next += float(VK.SECT[u.sect].active.cd)
			_cast_active(u, ev)
```

bằng:

```gdscript
		if TK_ON:
			Actives.try_cast(self, u, ev)
```

và ngay sau vòng `for u in alive_u:` đó kết thúc (trước `for e in alive_e:` của lượt đánh yêu) thêm:

```gdscript
	if TK_ON:
		Actives.tick(self, ev, DT)
```

4j. Nhịp đánh yêu (dòng 700) thay bằng:

```gdscript
			e.cd = 1.0 / (e.aspd * (1.0 - Actives.weak(e)))
```

4k. Nhịp hồi máu Đan sư (dòng 775) thay bằng:

```gdscript
		u.cd = HEAL_CD / (u.aspd * (1.0 + PassiveFx.heal_speed(u) + float(u.aura_aspd) + Actives.haste(u)))
```

4l. Xoá cả hàm `_cast_active` (từ comment `## Kĩ năng chủ động (từ Trúc Cơ)...` tới hết hàm, trước `func run_to_end()`).

- [ ] **Step 5: `passive_fx.gd`** — dòng 33 sửa comment thành `# lò / Tụ Linh Trận của chính f còn bao lâu (đặt ở Actives._heal_array)`; trong `strike` (dòng 157) thay dòng đầu bằng:

```gdscript
	var d: float = base * (power(u) + float(u.get("lo_pow", 0.0)) + float(u.get("dh_atk", 0.0) if float(u.get("dh_t", 0.0)) > 0.0 else 0.0)) # + Đại Hoàn Đan
```

(không preload `actives.gd` ở đây để tránh vòng preload; công thức trùng `Actives.might`).

- [ ] **Step 6: `data.gd`** — xoá khoá `"active": {...},` trong cả 4 môn của `SECT`; xoá 2 dòng `const DAN_LO_HPS := 3.5` và `const DAN_LO_DUR := 4.0` (giữ `DAN_LO_RADIUS`, thêm comment `# bán kính Bạo Khí Đan Hương quanh Tụ Linh Trận`).

- [ ] **Step 7: Chạy test**

Run: `active_test`, rồi `"$GODOT" --headless --path godot --check-only -s res://scripts/battle.gd`
Expected: `active_test` 0 FAIL. (`passive_test` / `sim_test` còn hỏng chỗ dùng `_cast_active`, `DAN_LO_*` — sửa ở Task 8.)

- [ ] **Step 8: Commit**

```bash
git add godot/scripts/actives.gd godot/scripts/battle.gd godot/scripts/passive_fx.gd godot/scripts/data.gd godot/tests/active_test.gd
git commit -m "feat(tuyệt kĩ): khung trong trận (try_cast, tick, zones) và móc battle.gd"
```

---

### Task 4: Thể tu — Sư Tử Hống, Bất Động Minh Vương, Kháng Long Hữu Hối

**Files:** Modify `godot/scripts/actives.gd` (thay thân `_roar`, `_guard`, `_dash`); Test `godot/tests/active_test.gd`

- [ ] **Step 1: Viết test hỏng** — thêm `test_the()` (gọi trong `_init`):

```gdscript
func test_the() -> void:
	print("== Sư Tử Hống")
	var b = arena([["the", "the.su_tu_hong", 3.0, 1.0]])
	var near = dummy(b, 4.0)
	var boss = dummy(b, 4.5, 1.0, true)
	var far = dummy(b, 6.0)
	var ev: Array = []
	check(Actives.cast(b, b.units[0], ev), "Có yêu trong bán kính 2: thi triển")
	check(is_equal_approx(float(near.stun_t), 0.8) and is_equal_approx(float(near.pos), 4.4), "Yêu thường: choáng 0,8s, đẩy lùi 0,4")
	check(is_equal_approx(float(boss.stun_t), 0.4) and is_equal_approx(float(boss.pos), 4.5), "Boss: choáng nửa, không bị đẩy")
	resolve(b, ev)
	check(is_equal_approx(lost(near), 10.0) and is_equal_approx(lost(boss), 10.0) and is_equal_approx(lost(far), 0.0), "10 sát thương (× tu vi 1) trong bán kính 2, ngoài không trúng")
	check(vfx_n(b, "tk_su_tu_hong") == 1 and vfx_n(b, "tk_charge") == 1, "Có hình gầm + tụ lực")
	print("== Bất Động Minh Vương")
	var b2 = arena([["the", "the.minh_vuong", 3.0, 1.0], ["kiem", "kiem.luu_tinh", 3.8, 1.0]])
	var e2 = dummy(b2, 4.3)
	var mv = b2.units[0]
	check(b2._enemy_target(e2, b2.units) == b2.units[1], "Trước chiêu: yêu nhắm Kiếm tu gần hơn")
	Actives.cast(b2, mv, [])
	check(is_equal_approx(float(mv.shield), 0.3 * float(mv.max_hp)), "Giáp 30% máu tối đa")
	check(is_equal_approx(float(mv.dr_pct), 0.3) and is_equal_approx(float(mv.dr_t), 4.0), "Giảm 30% sát thương nhận trong 4s")
	check(b2._enemy_target(e2, b2.units) == mv, "Khiêu khích: yêu trong bán kính 2 đổi sang đánh Thể tu")
	ticks(b2, 41, [])
	check(is_equal_approx(float(mv.taunt_t), 0.0) and is_equal_approx(float(mv.shield), 0.0) and b2._enemy_target(e2, b2.units) == b2.units[1], "Hết 4s: mất khiêu khích và phần giáp còn lại")
	check(vfx_n(b2, "tk_minh_vuong_halo") == 1 and vfx_n(b2, "tk_minh_vuong_giap") == 1, "Hình pháp tướng: hào quang + khiên")
	print("== Kháng Long Hữu Hối")
	var b3 = arena([["the", "the.khang_long", 1.0, 1.0]])
	var ta = dummy(b3, 3.5, 0.0)
	var tb = dummy(b3, 4.2, 0.0)
	var ku = b3.units[0]
	var dmg: float = float(ku.dmg)
	var ev3: Array = []
	check(Actives.cast(b3, ku, ev3), "Yêu trong 3 ô: lao tới")
	check(is_equal_approx(float(ku.pos), 2.9) and is_equal_approx(float(ku.row), 0.0), "Đứng trước mặt mục tiêu (cách 0,6, cùng hàng)")
	check(is_equal_approx(float(ta.pos), 4.3), "Mục tiêu bị đẩy lùi 0,8")
	resolve(b3, ev3)
	check(is_equal_approx(lost(ta), 2.5 * dmg) and is_equal_approx(lost(tb), 1.25 * dmg), "2,5× công; yêu phía sau cùng hàng chịu 50%")
	var b4 = arena([["the", "the.khang_long", 1.0, 1.0]])
	dummy(b4, 5.0)
	check(not Actives.cast(b4, b4.units[0], []) and is_equal_approx(float(b4.units[0].pos), 1.0), "Không có yêu trong 3 ô: đứng yên, mất lượt")
```

- [ ] **Step 2: Chạy, phải hỏng** — Expected: FAIL các dòng Sư Tử Hống / Minh Vương / Kháng Long.

- [ ] **Step 3: Thay thân 3 hàm trong `actives.gd`:**

```gdscript
## Sư Tử Hống: yêu trong bán kính r (tới mép thân) chịu dmg × tu vi, choáng (boss nửa), yêu thường bị đẩy lùi.
static func _roar(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var hit: Array = []
	for e in b.enemies:
		if e.alive and float(b.dist(u, e)) - float(e.get("body", 0.0)) <= float(a.r) + EPS:
			hit.append(e)
	if hit.is_empty():
		return false
	for e in hit:
		ev.append([u, e, float(a.dmg) * float(u.pm) * pw])
		_stun(e, float(a.stun))
		if not e.boss:
			e.pos = minf(10.0, float(e.pos) + float(a.push))
	_vfx(b, "su_tu_hong", u, u, String(u.el), 0.7)
	return true


## Bất Động Minh Vương: giáp + giảm sát thương nhận + khiêu khích trong dur giây.
static func _guard(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var sh: float = float(a.shield) * float(u.max_hp) * pw
	u.shield = float(u.shield) + sh
	u.tk_sh = float(u.tk_sh) + sh
	u.tk_sh_t = float(a.dur)
	u.taunt_t = float(a.dur)
	u.taunt_r = float(a.r)
	var cur: float = float(u.dr_pct) if float(u.dr_t) > 0.0 else 0.0
	u.dr_pct = maxf(cur, float(a.dr))
	u.dr_t = maxf(float(u.dr_t), float(a.dur))
	_vfx(b, "minh_vuong_halo", u, u, String(u.el), float(a.dur), true, u)
	_vfx(b, "minh_vuong_giap", u, u, String(u.el), float(a.dur), true, u)
	return true


## Kháng Long Hữu Hối: lao tới yêu gần nhất trong reach, mult × công, đẩy lùi; yêu cùng hàng ngay sau chịu pierce.
static func _dash(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var cand: Array = b.in_range(u, b.enemies, float(a.reach))
	if cand.is_empty():
		return false
	var tg = cand[0]
	var bh = _behind(b, tg, float(a.pierce_r))
	var from := {"pos": float(u.pos), "row": float(u.row), "is_unit": true}
	u.pos = clampf(float(tg.pos) - 0.6 - float(tg.get("body", 0.0)), 0.0, 10.0)
	u.row = float(tg.row)
	var d: float = float(u.dmg) * float(a.mult) * pw
	ev.append([u, tg, d])
	if bh != null:
		ev.append([u, bh, d * float(a.pierce)])
	tg.pos = minf(10.0, float(tg.pos) + float(a.boss_push if tg.boss else a.push))
	_vfx(b, "khang_long_dash", from, u, String(u.el), 0.35)
	_vfx(b, "khang_long_hit", u, tg, String(u.el), 0.6)
	return true
```

- [ ] **Step 4: Chạy, phải qua** — `active_test` 0 FAIL.

- [ ] **Step 5: Commit** — `git commit -am "feat(tuyệt kĩ): 3 chiêu Thể tu"` (chỉ khi người dùng đồng ý commit).

---

### Task 5: Kiếm tu — Lưu Tinh Nhất Kiếm, Đại Canh Kiếm Trận, Lục Mạch Thần Kiếm

**Files:** Modify `godot/scripts/actives.gd` (`_sword_array`, `_six_beams`, `_beam_shot`, nhánh `"sword_array"` trong `_pulse`); Test `active_test.gd`

- [ ] **Step 1: Viết test hỏng** — thêm `test_kiem()`:

```gdscript
func test_kiem() -> void:
	print("== Lưu Tinh Nhất Kiếm")
	var b = arena([["kiem", "kiem.luu_tinh", 1.0, 1.0]])
	var far = dummy(b, 8.0)
	var near = dummy(b, 6.0, 2.0)
	var ku = b.units[0]
	var ev: Array = []
	Actives.cast(b, ku, ev)
	resolve(b, ev)
	check(is_equal_approx(lost(near), 3.0 * float(ku.dmg)) and is_equal_approx(lost(far), 0.0), "Trúng yêu gần tông môn nhất toàn sân, 3× công")
	check(is_equal_approx(float(b.dmg_by[ku.u.id]), 3.0 * float(ku.dmg)), "Sát thương tuyệt kĩ ghi vào thống kê (credit)")
	check(b.vfx.any(func(v): return v.kind == "tk_luu_tinh" and v.get("fall", false)), "Hình kiếm rơi từ trời")
	print("== Đại Canh Kiếm Trận")
	var b2 = arena([["kiem", "kiem.dai_canh", 2.0, 1.0]])
	var lone = dummy(b2, 3.0, 0.0)
	var c1 = dummy(b2, 5.0)
	var c2 = dummy(b2, 5.6)
	var k2 = b2.units[0]
	var ev2: Array = []
	check(Actives.cast(b2, k2, ev2) and b2.zones.size() == 1 and is_equal_approx(float(b2.zones[0].pos), 5.0), "Bày trận tại chỗ yêu đông nhất trong tầm")
	ticks(b2, 30, ev2)
	resolve(b2, ev2)
	check(b2.zones.is_empty(), "Trận hết sau 3s")
	check(is_equal_approx(lost(c1), 5 * 0.5 * float(k2.dmg)) and is_equal_approx(lost(c2), 5 * 0.5 * float(k2.dmg)) and is_equal_approx(lost(lone), 0.0), "10 nhát (mỗi 0,3s) xoay vòng, mỗi nhát 0,5× công")
	check(c1.slow_t > 0.0 and is_equal_approx(float(c1.slow_amt), 0.3), "Yêu trong trận chậm 30%")
	print("== Lục Mạch Thần Kiếm")
	var b3 = arena([["kiem", "kiem.luc_mach", 2.0, 1.0]])
	var f1 = dummy(b3, 4.0)
	var f2 = dummy(b3, 4.8)
	var k3 = b3.units[0]
	var ev3: Array = []
	Actives.cast(b3, k3, ev3)
	ticks(b3, 6, ev3)
	resolve(b3, ev3)
	var d3: float = float(k3.dmg)
	check(is_equal_approx(lost(f1), 3 * 0.6 * d3) and is_equal_approx(lost(f2), 3 * 0.6 * d3 + 3 * 0.3 * d3), "6 đạo xoay vòng 2 yêu, đạo vào yêu trước xuyên sang yêu sau 50%")
	check(b3.zones.is_empty() and vfx_n(b3, "tk_luc_mach") == 6, "Đủ 6 đạo rồi hết")
```

- [ ] **Step 2: Chạy, phải hỏng.**

- [ ] **Step 3: Thay thân hàm trong `actives.gd`:**

```gdscript
## Đại Canh Kiếm Trận: trận bán kính r tại yêu đông nhất trong tầm, dur giây; nhịp chém ở _pulse.
static func _sword_array(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var c = _crowd(b, u, float(u.range), float(a.r))
	if c == null:
		return false
	var z := {"kind": "sword_array", "src": u, "pos": float(c.pos), "row": float(c.row), "r": float(a.r),
		"left": float(a.dur), "next": float(b.t), "every": float(a.every), "i": 0,
		"dmg": float(u.dmg) * float(a.mult) * pw, "slow": float(a.slow)}
	b.zones.append(z)
	_vfx(b, "dai_canh_tran", z, z, "Kim", float(a.dur), true) # trận đồ Canh Kim: luôn sắc Kim
	return true


## Lục Mạch Thần Kiếm: xếp n đạo vào hàng đợi (mỗi every giây), đạo đầu ngay bước này.
static func _six_beams(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var reach: float = float(u.range) + float(a.extra)
	if b.in_range(u, b.enemies, reach).is_empty():
		return false
	b.zones.append({"kind": "beams", "src": u, "shots": int(a.n), "next": float(b.t), "every": float(a.every), "i": 0,
		"reach": reach, "dmg": float(u.dmg) * float(a.mult) * pw, "pierce": float(a.pierce), "pierce_r": float(a.pierce_r)})
	return true


## Một đạo kiếm khí: xoay vòng yêu trong tầm (gần trước), xuyên sang yêu cùng hàng ngay phía sau.
static func _beam_shot(b, z: Dictionary, ev: Array) -> void:
	var u = z.src
	var tgs: Array = b.in_range(u, b.enemies, float(z.reach))
	if tgs.is_empty():
		return
	var tg = tgs[int(z.i) % tgs.size()]
	z.i = int(z.i) + 1
	ev.append([u, tg, float(z.dmg)])
	var bh = _behind(b, tg, float(z.pierce_r))
	if bh != null:
		ev.append([u, bh, float(z.dmg) * float(z.pierce)])
	var v: Dictionary = _vfx(b, "luc_mach", u, tg, String(u.el), 0.15)
	v["link"] = true # kéo giãn tia từ tay tới đích
```

và thay `_pulse` (giữ khung `match`, Task 6–7 thêm nhánh):

```gdscript
## Một nhịp của vùng z.
static func _pulse(b, z: Dictionary, ev: Array) -> void:
	var u = z.src
	match String(z.kind):
		"sword_array": # một tơ kiếm chém 1 yêu trong trận (gần tâm trước, xoay vòng); cả trận bị vây chậm
			var ins: Array = b.enemies.filter(func(o): return o.alive and float(b.dist(o, z)) <= float(z.r) + EPS)
			if ins.is_empty():
				return
			ins.sort_custom(func(x, y):
				var dx: float = b.dist(x, z)
				var dy: float = b.dist(y, z)
				return dx < dy if absf(dx - dy) > EPS else x.ord < y.ord)
			var tg = ins[int(z.i) % ins.size()]
			z.i = int(z.i) + 1
			ev.append([u, tg, float(z.dmg)])
			for o in ins:
				PassiveFx.apply_slow(o, float(z.slow), float(z.every) + 0.1)
			_vfx(b, "dai_canh_hit", tg, tg, "Kim", 0.4)
```

- [ ] **Step 4: Chạy, phải qua.**
- [ ] **Step 5: Commit** — `git commit -am "feat(tuyệt kĩ): 3 chiêu Kiếm tu"`.

---

### Task 6: Lôi phù sư — Tịch Tà Thần Lôi, Lôi Trận, Ngự Lôi Chân Quyết

**Files:** Modify `godot/scripts/actives.gd` (`_net`, `_field`, `_smite`, `_smite_fire`, nhánh `"field"` trong `_pulse`); Test `active_test.gd`

- [ ] **Step 1: Viết test hỏng** — thêm `test_loi()`:

```gdscript
func test_loi() -> void:
	print("== Tịch Tà Thần Lôi")
	var b = arena([["loi", "loi.tich_ta", 2.0, 1.0]])
	var e1 = dummy(b, 3.0)
	e1.ai = "back" # yêu đánh xa
	var e2 = dummy(b, 3.5)
	var e3 = dummy(b, 4.0)
	var e4 = dummy(b, 4.5)
	var ev: Array = []
	Actives.cast(b, b.units[0], ev)
	resolve(b, ev)
	check(is_equal_approx(lost(e1), 18.0) and is_equal_approx(lost(e2), 12.0) and is_equal_approx(lost(e3), 12.0) and is_equal_approx(lost(e4), 0.0), "3 yêu gần nhất 12 sát thương, yêu đánh xa ×1,5")
	check(is_equal_approx(float(e2.slow_amt), 0.5) and is_equal_approx(float(e2.slow_t), 2.0), "Chậm 50% trong 2s")
	check(b.vfx.filter(func(v): return v.kind == "tk_tich_ta").all(func(v): return v.el == "Kim"), "Sét tịch tà luôn sắc Kim")
	print("== Lôi Trận")
	var b2 = arena([["loi", "loi.loi_tran", 2.0, 1.0]])
	var side = dummy(b2, 2.6, 2.0)
	var t1 = dummy(b2, 4.0)
	var t2 = dummy(b2, 4.6)
	var ev2: Array = []
	check(Actives.cast(b2, b2.units[0], ev2) and is_equal_approx(float(b2.zones[0].pos), 4.0), "Trận đặt tại yêu có nhiều yêu quanh nhất")
	ticks(b2, 40, ev2)
	resolve(b2, ev2)
	check(is_equal_approx(lost(t1), 24.0) and is_equal_approx(lost(t2), 24.0) and is_equal_approx(lost(side), 0.0), "8 nhịp × 3 sát thương cho yêu trong bán kính 1,2")
	check(b2.zones.is_empty() and b2.vfx.any(func(v): return v.kind == "tk_loi_tran" and is_equal_approx(float(v.get("floor_r", 0.0)), 1.2)), "Hết sau 4s; hình có bán kính trận đồ")
	print("== Ngự Lôi Chân Quyết")
	var b3 = arena([["loi", "loi.ngu_loi", 2.0, 1.0]])
	var m1 = dummy(b3, 3.0)
	var m2 = dummy(b3, 4.5)
	var m3 = dummy(b3, 5.2)
	m1.hp = 500.0
	m2.hp = 800.0
	m3.hp = 100.0
	var lu = b3.units[0]
	var ev3: Array = []
	Actives.cast(b3, lu, ev3)
	ticks(b3, 4, ev3)
	check(ev3.is_empty(), "Đang tụ lôi 0,5s: chưa giáng")
	ticks(b3, 1, ev3)
	resolve(b3, ev3)
	var d: float = float(lu.dmg)
	check(is_equal_approx(800.0 - m2.hp, 4.0 * d) and is_equal_approx(100.0 - m3.hp, 2.0 * d) and is_equal_approx(500.0 - m1.hp, 0.0), "Giáng yêu nhiều máu nhất trong tầm + 1: 4× công, lan 50% trong bán kính 1")
	check(is_equal_approx(float(m2.stun_t), 1.0), "Choáng 1s")
	var b4 = arena([["loi", "loi.ngu_loi", 2.0, 1.0]])
	dummy(b4, 3.0)
	var ev4: Array = []
	Actives.cast(b4, b4.units[0], ev4)
	b4.units[0].alive = false
	ticks(b4, 5, ev4)
	check(ev4.is_empty() and b4.zones.is_empty(), "Người ra chiêu gục khi đang tụ: mất chiêu")
```

- [ ] **Step 2: Chạy, phải hỏng.**

- [ ] **Step 3: Thay thân hàm:**

```gdscript
## Tịch Tà Thần Lôi: tối đa n yêu trong tầm, dmg × tu vi (yêu đánh xa × ranged), chậm.
static func _net(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var in_r: Array = b.in_range(u, b.enemies, float(u.range))
	if in_r.is_empty():
		return false
	for i in mini(int(a.n), in_r.size()):
		var e = in_r[i]
		var mul: float = float(a.ranged) if String(e.get("ai", "")) != "" else 1.0
		ev.append([u, e, float(a.dmg) * float(u.pm) * pw * mul])
		PassiveFx.apply_slow(e, float(a.slow), float(a.slow_dur))
		_vfx(b, "tich_ta", u, e, "Kim", 0.6) # kim lôi trừ tà: luôn sắc Kim
	return true


## Lôi Trận: trận sét bán kính r tại yêu đông nhất trong tầm; nhịp ở _pulse.
static func _field(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var c = _crowd(b, u, float(u.range), float(a.r))
	if c == null:
		return false
	var z := {"kind": "field", "src": u, "pos": float(c.pos), "row": float(c.row), "r": float(a.r),
		"left": float(a.dur), "next": float(b.t), "every": float(a.every),
		"dmg": float(a.dmg) * float(u.pm) * pw, "slow": float(a.slow), "slow_dur": float(a.slow_dur)}
	b.zones.append(z)
	var v: Dictionary = _vfx(b, "loi_tran", z, z, String(u.el), float(a.dur), true)
	v["floor_r"] = float(a.r) # lớp vẽ: trận đồ sét dưới đất
	return true


## Ngự Lôi Chân Quyết: tụ lôi windup giây (hàng đợi "smite") rồi _smite_fire.
static func _smite(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	if b.in_range(u, b.enemies, float(u.range) + float(a.extra)).is_empty():
		return false
	b.zones.append({"kind": "smite", "src": u, "left": float(a.windup), "a": a, "pw": pw})
	_vfx(b, "ngu_loi_tu", u, u, String(u.el), float(a.windup))
	return true


## Thiên lôi giáng yêu nhiều máu nhất trong tầm + extra (hoà: gần hơn), choáng, lan sang yêu trong splash_r.
static func _smite_fire(b, u, a: Dictionary, pw: float, ev: Array) -> void:
	var cands: Array = b.in_range(u, b.enemies, float(u.range) + float(a.extra))
	if cands.is_empty():
		return
	var tg = cands[0]
	for e in cands:
		if float(e.hp) > float(tg.hp) + EPS:
			tg = e
	var d: float = float(u.dmg) * float(a.mult) * pw
	ev.append([u, tg, d])
	_stun(tg, float(a.stun))
	_vfx(b, "ngu_loi", u, tg, String(u.el), 0.7)
	for o in b.enemies:
		if o.alive and o != tg and float(b.dist(o, tg)) <= float(a.splash_r) + EPS:
			ev.append([u, o, d * float(a.splash)])
			var v: Dictionary = _vfx(b, "ngu_loi_lan", tg, o, String(u.el), 0.4)
			v["link"] = true
```

và thêm nhánh vào `match` của `_pulse`:

```gdscript
		"field": # Lôi Trận: mọi yêu trong trận
			for o in b.enemies:
				if o.alive and float(b.dist(o, z)) <= float(z.r) + EPS:
					ev.append([u, o, float(z.dmg)])
					PassiveFx.apply_slow(o, float(z.slow), float(z.slow_dur))
```

- [ ] **Step 4: Chạy, phải qua.**
- [ ] **Step 5: Commit** — `git commit -am "feat(tuyệt kĩ): 3 chiêu Lôi phù sư"`.

---

### Task 7: Đan sư — Đại Hoàn Đan, Tụ Linh Trận, Thập Hương Nhuyễn Cân Tán

**Files:** Modify `godot/scripts/actives.gd` (`_buff`, `_heal_array`, `_debuff`, nhánh `"heal_array"` trong `_pulse`); Test `active_test.gd`

- [ ] **Step 1: Viết test hỏng** — thêm `test_dan()`:

```gdscript
func test_dan() -> void:
	print("== Đại Hoàn Đan")
	var b = arena([["dan", "dan.dai_hoan", 3.0, 1.0], ["kiem", "kiem.luu_tinh", 3.5, 1.0], ["kiem", "kiem.luu_tinh", 3.0, 0.0], ["kiem", "kiem.luu_tinh", 3.0, 2.0], ["kiem", "kiem.luu_tinh", 8.0, 1.0]])
	var e = dummy(b, 9.5)
	var du = b.units[0]
	var k1 = b.units[1]
	Actives.cast(b, du, [])
	check(is_equal_approx(Actives.might(k1), 0.3) and is_equal_approx(Actives.haste(k1), 0.25), "3 đồng đội công cao nhất trong bán kính 3: +30% công, +25% tốc đánh")
	check(is_equal_approx(Actives.might(du), 0.0) and is_equal_approx(Actives.might(b.units[4]), 0.0), "Đan sư công thấp và người ngoài bán kính không nhận")
	check(is_equal_approx(PassiveFx.strike(b, k1, e, 10.0)[0], 13.0) and is_equal_approx(PassiveFx.power(k1), 1.0), "Đòn đánh 10 → 13; không đổi hệ số hồi máu")
	ticks(b, 51, [])
	check(is_equal_approx(Actives.haste(k1), 0.0), "Hết 5s mất buff")
	print("== Tụ Linh Trận")
	var b2 = arena([["dan", "dan.tu_linh", 3.0, 1.0], ["kiem", "kiem.luu_tinh", 3.0, 0.0], ["kiem", "kiem.luu_tinh", 9.0, 1.0]])
	var near = b2.units[1]
	var far = b2.units[2]
	for o in [near, far]:
		o.max_hp = 1000.0
		o.hp = 100.0
	var ev2: Array = []
	Actives.cast(b2, b2.units[0], ev2)
	check(is_equal_approx(float(b2.zones[0].pos), 3.0) and is_equal_approx(float(b2.units[0].lo_t), 5.0) and is_equal_approx(float(b2.units[0].lo_pos), 3.0), "Trận đặt chỗ đông đồng đội; Bạo Khí Đan Hương đọc trận như lò")
	ticks(b2, 50, ev2)
	check(is_equal_approx(near.hp - 100.0, 15.0) and is_equal_approx(far.hp, 100.0), "10 nhịp × 1,5 = 15 máu trong trận; ngoài bán kính 2,5 không hồi")
	print("== Thập Hương Nhuyễn Cân Tán")
	var b3 = arena([["dan", "dan.nhuyen_can", 2.0, 1.0]])
	var n1 = dummy(b3, 4.0)
	var nb = dummy(b3, 4.2, 1.0, true)
	var n2 = dummy(b3, 4.5)
	var out = dummy(b3, 7.0)
	var dn = b3.units[0]
	Actives.cast(b3, dn, [])
	check(is_equal_approx(Actives.weak(n1), 0.3) and is_equal_approx(Actives.weak(n2), 0.3) and is_equal_approx(Actives.weak(nb), 0.15) and is_equal_approx(Actives.weak(out), 0.0), "Yêu trúng hương −30% (boss −15%), ngoài vùng không")
	var hp0: float = dn.hp
	b3.hit(n1, dn, 10.0)
	check(is_equal_approx(hp0 - dn.hp, 7.0), "Yêu trúng hương đánh 10 chỉ còn 7")
	ticks(b3, 51, [])
	check(is_equal_approx(Actives.weak(n1), 0.0), "Hết 5s hết hương")
	var b5 = arena([["dan", "dan.nhuyen_can", 2.0, 1.0, 5]])
	var n5 = dummy(b5, 4.0)
	Actives.cast(b5, b5.units[0], [])
	check(is_equal_approx(Actives.weak(n5), 0.54), "Lv5: 30% × 1,8 = 54% (dưới trần 60%)")
```

- [ ] **Step 2: Chạy, phải hỏng.**

- [ ] **Step 3: Thay thân hàm:**

```gdscript
## Đại Hoàn Đan: n đồng đội có công cao nhất trong bán kính r (kể cả mình) được +% công, +% tốc đánh trong dur giây.
static func _buff(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var cand: Array = b.units.filter(func(o): return o.alive and float(b.dist(u, o)) <= float(a.r) + EPS)
	cand.sort_custom(func(x, y): return float(x.dmg) > float(y.dmg) if absf(float(x.dmg) - float(y.dmg)) > EPS else x.ord < y.ord)
	for i in mini(int(a.n), cand.size()):
		var o = cand[i]
		o.dh_t = float(a.dur)
		o.dh_atk = float(a.atk) * pw
		o.dh_aspd = float(a.aspd) * pw
		_vfx(b, "dai_hoan_orb", o, o, "Kim", 0.5)
		_vfx(b, "dai_hoan", o, o, "Kim", float(a.dur), true, o)
	return true


## Tụ Linh Trận: trận bán kính r tại đồng đội có nhiều đồng đội quanh nhất (hoà: thứ tự), dur giây; hồi ở _pulse.
## Ghi lo_t/lo_pos/lo_row cho Bạo Khí Đan Hương (PassiveFx.tick đọc như lò đan cũ, bán kính VK.DAN_LO_RADIUS = r).
static func _heal_array(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var best = null
	var bn := -1
	for o in b.units:
		if not o.alive:
			continue
		var n := 0
		for p in b.units:
			if p.alive and float(b.dist(p, o)) <= float(a.r) + EPS:
				n += 1
		if n > bn:
			best = o
			bn = n
	if best == null:
		return false
	var z := {"kind": "heal_array", "src": u, "pos": float(best.pos), "row": float(best.row), "r": float(a.r),
		"left": float(a.dur), "next": float(b.t), "every": float(a.every),
		"heal": float(a.hps) * float(u.pm) * pw * float(a.every)}
	b.zones.append(z)
	u.lo_t = float(a.dur)
	u.lo_pos = z.pos
	u.lo_row = z.row
	var v1: Dictionary = _vfx(b, "tu_linh_lap", z, z, "Mộc", 0.8)
	v1.on_enemy = false
	var v2: Dictionary = _vfx(b, "tu_linh", z, z, "Mộc", float(a.dur), true)
	v2.on_enemy = false
	return true


## Thập Hương Nhuyễn Cân Tán: yêu trong bán kính r quanh yêu đông nhất trong tầm bị −amt×power (trần cap; boss nửa).
static func _debuff(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var c = _crowd(b, u, float(u.range), float(a.r))
	if c == null:
		return false
	var amt: float = minf(float(a.cap), float(a.amt) * pw)
	_vfx(b, "nhuyen_can_rac", u, c, String(u.el), 0.6)
	for e in b.enemies:
		if e.alive and float(b.dist(e, c)) <= float(a.r) + EPS:
			e.nc_amt = maxf(weak(e), amt * (0.5 if e.boss else 1.0))
			e.nc_t = maxf(float(e.nc_t), float(a.dur))
			_vfx(b, "nhuyen_can", e, e, String(u.el), float(a.dur), true, e)
	return true
```

thêm nhánh vào `_pulse`:

```gdscript
		"heal_array": # Tụ Linh Trận: đồng đội đứng trong trận hồi máu
			for o in b.units:
				if o.alive and float(b.dist(o, z)) <= float(z.r) + EPS and float(o.max_hp) - float(o.hp) > EPS:
					var amt: float = minf(float(z.heal), float(o.max_hp) - float(o.hp))
					o.hp = float(o.hp) + amt
					b.add_num(o, amt, "heal", C_HEAL)
```

- [ ] **Step 4: Chạy, phải qua** — `active_test` 0 FAIL.
- [ ] **Step 5: Commit** — `git commit -am "feat(tuyệt kĩ): 3 chiêu Đan sư"`.

---

### Task 8: Sửa test cũ còn dùng thần thông

**Files:** Modify `godot/tests/passive_test.gd`, `godot/tests/sim_test.gd`

- [ ] **Step 1: `passive_test.gd`**

1a. Đảm bảo có `const Battle = preload("res://scripts/battle.gd")` ở đầu file (thêm nếu chưa có). Dòng đầu của `_init()` thêm:

```gdscript
	Battle.TK_ON = false # tuyệt kĩ có bài riêng (active_test.gd); tắt để số đo bị động không lệch
```

1b. Xoá khối Thanh Mộc Đan Lô trong bài hồi máu: từ dòng `var active := heal_arena({})` tới hết dòng `check(float(lo2_k.hot_t) == 0.0, "Ngoài bán kính 2,5 (cách 3): không được hồi")` (Tụ Linh Trận đã có test ở `active_test.gd`).

1c. Khối "== Bạo Khí Đan Hương (lo_power)": thay

```gdscript
	ld.act = true # bật thần thông (bình thường cần Trúc Cơ), lập lò ngay bước đầu
	ld.act_next = 0.0
```

bằng

```gdscript
	Battle.TK_ON = true
	ld.tk = "dan.tu_linh" # lập Tụ Linh Trận ngay bước đầu (Bạo Khí đọc trận như lò)
	ld.tk_lv = 1
	ld.act_next = 0.0
	for o in al[0].units:
		if o != ld:
			o.act_next = 999.0 # đồng đội không dùng tuyệt kĩ trong bài này
```

thay `for i in int(VK.DAN_LO_DUR / 0.1) + 2: # ~4,4s: lò hết hạn, lò kế tiếp mới lập ở giây 8 (cd)` bằng

```gdscript
	for i in int(float(VK.ACTIVES["dan.tu_linh"].dur) / 0.1) + 2: # ~5,2s: trận hết hạn, trận kế tiếp ở giây 9 (cd)
```

thay

```gdscript
	ld0.act = true
	ld0.act_next = 0.0
```

bằng

```gdscript
	ld0.tk = "dan.tu_linh"
	ld0.act_next = 0.0
	at(al0[0], "kiem", 3.0, 0.0).act_next = 999.0
```

và sau `check(... "Lò đan không có Bạo Khí Đan Hương: không buff công")` thêm `Battle.TK_ON = false`.

- [ ] **Step 2: `sim_test.gd`** — thay khối g6 (từ `var g6 = Game.new(21)` tới `check(bt6.units[0].act and ...)`) bằng:

```gdscript
	var g6 = Game.new(21)
	g6.wave = 1
	var bt6 = g6.begin_battle()
	bt6.run_to_end()
	check(bt6.vfx.any(func(v): return String(v.kind).begins_with("tk_")), "Đệ tử Luyện Khí đã thi triển tuyệt kĩ trong trận")
```

- [ ] **Step 3: Chạy cả bộ nhanh**

Run: `passive_test`, `sim_test`, `active_test`, `ui_test`.
Expected: `passive_test` 0 FAIL. `sim_test` có thể FAIL ở các bài đo số liệu trận (thắng không mất máu, sát thương, vị trí…) vì tuyệt kĩ giờ dùng từ Luyện Khí. Với **mỗi** FAIL: đọc bài test; nếu nó đo luật khác (không phải tuyệt kĩ) mà số lệch do tuyệt kĩ, bọc khối đó bằng `Battle.TK_ON = false` … `Battle.TK_ON = true` (ghi comment `# đo <luật>, không tính tuyệt kĩ`); nếu FAIL lộ lỗi thật của tuyệt kĩ thì sửa `actives.gd`. Chạy lại tới 0 FAIL.

- [ ] **Step 4: Commit** — `git commit -am "test: chuyển test thần thông cũ sang tuyệt kĩ"`.

---

### Task 9: Sheet pixelfx `tk_*`

**Files:**
- Create: `tools/active_fx_config.json`
- Modify: `tools/attack_fx_config.json` (bỏ 4 dòng `act_*`)
- Create: `godot/assets/fx/tk_*.png/.json`; Delete: `godot/assets/fx/atk_act_*`
- Modify: `godot/assets/MANIFEST.md`

- [ ] **Step 1: Tạo `tools/active_fx_config.json`:**

```json
{
  "charge": "arcane/spell-charge",
  "su_tu_hong": "explosions/implosion",
  "minh_vuong_halo": "holy/halo",
  "minh_vuong_giap": "scifi/force-field",
  "khang_long_dash": "moves/dash-strike",
  "khang_long_hit": "water/wave-crash",
  "luu_tinh": "melee/thrust",
  "dai_canh_tran": "arcane/rune-circle",
  "dai_canh_hit": "arcane/star-fall",
  "luc_mach": "arcane/arcane-beam",
  "tich_ta": "lightning/lightning-strike",
  "loi_tran": "lightning/tesla-coil",
  "ngu_loi_tu": "lightning/charge-up",
  "ngu_loi": "holy/smite",
  "ngu_loi_lan": "lightning/spark-arc",
  "dai_hoan_orb": "arcane/arcane-orb",
  "dai_hoan": "status/rage",
  "tu_linh_lap": "arcane/magic-circle-cast",
  "tu_linh": "arcane/rune-circle",
  "nhuyen_can_rac": "nature/spore-burst",
  "nhuyen_can": "shadow/curse"
}
```

- [ ] **Step 2: Xuất sheet** (21 kind × 5 hành, chạy nền vì lâu):

```bash
ls /d/projects/pixelfx/tools/render.mjs && node tools/export_skill_fx.mjs D:/projects/pixelfx --config tools/active_fx_config.json --prefix tk
```

Expected: dòng cuối `ok → .../godot/assets/fx/`; có 105 cặp `godot/assets/fx/tk_*_{kim,moc,thuy,hoa,tho}.png/.json`. Kiểm: `ls godot/assets/fx/tk_*.png | wc -l` → `105`.

- [ ] **Step 3: Bỏ sheet `act_*` cũ** — xoá 4 dòng `"act_the"`, `"act_kiem"`, `"act_loi"`, `"act_dan"` trong `tools/attack_fx_config.json`; xoá file `godot/assets/fx/atk_act_*` (cả `.png`, `.json`, `.png.import`). Nhập lại tài nguyên: `"$GODOT" --headless --path godot --import` (timeout 180).

- [ ] **Step 4: `MANIFEST.md`** — trong bảng `fx/atk_*` xoá 4 hàng `act_*`; thêm mục mới sau bảng đó:

```markdown
## fx/tk_* — hiệu ứng tuyệt kĩ chủ động (pixelfx, MIT)

Sinh bởi `node tools/export_skill_fx.mjs <repo pixelfx> --config tools/active_fx_config.json --prefix tk`; mỗi kind xuất 5 màu theo linh căn thành `tk_<kind>_<hành>.png` + `.json`. Phát qua bảng `ACTIVE_FX` trong `battle_view.gd`. Nguồn và giấy phép: `fx/LICENSE-pixelfx.txt`.

| kind | effect pixelfx | dùng cho |
|---|---|---|
| charge | arcane/spell-charge | tụ lực mọi tuyệt kĩ |
| su_tu_hong | explosions/implosion | Sư Tử Hống (+ vòng sóng âm vẽ tay) |
| minh_vuong_halo | holy/halo | Bất Động Minh Vương — hào quang |
| minh_vuong_giap | scifi/force-field | Bất Động Minh Vương — khiên |
| khang_long_dash | moves/dash-strike | Kháng Long Hữu Hối — lướt |
| khang_long_hit | water/wave-crash | Kháng Long Hữu Hối — chưởng |
| luu_tinh | melee/thrust | Lưu Tinh Nhất Kiếm (+ kiếm rơi vẽ tay) |
| dai_canh_tran | arcane/rune-circle | Đại Canh Kiếm Trận — trận đồ |
| dai_canh_hit | arcane/star-fall | Đại Canh Kiếm Trận — nhát chém |
| luc_mach | arcane/arcane-beam | Lục Mạch Thần Kiếm |
| tich_ta | lightning/lightning-strike | Tịch Tà Thần Lôi |
| loi_tran | lightning/tesla-coil | Lôi Trận (+ trận đồ sét vẽ tay) |
| ngu_loi_tu | lightning/charge-up | Ngự Lôi Chân Quyết — tụ lôi |
| ngu_loi | holy/smite | Ngự Lôi Chân Quyết — thiên lôi |
| ngu_loi_lan | lightning/spark-arc | Ngự Lôi Chân Quyết — sét lan |
| dai_hoan_orb | arcane/arcane-orb | Đại Hoàn Đan — viên đan |
| dai_hoan | status/rage | Đại Hoàn Đan — hào quang buff |
| tu_linh_lap | arcane/magic-circle-cast | Tụ Linh Trận — lập trận |
| tu_linh | arcane/rune-circle | Tụ Linh Trận — vòng trận |
| nhuyen_can_rac | nature/spore-burst | Thập Hương Nhuyễn Cân Tán — rắc hương |
| nhuyen_can | shadow/curse | Thập Hương Nhuyễn Cân Tán — khói mê bám yêu |
```

- [ ] **Step 5: Commit** — `git add tools godot/assets && git commit -m "assets: sheet pixelfx tuyệt kĩ tk_*, bỏ atk_act_*"`.

---

### Task 10: Phát vfx `tk_*` trong `battle_view.gd` / `skill_vfx.gd` + `fx_test`

**Files:**
- Modify: `godot/scripts/skill_vfx.gd:13,61-62,98-106`
- Modify: `godot/scripts/battle_view.gd` (preload; `ATTACK_FX` 66–79; vòng phát vfx ~254; `_vfx_sound` 310–344; `_draw_vfx` nhánh `act_*` ~2080–2120; `_draw_battle_unit` sau `q_ring(u.u, Vector2(cx, g), s, a)` đầu tiên)
- Modify: `godot/tests/fx_test.gd`

- [ ] **Step 1: Viết test hỏng — `fx_test.gd`**

1a. Thêm preload: `const Game = preload("res://scripts/game.gd")`, `const Actives = preload("res://scripts/actives.gd")`.

1b. Sửa: `check(View.ATTACK_FX.size() == 12, "Bảng ATTACK_FX có 12 đòn")` → `check(View.ATTACK_FX.size() == 8, "Bảng ATTACK_FX có 8 đòn (thần thông cũ chuyển sang ACTIVE_FX)")`; dòng `var with_proj := [...]` → `var with_proj := ["kiem", "van_kiem", "dan", "heal", "loi"]`; dòng `if String(kind).begins_with("act_") or kind == "van_kiem" or kind == "thien_loi":` → `if kind == "van_kiem" or kind == "thien_loi":`; tên check "Thần thông / Vạn Kiếm / Thiên Lôi..." → "Vạn Kiếm / Thiên Lôi phát không quá 1,0 s ...".

1c. Thêm trước dòng in kết quả cuối `_init`:

```gdscript
	print("== Tuyệt kĩ (tk_*)")
	var tk_kinds := {}
	for id in VK.ACTIVES:
		var g = Game.new(1)
		var u = g.make_unit(VK.ACTIVES[id].sect)
		u.tk = id
		u.pos = 2.0
		u.row = 1.0
		g.units.append(u)
		var b = g.begin_battle()
		b.q.clear()
		for p in [3.0, 3.6, 4.2]:
			var e = b.spawn({"type": "quy", "el": "Thổ", "row": 1.0}, p)
			e.hp = 1e9
			e.max_hp = 1e9
			e.dmg = 0.0
			e.sp = 0.0
		var ev: Array = []
		Actives.cast(b, b.units[0], ev)
		for i in 60:
			b.t = 0.1 * (i + 1)
			Actives.tick(b, ev, 0.1)
		for v in b.vfx:
			if String(v.kind).begins_with("tk_"):
				tk_kinds[v.kind] = true
	check(tk_kinds.size() == View.ACTIVE_FX.size() and tk_kinds.keys().all(func(k): return View.ACTIVE_FX.has(k)), "Mọi vfx tuyệt kĩ có mục ACTIVE_FX và ngược lại (%s)" % str(tk_kinds.keys()))
	for kind in View.ACTIVE_FX:
		for el in SkillVfx.EL_KEY:
			var sht: Dictionary = SkillVfx.sheet(kind, el, "tk")
			check(not sht.is_empty() and int(sht.frames) > 0, "%s_%s có sprite" % [kind, SkillVfx.EL_KEY[el]])
	check(not View.ATTACK_FX.has("act_the") and not View.ATTACK_FX.has("act_dan"), "Bỏ thần thông cũ act_* khỏi ATTACK_FX")
```

- [ ] **Step 2: Chạy `fx_test`, phải hỏng** (`ACTIVE_FX` chưa có).

- [ ] **Step 3: `skill_vfx.gd`**

- sau `const ACT_MAX_DUR := 1.0 ...` thêm `const TK_MAX_DUR := 1.0 # tuyệt kĩ tk_* (vùng/buff phát lặp theo v.hold, không bị giới hạn này)`
- trong `sheet()`: `kind.trim_prefix("sk_")` → `kind.trim_prefix("sk_").trim_prefix("tk_")`
- trong `max_dur()`: sau `if prefix == "boss": ...` thêm

```gdscript
	if prefix == "tk":
		return TK_MAX_DUR
```

- bỏ `kind.begins_with("act_") or ` trong điều kiện `ACT_MAX_DUR`.

- [ ] **Step 4: `battle_view.gd`**

4a. Preload: `const Actives = preload("res://scripts/actives.gd")`.

4b. `ATTACK_FX`: xoá 4 dòng `"act_the"`, `"act_kiem"`, `"act_loi"`, `"act_dan"`. Ngay sau `ATTACK_FX` thêm:

```gdscript
## Tuyệt kĩ (Actives → battle.vfx kind "tk_<k>") → sheet assets/fx/tk_<k>_<hành> (tools/active_fx_config.json).
## from: neo tại người ra chiêu (v.from) thay vì đích; enemy: đích là yêu; body: tâm khung vào tâm thân;
## link: kéo giãn sheet từ from tới to; draw: vẽ tay chồng thêm trong _draw_vfx (sóng âm, kiếm rơi, trận đồ sét).
## Thiếu sheet thì _draw_vfx vẽ tay dự phòng (nếu có nhánh).
const ACTIVE_FX := {
	"tk_charge": {"from": true, "enemy": false, "body": true},
	"tk_su_tu_hong": {"from": true, "enemy": false, "draw": true},
	"tk_minh_vuong_halo": {"from": true, "enemy": false, "body": true},
	"tk_minh_vuong_giap": {"from": true, "enemy": false, "body": true},
	"tk_khang_long_dash": {"from": false, "enemy": false},
	"tk_khang_long_hit": {"from": false, "enemy": true},
	"tk_luu_tinh": {"from": false, "enemy": true, "draw": true},
	"tk_dai_canh_tran": {"from": false, "enemy": true},
	"tk_dai_canh_hit": {"from": false, "enemy": true},
	"tk_luc_mach": {"from": false, "enemy": true, "link": true},
	"tk_tich_ta": {"from": false, "enemy": true},
	"tk_loi_tran": {"from": false, "enemy": true, "draw": true},
	"tk_ngu_loi_tu": {"from": true, "enemy": false, "body": true},
	"tk_ngu_loi": {"from": false, "enemy": true},
	"tk_ngu_loi_lan": {"from": false, "enemy": true, "link": true},
	"tk_dai_hoan_orb": {"from": false, "enemy": false, "body": true},
	"tk_dai_hoan": {"from": false, "enemy": false, "body": true},
	"tk_tu_linh_lap": {"from": false, "enemy": false},
	"tk_tu_linh": {"from": false, "enemy": false},
	"tk_nhuyen_can_rac": {"from": false, "enemy": true},
	"tk_nhuyen_can": {"from": false, "enemy": true, "body": true},
}
```

4c. Vòng phát vfx (`if String(v.kind).begins_with("sk_"): ... elif ATTACK_FX.has(v.kind) ...`): chèn nhánh trước `elif ATTACK_FX.has(...)`:

```gdscript
				elif ACTIVE_FX.has(v.kind):
					_play_active(v)
```

và thêm hàm (cạnh `_vfx_sound`):

```gdscript
## Tuyệt kĩ: phát sheet tk_* (v.hold = lặp suốt hiệu lực, v.ent = bám theo người). Có sheet và không cần vẽ tay
## chồng thêm thì đánh dấu v.px để _draw_vfx bỏ nét dự phòng.
func _play_active(v: Dictionary) -> void:
	var a: Dictionary = ACTIVE_FX[v.kind]
	if SkillVfx.sheet(String(v.kind), String(v.get("el", "")), "tk").is_empty():
		return
	if a.get("link", false):
		v.link = true
	skill_vfx.play(v, "tk", a.from, a.enemy, false, a.get("body", false))
	if not a.get("draw", false):
		v.px = true
```

4d. `_vfx_sound`: xoá 4 nhánh `"act_the"` … `"act_dan"`; thêm:

```gdscript
		"tk_su_tu_hong":
			snd("ult_the")
			shake = maxf(shake, 0.5)
		"tk_minh_vuong_giap": snd("ult_the", 0.8)
		"tk_khang_long_hit":
			snd("punch", 0.8)
			shake = maxf(shake, 0.4)
		"tk_luu_tinh": snd("ult_kiem")
		"tk_dai_canh_tran": snd("ult_kiem", 0.85)
		"tk_dai_canh_hit": snd("sword", randf_range(1.1, 1.3), -6.0)
		"tk_luc_mach": snd("sword", 1.4, -6.0)
		"tk_tich_ta": snd("ult_loi")
		"tk_loi_tran": snd("ult_loi", 0.8)
		"tk_ngu_loi":
			snd("ult_loi", 0.7)
			shake = maxf(shake, 0.6)
		"tk_dai_hoan": snd("ult_dan", 1.2, -4.0)
		"tk_tu_linh_lap": snd("ult_dan")
		"tk_nhuyen_can_rac": snd("ult_dan", 0.8)
```

4e. `_draw_vfx`: đổi tên nhãn nhánh vẽ tay cũ để dùng lại —
- `"act_the":` → `"tk_su_tu_hong":` (vòng sóng âm, luôn vẽ chồng sheet)
- `"act_kiem":` → `"tk_luu_tinh":` (kiếm rơi theo đường cong từ trên cao)
- `"act_loi":` → `"tk_tich_ta", "tk_ngu_loi":` (dự phòng khi thiếu sheet)
- `"act_dan":` → `"tk_tu_linh_lap":` (dự phòng)

và thêm nhánh trận đồ sét:

```gdscript
		"tk_loi_tran": # trận đồ sét dưới đất (vẽ tay, sheet tesla-coil lặp chồng lên)
			var c := Vector2(ex(v.to), gy(tr))
			var rr: float = float(v.get("floor_r", 1.2)) * 76.0 * sc(tr)
			var fade: float = minf(1.0, v.life / 0.4) * minf(1.0, (v.max - v.life) / 0.2)
			draw_set_transform(c, 0.0, Vector2(1.0, 0.4))
			draw_circle(Vector2.ZERO, rr, Color(0.55, 0.7, 1.0, 0.12 * fade))
			draw_arc(Vector2.ZERO, rr, 0, TAU, 56, Color(0.7, 0.85, 1.0, 0.8 * fade), 3.0, true)
			draw_arc(Vector2.ZERO, rr * 0.7, clock * 2.0, clock * 2.0 + TAU * 0.8, 40, Color(0.8, 0.9, 1.0, 0.6 * fade), 2.0, true)
			for i in 8:
				var ang := clock * 1.5 + i * TAU / 8.0
				draw_circle(Vector2(cos(ang), sin(ang)) * rr * 0.85, 3.0, Color(1, 1, 1, 0.8 * fade))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
```

4f. Vòng hồi chiêu: trong `_draw_battle_unit`, ngay sau dòng `q_ring(u.u, Vector2(cx, g), s, a)` (lần đầu, trước khung máu thấp) thêm `_draw_tk_cd(u, Vector2(cx, g), s, a)` và thêm hàm:

```gdscript
## Vòng hồi chiêu tuyệt kĩ dưới chân (đầy, sáng = sắp dùng). Chỉ vẽ.
func _draw_tk_cd(u, c: Vector2, s: float, a: float) -> void:
	if battle == null or not u.has("tk") or not Battle.TK_ON:
		return
	var cdv: float = Actives.cd(String(u.tk), int(u.tk_lv))
	var left: float = maxf(0.0, float(u.act_next) - battle.t)
	var fill: float = clampf(1.0 - left / cdv, 0.0, 1.0)
	draw_set_transform(c, 0.0, Vector2(1.0, 0.4))
	draw_arc(Vector2.ZERO, 34.0 * s, -PI / 2.0, -PI / 2.0 + TAU, 40, Color(0, 0, 0, 0.35 * a), 3.0 * s, true)
	if fill > 0.0:
		draw_arc(Vector2.ZERO, 34.0 * s, -PI / 2.0, -PI / 2.0 + TAU * fill, 40, Color(VK.EL_COLOR[u.el], (0.95 if fill >= 0.98 else 0.6) * a), 3.0 * s, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
```

- [ ] **Step 5: Chạy**

Run: `--check-only -s res://scripts/battle_view.gd`, `--check-only -s res://scripts/skill_vfx.gd`, `fx_test`, `audio_test`.
Expected: không lỗi; `fx_test` 0 FAIL; `audio_test` in `AUDIO OK`.

- [ ] **Step 6: Commit** — `git commit -am "feat(tuyệt kĩ): phát vfx tk_*, vòng hồi chiêu, bỏ act_*"`.

---

### Task 11: Giao diện — panel Nhân vật, banner chiêu mộ

**Files:**
- Modify: `godot/scripts/ui/ui_base.gd` (preload, sau `const Battle = ...` dòng 28)
- Modify: `godot/scripts/ui/ui_play.gd:1242-1248` (`_tab_skill`)
- Modify: `godot/scripts/ui/ui_board.gd` (`_play_cascade`, sau dòng `var txt: String = ...` ~235)

- [ ] **Step 1: `ui_base.gd`** — thêm `const Actives = preload("res://scripts/actives.gd")`.

- [ ] **Step 2: `ui_play._tab_skill`** — thay

```gdscript
	var a: Dictionary = s.active
	if u.realm == 2: # thần thông lên đầu: quan trọng nhất với đệ tử Kết Đan
		_skill_line(body, "[color=#f0c96a]◆ Thần thông:[/color] [b]%s[/b]" % s.ult[0], s.ult[1], s.ult[1])
	if u.realm >= 1:
		_skill_line(body, "[color=#f0c96a]◆ Chủ động:[/color] [b]%s[/b]" % a.name, a.desc, a.desc)
```

bằng

```gdscript
	if u.realm == 2: # thần thông lên đầu: quan trọng nhất với đệ tử Kết Đan
		_skill_line(body, "[color=#f0c96a]◆ Thần thông:[/color] [b]%s[/b]" % s.ult[0], s.ult[1], s.ult[1])
	var tk: String = Actives.unit_tk(u)
	var tk_lv: int = Actives.unit_lv(u)
	_skill_line(body, "[color=#f0c96a]◆ Tuyệt kĩ:[/color] [b]%s[/b] Lv%d · CD %ss" % [Actives.tk_name(tk), tk_lv, Actives.num(Actives.cd(tk, tk_lv))],
		Actives.effect_text(tk, tk_lv), Actives.tooltip(tk, tk_lv))
```

- [ ] **Step 3: `ui_board._play_cascade`** — ngay sau dòng `var txt: String = ("Chiêu mộ %s!" % ...) if ... else (...)` thêm:

```gdscript
		if st.recruit_ids.size() == 1: # một đệ tử mới: kèm tên tuyệt kĩ
			var ru1 = run_g.get_unit(int(st.recruit_ids[0]))
			if ru1 != null:
				txt += " · " + Actives.tk_name(Actives.unit_tk(ru1))
```

- [ ] **Step 4: Kiểm**

Run: `--check-only` cho `ui_play.gd`, `ui_board.gd`; `ui_test`. Rồi chụp màn: `"$GODOT" --path godot --resolution 1920x1080 -s res://tests/ui_shot.gd` (cần cửa sổ, timeout 180) — mở ảnh `%APPDATA%\Godot\app_userdata\Cultivation Slots\ui_*.png` xem panel Nhân vật có dòng "◆ Tuyệt kĩ".
Expected: không lỗi, `ui_test` 0 FAIL, dòng tuyệt kĩ hiện trong panel.

- [ ] **Step 5: Commit** — `git commit -am "feat(tuyệt kĩ): panel Nhân vật và banner chiêu mộ"`.

---

### Task 12: Tài liệu + chạy toàn bộ bộ nhanh

**Files:** Modify `CLAUDE.md`

- [ ] **Step 1: `CLAUDE.md`**
- Bảng lệnh: thêm `godot --headless --path godot -s res://tests/active_test.gd  # tuyệt kĩ chủ động: dữ liệu, cấp, hợp thành, nhịp dùng, tác dụng từng chiêu`.
- Bảng "Chọn test theo thay đổi": hàng luật thêm `actives.gd` vào danh sách file và `active_test` vào cột chạy.
- Kiến trúc: sau mục `passives.gd`/`passive_fx.gd` thêm: "`scripts/actives.gd` + `VK.ACTIVES` — tuyệt kĩ chủ động: mỗi đệ tử có `tk`/`tk_lv` (rút bằng `Game.tk_rng` lúc chiêu mộ, hợp thành cùng chiêu lên cấp), trong trận `Actives.try_cast`/`tick` (vùng trong `Battle.zones`), vfx `tk_*` qua `ACTIVE_FX` trong `battle_view.gd`, sheet `assets/fx/tk_*` từ `tools/active_fx_config.json`. Spec `docs/superpowers/specs/2026-12-14-tuyet-ky-chu-dong-design.md`." Bỏ nhắc "thần thông chủ động mở ở Trúc Cơ" nếu có.
- Núm: thêm `Battle.TK_ON` (tắt tuyệt kĩ cho test đo bị động).
- Công cụ asset: thêm dòng `node tools/export_skill_fx.mjs <repo pixelfx> --config tools/active_fx_config.json --prefix tk` — sheet tuyệt kĩ.

- [ ] **Step 2: Chạy toàn bộ bộ nhanh** (mỗi lệnh timeout 180 s):

`sim_test`, `passive_test`, `active_test`, `ui_test`, `audio_test`, `fx_test`.
Expected: tất cả 0 FAIL / `AUDIO OK`.

- [ ] **Step 3: Chạy game xem thật** — `"$GODOT" --path godot`, vào ván, đánh 2–3 đợt: thấy tên tuyệt kĩ nổi, vfx `tk_*` khác đòn thường, vòng hồi chiêu dưới chân. Ghi lại chỗ nào xấu/lệch để sửa.

- [ ] **Step 4: Báo người dùng** — cân bằng đã đổi (tuyệt kĩ từ Luyện Khí + bị động bỏ công/máu phẳng); hỏi có đo lại `balance.gd` không (không tự chạy).

- [ ] **Step 5: Commit** — `git commit -am "docs: CLAUDE.md tuyệt kĩ chủ động"`.
