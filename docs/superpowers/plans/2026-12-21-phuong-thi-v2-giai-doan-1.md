# Phường Thị v2 — Giai đoạn 1 (Kệ và giá) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Tách Phường Thị thành Quầy Đan (mỗi đợt) và Thương Nhân Thần Bí (mỗi `MERCHANT_EVERY` đợt), giá trượt theo đợt + thuế sưu tầm cổ vật, đan theo cảnh giới; cổ vật cũ chuyển sang `data/relics.json` + `scripts/relics.gd`.

**Architecture:** `Shop` giữ hai kệ (`slots` = Quầy Đan, `merch` = Thương Nhân) và một `Relics` (cổ vật đang sở hữu). `Shop.item(id)` tra được cả `items.json` lẫn `relics.json` nên UI/Admin/wiki ít phải đổi. `Game` đặt `shop.k` (hệ số giá theo đợt) và `shop.max_realm` trước mỗi `restock`. Mọi chỗ `game.gd` đọc `shop.eff(...)` giữ nguyên.

**Tech Stack:** Godot 4.7 / GDScript, test là `SceneTree` script (`tests/sim_test.gd`, hàm `check(cond, name)`).

**Spec:** `docs/superpowers/specs/2026-12-21-phuong-thi-thuong-nhan-design.md` (§3, §4, §7, §9, §12 giai đoạn 1). Giai đoạn 2–4 (32 cổ vật, cặp, thưởng boss, thanh cổ vật, asset) có kế hoạch riêng sau.

**Ngoài giai đoạn này:** Ngưng Thần Đan (cần chỉ số `tk_cd_pct`, làm ở giai đoạn 2); Vạn Bảo Lâu kiểu "+1 lựa chọn thưởng boss" (giai đoạn 2) — giai đoạn 1 tạm cho **1 cổ vật miễn phí ở lần thương nhân kế tiếp**.

**Lệnh Godot** (không có trong PATH):

```powershell
$GODOT = "C:\Users\Lenovo\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
& $GODOT --headless --path godot -s res://tests/sim_test.gd
```

Timeout ~3 phút mỗi lần chạy. Không chạy `balance.gd` (bot cân bằng) trừ khi người dùng yêu cầu.

**Nhánh:** làm trên nhánh mới từ `main` (vd `feat/phuong-thi-v2`, worktree riêng) — nhánh `refactor/tach-battle-view` đang có thay đổi dở không liên quan.

---

## File Structure

| File | Việc |
|---|---|
| `godot/data/relics.json` (mới) | 9 cổ vật cũ: `kind: "co_vat"`, `tier` 0–2, giữ id |
| `godot/data/items.json` | bỏ 9 món đã chuyển; đan có `realm`; +5 đan mới |
| `godot/scripts/relics.gd` (mới) | nạp `relics.json`, cổ vật đang sở hữu, `eff()` |
| `godot/scripts/shop.gd` | hai kệ, giá × `k` × thuế, đan theo cảnh giới, Ký Gửi / Vạn Bảo Lâu / Tuyển Tú ở thương nhân |
| `godot/scripts/data.gd` | `VK.RELIC_TIER` (tên, màu 5 phẩm) |
| `godot/scripts/game.gd` | `price_k()`, `max_realm()`, đặt `shop.k`/`shop.max_realm`, Trấn Sơn Chi Bảo qua `relics`, Vạn Bảo Lâu giữ cờ tới lần thương nhân |
| `godot/tests/bot.gd` | mua ở thương nhân, để dành tiền trước đợt thương nhân |
| `godot/scripts/ui/ui_play.gd` | tab Phường Thị hai khối; dòng "đang hiệu lực" gồm cổ vật |
| `godot/scripts/ui/ui_admin.gd` | cấp cổ vật, nhảy đợt đặt `k` |
| `godot/tools/wiki_data.gd` | đọc thêm `relics.json`, tên phẩm |
| `godot/tests/sim_test.gd` | sửa bài Phường Thị cũ, thêm bài mới |
| `CLAUDE.md`, `docs/balance.md` | cập nhật mô tả `shop.gd`, ghi chú cần đo lại |

---

### Task 1: Tách dữ liệu cổ vật — `relics.json` + `relics.gd`

**Files:**
- Create: `godot/data/relics.json`
- Create: `godot/scripts/relics.gd`
- Modify: `godot/data/items.json`
- Modify: `godot/scripts/shop.gd` (hàm `items()`, `grant()`, `has_active()`, `eff()`, biến `relics`)
- Modify: `godot/scripts/data.gd` (thêm `RELIC_TIER` ngay sau `QUALITY`)
- Test: `godot/tests/sim_test.gd` (khối `print("== Phường Thị")`, dòng ~873)

- [ ] **Step 1: Viết test hỏng**

Trong `tests/sim_test.gd`, thay dòng

```gdscript
	check(Shop.items().size() == 21 and Shop.item("kiem_y_phu").price == 7, "Nạp items.json")
```

bằng

```gdscript
	var Relics = load("res://scripts/relics.gd")
	check(Relics.all().size() == 9 and Relics.relic("kiem_y_phu").tier == 0 and Relics.relic("bat_quai_la_ban").tier == 2, "Nạp relics.json: 9 cổ vật, phẩm đúng")
	check(Shop.items().size() == 17 + 9 and Shop.item("kiem_y_phu").kind == "co_vat" and Shop.item("kiem_y_phu").price == 7, "Shop.item tra cả cổ vật")
	check(Shop.items().values().all(func(it): return it.kind != "bua" or it.duration.type != "forever"), "Không còn bùa vĩnh viễn trong items.json")
	var rl = Relics.new()
	rl.add("kiem_y_phu")
	rl.add("kiem_y_phu")
	check(rl.owned.size() == 1 and rl.has("kiem_y_phu"), "Cổ vật không trùng")
	rl.add("huyen_thiet_lenh")
	check(is_equal_approx(rl.eff("aspd_pct", "kiem"), 20.0) and is_equal_approx(rl.eff("aspd_pct", "the"), 0.0) and is_equal_approx(rl.eff("atk_pct", "the"), 10.0), "Relics.eff: theo môn và cả đội")
	var shg = Shop.new(1)
	shg.grant("thanh_moc_tam")
	check(shg.relics.has("thanh_moc_tam") and shg.active.is_empty() and shg.has_active("thanh_moc_tam") and is_equal_approx(shg.eff("hp_pct"), 15.0), "grant cổ vật vào relics, eff cộng cổ vật")
	check(VK.RELIC_TIER.size() == 5 and VK.RELIC_TIER[4].name == "Hỗn Độn", "5 phẩm cổ vật")
```

- [ ] **Step 2: Chạy test, xác nhận hỏng**

Run: `& $GODOT --headless --path godot -s res://tests/sim_test.gd`
Expected: lỗi nạp `res://scripts/relics.gd` (file chưa có) hoặc FAIL "Nạp relics.json".

- [ ] **Step 3: Tạo `godot/data/relics.json`**

```json
{
  "relics": [
    {"id": "kiem_y_phu", "name": "Kiếm Ý Phù", "kind": "co_vat", "tier": 0, "price": 7, "glyph": "劍", "duration": {"type": "forever"}, "effects": [{"stat": "aspd_pct", "value": 20, "sect": "kiem"}], "desc": "+20% tốc đánh Kiếm tu"},
    {"id": "kim_cang_phu", "name": "Kim Cang Phù", "kind": "co_vat", "tier": 0, "price": 7, "glyph": "剛", "duration": {"type": "forever"}, "effects": [{"stat": "hp_pct", "value": 25, "sect": "the"}], "desc": "+25% máu Thể tu"},
    {"id": "loi_an", "name": "Lôi Ấn", "kind": "co_vat", "tier": 0, "price": 6, "glyph": "雷", "duration": {"type": "forever"}, "effects": [{"stat": "range_add", "value": 1, "sect": "loi"}], "desc": "+1 tầm Lôi phù sư"},
    {"id": "dan_huong_phu", "name": "Đan Hương Phù", "kind": "co_vat", "tier": 0, "price": 6, "glyph": "香", "duration": {"type": "forever"}, "effects": [{"stat": "heal_pct", "value": 30}], "desc": "+30% hồi máu của Đan sư"},
    {"id": "tu_linh_tran", "name": "Tụ Linh Trận", "kind": "co_vat", "tier": 1, "price": 10, "glyph": "聚", "duration": {"type": "forever"}, "effects": [{"stat": "wave_reward_add", "value": 3}], "desc": "+3 linh thạch thưởng mỗi đợt"},
    {"id": "luyen_hu_dinh", "name": "Luyện Hư Đỉnh", "kind": "co_vat", "tier": 1, "price": 10, "glyph": "鼎", "duration": {"type": "forever"}, "effects": [{"stat": "qi_need_minus", "value": 1}], "desc": "Khí vận chỉ cần 1 lần trượt"},
    {"id": "huyen_thiet_lenh", "name": "Huyền Thiết Lệnh", "kind": "co_vat", "tier": 1, "price": 10, "glyph": "令", "duration": {"type": "forever"}, "effects": [{"stat": "atk_pct", "value": 10}], "desc": "+10% công cả đội"},
    {"id": "thanh_moc_tam", "name": "Thanh Mộc Tâm", "kind": "co_vat", "tier": 1, "price": 10, "glyph": "木", "duration": {"type": "forever"}, "effects": [{"stat": "hp_pct", "value": 15}], "desc": "+15% máu cả đội"},
    {"id": "bat_quai_la_ban", "name": "Bát Quái La Bàn", "kind": "co_vat", "tier": 2, "price": 14, "glyph": "卦", "duration": {"type": "forever"}, "effects": [{"stat": "spin_discount_pct", "value": 30}], "desc": "−30% giá chiêu mộ"}
  ]
}
```

(La Bàn giá 12 → 14 theo spec §5.5.)

- [ ] **Step 4: Sửa `godot/data/items.json`**

Xoá 9 dòng: `tu_linh_tran`, `luyen_hu_dinh`, `bat_quai_la_ban`, `huyen_thiet_lenh`, `thanh_moc_tam`, `kiem_y_phu`, `kim_cang_phu`, `loi_an`, `dan_huong_phu`. Thêm `"realm": N` vào mọi dòng `"kind": "dan"` và thêm 5 đan mới. Phần đan sau khi sửa:

```json
    {"id": "hoi_linh_dan", "name": "Hồi Linh Đan", "kind": "dan", "rarity": "thuong", "realm": 0, "price": 3, "duration": {"type": "once"}, "effects": [{"stat": "veins_add", "value": 2}], "desc": "+2 linh mạch (máu tông môn)"},
    {"id": "tay_tuy_dan", "name": "Tẩy Tủy Đan", "kind": "dan", "rarity": "thuong", "realm": 0, "price": 5, "duration": {"type": "once"}, "effects": [{"stat": "pts_add", "value": 1}], "desc": "+1 tu vi cho đệ tử đang chọn"},
    {"id": "truc_co_dan", "name": "Trúc Cơ Đan", "kind": "dan", "rarity": "thuong", "realm": 0, "price": 6, "duration": {"type": "once"}, "effects": [{"stat": "breakthrough", "value": 1}], "desc": "Đệ tử Luyện Khí Viên Mãn đột phá Trúc Cơ"},
    {"id": "ket_dan_dan", "name": "Kết Đan Đan", "kind": "dan", "rarity": "thuong", "realm": 1, "price": 10, "duration": {"type": "once"}, "effects": [{"stat": "breakthrough", "value": 2}], "desc": "Đệ tử Trúc Cơ Viên Mãn đột phá Kết Đan"},
    {"id": "cuong_bao_dan", "name": "Cuồng Bạo Đan", "kind": "dan", "rarity": "thuong", "realm": 0, "price": 2, "duration": {"type": "once"}, "use_waves": 1, "effects": [{"stat": "atk_pct", "value": 30}], "desc": "+30% công cả đội trận kế"},
    {"id": "ho_the_dan", "name": "Hộ Thể Đan", "kind": "dan", "rarity": "thuong", "realm": 0, "price": 2, "duration": {"type": "once"}, "use_waves": 1, "effects": [{"stat": "hp_pct", "value": 30}], "desc": "+30% máu cả đội trận kế"},
    {"id": "dich_can_dan", "name": "Dịch Cân Đan", "kind": "dan", "rarity": "thuong", "realm": 1, "price": 9, "duration": {"type": "once"}, "effects": [{"stat": "pts_add", "value": 2}], "desc": "+2 tu vi cho đệ tử đang chọn (không vượt mốc Viên Mãn)"},
    {"id": "dai_hoi_linh_dan", "name": "Đại Hồi Linh Đan", "kind": "dan", "rarity": "thuong", "realm": 1, "price": 6, "duration": {"type": "once"}, "effects": [{"stat": "veins_add", "value": 4}], "desc": "+4 linh mạch (máu tông môn)"},
    {"id": "cuong_bao_dan_thuong", "name": "Thượng phẩm Cuồng Bạo Đan", "kind": "dan", "rarity": "thuong", "realm": 1, "price": 5, "duration": {"type": "once"}, "use_waves": 1, "effects": [{"stat": "atk_pct", "value": 50}], "desc": "+50% công cả đội trận kế"},
    {"id": "ho_the_dan_thuong", "name": "Thượng phẩm Hộ Thể Đan", "kind": "dan", "rarity": "thuong", "realm": 1, "price": 5, "duration": {"type": "once"}, "use_waves": 1, "effects": [{"stat": "hp_pct", "value": 50}], "desc": "+50% máu cả đội trận kế"},
    {"id": "cuu_chuyen_dan", "name": "Cửu Chuyển Kim Đan", "kind": "dan", "rarity": "thuong", "realm": 2, "price": 14, "duration": {"type": "once"}, "effects": [{"stat": "pts_add", "value": 3}], "desc": "+3 tu vi cho đệ tử đang chọn (không vượt mốc Viên Mãn)"},
```

Sau khi sửa `items.json` còn: 4 bùa có thời hạn (`cuong_phong_phu`, `huyet_chien_phu`, `tu_khi_phu`, `nhat_mon_phu`) + 11 đan + 2 món đệ tử = **17** dòng.

- [ ] **Step 5: Tạo `godot/scripts/relics.gd`**

```gdscript
extends RefCounted
## Cổ vật: nạp data/relics.json, giữ cổ vật đang sở hữu trong ván, gộp hiệu ứng. Thuần logic.
## Mọi món ở đây có kind "co_vat" và tier 0..4 (VK.RELIC_TIER). Shop.item(id) tra được cả các món này.

const PATH := "res://data/relics.json"

static var _all: Dictionary = {}

## id cổ vật theo thứ tự nhận (không trùng).
var owned: Array = []


static func all() -> Dictionary:
	if _all.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		for it in j.relics:
			_all[it.id] = it
	return _all


static func relic(id: String) -> Dictionary:
	return all()[id]


static func tier_of(id: String) -> int:
	return int(relic(id).tier)


## Các id cổ vật phẩm t.
static func ids_of_tier(t: int) -> Array:
	return all().keys().filter(func(id): return int(all()[id].tier) == t)


func has(id: String) -> bool:
	return owned.has(id)


func add(id: String) -> void:
	if not owned.has(id):
		owned.append(id)


## Tổng stat từ cổ vật đang có; luật sect như Shop.eff (rỗng = cả đội, có giá trị = chỉ môn đó).
func eff(stat: String, sect := "") -> float:
	var tot := 0.0
	for id in owned:
		for e in relic(id).effects:
			if e.stat != stat:
				continue
			var es: String = e.get("sect", "")
			if es == "" or es == sect:
				tot += float(e.value)
	return tot
```

- [ ] **Step 6: Nối `Relics` vào `shop.gd`**

Thêm sau `const VK = preload(...)`:

```gdscript
const Relics = preload("res://scripts/relics.gd")
```

Thêm biến sau `var bag: Array = []`:

```gdscript
## Cổ vật đang sở hữu (relics.gd).
var relics = Relics.new()
```

Thay `items()`:

```gdscript
## Mọi món tra được bằng id: items.json (đan, bùa có thời hạn, đệ tử) + relics.json (cổ vật, kind "co_vat").
static func items() -> Dictionary:
	if _items.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string(ITEMS_PATH))
		for it in j.items:
			_items[it.id] = it
		for id in Relics.all():
			_items[id] = Relics.all()[id]
	return _items
```

Thay `has_active`:

```gdscript
func has_active(id: String) -> bool:
	return relics.has(id) or active.any(func(a): return a.id == id)
```

Thay đầu `grant`:

```gdscript
## Thêm món vào danh sách hiệu lực (mua, hoặc Trấn Sơn Chi Bảo tặng lúc vào ván). Cổ vật vào relics.
func grant(id: String, sect := "") -> void:
	if item(id).kind == "co_vat":
		relics.add(id)
		return
	var d: Dictionary = item(id).duration
	var left := -1
	if d.type == "waves" or d.type == "spins":
		left = int(d.n)
	active.append({"id": id, "sect": sect, "dur": d.type, "left": left})
```

Trong `eff()`, thay `return tot` cuối hàm bằng:

```gdscript
	return tot + relics.eff(stat, sect)
```

- [ ] **Step 7: Thêm `VK.RELIC_TIER` vào `godot/scripts/data.gd`** (ngay sau khối `const QUALITY := [...]`)

```gdscript
## Phẩm cổ vật (Phường Thị v2): 4 bậc đầu cùng màu phẩm đệ tử, Hỗn Độn chỉ từ thưởng boss.
const RELIC_TIER := [
	{"name": "Phàm khí", "color": Color("9aa0a6")},
	{"name": "Linh khí", "color": Color("4fa3ff")},
	{"name": "Tiên khí", "color": Color("b46cff")},
	{"name": "Thần khí", "color": Color("ffc83d")},
	{"name": "Hỗn Độn", "color": Color("ff5a2a")},
]
```

- [ ] **Step 8: Chạy lại test**

Run: `& $GODOT --headless --path godot -s res://tests/sim_test.gd`
Expected: các check mới PASS. Sẽ còn FAIL ở bài Phường Thị/Cây cũ đụng kệ (`Shop.SLOTS`, độ hiếm, Ký Gửi…) — sửa ở Task 3–5. Ghi lại danh sách FAIL hiện có để đối chiếu; không được có FAIL ngoài khối Phường Thị / `test_tree_shop` / "Phường Thị 5 ô".

- [ ] **Step 9: Commit**

```bash
git add godot/data/relics.json godot/data/items.json godot/scripts/relics.gd godot/scripts/shop.gd godot/scripts/data.gd godot/tests/sim_test.gd
git commit -m "feat(phường thị): tách cổ vật sang relics.json + relics.gd, đan có cảnh giới, 5 đan mới"
```

---

### Task 2: Hệ số giá theo đợt và thuế sưu tầm

**Files:**
- Modify: `godot/scripts/game.gd` (thêm `price_k()`, `max_realm()`; `_init` ~dòng 187–234; `finish_wave` ~1804)
- Modify: `godot/scripts/shop.gd` (`price`, `refresh_cost`, `sell_pill`, biến `k`)
- Test: `godot/tests/sim_test.gd` (cuối khối `== Phường Thị`)

- [ ] **Step 1: Viết test hỏng** (thêm cuối khối `== Phường Thị`, trước `print` khối kế tiếp)

```gdscript
	# Giá theo đợt: k = (BASE + PER × đợt) / (BASE + PER)
	var gk1 = Game.new(300)
	check(is_equal_approx(gk1.price_k(), 1.0), "k đợt 1 = 1")
	gk1.wave = 12
	check(is_equal_approx(gk1.price_k(), float(Game.WAVE_REWARD_BASE + Game.WAVE_REWARD_PER * 12) / float(Game.WAVE_REWARD_BASE + Game.WAVE_REWARD_PER)), "k đợt 12 theo công thức thưởng")
	var spk = Shop.new(300)
	spk.slots = [{"id": "hoi_linh_dan", "sect": "", "el": "", "sold": false, "free": false}]
	spk.k = 3.0
	check(spk.price(0) == 9, "Giá đan × k (3 × 3 = 9)")
	spk.refreshes = 0
	check(spk.refresh_cost() == 9, "Giá làm mới × k (3 × 3)")
	spk.merch = [{"id": "huyen_thiet_lenh", "sect": "", "el": "", "sold": false, "free": false}]
	check(spk.price(0, "merch") == 30, "Cổ vật 10 × k 3, chưa có cổ vật nào: 30")
	spk.relics.add("kiem_y_phu")
	spk.relics.add("loi_an")
	check(spk.price(0, "merch") == roundi(10 * 3.0 * (1.0 + Shop.RELIC_TAX * 2)), "Thuế sưu tầm: +RELIC_TAX mỗi cổ vật đang có")
	check(spk.price(0) == 9, "Đan không chịu thuế sưu tầm")
	var old_tax: float = Shop.RELIC_TAX
	Shop.RELIC_TAX = 0.0
	check(spk.price(0, "merch") == 30, "RELIC_TAX = 0: tắt thuế")
	Shop.RELIC_TAX = old_tax
	var gsell = Game.new(301, {"sell_pill": true})
	gsell.shop.k = 3.0
	gsell.shop.bag = [{"id": "tay_tuy_dan"}]
	var st_sell: int = gsell.stones
	check(gsell.shop.sell_pill(gsell, 0) and gsell.stones == st_sell + 15 / 2, "Bán đan: nửa giá hiện tại (5 × 3 = 15 → 7)")
	var gkw = Game.new(302)
	gkw.wave = 4
	gkw.finish_wave("win")
	check(is_equal_approx(gkw.shop.k, gkw.price_k()), "finish_wave đặt shop.k theo đợt mới")
```

- [ ] **Step 2: Chạy, xác nhận hỏng**

Run: `& $GODOT --headless --path godot -s res://tests/sim_test.gd`
Expected: lỗi `Invalid call ... price_k` hoặc FAIL các check "k đợt", "Giá đan × k".

- [ ] **Step 3: Thêm vào `game.gd`** (đặt ngay trên `func wave_reward()`)

```gdscript
## Hệ số giá Phường Thị theo đợt (spec Phường Thị v2 §4): trượt theo thưởng gốc, không nhân yêu triều.
func price_k() -> float:
	return float(WAVE_REWARD_BASE + WAVE_REWARD_PER * wave) / float(WAVE_REWARD_BASE + WAVE_REWARD_PER)


## Cảnh giới cao nhất trong đội (0 Luyện Khí .. 2 Kết Đan) — Quầy Đan chỉ bày đan có realm ≤ giá trị này.
func max_realm() -> int:
	var r := 0
	for u in units:
		r = maxi(r, int(u.realm))
	return r
```

Trong `_init`, ngay trước dòng `shop.restock()` cuối khối (~dòng 234):

```gdscript
	shop.k = price_k()
	shop.max_realm = max_realm()
```

Trong `finish_wave`, thay hai dòng

```gdscript
	shop.wave = wave # hàng mới phục vụ đợt tới (hoặc đợt đánh lại)
	shop.boss_bonus = res == "win" and bool(mods.get("boss_free_rare", false)) and VK.boss_waves().has(wave - 1)
```

bằng

```gdscript
	shop.wave = wave # hàng mới phục vụ đợt tới (hoặc đợt đánh lại)
	shop.k = price_k()
	shop.max_realm = max_realm()
	if res == "win" and bool(mods.get("boss_free_rare", false)) and VK.boss_waves().has(wave - 1):
		shop.boss_bonus = true # Vạn Bảo Lâu: giữ tới lần thương nhân kế tiếp (Shop._roll_merch dùng rồi xoá)
```

- [ ] **Step 4: Sửa `shop.gd`**

Thêm hằng/biến (sau `const REFRESH_STEP := 2`):

```gdscript
## Thuế sưu tầm: giá cổ vật × (1 + RELIC_TAX × số cổ vật đang có). 0 = tắt.
static var RELIC_TAX := 0.15
```

Thêm biến (sau `var need_pills: Array = []`):

```gdscript
## Hệ số giá theo đợt (Game.price_k), Game đặt trước restock.
var k := 1.0
## Cảnh giới cao nhất trong đội (Game.max_realm), Game đặt trước restock; refresh tự đọc.
var max_realm := 0
## Kệ Thương Nhân Thần Bí: {"id", "sect", "el", "sold", "free"}; rỗng khi đợt này thương nhân không đến.
var merch: Array = []
```

Thêm hàm chọn kệ và thay `price`:

```gdscript
func shelf(name: String) -> Array:
	return merch if name == "merch" else slots


## Giá ô idx của kệ: gốc × k (cổ vật × thuế sưu tầm) → Thiên Cơ Thương Đạo → Khách Quen → miss_discount; sàn 1, quà = 0.
func price(idx: int, sh := "counter") -> int:
	var s: Dictionary = shelf(sh)[idx]
	if s.get("free", false):
		return 0
	var it := item(s.id)
	var raw := float(it.price) * k
	if it.kind == "co_vat":
		raw *= 1.0 + RELIC_TAX * relics.owned.size()
	var p := maxi(1, roundi(raw))
	if mods.get("way", "") == "trade":
		p = maxi(1, roundi(p * 0.7))
	var disc := roundi(float(mods.get("first_buy_discount", 0)) * k)
	if disc > 0 and bought_this_wave == 0:
		p = maxi(1, p - disc)
	if miss_discount > 0:
		p = maxi(1, p - roundi(miss_discount * k))
	return p
```

Thay `refresh_cost`:

```gdscript
func refresh_cost() -> int:
	if refreshes == 0 and mods.get("first_refresh_free", false):
		return 0
	var base := maxi(1, REFRESH_BASE + int(mods.get("refresh_base_add", 0))) + REFRESH_STEP * refreshes
	return maxi(1, roundi(base * k))
```

Trong `sell_pill`, thay hai chỗ `int(it.price) / 2` bằng biến:

```gdscript
	var gain := roundi(float(it.price) * k) / 2
	g.stones += gain
	bag.remove_at(bag_idx)
	g.add_log("Bán %s: +%d linh thạch." % [it.name, gain])
	return true
```

- [ ] **Step 5: Chạy test**

Run: `& $GODOT --headless --path godot -s res://tests/sim_test.gd`
Expected: các check Task 2 PASS. Check "Khách Quen: món đầu −2" và "Thương Đạo" vẫn PASS (đợt 1, k = 1).

- [ ] **Step 6: Commit**

```bash
git add godot/scripts/game.gd godot/scripts/shop.gd godot/tests/sim_test.gd
git commit -m "feat(phường thị): giá theo đợt (price_k) và thuế sưu tầm cổ vật"
```

---

### Task 3: Quầy Đan — 3 ô, đan theo cảnh giới

**Files:**
- Modify: `godot/scripts/shop.gd` (`SLOTS` → `COUNTER_SLOTS`, `_eligible` → `_counter_pool`, `_roll` → `_roll_counter`, `restock`, `refresh`, `_carry_on_refresh` bỏ, `use_pill` chặn tu vi)
- Test: `godot/tests/sim_test.gd`

- [ ] **Step 1: Viết test hỏng**

Trong khối `== Phường Thị`, thay

```gdscript
	check(shp_a.slots.size() == Shop.SLOTS and JSON.stringify(shp_a.slots) == JSON.stringify(shp_b.slots), "Cùng seed cùng hàng, đủ 5 ô")
	check(shp_a.slots.all(func(x): return Shop.item(x.id).kind != "de_tu" or (x.sect != "" and x.el != "")), "Hàng đệ tử có sẵn môn và linh căn")
```

bằng

```gdscript
	check(shp_a.slots.size() == Shop.COUNTER_SLOTS and JSON.stringify(shp_a.slots) == JSON.stringify(shp_b.slots), "Cùng seed cùng hàng, Quầy Đan đủ 3 ô")
	check(shp_a.slots.all(func(x): var it: Dictionary = Shop.item(x.id); return it.kind == "dan" or (it.kind == "bua" and it.duration.type != "forever")), "Quầy Đan chỉ có đan và bùa có thời hạn")
	var only_low := true
	var saw_high := false
	var sre = Shop.new(303)
	for i in 80:
		sre.max_realm = 0
		sre.restock()
		if sre.slots.any(func(x): return Shop.item(x.id).kind == "dan" and int(Shop.item(x.id).realm) > 0):
			only_low = false
		sre.max_realm = 1
		sre.restock()
		if sre.slots.any(func(x): return Shop.item(x.id).kind == "dan" and int(Shop.item(x.id).realm) == 1):
			saw_high = true
	check(only_low, "Đội toàn Luyện Khí: không thấy đan bậc Trúc Cơ trở lên")
	check(saw_high, "Có người Trúc Cơ: đan bậc 1 vào bể rút")
	var sne = Shop.new(304)
	sne.max_realm = 0
	sne.need_pills = ["ket_dan_dan"]
	sne.restock()
	check(sne.slots.any(func(x): return x.id == "ket_dan_dan"), "Đan đột phá đang cần vẫn bày dù vượt cảnh giới")
	var gdc = Game.new(305)
	gdc.units.clear()
	var udc = gdc.make_unit("kiem")
	udc.pts = Game.TRUC_CO_PTS - 1
	gdc.units.append(udc)
	gdc.shop.bag = [{"id": "cuu_chuyen_dan"}]
	check(gdc.shop.use_pill(gdc, 0, udc.id) and int(udc.pts) == Game.unit_threshold(udc), "Đan cộng tu vi không vượt mốc Viên Mãn")
```

Trong bài `test_tree_shop()`, thay

```gdscript
	check(sh.slots.size() == Shop.SLOTS + 1, "Đại Thị: 6 ô hàng")
```

bằng

```gdscript
	check(sh.slots.size() == Shop.COUNTER_SLOTS + 1, "Đại Thị: Quầy Đan thêm 1 ô")
```

Ở bài đan đột phá (~dòng 2490), thay

```gdscript
	check(gs.shop.slots.size() == 5 and gs.shop.slots.any(func(x): return x.id == "truc_co_dan"), "Phường Thị 5 ô, luôn có Trúc Cơ Đan khi có người Viên Mãn")
```

bằng

```gdscript
	check(gs.shop.slots.size() == Shop.COUNTER_SLOTS and gs.shop.slots.any(func(x): return x.id == "truc_co_dan"), "Quầy Đan luôn có Trúc Cơ Đan khi có người Viên Mãn")
```

(Nếu biến `Shop` chưa khai trong hàm đó, thêm `var Shop = preload("res://scripts/shop.gd")` ở đầu hàm.)

- [ ] **Step 2: Chạy, xác nhận hỏng**

Run: `& $GODOT --headless --path godot -s res://tests/sim_test.gd`
Expected: lỗi `COUNTER_SLOTS` không tồn tại.

- [ ] **Step 3: Sửa `shop.gd`**

Thay `const SLOTS := 5` bằng:

```gdscript
const COUNTER_SLOTS := 3
```

Xoá `const RARITY_WEIGHT` và hàm `rarity_weight` (thay ở Task 4).

Thay `slot_count()`:

```gdscript
func slot_count() -> int:
	return COUNTER_SLOTS + int(mods.get("slots_add", 0))
```

Thay `_eligible()` bằng:

```gdscript
## Hàng Quầy Đan: đan có realm ≤ max_realm, bùa có thời hạn chưa hiệu lực (bùa gán môn: còn môn chưa có).
func _counter_pool() -> Array:
	var out := []
	for id in items():
		var it: Dictionary = items()[id]
		if it.kind == "dan":
			if int(it.get("realm", 0)) <= max_realm:
				out.append(id)
		elif it.kind == "bua":
			if it.get("sect_pick", false):
				if not _free_sects(id).is_empty():
					out.append(id)
			elif not has_active(id):
				out.append(id)
	return out
```

Thay `restock()`, `_carry_on_refresh()`, `_roll()` bằng:

```gdscript
## Hàng mới cho đợt mới: rút lại Quầy Đan, giá làm mới về gốc; Thương Nhân rút ở _roll_merch (Task 4).
func restock() -> void:
	refreshes = 0
	bought_this_wave = 0
	_roll_counter()


## Rút đều slot_count() ô từ _counter_pool (không trùng), rồi đảm bảo đan đột phá đang cần.
func _roll_counter() -> void:
	slots = []
	var pool := _counter_pool()
	for i in slot_count():
		if pool.is_empty():
			break
		var pick: String = pool[rng.randi_range(0, pool.size() - 1)]
		pool.erase(pick)
		var s := {"id": pick, "sect": "", "el": "", "sold": false, "free": false}
		if item(pick).get("sect_pick", false):
			var fs := _free_sects(pick)
			s.sect = fs[rng.randi_range(0, fs.size() - 1)]
		slots.append(s)
	_ensure_pills()
```

Trong `_ensure_pills`, bỏ điều kiện về ô ghim/quà (Quầy không còn ghim/quà):

```gdscript
func _ensure_pills() -> void:
	for pid in need_pills:
		if slots.any(func(x): return x.id == pid and not x.sold):
			continue
		for i in range(slots.size() - 1, -1, -1):
			if need_pills.has(slots[i].id):
				continue
			slots[i] = {"id": pid, "sect": "", "el": "", "sold": false, "free": false}
			break
```

Thay `refresh()`:

```gdscript
## Làm mới Quầy Đan (Thương Nhân không làm mới được).
func refresh(g) -> bool:
	var c := refresh_cost()
	if g.phase != "prep" or g.stones < c:
		return false
	g.stones -= c
	refreshes += 1
	need_pills = g.needed_pills()
	max_realm = g.max_realm()
	_roll_counter()
	return true
```

Trong `use_pill`, thay nhánh `"pts_add"`:

```gdscript
				"pts_add":
					g.set_pts(target, mini(int(target.pts) + int(e.value), g.unit_threshold(target)))
```

Trong `buy()`, xoá hai dòng `if held == idx: held = -1` (chuyển sang Task 4).

- [ ] **Step 4: Chạy test**

Run: `& $GODOT --headless --path godot -s res://tests/sim_test.gd`
Expected: check Task 3 PASS. Còn FAIL ở các bài Ký Gửi / Tuyển Tú / Vạn Bảo Lâu / Bảo Các / "Bùa vĩnh viễn đã có không bày bán lại" / "Hàng đệ tử…" — sửa ở Task 4.

- [ ] **Step 5: Commit**

```bash
git add godot/scripts/shop.gd godot/tests/sim_test.gd
git commit -m "feat(phường thị): Quầy Đan 3 ô, đan theo cảnh giới, đan tu vi không vượt Viên Mãn"
```

---

### Task 4: Thương Nhân Thần Bí

**Files:**
- Modify: `godot/scripts/shop.gd` (hằng thương nhân, `_roll_merch`, `restock`, `can_buy`/`buy` theo kệ, `toggle_hold`, `merchant_tier_w`)
- Test: `godot/tests/sim_test.gd` (khối `== Phường Thị` và `test_tree_shop`)

Bố cục kệ thương nhân: `MERCHANT_SLOTS - 1` ô cổ vật + **ô cuối là món đệ tử** (`de_tu_luyen_khi` / `de_tu_tu_vi_3`, trọng số 3 : 1 theo `rarity`). Sửa spec §3.2 cho khớp ở Task 9.

- [ ] **Step 1: Viết test hỏng**

Trong khối `== Phường Thị`, thay đoạn từ `var sx = Shop.new(9)` tới `check(never, "Bùa vĩnh viễn đã có không bày bán lại")` bằng:

```gdscript
	# Thương nhân: chỉ ở đợt chia hết MERCHANT_EVERY
	var smw = Shop.new(9)
	smw.wave = 2
	smw.restock()
	check(smw.merch.is_empty(), "Đợt 2: thương nhân không đến")
	smw.wave = Shop.MERCHANT_EVERY
	smw.restock()
	check(smw.merch.size() == Shop.MERCHANT_SLOTS, "Đợt 3: thương nhân đến, đủ ô")
	var mrel: Array = smw.merch.slice(0, Shop.MERCHANT_SLOTS - 1)
	check(mrel.all(func(x): return Shop.item(x.id).kind == "co_vat") and Shop.item(smw.merch[-1].id).kind == "de_tu", "Kệ thương nhân: cổ vật + ô cuối là đệ tử")
	check(smw.merch[-1].sect != "" and smw.merch[-1].el != "", "Đệ tử thương nhân có sẵn môn và linh căn")
	var keep_merch := JSON.stringify(smw.merch)
	smw.restock()
	check(JSON.stringify(smw.merch) == keep_merch, "Đánh lại cùng đợt: kệ thương nhân giữ nguyên")
	var sx = Shop.new(9)
	sx.grant("kiem_y_phu")
	var never := true
	for i in 40:
		sx.wave = Shop.MERCHANT_EVERY * (1 + i % 3)
		sx.merch_wave = -1
		sx.restock()
		if sx.merch.any(func(x): return x.id == "kiem_y_phu"):
			never = false
	check(never, "Cổ vật đã có không lên kệ thương nhân")
	var gmb = Game.new(306)
	gmb.wave = Shop.MERCHANT_EVERY
	gmb.shop.wave = gmb.wave
	gmb.shop.restock()
	gmb.stones = 999
	var rid: String = gmb.shop.merch[0].id
	check(gmb.shop.buy(gmb, 0, "merch") and gmb.shop.relics.has(rid) and gmb.shop.merch[0].sold, "Mua cổ vật ở thương nhân: vào relics")
	var gref = Game.new(307)
	gref.wave = Shop.MERCHANT_EVERY
	gref.shop.wave = gref.wave
	gref.shop.restock()
	var before_ref := JSON.stringify(gref.shop.merch)
	gref.stones = 999
	gref.shop.refresh(gref)
	check(JSON.stringify(gref.shop.merch) == before_ref, "Làm mới không đổi kệ thương nhân")
	var tw: Array = Shop.new(1).merchant_tier_w(1)
	check(tw[3] == 0 and tw[0] > tw[2], "Lần đến đầu: không có Thần khí, Phàm nhiều hơn Tiên")
```

Trong `test_tree_shop()`, thay toàn bộ đoạn từ `# giữ hàng` tới hết hàm bằng:

```gdscript
	# Ký Gửi: ghim món thương nhân → còn ở lần đến sau
	var gh = Game.new(43, {"shop_hold": true})
	gh.wave = Shop.MERCHANT_EVERY
	gh.shop.wave = gh.wave
	gh.shop.restock()
	var held_id: String = gh.shop.merch[1].id
	check(gh.shop.toggle_hold(1), "Ký Gửi: ghim được ô thương nhân")
	gh.wave = Shop.MERCHANT_EVERY + 1
	gh.shop.wave = gh.wave
	gh.shop.restock()
	check(gh.shop.merch.is_empty(), "Đợt không có thương nhân: kệ rỗng")
	gh.wave = Shop.MERCHANT_EVERY * 2
	gh.shop.wave = gh.wave
	gh.shop.restock()
	check(gh.shop.merch[0].id == held_id and gh.shop.held == -1, "Lần đến sau: món ghim ở ô đầu, bỏ ghim")
	var gn = Game.new(43)
	gn.wave = Shop.MERCHANT_EVERY
	gn.shop.wave = gn.wave
	gn.shop.restock()
	check(not gn.shop.toggle_hold(1), "Không có nút: không ghim được")
	# bán đan
	var gp = Game.new(44, {"sell_pill": true})
	gp.shop.bag.append({"id": "tay_tuy_dan"})
	var st0: int = gp.stones
	check(gp.shop.sell_pill(gp, 0) and gp.stones == st0 + int(Shop.item("tay_tuy_dan").price) / 2 and gp.shop.bag.is_empty(), "Đan Thương: bán lấy nửa giá")
	# Tuyển Tú: đệ tử ở thương nhân khắc hành đợt đó
	var gk = Game.new(45, {"shop_unit_khac": true})
	var ok := true
	for i in 10:
		var w: int = Shop.MERCHANT_EVERY * (1 + i % 3)
		gk.shop.wave = w
		gk.shop.merch_wave = -1
		gk.shop.restock()
		var kh: String = VK.counter_of(VK.wave_els(w)[0])
		if gk.shop.merch[-1].el != kh:
			ok = false
	check(ok, "Tuyển Tú: đệ tử thương nhân khắc yêu đợt đó")
	# Vạn Bảo Lâu (tạm, giai đoạn 1): thắng boss → lần thương nhân kế có 1 cổ vật giá 0
	var gv = Game.new(46, {"boss_free_rare": true})
	gv.wave = 10
	gv.finish_wave("win")
	check(gv.shop.boss_bonus or gv.shop.merch.any(func(s): return s.get("free", false)), "Vạn Bảo Lâu: cờ quà giữ tới thương nhân")
	gv.wave = 12
	gv.shop.wave = 12
	gv.shop.restock()
	var gifts: Array = gv.shop.merch.filter(func(s): return s.get("free", false))
	check(gifts.size() == 1 and Shop.item(gifts[0].id).kind == "co_vat" and gv.shop.price(gv.shop.merch.find(gifts[0]), "merch") == 0 and not gv.shop.boss_bonus, "Vạn Bảo Lâu: đúng 1 cổ vật giá 0, dùng xong xoá cờ")
	gv.stones = 99
	gv.shop.buy(gv, gv.shop.merch.find(gifts[0]), "merch")
	check(gv.shop.bought_this_wave == 0, "Mua quà 0 đồng không tính lần mua đầu")
	# Bảo Các: tăng trọng số Tiên/Thần ở thương nhân
	var gr = Game.new(47, {"rarity_add": {"hiem": 1}})
	var w0: Array = Shop.new(47).merchant_tier_w(5)
	var w1: Array = gr.shop.merchant_tier_w(5)
	check(w1[2] == w0[2] * 2 and w1[3] == w0[3] * 2 and w1[0] == w0[0], "Bảo Các: trọng số Tiên/Thần ×2")
```

- [ ] **Step 2: Chạy, xác nhận hỏng**

Run: `& $GODOT --headless --path godot -s res://tests/sim_test.gd`
Expected: lỗi `MERCHANT_SLOTS` / `merchant_tier_w` không tồn tại.

- [ ] **Step 3: Sửa `shop.gd`**

Thêm hằng (sau `COUNTER_SLOTS`):

```gdscript
const MERCHANT_SLOTS := 4
## Thương nhân đến ở đợt chia hết MERCHANT_EVERY (3 → đợt 3, 6, …, 30). 0 = không bao giờ đến.
static var MERCHANT_EVERY := 3
## Trọng số phẩm cổ vật (Phàm, Linh, Tiên, Thần) theo nhóm lần đến: 1–3, 4–6, 7+.
const RELIC_TIER_W := [[60, 35, 5, 0], [35, 40, 20, 5], [20, 35, 30, 15]]
const UNIT_W := {"thuong": 3, "hiem": 1}
```

Thêm biến (sau `var merch`):

```gdscript
## Đợt mà kệ thương nhân hiện tại thuộc về (-1 = chưa rút); đánh lại cùng đợt thì giữ kệ.
var merch_wave := -1
## Món ghim (Ký Gửi) chờ lần thương nhân đến sau; {} = không có.
var merch_keep: Dictionary = {}
```

Sửa comment `var held := -1` thành `# ô thương nhân đang ghim (Ký Gửi), -1 = không`.

Thêm hàm:

```gdscript
static func is_merchant_wave(w: int) -> bool:
	return MERCHANT_EVERY > 0 and w > 0 and w % MERCHANT_EVERY == 0


## Lần đến thứ mấy của thương nhân ở đợt w (1, 2, …).
static func visit_of(w: int) -> int:
	return w / MERCHANT_EVERY if MERCHANT_EVERY > 0 else 0


## Trọng số phẩm 0..3 ở lần đến visit; Bảo Các (rarity_add.hiem) nhân Tiên và Thần.
func merchant_tier_w(visit: int) -> Array:
	var w: Array = RELIC_TIER_W[0 if visit <= 3 else (1 if visit <= 6 else 2)].duplicate()
	var add := int(mods.get("rarity_add", {}).get("hiem", 0))
	w[2] = int(w[2]) * (1 + add)
	w[3] = int(w[3]) * (1 + add)
	return w


func _relic_slot(id: String) -> Dictionary:
	return {"id": id, "sect": "", "el": "", "sold": false, "free": false}


## Rút kệ thương nhân cho đợt wave. Rời đợt có thương nhân: món ghim chưa bán → merch_keep.
func _roll_merch() -> void:
	if merch_wave == wave and is_merchant_wave(wave):
		return
	if held >= 0 and held < merch.size() and not merch[held].sold:
		merch_keep = merch[held].duplicate()
		merch_keep.free = false
	held = -1
	merch = []
	merch_wave = -1
	if not is_merchant_wave(wave):
		return
	merch_wave = wave
	if not merch_keep.is_empty():
		merch.append(merch_keep)
		merch_keep = {}
	var tw := merchant_tier_w(visit_of(wave))
	var taken := merch.map(func(x): return x.id)
	while merch.size() < MERCHANT_SLOTS - 1:
		var by_tier := []
		var total := 0
		for t in 4:
			var ids: Array = Relics.ids_of_tier(t).filter(func(id): return not relics.has(id) and not taken.has(id))
			by_tier.append(ids)
			if not ids.is_empty():
				total += int(tw[t])
		if total <= 0:
			break
		var r := rng.randi_range(0, total - 1)
		var tier := 0
		for t in 4:
			if by_tier[t].is_empty():
				continue
			r -= int(tw[t])
			if r < 0:
				tier = t
				break
		var pick: String = by_tier[tier][rng.randi_range(0, by_tier[tier].size() - 1)]
		taken.append(pick)
		merch.append(_relic_slot(pick))
	merch.append(_unit_slot())
	if boss_bonus:
		var best := -1
		for i in merch.size():
			if item(merch[i].id).kind == "co_vat" and (best < 0 or int(item(merch[i].id).tier) > int(item(merch[best].id).tier)):
				best = i
		if best >= 0:
			merch[best].free = true
			boss_bonus = false


## Ô đệ tử ở cuối kệ thương nhân: chọn món theo UNIT_W, gán môn và linh căn (Tuyển Tú: khắc hành đợt).
func _unit_slot() -> Dictionary:
	var ids: Array = items().keys().filter(func(id): return items()[id].kind == "de_tu")
	var total := 0
	for id in ids:
		total += int(UNIT_W[item(id).rarity])
	var r := rng.randi_range(0, total - 1)
	var pick: String = ids[0]
	for id in ids:
		r -= int(UNIT_W[item(id).rarity])
		if r < 0:
			pick = id
			break
	var fs := _free_sects(pick)
	var s := {"id": pick, "sect": fs[rng.randi_range(0, fs.size() - 1)], "el": VK.ELS[rng.randi_range(0, 4)], "sold": false, "free": false}
	if mods.get("shop_unit_khac", false):
		s.el = VK.counter_of(VK.wave_els(wave)[0])
	return s
```

Thêm `_roll_merch()` vào cuối `restock()`:

```gdscript
func restock() -> void:
	refreshes = 0
	bought_this_wave = 0
	_roll_counter()
	_roll_merch()
```

Thay `can_buy` và `buy`:

```gdscript
func can_buy(g, idx: int, sh := "counter") -> bool:
	var arr := shelf(sh)
	if idx < 0 or idx >= arr.size() or arr[idx].sold or g.phase != "prep":
		return false
	var it := item(arr[idx].id)
	if g.stones < price(idx, sh):
		return false
	return it.kind != "dan" or bag.size() < bag_max()


func buy(g, idx: int, sh := "counter") -> bool:
	if not can_buy(g, idx, sh):
		return false
	var s: Dictionary = shelf(sh)[idx]
	var it := item(s.id)
	var p := price(idx, sh)
	g.stones -= p
	s.sold = true
	if p > 0:
		bought_this_wave += 1
		miss_discount = 0
	if sh == "merch" and held == idx:
		held = -1
	match it.kind:
		"dan":
			bag.append({"id": s.id})
		"de_tu":
			g.recruit(s.sect, int(it.pts), s.el, rng) # rng của cửa hàng: không làm lệch bàn quay
		_:
			grant(s.id, s.sect)
	g.add_log("Mua %s (−%d linh thạch)." % [it.name, p])
	return true
```

Thay `toggle_hold`:

```gdscript
## Ký Gửi: ghim/bỏ ghim ô thương nhân idx (chưa bán) — món còn ở lần thương nhân đến sau. Tối đa 1 ô.
func toggle_hold(idx: int) -> bool:
	if not mods.get("shop_hold", false) or idx < 0 or idx >= merch.size() or merch[idx].sold:
		return false
	held = -1 if held == idx else idx
	return true
```

- [ ] **Step 4: Chạy test**

Run: `& $GODOT --headless --path godot -s res://tests/sim_test.gd`
Expected: mọi check Phường Thị PASS. Check "Mua đệ tử: đúng môn, linh căn…" ở khối cũ đặt tay `sh.slots` có `de_tu_tu_vi_3` → vẫn chạy được vì `buy(…)` mặc định kệ `counter` đọc `slots`; giữ nguyên.

- [ ] **Step 5: Commit**

```bash
git add godot/scripts/shop.gd godot/tests/sim_test.gd
git commit -m "feat(phường thị): Thương Nhân Thần Bí mỗi MERCHANT_EVERY đợt; Ký Gửi, Tuyển Tú, Vạn Bảo Lâu, Bảo Các áp vào thương nhân"
```

---

### Task 5: Game — Trấn Sơn Chi Bảo, Admin

**Files:**
- Modify: `godot/scripts/game.gd:228-233`
- Modify: `godot/scripts/ui/ui_admin.gd:150-167`, `:313-314`, `:340-353`
- Test: `godot/tests/sim_test.gd` (check "Trấn Sơn Chi Bảo")

- [ ] **Step 1: Sửa test**

Thay

```gdscript
	check(gsb.shop.active.size() == 1 and Shop.item(gsb.shop.active[0].id).kind == "co_vat", "Trấn Sơn Chi Bảo: vào ván có 1 cổ vật")
```

bằng

```gdscript
	check(gsb.shop.relics.owned.size() == 1 and Shop.item(gsb.shop.relics.owned[0]).tier == 1, "Trấn Sơn Chi Bảo: vào ván có 1 cổ vật Linh khí")
```

- [ ] **Step 2: Chạy, xác nhận hỏng**

Expected: FAIL "Trấn Sơn Chi Bảo".

- [ ] **Step 3: Sửa `game.gd`** — thay khối `for i in int(mods.get("start_relic", 0)):`

```gdscript
	for i in int(mods.get("start_relic", 0)):
		var pool: Array = Relics.ids_of_tier(1).filter(func(id): return not shop.relics.has(id))
		if not pool.is_empty():
			var r: String = pool[shop.rng.randi_range(0, pool.size() - 1)]
			shop.grant(r)
			add_log("Trấn Sơn Chi Bảo: khởi đầu với %s." % Shop.item(r).name)
```

Thêm preload đầu `game.gd` (cạnh `const Shop = …`):

```gdscript
const Relics = preload("res://scripts/relics.gd")
```

- [ ] **Step 4: Sửa `ui_admin.gd`**

Nhảy đợt (~dòng 313):

```gdscript
	G.shop.wave = w
	G.shop.k = G.price_k()
	G.shop.max_realm = G.max_realm()
	G.shop.merch_wave = -1
	G.shop.restock()
```

Danh sách cấp món (~dòng 158): giữ vòng `for id in Shop.items()` (đã gồm cổ vật). Đổi nhãn để thấy phẩm:

```gdscript
		var kind_lbl: String = VK.RELIC_TIER[int(it.tier)].name if it.kind == "co_vat" else it.kind
		adm_item.add_item("%s (%s)" % [it.name, kind_lbl])
```

(`_adm_grant_item` giữ nguyên: `G.shop.grant(id, sect)` đã đưa cổ vật vào `relics`.)

- [ ] **Step 5: Chạy test + check-only**

```powershell
& $GODOT --headless --path godot -s res://tests/sim_test.gd
& $GODOT --headless --path godot --check-only -s res://scripts/ui/ui_admin.gd
```

Expected: PASS hết; check-only không lỗi.

- [ ] **Step 6: Commit**

```bash
git add godot/scripts/game.gd godot/scripts/ui/ui_admin.gd godot/tests/sim_test.gd
git commit -m "feat(phường thị): Trấn Sơn Chi Bảo tặng cổ vật Linh khí; Admin cấp cổ vật, nhảy đợt đặt giá"
```

---

### Task 6: Bot — mua ở thương nhân, để dành tiền

**Files:**
- Modify: `godot/tests/bot.gd` (`play`, `recruit_turn`, thêm `merchant_turn`, `_reserve`)
- Test: `godot/tests/sim_test.gd` (thêm vào khối `== Phường Thị`)

- [ ] **Step 1: Viết test hỏng**

```gdscript
	# Bot: có mua cổ vật ở thương nhân trong một ván
	var Bot = load("res://tests/bot.gd")
	var bought_any := false
	for s in [11, 12, 13]:
		var gb = Bot.play(s, {})
		if gb.shop.relics.owned.size() > 0:
			bought_any = true
	check(bought_any, "Bot mua được cổ vật ở thương nhân")
	var gres = Game.new(308)
	gres.wave = Shop.MERCHANT_EVERY - 1
	check(Bot._reserve(gres) > 0, "Bot để dành tiền khi đợt kế có thương nhân")
	gres.wave = Shop.MERCHANT_EVERY
	check(Bot._reserve(gres) == 0, "Không để dành khi đợt kế không có thương nhân")
```

(Nếu `Bot` đã được khai ở đầu file test, dùng biến có sẵn thay vì `load`.)

- [ ] **Step 2: Chạy, xác nhận hỏng**

Expected: FAIL "Bot mua được cổ vật…" hoặc lỗi `_reserve`.

- [ ] **Step 3: Sửa `bot.gd`**

Thêm hàm:

```gdscript
## Tiền giữ lại khi chiêu mộ nếu đợt kế có thương nhân: giá cổ vật Phàm rẻ nhất × k(đợt kế) × thuế hiện tại.
static func _reserve(G) -> int:
	var nw: int = G.wave + 1
	if not Shop.is_merchant_wave(nw):
		return 0
	var cheapest := 1 << 30
	for id in Relics.ids_of_tier(0):
		if not G.shop.relics.has(id):
			cheapest = mini(cheapest, int(Shop.item(id).price))
	if cheapest == 1 << 30:
		return 0
	var k_next := float(Game.WAVE_REWARD_BASE + Game.WAVE_REWARD_PER * nw) / float(Game.WAVE_REWARD_BASE + Game.WAVE_REWARD_PER)
	return roundi(cheapest * k_next * (1.0 + Shop.RELIC_TAX * G.shop.relics.owned.size()))


## Thương nhân: mua cổ vật phẩm cao nhất mua được (cùng phẩm thì rẻ hơn trước), rồi đệ tử nếu đội < giới hạn.
static func merchant_turn(G) -> void:
	var sh = G.shop
	var bought := true
	while bought:
		bought = false
		var order := []
		for i in sh.merch.size():
			if not sh.merch[i].sold:
				order.append(i)
		order.sort_custom(func(a, b):
			var ia: Dictionary = Shop.item(sh.merch[a].id)
			var ib: Dictionary = Shop.item(sh.merch[b].id)
			var ta := int(ia.get("tier", -1))
			var tb := int(ib.get("tier", -1))
			return ta > tb if ta != tb else sh.price(a, "merch") < sh.price(b, "merch"))
		for i in order:
			var it: Dictionary = Shop.item(sh.merch[i].id)
			if it.kind == "de_tu" and G.units.size() >= G.unit_cap():
				continue
			if it.kind == "co_vat":
				var sect_need := ""
				for e in it.effects:
					if e.has("sect"):
						sect_need = e.sect
				if sect_need != "" and not G.units.any(func(u): return u.sect == sect_need):
					continue
			if sh.buy(G, i, "merch"):
				bought = true
				break
```

Thêm preload đầu file (cạnh các `const … = preload`):

```gdscript
const Relics = preload("res://scripts/relics.gd")
```

Trong `play()`, ngay sau `shop_turn(G)`:

```gdscript
			merchant_turn(G)
```

Trong `recruit_turn`, thay điều kiện vòng lặp đầu:

```gdscript
	var keep := _reserve(G)
	while G.stones >= G.spin_cost() and G.stones - G.spin_cost() >= keep and G.stones > 0:
```

- [ ] **Step 4: Chạy test**

Run: `& $GODOT --headless --path godot -s res://tests/sim_test.gd`
Expected: PASS hết (gồm các bài bot có sẵn).

- [ ] **Step 5: Commit**

```bash
git add godot/tests/bot.gd godot/tests/sim_test.gd
git commit -m "feat(bot): mua cổ vật ở thương nhân, để dành tiền trước đợt thương nhân"
```

---

### Task 7: UI — tab Phường Thị hai khối

**Files:**
- Modify: `godot/scripts/ui/ui_play.gd` (`_render_shop` ~1838, `_buy_shop_item` ~693, gợi ý kệ ở danh sách đệ tử ~1168, `p_relics` ~1771)
- Modify: `godot/scripts/ui/ui_base.gd` (biến `shop_merch_list` ở mục biến trạng thái)

- [ ] **Step 1: Tách dựng lá hàng thành hàm theo kệ**

Trong `_render_shop()`, chuyển thân vòng `for i in sh.slots.size():` thành hàm mới (giữ nguyên nội dung, đổi `sh.slots` → `arr`, `sh.price(i)` → `sh.price(i, shelf_name)`, `sh.can_buy(G, i)` → `sh.can_buy(G, i, shelf_name)`, nút mua gọi `_buy_shop_item.bind(idx, shelf_name)`; nút Ghim chỉ hiện khi `shelf_name == "merch"`):

```gdscript
func _shop_card(parent: Control, shelf_name: String, i: int, needed: Dictionary) -> void:
	var sh = G.shop
	var arr: Array = sh.shelf(shelf_name)
	var s: Dictionary = arr[i]
	var it: Dictionary = Shop.item(s.id)
	# … (nguyên thân vòng cũ: card, tên, ảnh, mô tả, chân thẻ, nút mua; thay các tham chiếu như trên)
	# viền theo phẩm cổ vật (tạm, giai đoạn 3 thay bằng shader relic_frame)
	if it.kind == "co_vat":
		card.add_theme_stylebox_override("panel", box(C_PAPER, VK.RELIC_TIER[int(it.tier)].color, 2, 10, 9))
		tl.text = VK.RELIC_TIER[int(it.tier)].name
	parent.add_child(card)
```

(Dòng `shop_list.add_child(card)` cũ đổi thành `parent.add_child(card)`; nút Ghim bọc trong `if shelf_name == "merch" and G.mods.get("shop_hold", false) and not s.sold:`, tooltip "Ký Gửi: giữ món này tới lần thương nhân đến sau".)

- [ ] **Step 2: Dựng hai khối**

Đổi `shop_list` ở `_build_play` (~dòng 583) thành `VBoxContainer` chứa hai hàng:

```gdscript
	shop_list = VBoxContainer.new()
	shop_list.add_theme_constant_override("separation", 6)
	shop_list.size_flags_vertical = SIZE_EXPAND_FILL
	tbody.add_child(shop_list)
	tab_panes["shop"] = shop_list
```

Cuối `_render_shop()` (thay vòng cũ):

```gdscript
	var counter_row := HBoxContainer.new()
	counter_row.add_theme_constant_override("separation", 8)
	counter_row.size_flags_vertical = SIZE_EXPAND_FILL
	shop_list.add_child(counter_row)
	for i in sh.slots.size():
		_shop_card(counter_row, "counter", i, needed)
	var mh := label("", 13, Color("ffdb82"))
	shop_list.add_child(mh)
	if sh.merch.is_empty():
		var nw: int = G.wave
		while not Shop.is_merchant_wave(nw) and nw <= Game.WAVE_COUNT:
			nw += 1
		mh.text = "Thương Nhân Thần Bí trở lại ở đợt %d" % nw if nw <= Game.WAVE_COUNT else "Thương Nhân Thần Bí không trở lại nữa"
	else:
		mh.text = "Thương Nhân Thần Bí · rời đi sau đợt này"
		var merch_row := HBoxContainer.new()
		merch_row.add_theme_constant_override("separation", 8)
		merch_row.size_flags_vertical = SIZE_EXPAND_FILL
		shop_list.add_child(merch_row)
		for i in sh.merch.size():
			_shop_card(merch_row, "merch", i, needed)
```

- [ ] **Step 3: Sửa `_buy_shop_item`**

```gdscript
func _buy_shop_item(index: int, shelf_name := "counter") -> void:
	if rolling or not G.shop.buy(G, index, shelf_name):
		return
	var breakthrough := shelf_name == "counter" and Game.BREAK_PILL.has(G.shop.slots[index].id)
	if breakthrough:
		dock_tab = "bag"
	render_play()
	if breakthrough:
		_reveal_bag_card(G.shop.bag.size() - 1)
```

- [ ] **Step 4: Gợi ý kệ ở danh sách đệ tử trống (~dòng 1168)**

Thay `for slot in G.shop.slots:` bằng `for slot in G.shop.slots + G.shop.merch:`; điều kiện cỡ `G.shop.slots.size() > 5` đổi thành `(G.shop.slots.size() + G.shop.merch.size()) > 5`.

- [ ] **Step 5: Dòng "đang hiệu lực" gồm cổ vật (~dòng 1771)**

```gdscript
	var act_labels: Array = G.shop.relics.owned.map(func(id): return Shop.item(id).name) + G.shop.active.map(func(a): return _active_label(a))
	p_relics.text = " · ".join(act_labels)
	p_relics.tooltip_text = "Cổ vật và phù đang hiệu lực:\n" + "\n".join(act_labels)
	p_relics.visible = p_relics.text != ""
```

(Giai đoạn 3 thay dòng này bằng thanh cổ vật góc trên trái.)

- [ ] **Step 6: Check-only + ui_test + chạy thử**

```powershell
& $GODOT --headless --path godot --check-only -s res://scripts/ui/ui_play.gd
& $GODOT --headless --path godot -s res://tests/ui_test.gd
& $GODOT --path godot --screen 1 --audio-driver Dummy
```

Mở ván, F1 → nhảy đợt 3, mở tab Phường Thị: thấy Quầy Đan 3 ô + Thương Nhân 4 ô (3 cổ vật viền màu phẩm + 1 đệ tử); mua một cổ vật → tên hiện ở dòng hiệu lực; giá cổ vật còn lại tăng. Nhảy đợt 4: khối thương nhân ghi "trở lại ở đợt 6".

- [ ] **Step 7: Commit**

```bash
git add godot/scripts/ui/ui_play.gd godot/scripts/ui/ui_base.gd
git commit -m "feat(ui): tab Phường Thị gồm Quầy Đan và Thương Nhân Thần Bí"
```

---

### Task 8: Wiki đọc cổ vật

**Files:**
- Modify: `godot/tools/wiki_data.gd:150-170`
- Test: `godot/tests/wiki_test.gd`

- [ ] **Step 1: Viết test hỏng** — thêm vào `wiki_test.gd` cạnh check "có vật phẩm":

```gdscript
	check(d.items.any(func(i): return i.id == "huyen_thiet_lenh" and i.rarity == "Linh khí"), "cổ vật có trong wiki, phẩm theo tier")
```

- [ ] **Step 2: Chạy, xác nhận hỏng**

Run: `& $GODOT --headless --path godot -s res://tests/wiki_test.gd`
Expected: FAIL "cổ vật có trong wiki".

- [ ] **Step 3: Sửa `wiki_data.gd` `items()`**

Đổi dòng đọc file thành gộp hai nguồn, và tên phẩm:

```gdscript
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
	var rj = JSON.parse_string(FileAccess.get_file_as_string("res://data/relics.json"))
	var out := []
	for it in j.items + rj.relics:
```

và trong `out.append(...)` đổi `"rarity"`:

```gdscript
			"rarity": VK.RELIC_TIER[int(it.tier)].name if it.kind == "co_vat" else RARITY_NAME.get(it.rarity, it.rarity),
```

(Nếu `wiki_data.gd` chưa có `VK`, thêm `const VK = preload("res://scripts/data.gd")`.)

- [ ] **Step 4: Chạy test + xuất wiki**

```powershell
& $GODOT --headless --path godot -s res://tests/wiki_test.gd
& $GODOT --headless --path godot -s res://tools/export_wiki.gd
```

Expected: PASS; `wiki/data/*.json` có cổ vật.

- [ ] **Step 5: Commit**

```bash
git add godot/tools/wiki_data.gd godot/tests/wiki_test.gd wiki/data wiki/public/img
git commit -m "feat(wiki): liệt kê cổ vật theo phẩm"
```

---

### Task 9: Tài liệu và chạy toàn bộ test nhanh

**Files:**
- Modify: `CLAUDE.md` (gạch `scripts/shop.gd` trong mục Kiến trúc; núm `static var`)
- Modify: `docs/balance.md` (lịch sử: Phường Thị v2 giai đoạn 1, cần đo lại)
- Modify: `docs/superpowers/specs/2026-12-21-phuong-thi-thuong-nhan-design.md` (§3.2: ô cuối là đệ tử)

- [ ] **Step 1: `CLAUDE.md`** — thay gạch `scripts/shop.gd + data/items.json` bằng:

```markdown
- `scripts/shop.gd` + `data/items.json` + `scripts/relics.gd` / `data/relics.json` — Phường Thị v2 (spec `docs/superpowers/specs/2026-12-21-phuong-thi-thuong-nhan-design.md`): **Quầy Đan** `slots` mỗi pha chuẩn bị (3 ô, cây Đại Thị +1; đan có `realm`, chỉ bày đan `realm ≤ Game.max_realm()`; `need_pills` luôn bày; bùa có thời hạn) và **Thương Nhân Thần Bí** `merch` ở đợt chia hết `Shop.MERCHANT_EVERY` (3 ô cổ vật theo `RELIC_TIER_W` + ô đệ tử, không làm mới, Ký Gửi giữ tới lần đến sau); giá = gốc × `Game.price_k()` (cổ vật × thuế sưu tầm `Shop.RELIC_TAX` mỗi món đang có); cổ vật (`kind "co_vat"`, `tier` 0–4, `VK.RELIC_TIER`) ở `shop.relics`, `Shop.item(id)` tra cả hai file; `eff(stat, sect)` gộp bùa/đan đang hiệu lực + cổ vật, là nguồn duy nhất hiệu ứng món.
```

Thêm vào danh sách núm `static var`: `Shop.MERCHANT_EVERY`, `Shop.RELIC_TAX`.

- [ ] **Step 2: `docs/balance.md`** — thêm mục lịch sử 2026-12-21: "Phường Thị v2 giai đoạn 1: giá × k theo đợt, thuế sưu tầm 0,15, thương nhân mỗi 3 đợt, Quầy Đan 3 ô. Chưa đo — cần chạy lại `balance.gd`."

- [ ] **Step 3: Spec §3.2** — sửa gạch "4 ô" thành: "4 ô: 3 ô cổ vật + ô cuối là món đệ tử (`de_tu_luyen_khi` / `de_tu_tu_vi_3`, trọng số 3 : 1)."

- [ ] **Step 4: Chạy mọi bộ test nhanh liên quan**

```powershell
& $GODOT --headless --path godot -s res://tests/sim_test.gd
& $GODOT --headless --path godot -s res://tests/passive_test.gd
& $GODOT --headless --path godot -s res://tests/active_test.gd
& $GODOT --headless --path godot -s res://tests/ui_test.gd
& $GODOT --headless --path godot -s res://tests/wiki_test.gd
```

Expected: mỗi bộ in dòng tổng kết không có FAIL, exit 0. `passive_test`/`active_test` có thể dùng `Bot.play` — nếu FAIL do bot đổi kinh tế, ghi lại và báo người dùng, không tự chỉnh núm.

- [ ] **Step 5: Commit**

```bash
git add CLAUDE.md docs/balance.md docs/superpowers/specs/2026-12-21-phuong-thi-thuong-nhan-design.md
git commit -m "docs: Phường Thị v2 giai đoạn 1"
```

- [ ] **Step 6: Hỏi người dùng có đo `balance.gd` không** (kinh tế đổi lớn; ước tính lâu, ưu tiên N nhỏ).
