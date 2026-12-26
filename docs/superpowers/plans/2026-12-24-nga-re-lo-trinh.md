# Ngã rẽ lộ trình (đợt 1–10) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Trước đợt 3 và đợt 6, người chơi chọn 1 trong 2 đường, biết trước yêu và phần thưởng.

**Architecture:** Mỗi ván giữ danh sách đợt riêng (`Game.waves`), chọn đường thì thay các đợt của chặng; `VK.WAVES` không đổi. Dữ liệu đường ở JSON, đọc qua `scripts/routes.gd` (hàm thuần). Chờ chọn là một pha mới `route_pick`, đứng sau `relic_pick` và trước `prep`.

**Tech Stack:** Godot 4.7 / GDScript, JSON, gettext `.po`.

**Spec:** `docs/superpowers/specs/2026-12-24-nga-re-lo-trinh-design.md`

---

## Điều kiện bắt đầu

- [ ] Kế hoạch `2026-12-24-bo-ngu-hanh.md` đã xong **và đã commit**. Kiểm tra: `git status --short godot/scripts godot/data godot/tests` rỗng; `VK.WAVES` có dạng `["lang", 3]`; `no_el_test` qua.
- [ ] `sim_test`, `ui_test`, `stage_test`, `dock_test`, `resume_test`, `locale_test`, `wiki_test` đang `FAILS: 0`. Ghi lại bài trượt sẵn, nếu có.
- [ ] Tạo nhánh `feat/nga-re-lo-trinh` từ nhánh đã có phần bỏ ngũ hành.

Chưa đủ thì dừng: hai kế hoạch cùng sửa `game.gd`, `battle.gd`, `shop.gd`, `play_ui.gd`, `ui_dock.gd`, `ui_pick.gd`, `run_save.gd`.

## Quy ước

- Lệnh test: `godot --headless --path godot -s res://tests/<tên>.gd`, timeout 3 phút. Godot không có trong PATH: dùng bản `_console.exe`.
- Lần đầu thêm file mới, chạy `godot --headless --path godot --import` một lần, commit cả file `.uid`.
- Tìm chỗ sửa theo **tên hàm**: số dòng đã trôi do phần bỏ ngũ hành.
- Không chạy `balance.gd` khi người dùng chưa đồng ý.
- Test riêng nằm ở hai file mới thay vì nhét vào `sim_test` và `stage_test` như đặc tả ghi: hai file đó đã rất dài, và `sim_test` cần tắt ngã rẽ để giữ các bài cũ.

## Bản đồ file

| File | Việc |
|---|---|
| `godot/data/routes.json` | Mới: 2 chặng, 4 đường |
| `godot/scripts/routes.gd` | Mới: đọc và tra đường, hàm thuần |
| `godot/scripts/game.gd` | `waves`, pha `route_pick`, chọn đường, trả thưởng |
| `godot/scripts/shop.gd` | Rút cổ vật thưởng theo bậc |
| `godot/scripts/battle.gd` | Hàng đợi yêu đọc `g.waves` |
| `godot/scripts/run_save.gd` | `VERSION` + 1, kiểm id đường |
| `godot/scripts/play_ui.gd` | `wave_groups` theo ván, `route_info`, `go_state` |
| `godot/scripts/ui/{ui_pick,ui_stage,ui_dock,ui_play,ui_admin}.gd` | Bảng chọn, thu bảng, khung yêu, nhảy đợt |
| `godot/locale/{vi,en}.po` | Chữ |
| `godot/tests/route_test.gd` | Mới: luật |
| `godot/tests/route_ui_test.gd` | Mới: giao diện bằng chuột thật |
| `godot/tests/{bot,sim_test,passive_test,active_test,elite_test,locale_test}.gd` | Bot chọn đường; test cũ tắt ngã rẽ |

---

### Task 1: Dữ liệu đường

**Files:** Create `godot/data/routes.json`, `godot/scripts/routes.gd`, `godot/tests/route_test.gd`

- [ ] **Step 1: Test thất bại** — `godot/tests/route_test.gd`:

```gdscript
extends SceneTree
## Ngã rẽ lộ trình: dữ liệu đường, chọn đường, thưởng, lưu ván, bot.
## Chạy: godot --headless --path godot -s res://tests/route_test.gd

const VK = preload("res://scripts/data.gd")
const Routes = preload("res://scripts/routes.gd")

var fails := 0


func check(cond: bool, name: String) -> void:
	if not cond:
		fails += 1
		print("  FAIL ", name)
	elif OS.get_environment("VK_VERBOSE") != "":
		print("  PASS ", name)


func _init() -> void:
	TranslationServer.set_locale("vi")
	test_data()
	print("FAILS: ", fails)
	quit(1 if fails > 0 else 0)


func test_data() -> void:
	print("== Dữ liệu đường")
	check(Routes.legs().size() == 2, "Hai chặng")
	check(Routes.leg_at(3) == 0 and Routes.leg_at(6) == 1 and Routes.leg_at(4) == -1, "Chặng bắt đầu ở đợt 3 và 6")
	check(Routes.leg_ending(5) == 0 and Routes.leg_ending(9) == 1 and Routes.leg_ending(10) == -1, "Chặng kết thúc ở đợt 5 và 9")
	check(Routes.options(0) == ["phong_lam", "thach_coc"] and Routes.options(1) == ["hac_nha_linh", "u_minh_dam"], "Bốn đường")
	check(Routes.options(-1).is_empty() and not Routes.has("khong_co"), "Không có chặng / đường lạ")
	var base: Array = VK.WAVES.duplicate(true)
	for leg in 2:
		var from := int(Routes.legs()[leg].from)
		var to := int(Routes.legs()[leg].to)
		for id in Routes.options(leg):
			check(Routes.route(id).waves.size() == to - from + 1, "%s đủ đợt" % id)
			var ws := Routes.with_route(VK.WAVES, id)
			for w in range(1, VK.WAVES.size() + 1):
				if w < from or w > to:
					check(ws[w - 1] == VK.WAVES[w - 1], "%s không đụng đợt %d" % [id, w])
					continue
				var seen := {}
				var n := 0
				var hp := 0.0
				for g in ws[w - 1]:
					check(VK.ENEMY.has(g[0]) and VK.ENEMY_ROLE.has(g[0]) and not VK.is_boss(g[0]), "%s đợt %d: loài hợp lệ" % [id, w])
					var key := "%s/%d" % [g[0], VK.group_phase(g)]
					check(not seen.has(key), "%s đợt %d: trùng nhóm %s" % [id, w, key])
					seen[key] = true
					n += VK.group_count(g, w)
					hp += VK.group_count(g, w) * float(VK.ENEMY[g[0]].hp)
				check(n <= 22, "%s đợt %d: %d con, tối đa 22" % [id, w, n])
				var old := 0.0
				for g in VK.WAVES[w - 1]:
					old += VK.group_count(g, w) * float(VK.ENEMY[g[0]].hp)
				check(absf(hp / old - 1.0) <= 0.1, "%s đợt %d: máu %d so với %d, lệch quá 10%%" % [id, w, hp, old])
	check(VK.WAVES == base, "VK.WAVES không bị sửa")
```

- [ ] **Step 2: Chạy, thấy lỗi** không nạp được `routes.gd`.
- [ ] **Step 3: Dữ liệu** — `godot/data/routes.json` (`icon` = loài làm tranh thẻ):

```json
{
  "legs": [
    {"from": 3, "to": 5, "routes": [
      {"id": "phong_lam", "icon": "ho", "reward": {"type": "pill", "item": "truc_co_dan", "n": 1}, "waves": [
        [["ho", 5], ["lang", 1]],
        [["ho", 6], ["nha", 2, 1]],
        [["ho", 6], ["anh_bao", 2, 1]]]},
      {"id": "thach_coc", "icon": "quy", "reward": {"type": "relic", "tier": 0, "n": 2}, "waves": [
        [["quy", 2], ["lang", 1, 1]],
        [["quy", 2], ["lang", 2, 1]],
        [["quy", 3], ["lang", 1, 1]]]}
    ]},
    {"from": 6, "to": 9, "routes": [
      {"id": "hac_nha_linh", "icon": "nha", "reward": {"type": "relic", "tier": 1, "n": 3}, "waves": [
        [["lang", 4], ["nha", 4, 1]],
        [["ngoc_quy", 1], ["lang", 4], ["nha", 4, 1], ["anh_bao", 2, 1]],
        [["quy", 1], ["ho", 4], ["nha", 4, 1], ["anh_bao", 2, 1]],
        [["quy", 1], ["lang", 6], ["nha", 2, 1], ["anh_bao", 1, 1]]]},
      {"id": "u_minh_dam", "icon": "u_minh_loc", "reward": {"type": "pill", "item": "tay_tuy_dan", "n": 2}, "waves": [
        [["ngoc_quy", 2], ["lang", 1, 1]],
        [["u_minh_loc", 1], ["quy", 3], ["lang", 1, 1]],
        [["u_minh_loc", 1], ["quy", 3]],
        [["u_minh_loc", 1], ["ngoc_quy", 3]]]}
    ]}
  ]
}
```

- [ ] **Step 4: Hàm thuần** — `godot/scripts/routes.gd`:

```gdscript
extends RefCounted
## Ngã rẽ lộ trình: đọc data/routes.json. Hàm thuần, không giữ trạng thái ván (Game.waves, routes_taken).
## Đợt của đường viết như VK.WAVES: nhóm [loài, số gốc, pha].

const Txt = preload("res://scripts/text.gd")
const PATH := "res://data/routes.json"

static var _legs: Array = []


static func legs() -> Array:
	if _legs.is_empty():
		_legs = JSON.parse_string(FileAccess.get_file_as_string(PATH)).legs
		for leg in _legs:
			for r in leg.routes:
				for wave in r.waves:
					for g in wave:
						for i in range(1, g.size()):
							g[i] = int(g[i]) # JSON đọc số thành float
	return _legs


## Chặng bắt đầu ở đợt wave; -1 = không có.
static func leg_at(wave: int) -> int:
	for i in legs().size():
		if int(legs()[i].from) == wave:
			return i
	return -1


## Chặng có đợt cuối là wave; -1 = không có.
static func leg_ending(wave: int) -> int:
	for i in legs().size():
		if int(legs()[i].to) == wave:
			return i
	return -1


static func options(leg: int) -> Array:
	return [] if leg < 0 else legs()[leg].routes.map(func(r): return String(r.id))


## Chặng chứa đường id; -1 = không có.
static func leg_of(id: String) -> int:
	for i in legs().size():
		if options(i).has(id):
			return i
	return -1


static func has(id: String) -> bool:
	return leg_of(id) >= 0


static func route(id: String) -> Dictionary:
	return legs()[leg_of(id)].routes.filter(func(r): return r.id == id)[0]


## Bản sao danh sách đợt, các đợt của chặng thay bằng đường id.
static func with_route(waves: Array, id: String) -> Array:
	var out := waves.duplicate(true)
	var from := int(legs()[leg_of(id)].from)
	var own: Array = route(id).waves
	for i in own.size():
		out[from - 1 + i] = own[i].duplicate(true)
	return out


static func title(id: String) -> String:
	return Txt.t("name.route." + id)


static func desc(id: String) -> String:
	return Txt.t("route." + id)
```

- [ ] **Step 5: Chạy `route_test`**, mong đợi `FAILS: 0`.
- [ ] **Step 6: Commit** `feat(lộ trình): dữ liệu bốn đường cho đợt 3–9`.

---

### Task 2: Chọn đường trong luật ván

**Files:** Modify `godot/scripts/game.gd`, `godot/scripts/battle.gd`, `godot/tests/{route_test,sim_test,passive_test,active_test,elite_test}.gd`

- [ ] **Step 1: Test thất bại.** Thêm vào `route_test.gd` hằng `const Game = preload("res://scripts/game.gd")`, gọi `test_pick()` sau `test_data()`:

```gdscript
## Ván đứng ở ngã rẽ trước đợt w (3 hoặc 6).
func at_fork(w: int, mods := {}, s := 7):
	var g = Game.new(s, mods)
	g.wave = w - 1
	g.finish_wave("win")
	return g


func test_pick() -> void:
	print("== Chọn đường")
	var g = Game.new(7)
	check(g.waves == VK.WAVES and g.phase == "prep", "Đầu ván: đợt gốc, không có ngã rẽ")
	g = at_fork(3)
	check(g.wave == 3 and g.phase == "route_pick" and g.route_offer == ["phong_lam", "thach_coc"], "Thắng đợt 2 thì tới ngã rẽ")
	var stones: int = g.stones
	check(not g.can_begin_battle(), "Chưa chọn thì không vào trận")
	g.spin()
	check(g.stones == stones and g.units.is_empty(), "Chưa chọn thì không chiêu mộ")
	g.shop.slots = [{"id": "hoi_linh_dan", "sect": "", "sold": false, "free": false}]
	check(not g.shop.can_buy(g, 0), "Chưa chọn thì không mua")
	check(not g.pick_route("khong_co") and not g.pick_route("u_minh_dam"), "Từ chối đường lạ và đường của chặng khác")
	check(g.pick_route("thach_coc") and g.phase == "prep" and g.can_begin_battle(), "Chọn xong về pha chuẩn bị")
	check(not g.pick_route("phong_lam") and g.routes_taken == {0: "thach_coc"}, "Nhấn kép không đổi đường")
	check(g.waves[2] == [["quy", 2], ["lang", 1, 1]] and g.waves[5] == VK.WAVES[5], "Chỉ thay đợt của chặng")
	check(Game.new(8).waves == VK.WAVES, "Ván khác vẫn là đợt gốc")
	g.recruit("the")
	var b = g.begin_battle()
	check(b.q.size() == 4 and b.q.filter(func(s): return s.type == "quy").size() == 3, "Trận ra đúng yêu của đường")
	var h = at_fork(3)
	h.pick_route("thach_coc")
	check(h.begin_battle().q == b.q, "Cùng seed, cùng đường: cùng hàng đợi yêu")
	g.veins = 9
	g.finish_wave("lose")
	check(g.wave == 3 and g.phase == "prep" and g.waves[2][0][0] == "quy", "Thua: đánh lại, giữ đường")
	Game.ROUTES_ON = false
	check(at_fork(3).phase == "prep", "Tắt núm thì không có ngã rẽ")
	Game.ROUTES_ON = true
```

- [ ] **Step 2: Chạy, thấy lỗi** thiếu `waves`.
- [ ] **Step 3: `game.gd`.** Thêm cạnh các `preload` và biến trạng thái đầu file:

```gdscript
const Routes = preload("res://scripts/routes.gd")
## Ngã rẽ lộ trình (núm cho test: false = mọi ván đi theo VK.WAVES).
static var ROUTES_ON := true
## Đợt của ván này: VK.WAVES, các đợt của chặng thay theo đường đã chọn.
var waves: Array = VK.WAVES.duplicate(true)
var route_offer: Array = [] # id đường đang chờ chọn (pha "route_pick"); rỗng = không có ngã rẽ
var routes_taken := {} # chỉ số chặng → id đường
```

Đổi chú thích của `phase` thành `# prep | battle | relic_pick | route_pick | end`. Thêm trước `can_begin_battle`:

```gdscript
## Tới đầu một chặng chưa chọn đường thì mở ngã rẽ. Người gọi tự đặt phase = next_phase().
func offer_route() -> void:
	var leg := Routes.leg_at(wave)
	route_offer = Routes.options(leg) if ROUTES_ON and not routes_taken.has(leg) else []


## Pha kế trong lúc chuẩn bị: nhận thưởng cổ vật → chọn đường → chuẩn bị.
func next_phase() -> String:
	if not shop.relic_offer.is_empty():
		return "relic_pick"
	return "route_pick" if not route_offer.is_empty() else "prep"


func pick_route(id: String) -> bool:
	if phase != "route_pick" or not route_offer.has(id):
		return false
	waves = Routes.with_route(waves, id)
	routes_taken[Routes.leg_of(id)] = id
	route_offer = []
	phase = next_phase()
	add_log(Txt.t("log.route", {"route": Routes.title(id)}))
	return true
```

Trong `can_begin_battle` thêm `and route_offer.is_empty()`. Trong `choose_relic` đổi `phase = "prep"` thành `phase = next_phase()`. Dòng cuối `finish_wave` đổi thành:

```gdscript
	offer_route()
	phase = next_phase()
```

- [ ] **Step 4: `battle.gd`.** Trong `_build_queue`: `VK.WAVES[g.wave - 1]` → `g.waves[g.wave - 1]`.
- [ ] **Step 5: Test cũ.** Thêm `Game.ROUTES_ON = false # ngã rẽ có bài riêng ở route_test.gd` ngay đầu `_init` của `sim_test`, `passive_test`, `active_test`, `elite_test`. File nào chưa có hằng `Game` thì thêm `preload`.
- [ ] **Step 6: Chữ tạm đủ chạy.** Thêm `log.route` và 4 khoá `name.route.*` ở bảng Task 6.
- [ ] **Step 7: Chạy** `route_test`, `sim_test`, `passive_test`, `active_test`, `elite_test`: `FAILS: 0`.
- [ ] **Step 8: Commit** `feat(lộ trình): chọn đường trước đợt 3 và 6`.

---

### Task 3: Thưởng cuối chặng

**Files:** Modify `godot/scripts/game.gd`, `godot/scripts/shop.gd`, `godot/tests/route_test.gd`

- [ ] **Step 1: Test thất bại.** Thêm hằng `Relics = preload("res://scripts/relics.gd")`, `Shop = preload("res://scripts/shop.gd")`, gọi `test_reward()`:

```gdscript
## Ván đã chọn đường id, vừa thắng đợt cuối của chặng.
func after_leg(id: String, setup := Callable()):
	var leg := Routes.leg_of(id)
	var g = at_fork(int(Routes.legs()[leg].from))
	g.pick_route(id)
	if setup.is_valid():
		setup.call(g)
	g.wave = int(Routes.legs()[leg].to)
	g.finish_wave("win")
	return g


func bag_ids(g) -> Array:
	return g.shop.bag.map(func(s): return s.id)


func test_reward() -> void:
	print("== Thưởng cuối chặng")
	var plain = Game.new(7) # cùng seed, không có đường: linh thạch nền để so
	plain.wave = 5
	plain.finish_wave("win")
	var base: int = plain.stones - Game.new(7).stones

	var g = after_leg("phong_lam")
	check(bag_ids(g) == ["truc_co_dan"] and g.phase == "route_pick", "Phong Lâm: 1 Trúc Cơ Đan rồi tới ngã rẽ hai")
	g.pick_route("u_minh_dam")
	g.wave = 5
	g.finish_wave("win")
	check(bag_ids(g) == ["truc_co_dan"], "Mỗi chặng trả thưởng một lần")

	g = after_leg("thach_coc")
	var offer: Array = g.shop.relic_offer.duplicate()
	check(g.phase == "relic_pick" and offer.size() == 2 and offer.all(func(id): return Relics.tier_of(id) == 0), "Thạch Cốc: 2 cổ vật Phàm khí")
	check(not g.pick_route("hac_nha_linh"), "Chưa nhận thưởng thì chưa chọn đường")
	check(g.choose_relic(offer[0]) and g.phase == "route_pick", "Nhận cổ vật xong mới tới ngã rẽ hai")

	g = after_leg("hac_nha_linh")
	check(g.shop.relic_offer.size() == 3 and g.shop.relic_offer.all(func(id): return Relics.tier_of(id) == 1), "Hắc Nha Lĩnh: 3 cổ vật Linh khí")
	g.choose_relic(g.shop.relic_offer[0])
	check(g.phase == "prep" and g.wave == 10, "Hết chặng hai thì tới boss, không còn ngã rẽ")
	check(bag_ids(after_leg("u_minh_dam")) == ["tay_tuy_dan", "tay_tuy_dan"], "U Minh Đàm: 2 Tẩy Tủy Đan")

	var lost = at_fork(3)
	lost.pick_route("phong_lam")
	lost.wave = 5
	lost.veins = 9
	lost.finish_wave("lose")
	check(lost.shop.bag.is_empty(), "Thua đợt cuối chặng thì chưa có thưởng")

	var before := [0]
	var price := int(Shop.item("truc_co_dan").price)
	g = after_leg("phong_lam", func(x):
		for i in x.shop.bag_max():
			x.shop.bag.append({"id": "hoi_linh_dan"})
		before[0] = x.stones)
	check(not bag_ids(g).has("truc_co_dan") and g.stones - before[0] == base + price, "Túi đầy: đổi đan ra linh thạch")
	g = after_leg("phong_lam", func(x):
		x.trials = {"kn.pills": true}
		before[0] = x.stones)
	check(g.shop.bag.is_empty() and g.stones - before[0] == base + price, "Vô Đan Kiếp: đổi đan ra linh thạch")
	g = after_leg("thach_coc", func(x):
		for id in Relics.ids_of_tier(0):
			x.shop.relics.add(id)
		before[0] = x.stones)
	check(g.shop.relic_offer.is_empty() and g.stones - before[0] >= Game.ROUTE_NO_RELIC and g.phase == "route_pick", "Hết cổ vật đúng bậc: nhận linh thạch")
```

- [ ] **Step 2: Chạy, thấy bài thưởng trượt.**
- [ ] **Step 3: `shop.gd`.** Thêm biến cạnh `relic_offer`, và hàm sau `roll_relic_offer`:

```gdscript
var relic_src := "boss" # nguồn của relic_offer: "boss" | "route", chỉ để hiện chữ


## Thưởng cuối chặng: n cổ vật khác nhau đúng bậc tier, chưa sở hữu. Kho thiếu thì bày số còn lại.
func roll_tier_offer(tier: int, n: int) -> void:
	offer_ver += 1
	relic_offer = []
	relic_src = "route"
	var tw := []
	tw.resize(tier + 1)
	tw.fill(0)
	tw[tier] = 1
	for i in n:
		var pick := _pick_relic(tw, relic_offer, false, relic_rng)
		if pick == "":
			break
		relic_offer.append(pick)
```

Trong `roll_relic_offer`, sau `relic_offer = []` thêm `relic_src = "boss"`.

- [ ] **Step 4: `game.gd`.**

```gdscript
const ROUTE_NO_RELIC := 10 # linh thạch thay thưởng khi hết cổ vật đúng bậc
var routes_paid: Array = [] # chỉ số chặng đã trả thưởng


## Trả thưởng của chặng vừa đi hết (leg = -1: không phải cuối chặng). Đan không vào túi được thì đổi theo giá gốc.
func _pay_route(leg: int) -> void:
	if not routes_taken.has(leg) or routes_paid.has(leg):
		return
	routes_paid.append(leg)
	var rw: Dictionary = Routes.route(routes_taken[leg]).reward
	var cash := 0
	if rw.type == "relic":
		shop.roll_tier_offer(int(rw.tier), int(rw.n))
		if shop.relic_offer.is_empty():
			cash = ROUTE_NO_RELIC
	else:
		var got := 0
		for i in int(rw.n):
			if trial("pills") or shop.bag.size() >= shop.bag_max():
				cash += int(Shop.item(rw.item).price)
			else:
				shop.bag.append({"id": rw.item})
				got += 1
		if got > 0:
			add_log(Txt.t("log.route_pill", {"n": got, "item": Shop.item_name(rw.item)}))
	if cash > 0:
		stones += cash
		add_log(Txt.t("log.route_cash", {"n": cash}))
```

Trong `finish_wave`, ngay **trước** `shop.need_pills = needed_pills()`:

```gdscript
	if res == "win":
		_pay_route(Routes.leg_ending(wave - 1)) # trước need_pills: Quầy Đan không bày dư đan vừa thưởng
```

Trong `choose_relic`, đọc nguồn và chọn câu nhật ký:

```gdscript
	add_log(Txt.t("log.route_relic" if shop.relic_src == "route" else "log.boss_relic", {"item": shop.item_name(id)}))
```

- [ ] **Step 5: Chữ** `log.route_pill`, `log.route_cash`, `log.route_relic` theo bảng Task 6.
- [ ] **Step 6: Chạy** `route_test`, `sim_test`: `FAILS: 0`.
- [ ] **Step 7: Commit** `feat(lộ trình): thưởng cuối chặng`.

---

### Task 4: Lưu ván, bot, Admin

**Files:** Modify `godot/scripts/run_save.gd`, `godot/scripts/ui/ui_admin.gd`, `godot/tests/{bot,route_test}.gd`

- [ ] **Step 1: Test thất bại.** Thêm hằng `RunSave = preload("res://scripts/run_save.gd")`, `Bot = preload("res://tests/bot.gd")`, gọi `test_save()` và `test_bot()`:

```gdscript
func test_save() -> void:
	print("== Lưu ở ngã rẽ")
	var g = after_leg("phong_lam")
	var r = RunSave.unpack(RunSave.pack(g))
	check(r != null and r.phase == "route_pick" and r.route_offer == g.route_offer and r.waves == g.waves, "Mở lại đúng bảng chọn")
	for x in [g, r]:
		x.pick_route("u_minh_dam")
	check(RunSave.pack(g) == RunSave.pack(r), "Chọn tiếp cho cùng kết quả")
	var d: Dictionary = bytes_to_var(RunSave.pack(g))
	d.game.routes_taken = {0: "duong_da_xoa"}
	check(RunSave.unpack(var_to_bytes(d)) == null, "Đường không còn trong game thì bỏ bản lưu")


func test_bot() -> void:
	print("== Bot đi từng đường")
	for pick in [[0, 0], [1, 1]]:
		Bot.ROUTE_PICK = pick
		var deepest := 0
		for s in 4:
			var g = Bot.play(s + 1, {"start_stones": 300})
			check(g.phase == "end", "Bot chơi hết ván, không kẹt ở ngã rẽ (seed %d)" % (s + 1))
			for leg in g.routes_taken:
				check(g.routes_taken[leg] == Routes.options(leg)[pick[leg]], "Bot đi đúng đường được đặt")
			deepest = maxi(deepest, g.routes_taken.size())
		check(deepest > 0, "Có ván tới ngã rẽ")
	Bot.ROUTE_PICK = [0, 0]
```

- [ ] **Step 2: Chạy, thấy lỗi** thiếu `ROUTE_PICK`.
- [ ] **Step 3: `run_save.gd`.** Tăng `VERSION` thêm 1 (3 → 4 nếu phần ngũ hành để ở 3). Thêm `const Routes = preload("res://scripts/routes.gd")` và, đầu `_known`:

```gdscript
	for id in d.game.get("route_offer", []) + d.game.get("routes_taken", {}).values():
		if not Routes.has(id):
			return false
```

- [ ] **Step 4: `bot.gd`.**

```gdscript
static var ROUTE_PICK := [0, 0] # chỉ số đường bot chọn ở từng chặng


static func pick_route(G) -> void:
	if G.phase == "route_pick":
		G.pick_route(G.route_offer[ROUTE_PICK[G.Routes.leg_at(G.wave)]])
```

Trong `play`, ngay sau `pick_relic(G)` gọi `pick_route(G)`.

- [ ] **Step 5: `ui_admin.gd`.** Trong `_adm_jump`, sau `G.shop.restock()`:

```gdscript
	G.offer_route()
	G.phase = G.next_phase()
```

`_adm_prep` chỉ cho nhảy ở pha `prep`, nên không có bảng chọn nào đang chờ lúc nhảy. Nhảy vào giữa chặng chưa chọn thì `waves` vẫn là đợt gốc và `_pay_route` không trả gì.

- [ ] **Step 6: Chạy** `route_test`, `resume_test`, `sim_test`: `FAILS: 0`.
- [ ] **Step 7: Commit** `feat(lộ trình): lưu ván, bot và Admin theo ngã rẽ`.

---

### Task 5: Dữ liệu cho giao diện

**Files:** Modify `godot/scripts/play_ui.gd`, `godot/scripts/ui/ui_dock.gd`, `godot/tests/route_test.gd`

- [ ] **Step 1: Test thất bại.** Thêm hằng `PlayUI = preload("res://scripts/play_ui.gd")`, gọi `test_ui_data()`:

```gdscript
func test_ui_data() -> void:
	print("== Dữ liệu bảng chọn")
	var g = at_fork(3)
	var info := PlayUI.route_info(g, "thach_coc")
	check(info.waves.size() == 3 and info.waves[0].wave == 3 and info.waves[0].groups[0].type == "quy" and info.waves[0].groups[0].count == 3, "Số yêu thật từng đợt")
	check(info.loss == 7, "Mất tối đa = số yêu của đợt đông nhất: %d" % info.loss)
	g.surge = 1.3
	check(PlayUI.route_info(g, "thach_coc").loss > 7, "Tính theo yêu triều")
	g.surge = 1.0
	check(PlayUI.must_pick(g) and PlayUI.go_state(g, false).enabled, "Nút Vào trận thành nút mở bảng chọn đường")
	var pill := String(PlayUI.route_info(g, "phong_lam").reward)
	g.trials = {"kn.pills": true}
	var cash := String(PlayUI.route_info(g, "phong_lam").reward)
	check(cash != pill and cash.contains(str(int(Shop.item("truc_co_dan").price))), "Vô Đan Kiếp: thẻ ghi linh thạch")
	g.pick_route("thach_coc")
	check(PlayUI.wave_groups(3, null, 1.0, g.waves)[0].type == "quy", "Khung yêu đọc đợt của ván")
	check(PlayUI.wave_groups(3, g.begin_battle())[0].type == "quy", "Trong trận đọc đợt của ván")
```

- [ ] **Step 2: Chạy, thấy lỗi** thiếu `route_info`.
- [ ] **Step 3: `play_ui.gd`.** Thêm `const Routes = preload("res://scripts/routes.gd")`. Chữ ký và phần đầu `wave_groups`:

```gdscript
## waves = Game.waves của ván; khi có battle thì lấy theo ván của battle.
static func wave_groups(wave: int, battle = null, surge := 1.0, waves: Array = VK.WAVES) -> Array:
	if battle != null:
		surge = battle.g.surge
		waves = battle.g.waves
```

và `for g in VK.WAVES[wave - 1]:` → `for g in waves[wave - 1]:`. Trong `team_summary`: `wave_groups(game.wave, null, game.surge, game.waves)`.

Thêm:

```gdscript
## Một thẻ đường: {waves: [{wave, groups}], loss, reward}. loss = số yêu của đợt đông nhất (thua mất 1 linh mạch mỗi con).
static func route_info(g, id: String) -> Dictionary:
	var leg: Dictionary = Routes.legs()[Routes.leg_of(id)]
	var ws := Routes.with_route(g.waves, id)
	var out := {"waves": [], "loss": 0, "reward": route_reward(g, id)}
	for w in range(int(leg.from), int(leg.to) + 1):
		var groups := wave_groups(w, null, g.surge, ws)
		out.waves.append({"wave": w, "groups": groups})
		out.loss = maxi(out.loss, groups.reduce(func(s, x): return s + int(x.count), 0))
	return out


static func route_reward(g, id: String) -> String:
	var rw: Dictionary = Routes.route(id).reward
	if rw.type == "relic":
		return Txt.t("ui.route.reward_relic", {"n": int(rw.n), "tier": VK.tier_name(int(rw.tier))})
	if g.trial("pills"):
		return Txt.t("ui.route.reward_cash", {"n": int(rw.n) * int(Shop.item(rw.item).price)})
	return Txt.t("ui.route.reward_pill", {"n": int(rw.n), "item": Shop.item_name(rw.item)})
```

`must_pick` thêm `or not g.route_offer.is_empty()`. Trong `go_state`, ngay trước nhánh `if must_pick(g):`

```gdscript
	if g.phase == "route_pick": # nút mở lại bảng chọn khi đang thu
		out.text = Txt.t("ui.route.open")
		out.tip = Txt.t("ui.route.open_tip")
		out.enabled = true
		return out
```

- [ ] **Step 4: `ui_dock.gd`.** Tìm mọi `PlayUI.wave_groups(` (`grep -rn "wave_groups(" godot/scripts`): lời gọi theo `G.wave` hoặc `G.wave + 1` thêm đối số thứ tư `G.waves`. `wave_road.gd` và chỗ lấy boss trong `play_ui.gd` giữ nguyên.

Trong `_render_foes`, thêm vào `key`: `+ str(G.route_offer) + str(G.routes_taken)`. Ngay sau `clear(foe_box)`:

```gdscript
	if not G.route_offer.is_empty(): # chưa chọn đường: chưa biết yêu
		foe_title.text = Txt.t("ui.foes.title")
		TipCard.put(foe_title, {"lines": [], "bands": []})
		foe_box.visible = false
		foe_note.visible = true
		foe_note.text = Txt.t("ui.route.unknown")
		p_track.next_tip = ""
		return
```

Phần "đợt sau":

```gdscript
	if Game.ROUTES_ON and Game.Routes.leg_at(G.wave + 1) >= 0 and not G.routes_taken.has(Game.Routes.leg_at(G.wave + 1)):
		p_track.next_tip = Txt.t("ui.wave.next") + ": " + Txt.t("ui.route.next")
	elif G.wave < Game.WAVE_COUNT:
```

(nhánh `elif` giữ nguyên thân cũ, thêm `G.waves`).

- [ ] **Step 5: Chữ** các khoá `ui.route.*` ở bảng Task 6.
- [ ] **Step 6: Chạy** `route_test`, `ui_test`, `dock_test`: `FAILS: 0`.
- [ ] **Step 7: Commit** `feat(lộ trình): khung yêu và số liệu thẻ đường`.

---

### Task 6: Bảng chọn đường và chữ

**Files:** Modify `godot/scripts/ui/{ui_pick,ui_stage,ui_play,ui_dock}.gd`, `godot/locale/{vi,en}.po`, `godot/tests/locale_test.gd`; Create `godot/tests/route_ui_test.gd`

- [ ] **Step 1: Test thất bại** — `godot/tests/route_ui_test.gd`:

```gdscript
extends SceneTree
## Bảng chọn đường bằng chuột thật: hiện 2 thẻ, thu lại xem đội (vẫn khoá), mở lại, chọn.
## Chạy: godot --headless --path godot -s res://tests/route_ui_test.gd

const Meta = preload("res://scripts/meta.gd")

var main
var f := 0
var fails := 0


func check(cond: bool, name: String) -> void:
	if not cond:
		fails += 1
		print("  FAIL ", name)


func _initialize() -> void:
	preload("res://scripts/game.gd").STARTER_UNIT = true
	main = load("res://main.tscn").instantiate()
	main.meta = Meta.new("")
	root.add_child(main)


func click(c: Control) -> void:
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = root.get_final_transform() * c.get_global_rect().get_center()
		ev.global_position = ev.position
		root.push_input(ev)


func cards() -> Array:
	return main.modal_box.find_children("duong_*", "Button", true, false)


func _process(_d: float) -> bool:
	f += 1
	var G = main.G
	match f:
		5:
			main.start_run()
			G = main.G
			G.recruit("the", 1)
			G.wave = 2
			G.finish_wave("win")
			main.render_play()
			main._place_stage(1.0)
		12:
			check(main.pick_open and cards().size() == 2, "Ngã rẽ hiện 2 thẻ")
			check(main.stage.visible and not main.fold_btn.disabled, "Bảng đang mở và thu lại được")
			click(main.fold_btn)
		16:
			main._place_stage(0.0)
			check(main.stage_folded and main.pick_open and main.bview.no_merge, "Thu bảng: vẫn khoá hợp thành")
			check(not main.bview.can_edit(), "Thu bảng: không kéo được đệ tử")
			main.G.sel = main.G.units[0].id
			main._toggle_side("char")
		20:
			var n: int = main.G.units.size()
			main._discard_sel()
			check(main.G.units.size() == n, "Thu bảng: không tán công được")
			main._toggle_side("char")
			check(not main.btn_go.disabled, "Nút Vào trận thành nút Chọn đường")
			click(main.btn_go)
		24:
			check(not main.stage_folded and main.bview.battle == null, "Bấm thì mở lại bảng, không vào trận")
			main._place_stage(1.0)
		28:
			click(cards()[0])
		32:
			check(main.G.routes_taken == {0: "phong_lam"} and main.G.phase == "prep", "Bấm thẻ thì chọn đường")
			check(not main.pick_open and not main.stage_panes.pick.visible, "Chọn xong thì đóng bảng") # đợt 3 có thương nhân nên có thể mở Phường Thị
			main.start_battle()
			check(main.bview.battle != null, "Vào trận được")
			print("FAILS: ", fails)
			quit(1 if fails > 0 else 0)
	return false
```

- [ ] **Step 2: Chạy, thấy bài đầu trượt.**
- [ ] **Step 3: `ui_pick.gd`.** Trong `_render_pick`, sau nhánh `relic_pick`:

```gdscript
	if G.phase == "route_pick":
		_render_route_pick()
		return true
```

Thêm cuối file:

```gdscript
## Ngã rẽ: hai đường của chặng. Thu bảng lại (nút dưới, phím H) để xem đội; nút Vào trận mở lại.
func _render_route_pick() -> void:
	var key := "duong:%d" % int(G.wave)
	if pick_key != key:
		stage_folded = false # ngã rẽ mới thì luôn mở bảng
	_focus_pick(key, -1)
	var list := _pick_list(Txt.t("ui.route.title"), Txt.t("ui.route.sub"))
	for id in G.route_offer:
		list.add_child(_route_card(id))
	_pick_foot(Txt.t("ui.route.view_team"), _toggle_fold)


func _route_card(id: String) -> Control:
	var run_g = G
	var info := PlayUI.route_info(G, id)
	var lines := [Game.Routes.desc(id)]
	var plain := [Game.Routes.desc(id)] # cho trình đọc màn hình: không có thẻ ảnh
	for w in info.waves:
		var pics := []
		var names := []
		for g in w.groups:
			var path := VK.enemy_tex(g.type)
			var chibi := VK.chibi_path(path)
			if chibi != "" and ResourceLoader.exists(chibi):
				path = chibi
			pics.append("[img=24x24]%s[/img] %d %s" % [path, g.count, g.name])
			names.append("%d %s" % [g.count, g.name])
		lines.append(Txt.t("ui.route.wave", {"w": w.wave, "foes": "  ".join(pics)}))
		plain.append(Txt.t("ui.route.wave", {"w": w.wave, "foes": ", ".join(names)}))
	lines.append(Txt.t("ui.route.loss", {"n": info.loss}))
	plain.append(lines.back())
	var art := _card_art(VK.tex(VK.enemy_tex(Game.Routes.route(id).icon)), C_GOLD, false, 2)
	var card := _pick_card(_once(func():
		if G == run_g and G.pick_route(id):
			sfx.play("unlock")
			_save_run()
			render_play()
			bview.show_banner(Game.Routes.title(id), C_GOLD, 1.4)),
		2, Game.Routes.title(id), info.reward, Color("1c6a4f"), art, "", "\n".join(lines), Txt.t("ui.route.pick"))
	var b: Button = card.find_children("*", "Button", true, false)[0]
	b.name = "duong_" + id
	b.accessibility_description = "\n".join(plain)
	return card
```

`_save_run` ở tầng sau (`ui_play`) đã khai báo trước trong `ui_base`; `_toggle_fold` ở tầng trước (`ui_stage`). Không cần khai thêm.

Trong `_render_relic_pick`, dòng phụ của tiêu đề:

```gdscript
	var sub := Txt.t("ui.loot.route_sub") if G.shop.relic_src == "route" else Txt.t("ui.loot.sub", {"n": int(G.wave - 1)})
	var list := _pick_list(Txt.t("ui.loot.title"), sub)
```

- [ ] **Step 4: `ui_stage.gd`.** Bảng chọn đường được phép thu, các bảng bắt buộc khác thì không:

```gdscript
## Có bảng bắt buộc không được thu lại (mọi bảng chọn trừ ngã rẽ).
func _pick_locked() -> bool:
	return pick_open and G.phase != "route_pick"
```

Trong `_stage_open` và `_can_fold` đổi `pick_open` thành `_pick_locked()`.

- [ ] **Step 5: `ui_play.gd`, `ui_dock.gd`.** Đầu `start_battle`:

```gdscript
	if G != null and G.phase == "route_pick" and not rolling:
		stage_folded = false
		side = ""
		_sync_stage()
		return
```

Trong `_discard_sel`, điều kiện thoát thêm `or pick_open`. Trong `battle_view.gd`, `can_edit()` đòi `phase == "prep"` nên đã khoá kéo thả ở `route_pick`: không sửa.

- [ ] **Step 6: Chữ.** Thêm vào cả hai file `.po`, mỗi mục có dòng `#.` như các mục xung quanh. Thuật ngữ Anh theo câu đang có trong `en.po`.

| Khoá | vi | en |
|---|---|---|
| `name.route.phong_lam` | Phong Lâm | Gale Woods |
| `name.route.thach_coc` | Thạch Cốc | Stone Vale |
| `name.route.hac_nha_linh` | Hắc Nha Lĩnh | Black Crow Ridge |
| `name.route.u_minh_dam` | U Minh Đàm | Netherworld Mere |
| `route.phong_lam` | Yêu chạy nhanh, Ảnh Báo nhảy ra sau lưng đội. | Fast demons. Shadow Leopards leap behind your team. |
| `route.thach_coc` | Ít yêu nhưng mai dày, cần sát thương lớn. | Few demons with thick shells. Bring heavy damage. |
| `route.hac_nha_linh` | Đông yêu. Hắc Nha nhắm đệ tử ít máu nhất. | Large packs. Black Crows target your frailest disciple. |
| `route.u_minh_dam` | Yêu trâu. U Minh Lộc làm tuyệt kĩ hồi chậm. | Tough demons. Nether Deer slow technique cooldowns. |
| `ui.route.title` | Ngã rẽ | Fork in the Road |
| `ui.route.sub` | Chọn đường đi. Số yêu ở các đợt sau là ước tính, còn đổi theo yêu triều. | Choose a road. Counts for later waves are estimates and shift with the demon tide. |
| `ui.route.wave` | Đợt {w}: {foes} | Wave {w}: {foes} |
| `ui.route.loss` | Thua có thể mất tới {n} linh mạch. | A defeat can cost up to {n} spirit veins. |
| `ui.route.reward_relic` | Thưởng: chọn 1 trong {n} cổ vật {tier} | Reward: choose 1 of {n} {tier} relics |
| `ui.route.reward_pill` | Thưởng: {n} {item} (túi đầy thì nhận linh thạch) | Reward: {n} {item} (spirit stones if your bag is full) |
| `ui.route.reward_cash` | Thưởng: {n} linh thạch | Reward: {n} spirit stones |
| `ui.route.pick` | Đi đường này | Take this road |
| `ui.route.view_team` | Xem đội | View team |
| `ui.route.open` | Chọn đường | Choose road |
| `ui.route.open_tip` | Mở lại bảng ngã rẽ. | Reopen the fork. |
| `ui.route.unknown` | Chọn đường để biết yêu đợt này. | Choose a road to reveal this wave. |
| `ui.route.next` | Ngã rẽ, chọn đường | Fork, choose a road |
| `ui.loot.route_sub` | Đã đi hết chặng. Chọn một cổ vật mang theo cả ván. | Road cleared. Choose one relic for the whole run. |
| `log.route` | Chọn đường: {route}. | Road chosen: {route}. |
| `log.route_pill` | Thưởng chặng: nhận {n} {item}. | Road reward: gained {n} {item}. |
| `log.route_cash` | Thưởng chặng: nhận {n} linh thạch. | Road reward: gained {n} spirit stones. |
| `log.route_relic` | Thưởng chặng: nhận {item}. | Road reward: gained {item}. |

Trong `locale_test.gd`: thêm `const Routes = preload("res://scripts/routes.gd")`; ở "Khoá theo dữ liệu", trước `var names`:

```gdscript
	var route_ids: Array = Routes.options(0) + Routes.options(1)
	for id in route_ids: used["route." + id] = "đường"
```

và trong `names` thêm `"route": route_ids`.

- [ ] **Step 7: Chạy** `--check-only` cho 4 file UI đã sửa, rồi `route_ui_test`, `stage_test`, `dock_test`, `aim_test`, `hover_test`, `resume_test`, `locale_test`: `FAILS: 0`. Test giao diện nào tự gọi `finish_wave` qua đợt 2 hoặc 5 mà dừng ở ngã rẽ thì đặt `Game.ROUTES_ON = false` ở đầu bài đó.
- [ ] **Step 8: Commit** `feat(lộ trình): bảng chọn đường`.

---

### Task 7: Kiểm hình, tài liệu, chạy tổng

**Files:** Modify `godot/tests/ui_shot.gd`, `CLAUDE.md`, `docs/balance.md`, `wiki/cac-dot.md`

- [ ] **Step 1: Chụp màn.** Trong `ui_shot.gd`, thêm cảnh `nga_re` theo mẫu cảnh đặt `main.G.phase = "relic_pick"`: đặt `main.G.wave = 6`, gọi `main.G.offer_route()`, `main.G.phase = main.G.next_phase()`, rồi vẽ lại. Chạy (cửa sổ ở màn 1, tắt tiếng):

```
godot --path godot --screen 0 --audio-driver Dummy --resolution 1920x1080 -s res://tests/ui_shot.gd
godot --path godot --screen 0 --audio-driver Dummy --resolution 1280x720 -s res://tests/ui_shot.gd
```

Mở ảnh và kiểm bằng mắt ở cả hai cỡ, cả tiếng Việt lẫn tiếng Anh: ảnh yêu hiện đúng, chữ không bị cắt, thẻ thứ hai thấy được hoặc cuộn tới được, nút "Xem đội" không bị che.

- [ ] **Step 2: Tài liệu.**
  - `CLAUDE.md`: thêm hai lệnh test mới; mục Kiến trúc thêm `scripts/routes.gd` + `data/routes.json`, pha `route_pick`, `Game.waves` (đọc đợt của ván qua đây, không đọc thẳng `VK.WAVES`), núm `Game.ROUTES_ON`, `Bot.ROUTE_PICK`.
  - `docs/balance.md`: thêm mục "Ngã rẽ đợt 3–9 (chưa đo)" với bảng máu / số yêu của đặc tả.
  - `wiki/cac-dot.md`: thêm câu "Đợt 3–9 thay đổi theo đường bạn chọn ở ngã rẽ; bảng dưới là đợt gốc."
- [ ] **Step 3: Chạy tổng.** `route_test`, `route_ui_test`, `sim_test`, `passive_test`, `active_test`, `elite_test`, `ui_test`, `stage_test`, `dock_test`, `aim_test`, `hover_test`, `resume_test`, `locale_test`, `wiki_test`, `no_el_test`: `FAILS: 0`.
- [ ] **Step 4: Commit** `docs: ngã rẽ lộ trình`.

## Sau khi xong

1. Người dùng chơi thử: có đổi vị trí, môn hoặc món mua sau khi chọn đường không, đường nào được chọn.
2. Hỏi người dùng có chạy `balance.gd` với `Bot.ROUTE_PICK` = `[0, 0]`, `[1, 0]`, `[0, 1]`, `[1, 1]` không. So tỉ lệ qua đợt 10 và linh mạch còn lại.
3. Chỉ lập kế hoạch cho 30 đợt khi bước 1 cho thấy người chơi đổi cách chơi.
