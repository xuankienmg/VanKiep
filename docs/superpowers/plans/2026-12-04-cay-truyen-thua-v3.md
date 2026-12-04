# Cây Truyền Thừa v3 — Kế hoạch triển khai

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Mở rộng cây kĩ năng meta từ 21 lên 79 nút mua được + 9 nút "Sắp có", chia 7 nhánh theo loại kĩ năng, kèm 8 bị động mới và các cơ chế lựa chọn (◇).

**Architecture:** Dữ liệu cây ở `data/skill_tree.json` v3 (vị trí tự tính theo `ring`/`lane`). Gộp hiệu ứng tách sang `scripts/tree_effects.gd` (hàm thuần) → dict `mods` truyền vào `Game.new(seed, mods)`; `game.gd`/`shop.gd`/`battle.gd`/`passives.gd` đọc khoá `mods`. Luật ◇ nằm trong `game.gd`/`shop.gd`, UI (`main.gd`) chỉ gọi hàm và chỉ hiện điều khiển khi có cờ. Không nút nào mở → mọi ván giống hệt bản hiện tại (cùng seed, cùng luồng `rng`).

**Tech Stack:** Godot 4.7.2 / GDScript; test là `SceneTree` script với `check(cond, name)` chạy headless.

**Spec:** `docs/superpowers/specs/2026-12-04-cay-truyen-thua-v3-design.md` (đọc trước khi làm).

---

## Chuẩn bị

- Binary Godot (không có trong PATH). Trong Git Bash:
  ```bash
  export G="/c/Users/KienBui/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"
  ```
  Chạy test từ thư mục gốc repo: `"$G" --headless --path godot -s res://tests/sim_test.gd 2>&1 | grep -E "FAIL|FAILS"`.
- Baseline (2026-12-04): `sim_test` FAILS: 0, `passive_test` 0 FAIL, `ui_test` FAILS: 0.
- **Cây làm việc đang có thay đổi chưa commit của người dùng** (`main.gd`, `battle.gd`, `passives.gd`, `play_ui.gd`…). Trước khi bắt đầu, hỏi người dùng commit phần đó trước, hoặc làm trên worktree từ một commit đã gồm phần đó. Mỗi commit của kế hoạch chỉ `git add` đúng các file của task.
- Tham chiếu code theo **tên hàm**, không theo số dòng (file đang được sửa song song).
- Quy ước: comment, chuỗi UI, tên test bằng tiếng Việt.

## Điều chỉnh theo `main` (2026-12-04, sau PR #4) — ƯU TIÊN hơn nội dung các task bên dưới

Kế hoạch viết trên nhánh cũ; `origin/main` đã đổi ba chỗ. Làm trong worktree `D:\projects\VanKiep-cay-v3`, nhánh `feat/cay-truyen-thua-v3`.

1. **`main.gd` đã tách** thành chuỗi kế thừa `scripts/ui/`: `ui_base.gd` → `ui_home.gd` (`_build_home`, `render_home`) → `ui_tree.gd` (`_build_tree`, `render_tree`, hằng `TIER` nếu có) → `ui_result.gd` (`_render_overlay`) → `ui_board.gd` (`do_spin`, `do_respin`) → `ui_play.gd` (`_build_play`, `_render_bar_unit`, `start_run`, `_render_shop`, `render_play`) → `main.gd`. Mọi chỗ kế hoạch ghi "`main.gd` hàm X" = file `scripts/ui/*.gd` đang định nghĩa X (grep `^func X`).
2. **`meta.gd` đã có hoàn Đạo Vận** (`paid`, `_refund`, `refund_notes`): nút bị xoá, đổi giá, hoặc **không còn đủ điều kiện mở** khi nạp hồ sơ thì bị gỡ và hoàn Đạo Vận. Giữ nguyên cơ chế này (không viết lại `load_profile` như Task 2 Step 6). Chỉ thêm: id `coming_soon` trong hồ sơ → `_refund(id, p, "chưa mở bán")`. Hệ quả của v3: nút cũ đổi yêu cầu (vd. `hoa.phong_nhan` giờ cần `cc.luyen_the`, `kim.dai_dien` cần `tc.tam_tai`/`tc.tap_hoan`) sẽ được **hoàn** khi nạp hồ sơ v2 — chấp nhận. Test hồ sơ v2 ở Task 2 sửa thành: hồ sơ `["goc","kim.tu_bao","kim.linh_kho","moc.ngo_tinh","hoa.phong_nhan","kn.kiep_1"]` (dao_van 5, không có `paid`) → `owned == ["goc","kim.tu_bao","kim.linh_kho","moc.ngo_tinh"]`, `dao_van == 5 + 2 (phong_nhan) + 5 (kiep_1)`, `refund_notes.size() == 2`. Các test hoàn Đạo Vận sẵn có của `main` phải vẫn qua (sửa id trong test nếu yêu cầu nút đã đổi).
3. **Căn Cốt đã sửa trên `main`**: `_apply_can_cot(u)` áp cho **đệ tử đầu tiên vào tông môn** trong ván (`can_cot_used`), kể cả chiêu mộ thường, không làm lệch `rng`. Giữ nguyên hành vi này. Task 6: **không** đưa Căn Cốt vào `_apply_starter_mods` (chỉ Tiên Thiên); test Task 6 đổi thành "đệ tử khởi đầu đầu tiên khắc yêu đợt 1" thay vì "mọi đệ tử khởi đầu".
4. Test chỉ in dòng FAIL (cờ `VERBOSE`); lọc kết quả bằng `grep -E "FAIL|FAILS|Kết quả|rror"`.

## Bản đồ file

| File | Việc |
|---|---|
| `godot/scripts/tree_effects.gd` (mới) | `defaults()`, `mods(tree, owned)`, `summary(m)` — hàm thuần |
| `godot/scripts/meta.gd` | gọi `tree_effects`; trạng thái `soon`; bỏ id lạ khi đọc hồ sơ |
| `godot/data/skill_tree.json` | v3: 7 nhánh, 88 nút, `ring`/`lane`, `coming_soon`, `kind: "choice"` |
| `godot/scripts/tree_view.gd` | `layout_pos`/`pos_of` tĩnh, vẽ nút `soon`, zoom 0,35, vừa khung |
| `godot/scripts/game.gd` | `sect_stat`/`all_stat`, gieo quẻ, kinh tế, đệ tử khởi đầu, ◇ bàn & đệ tử, Song Truyền, Tái Ngộ |
| `godot/scripts/shop.gd` | `Shop.new(seed, mods)`, ô/túi/giá/độ hiếm, giữ hàng, bán đan, Tuyển Tú, Vạn Bảo Lâu |
| `godot/scripts/battle.gd`, `passive_fx.gd` | làm chậm Lôi đọc `sect_stats`; `dr_base` thường trực |
| `godot/scripts/data.gd` | 8 bị động mới; `pool(sect, tier, unlocked)` |
| `godot/scripts/passives.gd` | `offer(u, rng, unlocked, extra)`; icon dự phòng `icon_of` |
| `godot/scripts/main.gd` | màn cây, Home chọn môn, điều khiển ◇ trên màn chơi |
| `godot/tests/sim_test.gd`, `passive_test.gd`, `ui_test.gd` | test mới + sửa test cây cũ |
| `CLAUDE.md`, `cay-ky-nang-dac-ta.md` | cập nhật tài liệu |

---

### Task 1: `tree_effects.gd` — gộp hiệu ứng thuần + chỉ số theo môn tổng quát

Chuyển `Meta.mods()`/`Meta.summary()` sang file mới, thêm mọi kiểu hiệu ứng ở spec mục 3, đổi 4 khoá phẳng `the_hp`/`kiem_dmg`/`dan_heal`/`loi_slow` thành `sect_stats`.

**Files:**
- Create: `godot/scripts/tree_effects.gd`
- Modify: `godot/scripts/meta.gd` (`mods`, `summary`), `godot/scripts/game.gd` (`u_max_hp`, `u_dmg`, `u_aspd`, `u_range`, `u_heal`), `godot/scripts/battle.gd` (dòng làm chậm Lôi trong vòng đánh), `godot/scripts/passive_fx.gd` (tính `dr`)
- Test: `godot/tests/sim_test.gd`

- [ ] **Step 1: Viết test hỏng.** Trong `sim_test.gd` thêm `const TreeEffects = preload("res://scripts/tree_effects.gd")` ở đầu file, thêm hàm và gọi `test_tree_effects()` ngay sau `print("== Khởi đầu")`… khối đầu của `_init` (gọi trước `print("FAILS: ", fails)`):

```gdscript
## Cây giả cho test tree_effects: mỗi nút một danh sách hiệu ứng.
func fake_tree(effects_by_id: Dictionary, caps := {}) -> Dictionary:
	var nodes := []
	for id in effects_by_id:
		nodes.append({"id": id, "effects": effects_by_id[id]})
	return {"nodes": nodes, "caps": caps}


func test_tree_effects() -> void:
	print("== Cây truyền thừa v3: gộp hiệu ứng")
	var m0: Dictionary = TreeEffects.mods(fake_tree({}), [])
	check(m0 == TreeEffects.defaults(), "Không nút nào → mods mặc định")
	var t := fake_tree({
		"a": [{"type": "sect.stat", "sect": "the", "stat": "hp", "add": 8}],
		"b": [{"type": "sect.stat", "sect": "the", "stat": "hp", "add": 8}, {"type": "sect.stat", "sect": "kiem", "stat": "dmg", "add": 1}],
		"c": [{"type": "stat.all", "stat": "hp_pct", "add": 5}],
		"d": [{"type": "board.weight", "symbol": "tap", "add": -3}],
		"e": [{"type": "board.weight", "symbol": "tap", "add": -3}],
		"f": [{"type": "board.weight", "symbol": "tap", "add": -3}],
		"g": [{"type": "board.respin", "add": 1}],
		"h": [{"type": "board.respin", "add": 1}],
		"i": [{"type": "rule.flag", "flag": "hold_col"}],
		"j": [{"type": "passive.unlock", "passive": "the.thiet_son"}],
		"k": [{"type": "econ.interest", "per": 20, "max": 3}],
		"l": [{"type": "shop.rarity", "rarity": "hiem", "add": 1}],
		"m": [{"type": "meta.dao_van", "per_run": 2}],
		"n": [{"type": "rule.flag", "flag": "leak_block_every", "waves": 10}],
		"soon": [{"type": "board.tam_tai", "add": 99}],
	}, {"board.weight.tap_min": -6, "board.respin.max": 2})
	t.nodes[-1]["coming_soon"] = true
	var m: Dictionary = TreeEffects.mods(t, ["a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k", "l", "m", "n", "soon"])
	check(m.sect_stats == {"the": {"hp": 16.0}, "kiem": {"atk": 1.0}}, "sect.stat cộng dồn theo môn, 'dmg' → 'atk'")
	check(m.all_stats == {"hp_pct": 5.0}, "stat.all")
	check(m.tap_weight == -6, "Trần Tạp khí −6 (3 nút −3 → −6)")
	check(m.respin_add == 1, "Trần xoay lại: tổng tối đa 2 lượt/đợt")
	check(m.hold_col == true and m.preview_col == false, "Cờ mới thành khoá bool")
	check(m.passives_unlocked == ["the.thiet_son"], "passive.unlock")
	check(m.interest == {"per": 20, "max": 3}, "econ.interest")
	check(m.rarity_add == {"hiem": 1}, "shop.rarity")
	check(m.dao_van_per_run == 2, "meta.dao_van per_run")
	check(m.leak_block_every == 10, "leak_block_every lấy số đợt")
	check(m.tam_tai_add == 0, "Nút coming_soon không vào mods")
	check(not m.has("the_hp") and not m.has("kiem_dmg") and not m.has("dan_heal") and not m.has("loi_slow"), "Bỏ 4 khoá phẳng cũ")
	var sm: Array = TreeEffects.summary(m)
	check(sm.any(func(l): return l[0] == "HP Thể tu" and l[1] == "+16"), "Tóm tắt có dòng HP Thể tu")
	check(TreeEffects.summary(TreeEffects.defaults()).is_empty(), "mods mặc định → tóm tắt rỗng")

	print("== Cây truyền thừa v3: chỉ số theo môn")
	var gs = Game.new(3, TreeEffects.mods(fake_tree({
		"a": [{"type": "sect.stat", "sect": "the", "stat": "hp", "add": 8}],
		"b": [{"type": "sect.stat", "sect": "kiem", "stat": "range", "add": 0.5}, {"type": "sect.stat", "sect": "kiem", "stat": "aspd_pct", "add": 8}],
		"c": [{"type": "stat.all", "stat": "hp", "add": 3}, {"type": "stat.all", "stat": "atk_pct", "add": 5}],
	}), ["a", "b", "c"]))
	var g0 = Game.new(3)
	var th: Dictionary = gs.make_unit("the")
	var ki: Dictionary = gs.make_unit("kiem")
	check(is_equal_approx(gs.u_max_hp(th), g0.u_max_hp(th) + 11.0), "Thể tu HP +8 (môn) +3 (cả đội)")
	check(is_equal_approx(gs.u_range(ki), g0.u_range(ki) + 0.5), "Kiếm tu tầm +0,5")
	check(is_equal_approx(gs.u_aspd(ki), g0.u_aspd(ki) * 1.08), "Kiếm tu tốc đánh +8%")
	check(is_equal_approx(gs.u_dmg(ki), g0.u_dmg(ki) * 1.05), "Mọi đệ tử sát thương +5%")
```

- [ ] **Step 2: Chạy để thấy hỏng.**
  Run: `"$G" --headless --path godot -s res://tests/sim_test.gd 2>&1 | grep -E "FAIL|FAILS|rror"`
  Expected: lỗi parse/không tìm thấy `res://scripts/tree_effects.gd`.

- [ ] **Step 3: Tạo `godot/scripts/tree_effects.gd`.**

```gdscript
extends RefCounted
## Cây Truyền Thừa: gộp hiệu ứng các nút đã mở thành modifier cho một ván (dict `mods`) và dòng tóm tắt.
## Hàm thuần (static) — không đọc file, không giữ trạng thái; test được headless.

## Cờ luật (rule.flag) chỉ bật/tắt: mỗi cờ thành khoá bool cùng tên trong mods.
const BOOL_FLAGS := [
	"respin_row", "favored_sect", "preview_col", "hold_col", "first_refresh_free", "shop_hold", "sell_pill",
	"shop_unit_khac", "boss_free_rare", "choose_starter_sect", "change_element", "truyen_cong", "offer_reroll",
	"cross_merge_two",
]
## Tên chỉ số cũ trong JSON → tên chuẩn.
const STAT_ALIAS := {"dmg": "atk"}


static func defaults() -> Dictionary:
	var m := {
		"start_stones": 0, "cap_stones": 0, "start_veins": 0, "cap_veins": 0,
		"tap_weight": 0, "first_spin_free": false, "wave_first_spin_discount_pct": 0, "choose_starter_el": false,
		"merge_bonus_first": 0, "start_unit": 0, "start_items": [], "start_relic": 0,
		"block_first_leak": false, "low_hp_heal_mult": 1.0, "revive_first": 0.0, "khac_add": 0.0, "khac_burst": 0.0,
		"sect_stats": {}, "all_stats": {},
		"tam_tai_add": 0, "miss_refund": 0, "respin_add": 0, "qi_need_add": 0, "max_combo_add": 0,
		"refresh_base_add": 0, "bag_add": 0, "slots_add": 0, "rarity_add": {}, "first_buy_discount": 0,
		"wave_reward_add": 0, "interest": {}, "loss_streak_add": 0, "boss_veins": 0,
		"start_unit_pts": 0, "discard_add": 0, "passives_unlocked": [], "offer_add": 0,
		"dao_van_per_run": 0, "dao_van_per_ket_dan": 0, "leak_block_every": 0,
	}
	for f in BOOL_FLAGS:
		m[f] = false
	return m


## Gộp hiệu ứng của các nút `owned` (id) trong `tree` (dict JSON đã parse). Nút coming_soon bị bỏ qua.
static func mods(tree: Dictionary, owned: Array) -> Dictionary:
	var by_id := {}
	for n in tree.get("nodes", []):
		by_id[n.id] = n
	var m := defaults()
	for id in owned:
		var n: Dictionary = by_id.get(id, {})
		if n.is_empty() or n.get("coming_soon", false):
			continue
		for e in n.get("effects", []):
			_apply(m, e)
	var caps: Dictionary = tree.get("caps", {})
	m.tap_weight = maxi(int(m.tap_weight), int(caps.get("board.weight.tap_min", -999)))
	m.respin_add = mini(int(m.respin_add), int(caps.get("board.respin.max", 99)) - 1)
	m.khac_add = minf(float(m.khac_add), float(caps.get("element.mult.ally.khac", 1.6)) - 1.3)
	return m


static func _add(d: Dictionary, k: String, v: float) -> void:
	d[k] = float(d.get(k, 0.0)) + v


static func _apply(m: Dictionary, e: Dictionary) -> void:
	match String(e.type):
		"start.resource":
			m["start_stones" if e.resource == "linh_thach" else "start_veins"] += int(e.add)
		"cap.resource":
			m["cap_stones" if e.resource == "linh_thach" else "cap_veins"] += int(e.add)
		"board.weight":
			m.tap_weight += int(e.add)
		"board.cost":
			if e.has("wave_first_discount_pct"):
				m.wave_first_spin_discount_pct += int(e.wave_first_discount_pct)
			else:
				m.first_spin_free = true
		"start.item":
			m.start_items.append(String(e.item))
		"merge.bonus":
			m.merge_bonus_first += int(e.add)
		"start.unit":
			m.start_unit += 1
		"start.relic":
			m.start_relic += 1
		"element.mult":
			m.khac_add += float(e.add)
		"sect.stat":
			var st: String = STAT_ALIAS.get(String(e.stat), String(e.stat))
			if not m.sect_stats.has(e.sect):
				m.sect_stats[e.sect] = {}
			_add(m.sect_stats[e.sect], st, float(e.add))
		"stat.all":
			_add(m.all_stats, String(e.stat), float(e.add))
		"board.tam_tai": m.tam_tai_add += int(e.add)
		"board.miss_refund": m.miss_refund += int(e.add)
		"board.respin": m.respin_add += int(e.add)
		"board.qi_need": m.qi_need_add += int(e.add)
		"board.max_combo": m.max_combo_add += int(e.add)
		"shop.refresh_base": m.refresh_base_add += int(e.add)
		"shop.bag": m.bag_add += int(e.add)
		"shop.slots": m.slots_add += int(e.add)
		"shop.rarity": m.rarity_add[e.rarity] = int(m.rarity_add.get(e.rarity, 0)) + int(e.add)
		"shop.first_buy_discount": m.first_buy_discount += int(e.add)
		"econ.wave_reward": m.wave_reward_add += int(e.add)
		"econ.interest": m.interest = {"per": int(e.per), "max": int(e.max)}
		"econ.loss_streak": m.loss_streak_add += int(e.add)
		"econ.boss_veins": m.boss_veins += int(e.add)
		"start.unit_pts": m.start_unit_pts += int(e.add)
		"discard.per_pts": m.discard_add += int(e.add)
		"passive.unlock": m.passives_unlocked.append(String(e.passive))
		"truc_co.offer": m.offer_add += int(e.add)
		"meta.dao_van":
			m.dao_van_per_run += int(e.get("per_run", 0))
			m.dao_van_per_ket_dan += int(e.get("per_ket_dan", 0))
		"rule.flag":
			var f: String = e.flag
			match f:
				"choose_starter_element": m.choose_starter_el = true
				"block_first_leak": m.block_first_leak = true
				"low_hp_heal_mult": m.low_hp_heal_mult = maxf(m.low_hp_heal_mult, float(e.mul))
				"revive_first_fallen": m.revive_first = maxf(m.revive_first, float(e.hp_pct))
				"khac_kill_burst": m.khac_burst += float(e.dmg)
				"leak_block_every": m.leak_block_every = int(e.waves)
				_:
					if BOOL_FLAGS.has(f):
						m[f] = true


const SECT_NAME := {"the": "Thể tu", "kiem": "Kiếm tu", "loi": "Lôi phù", "dan": "Đan sư"}
const STAT_LABEL := {"hp": "HP", "atk": "Công", "aspd_pct": "Tốc đánh", "range": "Tầm", "heal": "Hồi máu", "slow": "Làm chậm", "dr": "Giảm sát thương nhận"}


## Dòng tóm tắt "Áp dụng cho ván kế": [[nhãn, giá trị]].
static func summary(m: Dictionary) -> Array:
	var out := []
	if m.start_stones: out.append(["Linh thạch khởi đầu", "+%d" % m.start_stones])
	if m.cap_stones: out.append(["Giới hạn linh thạch", "+%d" % m.cap_stones])
	if m.start_veins: out.append(["Linh mạch khởi đầu & tối đa", "+%d" % m.start_veins])
	if m.tap_weight: out.append(["Trọng số Tạp khí", "%d" % m.tap_weight])
	if m.first_spin_free: out.append(["Khai quẻ đầu miễn phí", "✓"])
	if m.wave_first_spin_discount_pct: out.append(["Lần khai quẻ đầu mỗi đợt", "−%d%%" % m.wave_first_spin_discount_pct])
	if m.tam_tai_add: out.append(["Tam Tài", "+%d linh thạch" % m.tam_tai_add])
	if m.miss_refund: out.append(["Khai quẻ trượt hoàn", "%d linh thạch" % m.miss_refund])
	if m.respin_add: out.append(["Lượt xoay lại mỗi đợt", "%d" % (1 + m.respin_add)])
	if m.qi_need_add: out.append(["Khí vận cần trượt", "%d lần" % m.qi_need_add])
	if m.max_combo_add: out.append(["Combo tối đa", "+%d lần rơi" % m.max_combo_add])
	if m.refresh_base_add: out.append(["Giá làm mới Phường Thị", "%d" % m.refresh_base_add])
	if m.bag_add: out.append(["Sức chứa túi đan", "+%d" % m.bag_add])
	if m.slots_add: out.append(["Ô hàng Phường Thị", "+%d" % m.slots_add])
	if m.rarity_add.get("hiem", 0): out.append(["Trọng số hàng hiếm", "+%d" % m.rarity_add.hiem])
	if m.first_buy_discount: out.append(["Món mua đầu mỗi đợt", "−%d" % m.first_buy_discount])
	if m.wave_reward_add: out.append(["Thưởng đợt", "+%d" % m.wave_reward_add])
	if not m.interest.is_empty(): out.append(["Lãi cuối đợt", "+1 / %d (tối đa %d)" % [m.interest.per, m.interest.max]])
	if m.loss_streak_add: out.append(["Phụ thu chuỗi thua", "+%d mỗi mức" % m.loss_streak_add])
	if m.boss_veins: out.append(["Thắng boss hồi linh mạch", "+%d" % m.boss_veins])
	if m.start_unit: out.append(["Đệ tử khởi đầu", "+%d" % m.start_unit])
	if m.start_unit_pts: out.append(["Tu vi đệ tử khởi đầu", "+%d" % m.start_unit_pts])
	if m.choose_starter_el: out.append(["Đệ tử khởi đầu mang linh căn khắc yêu đợt 1", "✓"])
	if not m.start_items.is_empty(): out.append(["Túi đan khởi đầu", "+%d" % m.start_items.size()])
	if m.start_relic: out.append(["Pháp bảo khởi đầu", "+%d" % m.start_relic])
	if m.discard_add: out.append(["Phế bỏ mỗi tu vi", "+%d linh thạch" % m.discard_add])
	if m.merge_bonus_first: out.append(["Hợp thành đầu tiên", "+%d tu vi" % m.merge_bonus_first])
	if m.block_first_leak: out.append(["Lần thua trận đầu chỉ mất nửa máu", "✓" if not m.leak_block_every else "mỗi %d đợt" % m.leak_block_every])
	if m.low_hp_heal_mult > 1.0: out.append(["Hồi máu khi dưới 30% HP", "×%d" % int(m.low_hp_heal_mult)])
	if m.revive_first > 0.0: out.append(["Hồi sinh đệ tử đầu tiên / đợt", "%d%%" % int(m.revive_first * 100)])
	for s in m.sect_stats:
		for st in m.sect_stats[s]:
			var v: float = m.sect_stats[s][st]
			var txt := "+%d%%" % roundi(v * 100) if st in ["slow", "dr"] else ("+%d%%" % roundi(v) if st == "aspd_pct" else ("+%s" % str(v) if st == "range" else "+%d" % roundi(v)))
			out.append(["%s %s" % [STAT_LABEL.get(st, st), SECT_NAME.get(s, s)], txt])
	for st in m.all_stats:
		var lab: String = {"hp": "HP mọi đệ tử", "hp_pct": "HP mọi đệ tử", "atk_pct": "Sát thương mọi đệ tử"}.get(st, st)
		out.append([lab, ("+%d%%" if st.ends_with("_pct") else "+%d") % roundi(m.all_stats[st])])
	if m.khac_add: out.append(["Hệ số khắc", "+%.2f" % m.khac_add])
	if m.khac_burst: out.append(["Nổ khi hạ bằng đòn khắc", "%d" % int(m.khac_burst)])
	if not m.passives_unlocked.is_empty(): out.append(["Bị động mới đã mở", "%d" % m.passives_unlocked.size()])
	if m.offer_add: out.append(["Lựa chọn khi Trúc Cơ", "+%d" % m.offer_add])
	if m.dao_van_per_run: out.append(["Đạo Vận mỗi ván", "+%d" % m.dao_van_per_run])
	if m.dao_van_per_ket_dan: out.append(["Đạo Vận mỗi Kết Đan", "+%d" % m.dao_van_per_ket_dan])
	var choice_names := {"respin_row": "Xoay lại hàng", "favored_sect": "Chọn môn ưu tiên", "preview_col": "Xem trước cột", "hold_col": "Giữ cột",
		"first_refresh_free": "Làm mới đầu đợt miễn phí", "shop_hold": "Ký gửi hàng", "sell_pill": "Bán đan", "shop_unit_khac": "Đệ tử bán khắc yêu",
		"boss_free_rare": "Món hiếm miễn phí sau boss", "choose_starter_sect": "Chọn môn khởi đầu", "change_element": "Đổi linh căn",
		"truyen_cong": "Truyền Công", "offer_reroll": "Rút lại bảng chọn", "cross_merge_two": "Hợp khác môn học 2 bị động"}
	for f in BOOL_FLAGS:
		if m[f]:
			out.append([choice_names[f], "✓"])
	return out
```

- [ ] **Step 4: `meta.gd` gọi sang.** Thêm `const TreeEffects = preload("res://scripts/tree_effects.gd")` ở đầu; thay toàn bộ thân `mods()` và `summary()`:

```gdscript
## Gộp hiệu ứng của mọi nút đã mở thành bộ modifier cho một ván (xem tree_effects.gd).
func mods() -> Dictionary:
	return TreeEffects.mods(tree, owned)


## Dòng tóm tắt "Áp dụng cho ván kế".
func summary() -> Array:
	return TreeEffects.summary(mods())
```

- [ ] **Step 5: `game.gd` đọc `sect_stats`/`all_stats`.** Thêm hai hàm (đặt trước `pts_mult`) và thay 5 hàm chỉ số:

```gdscript
## Chỉ số cộng thêm từ cây cho môn của u (stat: hp, atk, aspd_pct, range, heal, slow, dr).
func sect_stat(u, stat: String) -> float:
	return float(mods.get("sect_stats", {}).get(u.sect, {}).get(stat, 0.0))


## Chỉ số cộng thêm từ cây cho mọi đệ tử (hp, hp_pct, atk_pct).
func all_stat(stat: String) -> float:
	return float(mods.get("all_stats", {}).get(stat, 0.0))


func u_max_hp(u) -> float:
	var h: float = VK.SECT[u.sect].hp + float(skill_bonus(u, "hp")) + sect_stat(u, "hp") + all_stat("hp")
	h *= pts_mult(u)
	if u.realm >= 2:
		h *= 1.25
	return h * (1.0 + shop.eff("hp_pct", u.sect) / 100.0) * (1.0 + all_stat("hp_pct") / 100.0)


func u_dmg(u) -> float:
	var d: float = VK.SECT[u.sect].dmg + float(skill_bonus(u, "atk")) + sect_stat(u, "atk")
	return d * pts_mult(u) * (1.0 + shop.eff("atk_pct", u.sect) / 100.0) * (1.0 + all_stat("atk_pct") / 100.0)


## Tốc đánh: số đòn mỗi giây (Đan sư: số lần hồi máu mỗi giây).
func u_aspd(u) -> float:
	var pct := minf(float(VK.FX_CAPS.aspd_pct), float(skill_bonus(u, "aspd_pct")) + sect_stat(u, "aspd_pct"))
	return float(VK.SECT[u.sect].aspd) * (1.0 + pct / 100.0) * (1.0 + shop.eff("aspd_pct", u.sect) / 100.0)


## Tầm đánh (ô trên sân, đo theo khoảng cách thẳng cả ngang lẫn độ sâu).
func u_range(u) -> float:
	return float(VK.SECT[u.sect].range) + shop.eff("range_add", u.sect) + sect_stat(u, "range")


func u_heal(u) -> float:
	var raw_heal := VK.DAN_HEAL_BASE + float(skill_bonus(u, "heal")) + sect_stat(u, "heal")
	return raw_heal * pts_mult(u) * (1.0 + shop.eff("heal_pct") / 100.0) * VK.DAN_HEAL_MULT
```

- [ ] **Step 6: `battle.gd` + `passive_fx.gd`.** Trong `battle.gd`, dòng làm chậm Lôi phù trong vòng đánh thường, thay `float(m.get("loi_slow", 0.0))` bằng `g.sect_stat(u.u, "slow")`. Trong `Battle._init`, dict `f` của mỗi đệ tử thêm khoá `"dr_base": g.sect_stat(u, "dr"),`. Trong `passive_fx.gd`, hàm tính sát thương nhận (khối `var dr := 0.0` … `if dr > 0.0:`), thêm ngay sau `var dr := 0.0`:

```gdscript
	dr += float(tgt.get("dr_base", 0.0)) # giảm sát thương thường trực từ cây (Kim Cốt)
```

- [ ] **Step 7: Kiểm tra không còn khoá cũ.**
  Run: `grep -rn "the_hp\|kiem_dmg\|dan_heal\|loi_slow" godot/scripts godot/tests`
  Expected: không có kết quả.

- [ ] **Step 8: Chạy test.**
  Run: `"$G" --headless --path godot -s res://tests/sim_test.gd 2>&1 | grep -E "FAIL|FAILS"` và `passive_test.gd`
  Expected: `FAILS: 0`, `0 FAIL`.

- [ ] **Step 9: Commit.**
```bash
git add godot/scripts/tree_effects.gd godot/scripts/meta.gd godot/scripts/game.gd godot/scripts/battle.gd godot/scripts/passive_fx.gd godot/tests/sim_test.gd
git commit -m "feat(cây): tách gộp hiệu ứng sang tree_effects.gd, chỉ số theo môn tổng quát"
```

---

### Task 2: `skill_tree.json` v3 + meta `soon` + vị trí tự tính

**Files:**
- Modify: `godot/data/skill_tree.json` (viết lại), `godot/scripts/meta.gd`, `godot/scripts/tree_view.gd`, `godot/tests/sim_test.gd` (khối "Cây kĩ năng" cũ), `godot/tests/ui_test.gd`
- Test: `sim_test.gd`, `ui_test.gd`

- [ ] **Step 1: Test cấu trúc (hỏng).** Thêm vào `sim_test.gd` hàm và gọi ngay sau `test_tree_effects()`:

```gdscript
func test_tree_v3_data() -> void:
	print("== Cây truyền thừa v3: dữ liệu")
	var mt = Meta.new("")
	check(int(mt.tree.version) == 3, "skill_tree.json version 3")
	var buy := 0
	var soon := 0
	var cost := 0
	for n in mt.tree.nodes:
		if n.id == "goc":
			continue
		if n.get("coming_soon", false):
			soon += 1
		else:
			buy += 1
			cost += int(n.cost)
	check(buy == 79 and soon == 9, "79 nút mua được + 9 Sắp có (%d / %d)" % [buy, soon])
	check(cost == 386, "Tổng giá 386 Đạo Vận (%d)" % cost)
	check(mt.regions.size() == 8, "Gốc + 7 nhánh")
	var ids := {}
	var dup := false
	var req_ok := true
	var reg_ok := true
	for n in mt.tree.nodes:
		dup = dup or ids.has(n.id)
		ids[n.id] = true
		reg_ok = reg_ok and mt.regions.has(n.region)
		var r: Dictionary = n.requires
		for x in r.get("all", r.get("any", [])):
			req_ok = req_ok and mt.nodes.has(x)
	check(not dup, "Id nút duy nhất")
	check(req_ok, "requires trỏ tới nút có thật")
	check(reg_ok, "region hợp lệ")
	# mọi nút đi tới được từ gốc (đồ thị yêu cầu không có chu trình)
	var full = Meta.new("")
	full.dao_van = 9999
	var changed := true
	while changed:
		changed = false
		for n in full.tree.nodes:
			if full.unlock(n.id):
				changed = true
	check(full.owned.size() == 80, "Mở hết được 79 nút + gốc (%d)" % full.owned.size())
	check(full.spent() == 386, "spent() = 386")
	check(full.state("kn.kiep_1") == "soon" and not full.can_unlock("kn.kiep_1"), "Nút Sắp có: trạng thái soon, không mua được")
	# hồ sơ v2: 21 id cũ
	var p := "user://test_profile_v2.json"
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(JSON.stringify({"dao_van": 5, "owned": ["goc", "kim.tu_bao", "kim.linh_kho", "moc.ngo_tinh", "hoa.phong_nhan", "khong_ton_tai", "kn.kiep_1"]}))
	f.close()
	var old = Meta.new(p)
	check(old.owned == ["goc", "kim.tu_bao", "kim.linh_kho", "moc.ngo_tinh", "hoa.phong_nhan"], "Hồ sơ v2 đọc đúng, bỏ id lạ và id Sắp có")
	check(old.spent() == 2 + 3 + 3 + 2, "spent() khớp giá cũ")
	DirAccess.remove_absolute(p)
	# nút ◇ đánh dấu kind = choice
	var choice := 0
	for n in mt.tree.nodes:
		if n.get("kind", "") == "choice":
			choice += 1
	check(choice == 18, "18 nút lựa chọn (◇) (%d)" % choice)
```

- [ ] **Step 2: Sửa khối test cây cũ trong `_init`** (vì yêu cầu nút đổi). Thay toàn bộ hai khối `print("== Cây kĩ năng")` và `print("== Cây kĩ năng: nút tài nguyên đã giảm")` bằng:

```gdscript
	print("== Cây kĩ năng")
	var mt = Meta.new("")
	mt.dao_van = 100
	check(not mt.can_unlock("kim.linh_kho"), "Chưa mở Tụ Bảo thì không mở Linh Khố")
	check(mt.unlock("kim.tu_bao") and mt.unlock("kim.linh_kho"), "Mở theo thứ tự")
	check(not mt.can_unlock("kim.dai_dien"), "Đại Diễn cần Tam Tài hoặc Hoàn Khí")
	mt.unlock("tho.dia_mach")
	mt.unlock("moc.ngo_tinh")
	var g4 = Game.new(5, mt.mods())
	check(g4.stones == 51 and g4.stone_cap == 14, "Tụ Bảo + Linh Khố: 51 linh thạch, giới hạn 14")
	check(g4.veins == 11 and g4.vein_max == 11, "Địa Mạch: linh mạch 11")
	var m1 = g4.make_unit("loi")
	var m2 = g4.make_unit("loi")
	g4.units.append_array([m1, m2])
	var mpre: Dictionary = g4.merge_preview(m1.id, m2.id)
	g4.merge(m1.id, m2.id)
	check(m1.pts == 3 and mpre.pts_to == 3, "Ngộ Tính: lần hợp thành đầu +1 tu vi (xem trước tính cả thưởng)")
	mt.reset_tree()
	check(mt.owned.size() == 1 and mt.dao_van == 100, "Tẩy Tủy hoàn đủ Đạo Vận")

	print("== Cây kĩ năng: nút tài nguyên")
	var mm = Meta.new("")
	mm.dao_van = 100
	for id in ["kim.tu_bao", "tho.dia_mach", "moc.tang_kinh_mo_rong", "pt.lam_moi_re", "pt.tui_dan", "moc.song_tu"]:
		check(mm.unlock(id), "Mở được %s" % id)
	var gm = Game.new(6, mm.mods())
	check(gm.veins == 12 and gm.vein_max == 12, "Địa Mạch + Thanh Mộc Hộ Mạch: linh mạch 12")
	check(gm.shop.bag.size() == 1 and gm.shop.bag[0].id == "tay_tuy_dan", "Song Tu: túi đan có sẵn 1 Tẩy Tủy Đan")
	var mk = Meta.new("")
	mk.dao_van = 100
	for id in ["kim.thien_co", "tc.tam_tai", "kim.dai_dien"]:
		check(mk.unlock(id), "Mở được %s" % id)
	var gdd = Game.new(7, mk.mods())
	check(gdd.spin_cost() == 8, "Đại Diễn: lần khai quẻ đầu mỗi đợt −20% (10 → 8)")
	gdd.spin()
	check(gdd.spin_cost() == Game.SPIN_BASE + Game.SPIN_STEP, "Đại Diễn: lần quay sau trong đợt giá đủ")
	gdd.veins = 99
	gdd.finish_wave("lose")
	check(gdd.spin_cost() == 8, "Đại Diễn: sang đợt mới lại được giảm")
```

  Lưu ý: test `g4.veins == 11` giả định `VK.VEIN_MAX` = 10 như hiện tại; giữ nguyên.

- [ ] **Step 3: Test vị trí trong `ui_test.gd` (hỏng).** Thêm `const TreeView = preload("res://scripts/tree_view.gd")` và `const Meta = preload("res://scripts/meta.gd")`; thêm khối trong `_init` trước dòng in kết quả:

```gdscript
	print("== Cây truyền thừa: vị trí tự tính")
	var mt = Meta.new("")
	check(TreeView.layout_pos(-90.0, 1.0, 0.0).is_equal_approx(TreeView.CENTER + Vector2(0, -115)), "ring 1, lane 0 ở thẳng trên tâm, bán kính 115")
	var r3: float = TreeView.CENTER.distance_to(TreeView.layout_pos(0.0, 3.0, 1.5))
	check(is_equal_approx(r3, 115.0 + 2.0 * 90.0), "Bán kính ring 3 = 295, không đổi theo lane")
	var pts := []
	for n in mt.tree.nodes:
		pts.append([n.id, TreeView.pos_of(n, mt.regions)])
	var min_d := 1e9
	var pair := ""
	for i in pts.size():
		for j in range(i + 1, pts.size()):
			var d: float = pts[i][1].distance_to(pts[j][1])
			if d < min_d:
				min_d = d
				pair = "%s ~ %s" % [pts[i][0], pts[j][0]]
	check(min_d >= 64.0, "Không hai nút nào cách nhau < 64 px (gần nhất %.1f: %s)" % [min_d, pair])
```

- [ ] **Step 4: Chạy để thấy hỏng.** `sim_test`: FAIL `version 3`…; `ui_test`: lỗi `layout_pos` không tồn tại.

- [ ] **Step 5: Viết lại `godot/data/skill_tree.json`** đúng nội dung sau (mỗi nút một dòng; `icon` của nút mới để `""` → vẽ `glyph`):

```json
{
  "version": 3,
  "layout": {"type": "radial_auto", "center": [440, 340], "ring0": 115, "ring_step": 90, "lane_px": 72},
  "regions": [
    {"id": "goc", "name": "Nhập Môn", "color": "#D4A64A"},
    {"id": "thien_co", "name": "Thiên Cơ", "desc": "Gieo quẻ", "angle": -90, "color": "#E0C25A"},
    {"id": "phuong_thi", "name": "Phường Thị", "desc": "Hàng hoá · túi đan", "angle": -38.571, "color": "#D98C3F"},
    {"id": "can_cot", "name": "Căn Cốt", "desc": "Chỉ số theo môn", "angle": 12.857, "color": "#E8574A"},
    {"id": "cong_phap", "name": "Công Pháp", "desc": "Bị động · tương khắc", "angle": 64.286, "color": "#5CB85C"},
    {"id": "tong_mon", "name": "Tông Môn", "desc": "Đệ tử khởi đầu · nhân vật", "angle": 115.714, "color": "#4AA3E8"},
    {"id": "ho_son", "name": "Hộ Sơn", "desc": "Tài nguyên · sống còn", "angle": 167.143, "color": "#C08A52"},
    {"id": "kiep_nan", "name": "Kiếp Nạn", "desc": "Độ khó", "angle": 218.571, "color": "#8E7AB5"}
  ],
  "caps": {"board.cost.discount_pct": 50, "element.mult.ally.khac": 1.6, "board.weight.tap_min": -6, "board.respin.max": 2},
  "nodes": [
    {"id": "goc", "name": "Nhập Môn", "region": "goc", "tier": "dai", "cost": 0, "requires": {}, "icon": "nhap_mon", "glyph": "门", "effects": [], "desc": "Gốc"},

    {"id": "kim.thien_co", "name": "Thiên Cơ", "region": "thien_co", "tier": "tieu", "cost": 4, "ring": 1, "lane": 0, "requires": {"any": ["goc"]}, "icon": "thien_co", "glyph": "机", "effects": [{"type": "board.weight", "symbol": "tap", "add": -3}], "desc": "Tạp khí −3"},
    {"id": "tc.tam_tai", "name": "Tam Tài Linh Ứng", "region": "thien_co", "tier": "tieu", "cost": 3, "ring": 2, "lane": -0.6, "requires": {"any": ["kim.thien_co"]}, "icon": "", "glyph": "三", "effects": [{"type": "board.tam_tai", "add": 3}], "desc": "Tam Tài +3 linh thạch"},
    {"id": "tc.tap_hoan", "name": "Hoàn Khí", "region": "thien_co", "tier": "tieu", "cost": 3, "ring": 2, "lane": 0.6, "requires": {"any": ["kim.thien_co"]}, "icon": "", "glyph": "还", "effects": [{"type": "board.miss_refund", "add": 2}], "desc": "Khai quẻ trượt hoàn 2 linh thạch"},
    {"id": "tc.xoay_them", "name": "Tái Chuyển", "region": "thien_co", "tier": "trung", "cost": 5, "ring": 3, "lane": -1, "requires": {"any": ["tc.tam_tai"]}, "icon": "", "glyph": "转", "effects": [{"type": "board.respin", "add": 1}], "desc": "+1 lượt xoay lại mỗi đợt"},
    {"id": "kim.dai_dien", "name": "Đại Diễn", "region": "thien_co", "tier": "trung", "cost": 6, "ring": 3, "lane": 0, "requires": {"any": ["tc.tam_tai", "tc.tap_hoan"]}, "icon": "dai_dien", "glyph": "衍", "effects": [{"type": "board.cost", "wave_first_discount_pct": 20}], "desc": "Lần khai quẻ đầu mỗi đợt −20% giá"},
    {"id": "tc.khi_van", "name": "Khí Vận Hanh Thông", "region": "thien_co", "tier": "trung", "cost": 5, "ring": 3, "lane": 1, "requires": {"any": ["tc.tap_hoan"]}, "icon": "", "glyph": "运", "effects": [{"type": "board.qi_need", "add": -1}], "desc": "Khí vận cần ít hơn 1 lần trượt"},
    {"id": "tc.xoay_hang", "name": "Hoành Chuyển", "region": "thien_co", "tier": "trung", "kind": "choice", "cost": 5, "ring": 4, "lane": -1, "requires": {"any": ["tc.xoay_them"]}, "icon": "", "glyph": "横", "effects": [{"type": "rule.flag", "flag": "respin_row"}], "desc": "Xoay lại được cả một hàng"},
    {"id": "tc.thien_co_2", "name": "Thiên Cơ II", "region": "thien_co", "tier": "trung", "cost": 5, "ring": 4, "lane": 0, "requires": {"any": ["kim.dai_dien"]}, "icon": "", "glyph": "玄", "effects": [{"type": "board.weight", "symbol": "tap", "add": -3}], "desc": "Tạp khí thêm −3 (trần −6)"},
    {"id": "tc.xem_truoc", "name": "Tiên Tri", "region": "thien_co", "tier": "trung", "kind": "choice", "cost": 5, "ring": 4, "lane": 1, "requires": {"any": ["tc.khi_van"]}, "icon": "", "glyph": "知", "effects": [{"type": "rule.flag", "flag": "preview_col"}], "desc": "Thấy trước cột trái của lần khai quẻ kế"},
    {"id": "tc.chu_mon", "name": "Chủ Môn", "region": "thien_co", "tier": "trung", "kind": "choice", "cost": 8, "ring": 5, "lane": -1, "requires": {"any": ["tc.xoay_hang", "tc.thien_co_2"]}, "icon": "", "glyph": "主", "effects": [{"type": "rule.flag", "flag": "favored_sect"}], "desc": "Mỗi đợt chọn 1 môn ưu tiên: trọng số +30%"},
    {"id": "tc.combo", "name": "Liên Hoàn", "region": "thien_co", "tier": "trung", "cost": 8, "ring": 5, "lane": 1, "requires": {"any": ["tc.thien_co_2", "tc.xem_truoc"]}, "icon": "", "glyph": "连", "effects": [{"type": "board.max_combo", "add": 1}], "desc": "Combo tối đa 2 → 3 lần rơi"},
    {"id": "tc.giu_cot", "name": "Định Quẻ", "region": "thien_co", "tier": "dai", "kind": "choice", "cost": 10, "ring": 6, "lane": 0, "requires": {"all": ["tc.chu_mon", "tc.combo"]}, "icon": "", "glyph": "定", "effects": [{"type": "rule.flag", "flag": "hold_col"}], "desc": "Giữ nguyên 1 cột khi khai quẻ (giá +5)"},

    {"id": "pt.lam_moi_re", "name": "Thương Lộ", "region": "phuong_thi", "tier": "tieu", "cost": 3, "ring": 1, "lane": 0, "requires": {"any": ["goc"]}, "icon": "", "glyph": "商", "effects": [{"type": "shop.refresh_base", "add": -1}], "desc": "Giá làm mới 3 → 2"},
    {"id": "pt.tui_dan", "name": "Càn Khôn Đại", "region": "phuong_thi", "tier": "tieu", "cost": 3, "ring": 2, "lane": -0.6, "requires": {"any": ["pt.lam_moi_re"]}, "icon": "", "glyph": "袋", "effects": [{"type": "shop.bag", "add": 1}], "desc": "Túi đan 3 → 4"},
    {"id": "pt.ban_dan", "name": "Đan Thương", "region": "phuong_thi", "tier": "tieu", "kind": "choice", "cost": 3, "ring": 2, "lane": 0.6, "requires": {"any": ["pt.lam_moi_re"]}, "icon": "", "glyph": "卖", "effects": [{"type": "rule.flag", "flag": "sell_pill"}], "desc": "Bán đan trong túi lấy 50% giá"},
    {"id": "moc.song_tu", "name": "Song Tu", "region": "phuong_thi", "tier": "trung", "cost": 6, "ring": 3, "lane": -1, "requires": {"any": ["pt.tui_dan"]}, "icon": "song_tu", "glyph": "双", "effects": [{"type": "start.item", "item": "tay_tuy_dan"}], "desc": "Túi đan có sẵn 1 Tẩy Tủy Đan (+1 tu vi)"},
    {"id": "pt.lam_moi_free", "name": "Tân Hoá", "region": "phuong_thi", "tier": "trung", "cost": 5, "ring": 3, "lane": 0, "requires": {"any": ["pt.tui_dan", "pt.ban_dan"]}, "icon": "", "glyph": "新", "effects": [{"type": "rule.flag", "flag": "first_refresh_free"}], "desc": "Lần làm mới đầu mỗi đợt miễn phí"},
    {"id": "pt.khach_quen", "name": "Khách Quen", "region": "phuong_thi", "tier": "trung", "cost": 5, "ring": 3, "lane": 1, "requires": {"any": ["pt.ban_dan"]}, "icon": "", "glyph": "客", "effects": [{"type": "shop.first_buy_discount", "add": 2}], "desc": "Món mua đầu tiên mỗi đợt −2"},
    {"id": "pt.giu_hang", "name": "Ký Gửi", "region": "phuong_thi", "tier": "trung", "kind": "choice", "cost": 5, "ring": 4, "lane": -1, "requires": {"any": ["moc.song_tu"]}, "icon": "", "glyph": "寄", "effects": [{"type": "rule.flag", "flag": "shop_hold"}], "desc": "Giữ 1 món chưa mua sang đợt sau"},
    {"id": "pt.hang_hiem", "name": "Bảo Các", "region": "phuong_thi", "tier": "trung", "cost": 5, "ring": 4, "lane": 0, "requires": {"any": ["pt.lam_moi_free"]}, "icon": "", "glyph": "宝", "effects": [{"type": "shop.rarity", "rarity": "hiem", "add": 1}], "desc": "Trọng số hàng hiếm 1 → 2"},
    {"id": "pt.thuong_hoi", "name": "Thương Hội", "region": "phuong_thi", "tier": "trung", "cost": 5, "ring": 4, "lane": 1, "requires": {"any": ["pt.khach_quen"]}, "icon": "", "glyph": "会", "effects": [{"type": "econ.wave_reward", "add": 2}], "desc": "Thưởng đợt +2"},
    {"id": "pt.o_hang", "name": "Đại Thị", "region": "phuong_thi", "tier": "trung", "cost": 8, "ring": 5, "lane": -1, "requires": {"any": ["pt.giu_hang", "pt.hang_hiem"]}, "icon": "", "glyph": "市", "effects": [{"type": "shop.slots", "add": 1}], "desc": "4 → 5 ô hàng"},
    {"id": "pt.de_tu_khac", "name": "Tuyển Tú", "region": "phuong_thi", "tier": "trung", "cost": 5, "ring": 5, "lane": 1, "requires": {"any": ["pt.hang_hiem", "pt.thuong_hoi"]}, "icon": "", "glyph": "选", "effects": [{"type": "rule.flag", "flag": "shop_unit_khac"}], "desc": "Đệ tử bán ở Phường Thị khắc yêu đợt tới"},
    {"id": "pt.dai_thuong", "name": "Vạn Bảo Lâu", "region": "phuong_thi", "tier": "dai", "cost": 10, "ring": 6, "lane": 0, "requires": {"all": ["pt.o_hang", "pt.de_tu_khac"]}, "icon": "", "glyph": "楼", "effects": [{"type": "rule.flag", "flag": "boss_free_rare"}], "desc": "Sau mỗi đợt boss: 1 món hiếm miễn phí"},
    {"id": "pt.mo_phap_bao", "name": "Pháp Bảo Các", "region": "phuong_thi", "tier": "trung", "coming_soon": true, "cost": 8, "ring": 5, "lane": 0, "requires": {"any": ["pt.hang_hiem"]}, "icon": "", "glyph": "器", "effects": [], "desc": "Mở nhóm Pháp Bảo mới trong Phường Thị"},
    {"id": "pt.mo_bua_hiem", "name": "Phù Lục Đường", "region": "phuong_thi", "tier": "trung", "coming_soon": true, "cost": 6, "ring": 6, "lane": -2, "requires": {"any": ["pt.o_hang"]}, "icon": "", "glyph": "符", "effects": [], "desc": "Mở bùa hiếm mới"},
    {"id": "pt.mo_dan_hiem", "name": "Đan Đỉnh Phòng", "region": "phuong_thi", "tier": "trung", "coming_soon": true, "cost": 6, "ring": 6, "lane": 2, "requires": {"any": ["pt.de_tu_khac"]}, "icon": "", "glyph": "鼎", "effects": [], "desc": "Mở đan hiếm mới"},

    {"id": "cc.luyen_the", "name": "Luyện Thể", "region": "can_cot", "tier": "tieu", "cost": 2, "ring": 1, "lane": 0, "requires": {"any": ["goc"]}, "icon": "", "glyph": "练", "effects": [{"type": "stat.all", "stat": "hp", "add": 3}], "desc": "Mọi đệ tử HP +3"},
    {"id": "tho.ban_thach", "name": "Bàn Thạch", "region": "can_cot", "tier": "tieu", "cost": 3, "ring": 3, "lane": -1.5, "requires": {"any": ["cc.luyen_the"]}, "icon": "ban_thach", "glyph": "磐", "effects": [{"type": "sect.stat", "sect": "the", "stat": "hp", "add": 8}], "desc": "Thể tu HP +8"},
    {"id": "cc.the_cong", "name": "Thiết Quyền", "region": "can_cot", "tier": "tieu", "cost": 3, "ring": 4, "lane": -1.5, "requires": {"any": ["tho.ban_thach"]}, "icon": "", "glyph": "拳", "effects": [{"type": "sect.stat", "sect": "the", "stat": "atk", "add": 1}], "desc": "Thể tu công +1"},
    {"id": "cc.the_hp2", "name": "Đồng Bì", "region": "can_cot", "tier": "trung", "cost": 5, "ring": 5, "lane": -1.5, "requires": {"any": ["cc.the_cong"]}, "icon": "", "glyph": "铜", "effects": [{"type": "sect.stat", "sect": "the", "stat": "hp", "add": 8}], "desc": "Thể tu HP +8"},
    {"id": "cc.the_giap", "name": "Kim Cốt", "region": "can_cot", "tier": "trung", "cost": 5, "ring": 6, "lane": -1.5, "requires": {"any": ["cc.the_hp2"]}, "icon": "", "glyph": "骨", "effects": [{"type": "sect.stat", "sect": "the", "stat": "dr", "add": 0.05}], "desc": "Thể tu nhận sát thương −5%"},
    {"id": "hoa.phong_nhan", "name": "Phong Nhận", "region": "can_cot", "tier": "tieu", "cost": 2, "ring": 3, "lane": -0.5, "requires": {"any": ["cc.luyen_the"]}, "icon": "phong_nhan", "glyph": "刃", "effects": [{"type": "sect.stat", "sect": "kiem", "stat": "atk", "add": 1}], "desc": "Kiếm tu công +1"},
    {"id": "cc.kiem_hp", "name": "Kiếm Cốt", "region": "can_cot", "tier": "tieu", "cost": 3, "ring": 4, "lane": -0.5, "requires": {"any": ["hoa.phong_nhan"]}, "icon": "", "glyph": "剑", "effects": [{"type": "sect.stat", "sect": "kiem", "stat": "hp", "add": 6}], "desc": "Kiếm tu HP +6"},
    {"id": "cc.kiem_toc", "name": "Tật Phong", "region": "can_cot", "tier": "trung", "cost": 5, "ring": 5, "lane": -0.5, "requires": {"any": ["cc.kiem_hp"]}, "icon": "", "glyph": "疾", "effects": [{"type": "sect.stat", "sect": "kiem", "stat": "aspd_pct", "add": 8}], "desc": "Kiếm tu tốc đánh +8%"},
    {"id": "cc.kiem_tam", "name": "Kiếm Khí Tung Hoành", "region": "can_cot", "tier": "trung", "cost": 5, "ring": 6, "lane": -0.5, "requires": {"any": ["cc.kiem_toc"]}, "icon": "", "glyph": "纵", "effects": [{"type": "sect.stat", "sect": "kiem", "stat": "range", "add": 0.5}], "desc": "Kiếm tu tầm +0,5"},
    {"id": "hoa.loi_dong", "name": "Lôi Động", "region": "can_cot", "tier": "tieu", "cost": 3, "ring": 3, "lane": 0.5, "requires": {"any": ["cc.luyen_the"]}, "icon": "loi_dong", "glyph": "雷", "effects": [{"type": "sect.stat", "sect": "loi", "stat": "slow", "add": 0.1}], "desc": "Lôi phù làm chậm +10%"},
    {"id": "cc.loi_cong", "name": "Lôi Ấn Tâm", "region": "can_cot", "tier": "tieu", "cost": 3, "ring": 4, "lane": 0.5, "requires": {"any": ["hoa.loi_dong"]}, "icon": "", "glyph": "印", "effects": [{"type": "sect.stat", "sect": "loi", "stat": "atk", "add": 1}], "desc": "Lôi phù công +1"},
    {"id": "cc.loi_hp", "name": "Lôi Thân", "region": "can_cot", "tier": "tieu", "cost": 3, "ring": 5, "lane": 0.5, "requires": {"any": ["cc.loi_cong"]}, "icon": "", "glyph": "身", "effects": [{"type": "sect.stat", "sect": "loi", "stat": "hp", "add": 6}], "desc": "Lôi phù HP +6"},
    {"id": "cc.loi_tam", "name": "Lôi Vực", "region": "can_cot", "tier": "trung", "cost": 5, "ring": 6, "lane": 0.5, "requires": {"any": ["cc.loi_hp"]}, "icon": "", "glyph": "域", "effects": [{"type": "sect.stat", "sect": "loi", "stat": "range", "add": 0.5}], "desc": "Lôi phù tầm +0,5"},
    {"id": "thuy.thanh_tam", "name": "Thanh Tâm", "region": "can_cot", "tier": "tieu", "cost": 2, "ring": 3, "lane": 1.5, "requires": {"any": ["cc.luyen_the"]}, "icon": "thanh_tam", "glyph": "清", "effects": [{"type": "sect.stat", "sect": "dan", "stat": "heal", "add": 1}], "desc": "Đan sư hồi +1"},
    {"id": "thuy.ngoc_dich", "name": "Ngọc Dịch", "region": "can_cot", "tier": "tieu", "cost": 3, "ring": 4, "lane": 1.5, "requires": {"any": ["thuy.thanh_tam"]}, "icon": "ngoc_dich", "glyph": "玉", "effects": [{"type": "sect.stat", "sect": "dan", "stat": "heal", "add": 2}], "desc": "Đan sư hồi +2"},
    {"id": "cc.dan_hp", "name": "Dược Thể", "region": "can_cot", "tier": "tieu", "cost": 3, "ring": 5, "lane": 1.5, "requires": {"any": ["thuy.ngoc_dich"]}, "icon": "", "glyph": "药", "effects": [{"type": "sect.stat", "sect": "dan", "stat": "hp", "add": 6}], "desc": "Đan sư HP +6"},
    {"id": "cc.ton_mon_hp", "name": "Tông Môn Hộ Thể", "region": "can_cot", "tier": "dai", "cost": 10, "ring": 7, "lane": -1, "requires": {"all": ["cc.the_giap", "cc.dan_hp"]}, "icon": "", "glyph": "护", "effects": [{"type": "stat.all", "stat": "hp_pct", "add": 5}], "desc": "Mọi đệ tử HP +5%"},
    {"id": "cc.ton_mon_cong", "name": "Tông Môn Sát Khí", "region": "can_cot", "tier": "dai", "cost": 10, "ring": 7, "lane": 1, "requires": {"all": ["cc.kiem_tam", "cc.loi_tam"]}, "icon": "", "glyph": "杀", "effects": [{"type": "stat.all", "stat": "atk_pct", "add": 5}], "desc": "Mọi đệ tử sát thương +5%"},

    {"id": "moc.ngo_tinh", "name": "Ngộ Tính", "region": "cong_phap", "tier": "tieu", "cost": 3, "ring": 1, "lane": 0, "requires": {"any": ["goc"]}, "icon": "ngo_tinh", "glyph": "悟", "effects": [{"type": "merge.bonus", "add": 1, "once_per_run": true}], "desc": "Hợp thành đầu +1 tu vi"},
    {"id": "cp.bang_chon", "name": "Bác Lãm", "region": "cong_phap", "tier": "trung", "cost": 5, "ring": 2, "lane": -0.6, "requires": {"any": ["moc.ngo_tinh"]}, "icon": "", "glyph": "博", "effects": [{"type": "truc_co.offer", "add": 1}], "desc": "Bảng chọn Trúc Cơ thêm 1 lựa chọn"},
    {"id": "hoa.ngu_hanh_tinh_thong", "name": "Ngũ Hành Tinh Thông", "region": "cong_phap", "tier": "trung", "cost": 4, "ring": 2, "lane": 0.6, "requires": {"any": ["moc.ngo_tinh"]}, "icon": "ngu_hanh_tinh_thong", "glyph": "五", "effects": [{"type": "element.mult", "side": "ally", "case": "khac", "add": 0.05}], "desc": "Khắc ×1,35"},
    {"id": "cp.the_lk", "name": "Truyền: Thiết Sơn Kháo", "region": "cong_phap", "tier": "trung", "kind": "choice", "cost": 4, "ring": 3.5, "lane": -1.5, "requires": {"any": ["cp.bang_chon"]}, "icon": "", "glyph": "山", "effects": [{"type": "passive.unlock", "passive": "the.thiet_son"}], "desc": "Mở bị động Luyện Khí Thể tu: Thiết Sơn Kháo"},
    {"id": "cp.kiem_lk", "name": "Truyền: Phá Giáp Kiếm", "region": "cong_phap", "tier": "trung", "kind": "choice", "cost": 4, "ring": 3.5, "lane": -0.5, "requires": {"any": ["cp.bang_chon"]}, "icon": "", "glyph": "破", "effects": [{"type": "passive.unlock", "passive": "kiem.pha_giap"}], "desc": "Mở bị động Luyện Khí Kiếm tu: Phá Giáp Kiếm"},
    {"id": "cp.loi_lk", "name": "Truyền: Lôi Hỏa Phù", "region": "cong_phap", "tier": "trung", "kind": "choice", "cost": 4, "ring": 3.5, "lane": 0.5, "requires": {"any": ["hoa.ngu_hanh_tinh_thong"]}, "icon": "", "glyph": "火", "effects": [{"type": "passive.unlock", "passive": "loi.loi_hoa"}], "desc": "Mở bị động Luyện Khí Lôi phù: Lôi Hỏa Phù"},
    {"id": "cp.dan_lk", "name": "Truyền: Diệu Đan Bạo Phát", "region": "cong_phap", "tier": "trung", "kind": "choice", "cost": 4, "ring": 3.5, "lane": 1.5, "requires": {"any": ["hoa.ngu_hanh_tinh_thong"]}, "icon": "", "glyph": "妙", "effects": [{"type": "passive.unlock", "passive": "dan.dieu_dan"}], "desc": "Mở bị động Luyện Khí Đan sư: Diệu Đan Bạo Phát"},
    {"id": "cp.the_tc", "name": "Truyền: Hộ Pháp Kim Thân", "region": "cong_phap", "tier": "trung", "kind": "choice", "cost": 6, "ring": 4.5, "lane": -1.5, "requires": {"any": ["cp.the_lk"]}, "icon": "", "glyph": "金", "effects": [{"type": "passive.unlock", "passive": "the.ho_phap"}], "desc": "Mở bị động Trúc Cơ Thể tu: Hộ Pháp Kim Thân"},
    {"id": "cp.kiem_tc", "name": "Truyền: Vạn Hoa Kiếm Trận", "region": "cong_phap", "tier": "trung", "kind": "choice", "cost": 6, "ring": 4.5, "lane": -0.5, "requires": {"any": ["cp.kiem_lk"]}, "icon": "", "glyph": "花", "effects": [{"type": "passive.unlock", "passive": "kiem.van_hoa"}], "desc": "Mở bị động Trúc Cơ Kiếm tu: Vạn Hoa Kiếm Trận"},
    {"id": "cp.loi_tc", "name": "Truyền: Cửu Thiên Lôi Ngục", "region": "cong_phap", "tier": "trung", "kind": "choice", "cost": 6, "ring": 4.5, "lane": 0.5, "requires": {"any": ["cp.loi_lk"]}, "icon": "", "glyph": "狱", "effects": [{"type": "passive.unlock", "passive": "loi.loi_nguc"}], "desc": "Mở bị động Trúc Cơ Lôi phù: Cửu Thiên Lôi Ngục"},
    {"id": "cp.dan_tc", "name": "Truyền: Kim Đan Hộ Thể", "region": "cong_phap", "tier": "trung", "kind": "choice", "cost": 6, "ring": 4.5, "lane": 1.5, "requires": {"any": ["cp.dan_lk"]}, "icon": "", "glyph": "丹", "effects": [{"type": "passive.unlock", "passive": "dan.kim_dan"}], "desc": "Mở bị động Trúc Cơ Đan sư: Kim Đan Hộ Thể"},
    {"id": "cp.chon_lai", "name": "Tái Ngộ", "region": "cong_phap", "tier": "trung", "kind": "choice", "cost": 5, "ring": 5.5, "lane": -1, "requires": {"any": ["cp.the_tc", "cp.kiem_tc"]}, "icon": "", "glyph": "再", "effects": [{"type": "rule.flag", "flag": "offer_reroll"}], "desc": "Mỗi ván 1 lần: rút lại bảng chọn Trúc Cơ"},
    {"id": "hoa.phan_thien", "name": "Phần Thiên", "region": "cong_phap", "tier": "trung", "cost": 6, "ring": 5.5, "lane": 1, "requires": {"any": ["cp.loi_tc", "cp.dan_tc"]}, "icon": "phan_thien", "glyph": "焚", "effects": [{"type": "rule.flag", "flag": "khac_kill_burst", "dmg": 6, "radius": 1}], "desc": "Hạ bằng đòn khắc → nổ 6"},
    {"id": "cp.hop_hai", "name": "Song Truyền", "region": "cong_phap", "tier": "dai", "cost": 8, "ring": 6.5, "lane": 0, "requires": {"all": ["cp.chon_lai", "hoa.phan_thien"]}, "icon": "", "glyph": "传", "effects": [{"type": "rule.flag", "flag": "cross_merge_two"}], "desc": "Hợp thành khác môn: học 2 bị động"},

    {"id": "tm.them_de_tu", "name": "Thu Đồ", "region": "tong_mon", "tier": "trung", "cost": 5, "ring": 1, "lane": 0, "requires": {"any": ["goc"]}, "icon": "", "glyph": "徒", "effects": [{"type": "start.unit"}], "desc": "+1 đệ tử Luyện Khí khởi đầu"},
    {"id": "moc.can_cot", "name": "Căn Cốt", "region": "tong_mon", "tier": "tieu", "cost": 2, "ring": 2, "lane": -0.6, "requires": {"any": ["tm.them_de_tu"]}, "icon": "can_cot", "glyph": "根", "effects": [{"type": "rule.flag", "flag": "choose_starter_element"}], "desc": "Đệ tử khởi đầu khắc yêu đợt 1"},
    {"id": "tm.chon_mon", "name": "Chọn Truyền Nhân", "region": "tong_mon", "tier": "trung", "kind": "choice", "cost": 5, "ring": 2, "lane": 0.6, "requires": {"any": ["tm.them_de_tu"]}, "icon": "", "glyph": "择", "effects": [{"type": "rule.flag", "flag": "choose_starter_sect"}], "desc": "Chọn môn của đệ tử khởi đầu"},
    {"id": "tm.tu_vi_khoi_dau", "name": "Tiên Thiên", "region": "tong_mon", "tier": "trung", "cost": 5, "ring": 3, "lane": -1, "requires": {"any": ["moc.can_cot"]}, "icon": "", "glyph": "先", "effects": [{"type": "start.unit_pts", "add": 1}], "desc": "Đệ tử khởi đầu tu vi +1"},
    {"id": "tm.phe_bo", "name": "Hoàn Nguyên", "region": "tong_mon", "tier": "tieu", "cost": 3, "ring": 3, "lane": 1, "requires": {"any": ["tm.chon_mon"]}, "icon": "", "glyph": "元", "effects": [{"type": "discard.per_pts", "add": 1}], "desc": "Phế bỏ 3 linh thạch/tu vi"},
    {"id": "tm.ket_dan", "name": "Kết Đan Đạo Quả", "region": "tong_mon", "tier": "trung", "cost": 5, "ring": 4, "lane": -1, "requires": {"any": ["tm.tu_vi_khoi_dau"]}, "icon": "", "glyph": "果", "effects": [{"type": "meta.dao_van", "per_ket_dan": 1}], "desc": "Mỗi Kết Đan +1 Đạo Vận"},
    {"id": "tm.truyen_cong", "name": "Truyền Công", "region": "tong_mon", "tier": "trung", "kind": "choice", "cost": 8, "ring": 4, "lane": 0, "requires": {"any": ["tm.phe_bo"]}, "icon": "", "glyph": "功", "effects": [{"type": "rule.flag", "flag": "truyen_cong"}], "desc": "Phế bỏ: truyền tu vi cho đồng môn"},
    {"id": "tm.doi_linh_can", "name": "Tẩy Linh Căn", "region": "tong_mon", "tier": "trung", "kind": "choice", "cost": 5, "ring": 4, "lane": 1, "requires": {"any": ["tm.phe_bo"]}, "icon": "", "glyph": "洗", "effects": [{"type": "rule.flag", "flag": "change_element"}], "desc": "Mỗi đợt đổi linh căn 1 đệ tử Luyện Khí"},
    {"id": "tm.song_khoi", "name": "Song Môn Khai Sơn", "region": "tong_mon", "tier": "dai", "cost": 10, "ring": 5, "lane": 0, "requires": {"all": ["tm.ket_dan", "tm.doi_linh_can"]}, "icon": "", "glyph": "开", "effects": [{"type": "start.unit"}], "desc": "+1 đệ tử Luyện Khí khởi đầu nữa"},
    {"id": "tm.mon_ngu_thu", "name": "Ngự Thú Tông", "region": "tong_mon", "tier": "dai", "coming_soon": true, "cost": 12, "ring": 6, "lane": -1, "requires": {"any": ["tm.song_khoi"]}, "icon": "", "glyph": "兽", "effects": [], "desc": "Mở môn Ngự Thú sư"},
    {"id": "tm.mon_tran", "name": "Trận Đạo Tông", "region": "tong_mon", "tier": "dai", "coming_soon": true, "cost": 12, "ring": 6, "lane": 0, "requires": {"any": ["tm.song_khoi"]}, "icon": "", "glyph": "阵", "effects": [], "desc": "Mở môn Trận sư"},
    {"id": "tm.mon_khoi_loi", "name": "Khôi Lỗi Tông", "region": "tong_mon", "tier": "dai", "coming_soon": true, "cost": 12, "ring": 6, "lane": 1, "requires": {"any": ["tm.song_khoi"]}, "icon": "", "glyph": "傀", "effects": [], "desc": "Mở môn Khôi Lỗi sư"},

    {"id": "kim.tu_bao", "name": "Tụ Bảo", "region": "ho_son", "tier": "tieu", "cost": 2, "ring": 1, "lane": 0, "requires": {"any": ["goc"]}, "icon": "tu_bao", "glyph": "宝", "effects": [{"type": "start.resource", "resource": "linh_thach", "add": 1}], "desc": "+1 linh thạch khởi đầu"},
    {"id": "tho.dia_mach", "name": "Địa Mạch", "region": "ho_son", "tier": "tieu", "cost": 2, "ring": 2, "lane": -0.6, "requires": {"any": ["kim.tu_bao"]}, "icon": "dia_mach", "glyph": "地", "effects": [{"type": "start.resource", "resource": "linh_mach", "add": 1}, {"type": "cap.resource", "resource": "linh_mach", "add": 1}], "desc": "Linh mạch đầu ván & tối đa +1"},
    {"id": "kim.linh_kho", "name": "Linh Khố", "region": "ho_son", "tier": "trung", "cost": 3, "ring": 2, "lane": 0.6, "requires": {"any": ["kim.tu_bao"]}, "icon": "linh_kho", "glyph": "库", "effects": [{"type": "cap.resource", "resource": "linh_thach", "add": 2}], "desc": "Giới hạn linh thạch +2"},
    {"id": "moc.tang_kinh_mo_rong", "name": "Thanh Mộc Hộ Mạch", "region": "ho_son", "tier": "trung", "cost": 3, "ring": 3, "lane": -1.5, "requires": {"any": ["tho.dia_mach"]}, "icon": "tang_kinh_mo_rong", "glyph": "脈", "effects": [{"type": "start.resource", "resource": "linh_mach", "add": 1}, {"type": "cap.resource", "resource": "linh_mach", "add": 1}], "desc": "Linh mạch đầu ván & tối đa +1"},
    {"id": "tho.ho_son_tran", "name": "Hộ Sơn Trận", "region": "ho_son", "tier": "trung", "cost": 3, "ring": 3, "lane": -0.5, "requires": {"any": ["tho.dia_mach"]}, "icon": "ho_son_tran", "glyph": "护", "effects": [{"type": "rule.flag", "flag": "block_first_leak", "excludes_boss": true}], "desc": "Lần thua đầu chỉ mất nửa máu"},
    {"id": "hs.tu_bao_2", "name": "Tụ Bảo II", "region": "ho_son", "tier": "tieu", "cost": 3, "ring": 3, "lane": 0.5, "requires": {"any": ["kim.linh_kho"]}, "icon": "", "glyph": "聚", "effects": [{"type": "start.resource", "resource": "linh_thach", "add": 5}], "desc": "+5 linh thạch khởi đầu"},
    {"id": "hs.chuoi_thua", "name": "Bại Trung Cầu Thắng", "region": "ho_son", "tier": "tieu", "cost": 3, "ring": 3, "lane": 1.5, "requires": {"any": ["kim.linh_kho"]}, "icon": "", "glyph": "败", "effects": [{"type": "econ.loss_streak", "add": 3}], "desc": "Phụ thu chuỗi thua +3 mỗi mức"},
    {"id": "thuy.hoi_nguyen", "name": "Hồi Nguyên", "region": "ho_son", "tier": "trung", "cost": 3, "ring": 4, "lane": -1.5, "requires": {"any": ["moc.tang_kinh_mo_rong"]}, "icon": "hoi_nguyen", "glyph": "元", "effects": [{"type": "rule.flag", "flag": "low_hp_heal_mult", "threshold": 0.3, "mul": 2}], "desc": "Dưới 30% HP hồi ×2"},
    {"id": "hs.ho_son_2", "name": "Hộ Sơn Đại Trận", "region": "ho_son", "tier": "trung", "cost": 8, "ring": 4, "lane": -0.5, "requires": {"any": ["tho.ho_son_tran"]}, "icon": "", "glyph": "阵", "effects": [{"type": "rule.flag", "flag": "leak_block_every", "waves": 10}], "desc": "Hộ Sơn Trận dùng lại mỗi 10 đợt"},
    {"id": "hs.lai", "name": "Sinh Lợi", "region": "ho_son", "tier": "trung", "cost": 5, "ring": 4, "lane": 0.5, "requires": {"any": ["hs.tu_bao_2"]}, "icon": "", "glyph": "利", "effects": [{"type": "econ.interest", "per": 20, "max": 3}], "desc": "Cuối đợt +1 linh thạch mỗi 20 đang giữ (tối đa 3)"},
    {"id": "hs.hoi_mach_boss", "name": "Trảm Yêu Hồi Mạch", "region": "ho_son", "tier": "trung", "cost": 5, "ring": 4, "lane": 1.5, "requires": {"any": ["hs.chuoi_thua"]}, "icon": "", "glyph": "斩", "effects": [{"type": "econ.boss_veins", "add": 2}], "desc": "Thắng đợt boss hồi 2 linh mạch"},
    {"id": "thuy.bat_diet_dan", "name": "Bất Diệt Đan", "region": "ho_son", "tier": "trung", "cost": 6, "ring": 5, "lane": -1, "requires": {"all": ["thuy.hoi_nguyen", "hs.ho_son_2"]}, "icon": "bat_diet_dan", "glyph": "丹", "effects": [{"type": "rule.flag", "flag": "revive_first_fallen", "hp_pct": 0.3}], "desc": "Hồi sinh 1 lần/đợt"},
    {"id": "tho.tran_son_chi_bao", "name": "Trấn Sơn Chi Bảo", "region": "ho_son", "tier": "trung", "cost": 6, "ring": 5, "lane": 1, "requires": {"all": ["hs.lai", "hs.hoi_mach_boss"]}, "icon": "tran_son_chi_bao", "glyph": "镇", "effects": [{"type": "start.relic", "pool": "all"}], "desc": "Pháp bảo khởi đầu"},
    {"id": "hs.dao_van", "name": "Đạo Tâm", "region": "ho_son", "tier": "dai", "cost": 10, "ring": 6, "lane": 0, "requires": {"all": ["thuy.bat_diet_dan", "tho.tran_son_chi_bao"]}, "icon": "dao_van", "glyph": "道", "effects": [{"type": "meta.dao_van", "per_run": 2}], "desc": "+2 Đạo Vận mỗi ván"},

    {"id": "kn.kiep_1", "name": "Tiểu Kiếp", "region": "kiep_nan", "tier": "trung", "coming_soon": true, "cost": 5, "ring": 1, "lane": 0, "requires": {"any": ["goc"]}, "icon": "", "glyph": "劫", "effects": [], "desc": "Bật độ khó cao hơn, nhận thêm Đạo Vận"},
    {"id": "kn.kiep_2", "name": "Trung Kiếp", "region": "kiep_nan", "tier": "trung", "coming_soon": true, "cost": 8, "ring": 2, "lane": 0, "requires": {"any": ["kn.kiep_1"]}, "icon": "", "glyph": "难", "effects": [], "desc": "Bật độ khó cao hơn, nhận thêm Đạo Vận"},
    {"id": "kn.kiep_3", "name": "Đại Kiếp", "region": "kiep_nan", "tier": "dai", "coming_soon": true, "cost": 12, "ring": 3, "lane": 0, "requires": {"any": ["kn.kiep_2"]}, "icon": "", "glyph": "灾", "effects": [], "desc": "Bật độ khó cao hơn, nhận thêm Đạo Vận"}
  ]
}
```

  Kiểm đếm: Thiên Cơ 12 (4 ◇), Phường Thị 12 (2 ◇) + 3 Sắp có, Căn Cốt 18, Công Pháp 14 (9 ◇), Tông Môn 9 (3 ◇) + 3 Sắp có, Hộ Sơn 14, Kiếp Nạn 3 Sắp có → 79 mua được, 9 Sắp có, 18 ◇. Tổng giá 67 + 63 + 75 + 71 + 48 + 62 = 386.

- [ ] **Step 6: `meta.gd` — trạng thái `soon`, bỏ id lạ.** Sửa `load_profile` (vòng đọc `owned`), `state`, `can_unlock`:

```gdscript
	owned = [ROOT]
	for id in d.get("owned", []):
		if nodes.has(id) and not nodes[id].get("coming_soon", false) and not owned.has(id):
			owned.append(id)
```
  (xoá biến `refund` và dòng `dao_van += refund`).

```gdscript
func is_soon(id: String) -> bool:
	return bool(nodes[id].get("coming_soon", false))


func state(id: String) -> String:
	if owned.has(id):
		return "owned"
	if is_soon(id):
		return "soon"
	return "avail" if reqs_met(id) else "locked"


func can_unlock(id: String) -> bool:
	return not owned.has(id) and not is_soon(id) and reqs_met(id) and dao_van >= int(nodes[id].cost)
```

- [ ] **Step 7: `tree_view.gd` — vị trí tự tính.** Thay `node_pos` và thêm hằng + hàm tĩnh:

```gdscript
const RING0 := 115.0
const RING_STEP := 90.0
const LANE_PX := 72.0 # hai lane liền nhau cách ~72 px theo cung


## Toạ độ dữ liệu của nút ở vòng `ring`, lệch `lane` khỏi trục nhánh (góc độ `angle_deg`).
static func layout_pos(angle_deg: float, ring: float, lane: float) -> Vector2:
	var r := RING0 + (ring - 1.0) * RING_STEP
	var a := deg_to_rad(angle_deg) + lane * LANE_PX / r
	return CENTER + Vector2(cos(a), sin(a)) * r


## Vị trí nút n: `pos` ghi đè nếu có; gốc ở tâm; còn lại theo ring/lane của nhánh.
static func pos_of(n: Dictionary, regions: Dictionary) -> Vector2:
	if n.has("pos"):
		return Vector2(float(n.pos[0]), float(n.pos[1]))
	if not n.has("ring"):
		return CENTER
	return layout_pos(float(regions[n.region].angle), float(n.ring), float(n.get("lane", 0.0)))


func node_pos(n) -> Vector2:
	return pos_of(n, meta.regions)
```

- [ ] **Step 8: Chạy test.** `sim_test` và `ui_test` → `FAILS: 0`. Nếu test 64 px hỏng, đọc cặp nút báo trong tên test và chỉnh `ring`/`lane` của một nút trong JSON (cập nhật cùng bảng ở spec mục 5).

- [ ] **Step 9: Commit.**
```bash
git add godot/data/skill_tree.json godot/scripts/meta.gd godot/scripts/tree_view.gd godot/tests/sim_test.gd godot/tests/ui_test.gd
git commit -m "feat(cây): skill_tree.json v3 — 79 nút 7 nhánh, nút Sắp có, vị trí tự tính"
```

---

### Task 3: Vẽ cây v3 (`tree_view.gd` + bảng mô tả trong `main.gd`)

**Files:** Modify `godot/scripts/tree_view.gd` (`_draw`, `zoom_by`, `reset_view`), `godot/scripts/main.gd` (`render_tree`, hằng `TIER`).

- [ ] **Step 1: Zoom và vừa khung.**

```gdscript
func max_radius() -> float:
	var r := 0.0
	for n in meta.tree.nodes:
		r = maxf(r, CENTER.distance_to(node_pos(n)))
	return r + 60.0


func reset_view() -> void:
	offset = Vector2.ZERO
	zoom = clampf(minf(size.x, size.y) / (2.0 * max_radius()), 0.35, 1.0) if meta != null and size.x > 0.0 else 1.0


func zoom_by(f: float) -> void:
	zoom = clampf(zoom * f, 0.35, 2.0)
```
  Gọi `tv.reset_view()` khi mở màn cây (trong `show_screen` nhánh `"tree"`, trước `render_tree()`), và giữ nút "đặt lại góc nhìn" hiện có (nếu có) gọi `reset_view`.

- [ ] **Step 2: `_draw` — vòng, nhánh, nút `soon`.**
  - Thay vòng `for r in meta.tree.layout.rings` bằng: `for i in range(1, 8): draw_arc(c, (RING0 + (i - 1) * RING_STEP) * zoom, 0, TAU, 128, Color(0.16, 0.13, 0.11), 1.0)`.
  - Xoá khối "đường mở rộng sau này" (dashed lines theo `reg.angle` 292→370).
  - Cạnh: nếu nút đích `meta.is_soon(n.id)` thì `draw_dashed_line(..., Color(0.35, 0.3, 0.26, 0.6), 2.0 * zoom, 6.0)` thay `draw_line`.
  - Nút: với `st == "soon"`, icon tính như `"locked"` (đuôi `_locked`), vẽ mọi thứ với alpha 0.4 (`Color(1,1,1,0.4)` cho texture; màu chữ/vòng nhân alpha 0.4); dưới tên vẽ `"Sắp có"` thay `"%s · %d" % [desc, cost]`.
  - Nút có `n.get("kind", "") == "choice"`: vẽ thêm hình thoi nhỏ ◇ ở góc trên phải: `draw_string(f, p + Vector2(sz * 0.32, -sz * 0.32), "◇", HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * zoom), col)`.
  - Chú thích nhánh (góc trái): đổi điều kiện `if not reg.has("element")` → `if not reg.has("angle")`; chữ `"%s · %s" % [String(reg.name).to_upper(), String(reg.desc)]`.

- [ ] **Step 3: `main.gd` `render_tree`.**
  - `TIER` thêm khoá: `const TIER := {"tieu": "Tiểu", "trung": "Trung", "dai": "Đại"}` giữ nguyên; dòng `sub` đổi thành:
    ```gdscript
    var kind_txt: String = " · Sắp có" if st == "soon" else (" · ◇ Lựa chọn" if n.get("kind", "") == "choice" else "")
    var sub: String = ("%s · %s%s" % [reg.name, TIER.get(n.tier, ""), kind_txt]) if n.id != "goc" else "Gốc của cây"
    ```
  - Đường dẫn icon: `"_locked" if st == "locked" or st == "soon" else ""`; và `ResourceLoader.exists(icon)` sai khi `n.icon == ""` → tự rơi về `glyph` (đã có).
  - Nút mua: thêm nhánh trước `else`:
    ```gdscript
    elif st == "soon":
        b = btn("Sắp có", func(): pass, false)
    ```

- [ ] **Step 4: Kiểm tra bằng mắt.** Run: `"$G" --path godot` (có cửa sổ) → vào Tông Môn Truyền Thừa: thấy 7 nhánh, cả cây vừa khung, nút Sắp có mờ, nút ◇ có dấu ◇, kéo/cuộn vẫn hoạt động, bấm nút Sắp có hiện mô tả + nút "Sắp có" bị vô hiệu. Chạy `ui_test.gd` → `FAILS: 0`.

- [ ] **Step 5: Commit.**
```bash
git add godot/scripts/tree_view.gd godot/scripts/main.gd
git commit -m "feat(cây): vẽ cây v3 — 7 nhánh, nút Sắp có, dấu lựa chọn, vừa khung"
```

---

### Task 4: Gieo quẻ — Tam Tài, hoàn trượt, Khí vận, combo, nhiều lượt xoay lại

**Files:** Modify `godot/scripts/game.gd` (`qi_need`, `spin`, `_resolve`, `can_respin`, `respin_col`, `finish_wave`, biến `respin_used`); Test `godot/tests/sim_test.gd`.

- [ ] **Step 1: Test hỏng.** Thêm hàm, gọi trong `_init` sau `test_tree_v3_data()`:

```gdscript
func test_tree_board() -> void:
	print("== Cây v3: gieo quẻ")
	var g = Game.new(11, {"tam_tai_add": 3, "miss_refund": 2, "qi_need_add": -1, "max_combo_add": 1, "respin_add": 1})
	check(g.qi_need() == 1, "Khí vận cần 1 lần trượt (2 − 1)")
	var g2 = Game.new(11, {"qi_need_add": -5})
	check(g2.qi_need() == 1, "Khí vận tối thiểu 1")
	# hoàn linh thạch khi trượt: quay tới khi có một lần trượt
	g.stones = 999
	var refunded := false
	for i in 40:
		var before: int = g.stones
		var cost: int = g.spin_cost()
		var recruits_before: int = g.units.size()
		g.spin()
		if g.units.size() == recruits_before and not g.qi:
			refunded = g.stones == before - cost + mini(2, cost) or refunded
			break
	check(refunded, "Khai quẻ trượt hoàn 2 linh thạch")
	# Tam Tài: dựng bàn 3 đường
	var gt = Game.new(12, {"tam_tai_add": 3})
	var s0: int = gt.stones
	gt._resolve(["the", "the", "the", "kiem", "kiem", "kiem", "dan", "dan", "dan"])
	check(gt.stones >= s0 + Game.TAM_TAI_STONES + 3, "Tam Tài +3 linh thạch")
	# combo tối đa 3 lần rơi: đếm số bước tối đa = MAX_COMBO + 1 + 1
	var gc = Game.new(13, {"max_combo_add": 1})
	check(gc.max_combo() == Game.MAX_COMBO + 1, "Combo tối đa +1")
	# hai lượt xoay lại
	var gr = Game.new(14, {"respin_add": 1})
	gr.stones = 99
	gr.spin()
	gr.respin_col(0)
	check(gr.can_respin(), "Còn lượt xoay lại thứ hai")
	gr.respin_col(1)
	check(not gr.can_respin(), "Hết 2 lượt")
	var g0 = Game.new(14)
	g0.stones = 99
	g0.spin()
	g0.respin_col(0)
	check(not g0.can_respin(), "Không có nút: 1 lượt/đợt như cũ")
```

- [ ] **Step 2: Chạy → hỏng** (`max_combo` không tồn tại).

- [ ] **Step 3: Cài đặt trong `game.gd`.**
  - Đổi `var respin_used := false` thành `var respins_used := 0 # số lượt xoay lại đã dùng trong đợt`. Trong `finish_wave` đổi `respin_used = false` → `respins_used = 0`.
  - Thêm:
    ```gdscript
    ## Số lượt xoay lại mỗi đợt: 1 + cây (Tái Chuyển).
    func respin_max() -> int:
        return 1 + int(mods.get("respin_add", 0))


    ## Số lần rơi tối đa mỗi lần khai quẻ: MAX_COMBO + cây (Liên Hoàn).
    func max_combo() -> int:
        return MAX_COMBO + int(mods.get("max_combo_add", 0))
    ```
  - `can_respin`: `return phase == "prep" and respins_used < respin_max() and grid.size() == 9`.
  - `respin_col`: `respin_used = true` → `respins_used += 1`.
  - `qi_need`: `return maxi(1, 2 - int(shop.eff("qi_need_minus")) + int(mods.get("qi_need_add", 0)))`.
  - `_resolve`: `if combo >= MAX_COMBO:` → `if combo >= max_combo():`; khối Tam Tài:
    ```gdscript
    if h.size() >= TAM_TAI_LINES:
        var tt := TAM_TAI_STONES + int(mods.get("tam_tai_add", 0))
        stones += tt
        add_log("Tam Tài Hội Tụ! +%d linh thạch." % tt)
    ```
  - `spin`, nhánh trượt:
    ```gdscript
    if not any_hit:
        miss += 1
        var rf := mini(int(mods.get("miss_refund", 0)), cost)
        if rf > 0:
            stones += rf
            add_log("Khai quẻ trượt. Hoàn Khí: +%d linh thạch." % rf)
        else:
            add_log("Khai quẻ trượt.")
    ```

- [ ] **Step 4: Chạy `sim_test` → `FAILS: 0`** (khối "Xoay lại 1 cột" cũ vẫn qua).
- [ ] **Step 5: Commit** `git add godot/scripts/game.gd godot/tests/sim_test.gd` — `feat(cây): nút gieo quẻ — Tam Tài, Hoàn Khí, Khí vận, Liên Hoàn, Tái Chuyển`.

---

### Task 5: Kinh tế & sống còn — thưởng đợt, lãi, chuỗi thua, boss hồi mạch, phế bỏ, Đạo Vận, Hộ Sơn Đại Trận

**Files:** Modify `godot/scripts/game.gd` (`wave_reward`, `loss_streak_bonus`, `finish_wave`, `tan_cong`, `discard_value`), `godot/scripts/main.gd` (nhãn nút "Phế bỏ"); Test `sim_test.gd`.

- [ ] **Step 1: Test hỏng.**

```gdscript
func test_tree_econ() -> void:
	print("== Cây v3: kinh tế & sống còn")
	var g = Game.new(21, {"wave_reward_add": 2, "loss_streak_add": 3, "interest": {"per": 20, "max": 3}, "discard_add": 1})
	var g0 = Game.new(21)
	check(g.wave_reward() == g0.wave_reward() + 2, "Thương Hội: thưởng đợt +2")
	check(g.loss_streak_bonus(1) == g0.loss_streak_bonus(1) + 3 and g.loss_streak_bonus(3) == g0.loss_streak_bonus(3) + 3, "Phụ thu chuỗi thua +3 mỗi mức")
	check(g.loss_streak_bonus(0) == 0, "Không thua thì không phụ thu")
	g.stones = 47
	check(g.interest_gain() == 2, "Lãi: 47 linh thạch → +2")
	g.stones = 500
	check(g.interest_gain() == 3, "Lãi tối đa 3")
	check(g0.interest_gain() == 0, "Không nút: không lãi")
	g.stones = 47
	var before: int = g.stones
	var rw: int = g.wave_end_reward("win")
	g.finish_wave("win")
	check(g.stones == before + rw + 2, "finish_wave cộng lãi tính trên số đang giữ trước thưởng")
	var u: Dictionary = g.recruit("kiem", 4)
	check(g.discard_gain(u) == 12, "Hoàn Nguyên: phế bỏ 3 linh thạch/tu vi")
	check(g0.discard_gain(u) == Game.DISCARD_PER_PTS * 4, "Không nút: như cũ")
	# boss hồi mạch
	var gb = Game.new(22, {"boss_veins": 2})
	gb.wave = 10
	gb.veins = 5
	gb.finish_wave("win")
	check(gb.veins == 7, "Thắng đợt boss hồi 2 linh mạch")
	gb.veins = gb.vein_max
	gb.wave = 20
	gb.finish_wave("win")
	check(gb.veins == gb.vein_max, "Không vượt tối đa")
	# Hộ Sơn Đại Trận
	var gl = Game.new(23, {"block_first_leak": true, "leak_block_every": 10})
	gl.leak_block_used = true
	gl.wave = 10
	gl.veins = 99
	gl.finish_wave("lose")
	check(gl.wave == 11 and not gl.leak_block_used, "Sang đợt 11: Hộ Sơn Trận dùng lại được")
	gl.leak_block_used = true
	gl.wave = 12
	gl.finish_wave("lose")
	check(gl.leak_block_used, "Giữa chặng không hồi")
	# Đạo Vận
	var gd = Game.new(24, {"dao_van_per_run": 2, "dao_van_per_ket_dan": 1})
	gd.stats.ket_dan = ["A", "B"]
	gd.veins = 0
	gd.wave = 3
	gd.finish_wave("lose")
	var gd0 = Game.new(24)
	gd0.stats.ket_dan = ["A", "B"]
	gd0.veins = 0
	gd0.wave = 3
	gd0.finish_wave("lose")
	check(gd.dao_van_earned == gd0.dao_van_earned + 2 + 2, "Đạo Tâm +2/ván, Kết Đan Đạo Quả +1 mỗi Kết Đan")
```

- [ ] **Step 2: Chạy → hỏng** (`interest_gain` không tồn tại).

- [ ] **Step 3: Cài đặt.**

```gdscript
## Thưởng vượt đợt hiện tại.
func wave_reward() -> int:
	return WAVE_REWARD_BASE + WAVE_REWARD_PER * wave + int(shop.eff("wave_reward_add")) + int(mods.get("wave_reward_add", 0))


## Phụ thu gỡ thế khi đang có chuỗi thua k (k ≥ 1) — cộng thêm của cây (Bại Trung Cầu Thắng) ở mọi mức.
func loss_streak_bonus(k: int) -> int:
	if k <= 0:
		return 0
	return int(LOSS_STREAK_BONUS[mini(k, LOSS_STREAK_BONUS.size()) - 1]) + int(mods.get("loss_streak_add", 0))


## Lãi cuối đợt (Sinh Lợi): +1 mỗi `per` linh thạch đang giữ, tối đa `max`.
func interest_gain() -> int:
	var it: Dictionary = mods.get("interest", {})
	if it.is_empty():
		return 0
	return mini(int(it.max), stones / int(it.per))


## Linh thạch nhận khi phế bỏ u (2/tu vi + cây Hoàn Nguyên).
func discard_gain(u) -> int:
	return (DISCARD_PER_PTS + int(mods.get("discard_add", 0))) * int(u.pts)
```
  - `tan_cong`: `var gain: int = discard_gain(u)`. Giữ `static func discard_value(u)` cho code cũ.
  - `main.gd` (`_render_bar_unit`): `"Phế bỏ +%d ◆" % Game.discard_value(u)` → `% G.discard_gain(u)`.
  - `finish_wave`, nhánh hết ván (sau dòng Kết Đan):
    ```gdscript
    if not stats.ket_dan.is_empty():
        var per_kd := 1 + int(mods.get("dao_van_per_ket_dan", 0))
        dao_van_breakdown.append(["%d Kết Đan" % stats.ket_dan.size(), stats.ket_dan.size() * per_kd])
    if int(mods.get("dao_van_per_run", 0)) > 0:
        dao_van_breakdown.append(["Đạo Tâm", int(mods.dao_van_per_run)])
    ```
    (thay dòng append Kết Đan cũ).
  - `finish_wave`, nhánh còn ván — ngay trước `var reward := wave_end_reward(res)`:
    ```gdscript
    var interest := interest_gain()
    ```
    và sau `stones += reward`:
    ```gdscript
    if interest > 0:
        stones += interest
        add_log("Sinh Lợi: +%d linh thạch lãi." % interest)
    if res == "win" and VK.boss_waves().has(wave) and int(mods.get("boss_veins", 0)) > 0:
        veins = mini(vein_max, veins + int(mods.boss_veins))
        add_log("Trảm Yêu Hồi Mạch: +%d linh mạch." % int(mods.boss_veins))
    var every := int(mods.get("leak_block_every", 0))
    if every > 0 and wave % every == 0:
        leak_block_used = false
    ```

- [ ] **Step 4: Chạy `sim_test` → `FAILS: 0`.**
- [ ] **Step 5: Commit** `game.gd main.gd sim_test.gd` — `feat(cây): nút kinh tế — Thương Hội, Sinh Lợi, chuỗi thua, hồi mạch boss, Hoàn Nguyên, Đạo Vận`.

---

### Task 6: Đệ tử khởi đầu — Thu Đồ, Căn Cốt, Tiên Thiên, Chọn Truyền Nhân

**Files:** Modify `godot/scripts/game.gd` (`_init`, vòng `start_unit`); Test `sim_test.gd`.

- [ ] **Step 1: Test hỏng.**

```gdscript
func test_tree_starters() -> void:
	print("== Cây v3: đệ tử khởi đầu")
	Game.STARTER_UNIT = false
	var g = Game.new(31, {"start_unit": 2, "start_unit_pts": 1, "choose_starter_el": true, "choose_starter_sect": true, "starter_sect": "dan"})
	check(g.units.size() == 2, "Thu Đồ + Song Môn: 2 đệ tử khởi đầu")
	check(g.units[0].sect == "dan", "Chọn Truyền Nhân: đệ tử đầu tiên đúng môn đã chọn")
	var kh: String = VK.counter_of(VK.wave_els(1)[0])
	check(g.units.all(func(u): return u.el == kh), "Căn Cốt: mọi đệ tử khởi đầu khắc yêu đợt 1")
	check(g.units.all(func(u): return int(u.pts) == 2), "Tiên Thiên: tu vi 2")
	var ga = Game.new(31, {"start_unit": 1})
	var gb = Game.new(31, {"start_unit": 1, "choose_starter_sect": true, "starter_sect": "dan"})
	ga.stones = 99
	gb.stones = 99
	ga.spin()
	gb.spin()
	check(ga.steps[0].grid == gb.steps[0].grid, "Chọn môn không làm lệch luồng ngẫu nhiên của bàn")
	var gx = Game.new(31, {"start_unit": 1, "starter_sect": "dan"})
	check(gx.units[0].sect == ga.units[0].sect, "Không có cờ choose_starter_sect thì bỏ qua starter_sect")
	Game.STARTER_UNIT = true # khôi phục cho các test sau (sim_test bật ở đầu _init)
```

  Lưu ý: đặt lời gọi `test_tree_starters()` **sau** dòng `Game.STARTER_UNIT = true` trong `_init`, và test tự khôi phục về `true`.

- [ ] **Step 2: Chạy → hỏng.**

- [ ] **Step 3: Cài đặt.** Trong `_init` thay khối `STARTER_UNIT` và vòng `start_unit`:

```gdscript
	if STARTER_UNIT:
		var u := make_unit("the")
		u.starter = true
		_apply_starter_mods(u)
		u.pos = FIELD_MAX # Thể tu khởi đầu đứng ở đầu sân (FIELD_MAX, giáp giữa sân)
		units.append(u)
		add_log("Ván mới. Tông môn có 1 Thể tu linh căn %s." % u.el)
	else:
		add_log("Ván mới. Tông môn chưa có đệ tử nào.")
	for i in int(mods.get("start_unit", 0)):
		var sect: String = VK.SECT_KEYS[rng.randi_range(0, 3)] # luôn rút để không lệch luồng
		if i == 0 and bool(mods.get("choose_starter_sect", false)) and VK.SECT_KEYS.has(String(mods.get("starter_sect", ""))):
			sect = String(mods.starter_sect)
		var extra := make_unit(sect)
		extra.starter = true
		_apply_starter_mods(extra)
		var sp := free_spot()
		extra.pos = sp.x
		extra.row = sp.y
		units.append(extra)
		add_log("Thu Đồ: thêm %s linh căn %s, tu vi %d." % [VK.SECT[extra.sect].name, extra.el, int(extra.pts)])
```

  và hàm mới:

```gdscript
## Căn Cốt (linh căn khắc yêu đợt 1) + Tiên Thiên (tu vi khởi đầu) cho một đệ tử khởi đầu.
func _apply_starter_mods(u: Dictionary) -> void:
	if bool(mods.get("choose_starter_el", false)):
		u.el = VK.counter_of(VK.wave_els(1)[0])
	var add := int(mods.get("start_unit_pts", 0))
	if add > 0:
		u.pts = int(u.pts) + add
		u.realm = realm_for(u.pts)
```

  Kiểm tra: `units.append(u)` của Thể tu khởi đầu xảy ra trước khi `free_spot()` được gọi cho đệ tử thêm (giữ thứ tự như cũ).

- [ ] **Step 4: Chạy `sim_test` → `FAILS: 0`.**
- [ ] **Step 5: Commit** — `feat(cây): đệ tử khởi đầu — Thu Đồ, Căn Cốt cho mọi đệ tử khởi đầu, Tiên Thiên, chọn môn`.

---

### Task 7: Phường Thị — mods, giá, ô, túi, độ hiếm, giữ hàng, bán đan, Tuyển Tú, Vạn Bảo Lâu

**Files:** Modify `godot/scripts/shop.gd`, `godot/scripts/game.gd` (`_init` tạo shop, đoạn `start_items`, `finish_wave` trước `shop.on_wave_end()`); Test `sim_test.gd`.

- [ ] **Step 1: Test hỏng.**

```gdscript
func test_tree_shop() -> void:
	print("== Cây v3: Phường Thị")
	var Shop = preload("res://scripts/shop.gd")
	var s0 = Shop.new(41)
	s0.restock()
	var s1 = Shop.new(41, {})
	s1.restock()
	check(JSON.stringify(s0.slots) == JSON.stringify(s1.slots), "Không mods: hàng như cũ")
	var g = Game.new(42, {"refresh_base_add": -1, "first_refresh_free": true, "bag_add": 1, "slots_add": 1, "first_buy_discount": 2})
	var sh = g.shop
	check(sh.slots.size() == Shop.SLOTS + 1, "Đại Thị: 5 ô hàng")
	check(sh.bag_max() == Shop.BAG_MAX + 1, "Càn Khôn Đại: túi 4")
	check(sh.refresh_cost() == 0, "Tân Hoá: lần làm mới đầu miễn phí")
	g.stones = 99
	sh.refresh(g)
	check(sh.refresh_cost() == Shop.REFRESH_BASE - 1 + Shop.REFRESH_STEP, "Thương Lộ: giá làm mới −1")
	var i0: int = 0
	var base_price: int = int(Shop.item(sh.slots[i0].id).price)
	check(sh.price(i0) == maxi(1, base_price - 2), "Khách Quen: món đầu −2")
	sh.buy(g, i0)
	check(sh.price(1) == int(Shop.item(sh.slots[1].id).price), "Món thứ hai giá đủ")
	# giữ hàng
	var gh = Game.new(43, {"shop_hold": true})
	var held_id: String = gh.shop.slots[2].id
	check(gh.shop.toggle_hold(2), "Ký Gửi: ghim được ô 2")
	gh.veins = 99
	gh.finish_wave("lose")
	check(gh.shop.slots[0].id == held_id and gh.shop.held == -1, "Món đã ghim nằm ở ô đầu đợt sau, bỏ ghim")
	var gn = Game.new(43)
	check(not gn.shop.toggle_hold(2), "Không có nút: không ghim được")
	# bán đan
	var gp = Game.new(44, {"sell_pill": true})
	gp.shop.bag.append({"id": "tay_tuy_dan"})
	var st0: int = gp.stones
	check(gp.shop.sell_pill(gp, 0) and gp.stones == st0 + int(Shop.item("tay_tuy_dan").price) / 2 and gp.shop.bag.is_empty(), "Đan Thương: bán lấy nửa giá")
	# Tuyển Tú
	var gk = Game.new(45, {"shop_unit_khac": true})
	var kh: String = VK.counter_of(VK.wave_els(1)[0])
	var ok := true
	for k in 20:
		gk.stones = 99
		gk.shop.refresh(gk)
		for s in gk.shop.slots:
			if Shop.item(s.id).kind == "de_tu" and s.el != kh:
				ok = false
	check(ok, "Tuyển Tú: đệ tử bán khắc yêu đợt tới")
	# Vạn Bảo Lâu
	var gv = Game.new(46, {"boss_free_rare": true})
	gv.wave = 10
	gv.finish_wave("win")
	var frees := gv.shop.slots.filter(func(s): return s.get("free", false))
	check(frees.size() == 1 and Shop.item(frees[0].id).rarity == "hiem" and gv.shop.price(gv.shop.slots.find(frees[0])) == 0, "Vạn Bảo Lâu: sau boss có đúng 1 món hiếm giá 0")
	# độ hiếm
	var gr = Game.new(47, {"rarity_add": {"hiem": 1}})
	check(gr.shop.rarity_weight("hiem") == 2 and gr.shop.rarity_weight("thuong") == 3, "Bảo Các: trọng số hiếm 1 → 2")
```

- [ ] **Step 2: Chạy → hỏng.**

- [ ] **Step 3: Cài đặt `shop.gd`.**

```gdscript
var mods: Dictionary = {}
var held := -1 # ô đang ghim (Ký Gửi), -1 = không
var bought_this_wave := 0
var wave := 1 # đợt mà hàng đang phục vụ (Game đặt trước restock) — dùng cho Tuyển Tú
var boss_bonus := false # Vạn Bảo Lâu: lần restock kế có 1 món hiếm miễn phí


func _init(seed_val: int, m: Dictionary = {}) -> void:
	rng.seed = seed_val * 7919 + 17
	mods = m


func bag_max() -> int:
	return BAG_MAX + int(mods.get("bag_add", 0))


func slot_count() -> int:
	return SLOTS + int(mods.get("slots_add", 0))


func rarity_weight(r: String) -> int:
	return int(RARITY_WEIGHT[r]) + int(mods.get("rarity_add", {}).get(r, 0))


## Giá thật của ô idx: món tặng (Vạn Bảo Lâu) 0; món mua đầu mỗi đợt giảm (Khách Quen), tối thiểu 1.
func price(idx: int) -> int:
	var s: Dictionary = slots[idx]
	if s.get("free", false):
		return 0
	var p := int(item(s.id).price)
	var disc := int(mods.get("first_buy_discount", 0))
	if disc > 0 and bought_this_wave == 0:
		p = maxi(1, p - disc)
	return p
```
  - `restock()`:
    ```gdscript
    func restock() -> void:
        refreshes = 0
        bought_this_wave = 0
        var keep := {}
        if held >= 0 and held < slots.size() and not slots[held].sold:
            keep = slots[held].duplicate()
            keep["free"] = false
        held = -1
        _roll(keep)
    ```
  - `_roll(keep := {})`: đầu hàm `slots = []`; `var pool := _eligible()`; nếu `keep` không rỗng: `slots.append(keep)` và `pool.erase(keep.id)`. Vòng rút: `for i in slot_count() - slots.size():`; thay `RARITY_WEIGHT[item(id).rarity]` (2 chỗ) bằng `rarity_weight(item(id).rarity)`. Mỗi slot mới thêm khoá `"free": false`. Nhánh `de_tu`:
    ```gdscript
    if it.kind == "de_tu":
        s.el = VK.ELS[rng.randi_range(0, 4)] # luôn rút để không lệch luồng
        if mods.get("shop_unit_khac", false):
            s.el = VK.counter_of(VK.wave_els(wave)[0])
    ```
    Cuối `_roll`, thêm khối Vạn Bảo Lâu:
    ```gdscript
    if boss_bonus:
        boss_bonus = false
        var idx := -1
        for i in slots.size():
            if item(slots[i].id).rarity == "hiem":
                idx = i
                break
        if idx < 0 and not slots.is_empty():
            var rare: Array = pool.filter(func(id): return item(id).rarity == "hiem")
            if not rare.is_empty():
                idx = slots.size() - 1
                var rid: String = rare[rng.randi_range(0, rare.size() - 1)]
                var rs := {"id": rid, "sect": "", "el": "", "sold": false, "free": false}
                if item(rid).get("sect_pick", false):
                    var fs := _free_sects(rid)
                    rs.sect = fs[rng.randi_range(0, fs.size() - 1)]
                if item(rid).kind == "de_tu":
                    rs.el = VK.ELS[rng.randi_range(0, 4)]
                slots[idx] = rs
        if idx >= 0:
            slots[idx].free = true
    ```
  - `refresh_cost()`:
    ```gdscript
    func refresh_cost() -> int:
        if refreshes == 0 and mods.get("first_refresh_free", false):
            return 0
        return maxi(1, REFRESH_BASE + int(mods.get("refresh_base_add", 0))) + REFRESH_STEP * refreshes
    ```
    và `refresh()` gọi `_roll()` giữ nguyên (ghim chỉ có tác dụng khi sang đợt).
  - `can_buy`: `if g.stones < price(idx): return false`; `return it.kind != "dan" or bag.size() < bag_max()`.
  - `buy`: tính `var p := price(idx)` **trước** khi đổi trạng thái; `g.stones -= p`; sau khi mua `bought_this_wave += 1`; log dùng `p`. Nếu `held == idx` thì `held = -1`.
  - Mới:
    ```gdscript
    ## Ký Gửi: ghim/bỏ ghim ô idx (chưa bán). Tối đa 1 ô.
    func toggle_hold(idx: int) -> bool:
        if not mods.get("shop_hold", false) or idx < 0 or idx >= slots.size() or slots[idx].sold:
            return false
        held = -1 if held == idx else idx
        return true


    ## Đan Thương: bán đan trong túi lấy nửa giá (làm tròn xuống).
    func sell_pill(g, bag_idx: int) -> bool:
        if not mods.get("sell_pill", false) or bag_idx < 0 or bag_idx >= bag.size() or g.phase != "prep":
            return false
        var it := item(bag[bag_idx].id)
        g.stones += int(it.price) / 2
        bag.remove_at(bag_idx)
        g.add_log("Bán %s: +%d linh thạch." % [it.name, int(it.price) / 2])
        return true
    ```
- [ ] **Step 4: `game.gd`.** `shop = Shop.new(s)` → `shop = Shop.new(s, mods)`; đoạn `start_items`: `Shop.BAG_MAX` → `shop.bag_max()`. Trong `finish_wave` nhánh còn ván, ngay trước `shop.on_wave_end()`:
  ```gdscript
  shop.wave = wave # wave đã +1: hàng mới phục vụ đợt tới
  shop.boss_bonus = bool(mods.get("boss_free_rare", false)) and VK.boss_waves().has(wave - 1)
  ```
- [ ] **Step 5: Chạy `sim_test` → `FAILS: 0`** (khối "Phường Thị" cũ phải giữ nguyên kết quả).
- [ ] **Step 6: Commit** `shop.gd game.gd sim_test.gd` — `feat(cây): nút Phường Thị — giá, ô, túi, độ hiếm, ký gửi, bán đan, Tuyển Tú, Vạn Bảo Lâu`.

---

### Task 8: 8 bị động mới + mở khoá + Bác Lãm + Song Truyền + Tái Ngộ

**Files:** Modify `godot/scripts/data.gd` (`PASSIVES`, `pool`), `godot/scripts/passives.gd` (`offer`, `icon`), `godot/scripts/game.gd` (`make_unit`, `offer_truc_co`, `merged_skills`, `merge_preview`, `merge`); Test `godot/tests/passive_test.gd`.

- [ ] **Step 1: Test hỏng.** Trong `passive_test.gd` `test_data` sửa hai dòng đếm:
```gdscript
	check(VK.PASSIVES.size() == 37, "Có 37 skill (29 + 8 mở bằng cây)")
	...
	check(tiers.luyen_khi == 16 and tiers.truc_co_mon == 16 and tiers.truc_co_hanh == 5, "16 Luyện Khí + 16 Trúc Cơ theo môn + 5 ngũ hành")
```
  (các check `VK.pool(sect, ...).size() == 3` giữ nguyên — kho mặc định không có bị động bị khoá). Thêm hàm, gọi trong `_init` sau `test_set_pts()`:

```gdscript
func test_tree_unlock() -> void:
	print("== Cây v3: bị động mở bằng cây")
	const NEW := {"the.thiet_son": "cp.the_lk", "the.ho_phap": "cp.the_tc", "kiem.pha_giap": "cp.kiem_lk", "kiem.van_hoa": "cp.kiem_tc",
		"loi.loi_hoa": "cp.loi_lk", "loi.loi_nguc": "cp.loi_tc", "dan.dieu_dan": "cp.dan_lk", "dan.kim_dan": "cp.dan_tc"}
	var meta_tree = JSON.parse_string(FileAccess.open("res://data/skill_tree.json", FileAccess.READ).get_as_text())
	var unlock_of := {}
	for n in meta_tree.nodes:
		for e in n.effects:
			if e.type == "passive.unlock":
				unlock_of[e.passive] = n.id
	for id in NEW:
		check(VK.PASSIVES.has(id) and VK.PASSIVES[id].unlock == NEW[id] and unlock_of.get(id, "") == NEW[id], "%s mở bởi %s" % [id, NEW[id]])
		check(Passives.fx_text(VK.PASSIVES[id].fx3[0]) != "" and VK.FX_VFX.has(VK.PASSIVES[id].fx3[0].type), "%s có mô tả và vfx" % id)
		check(Passives.icon(id) != null, "%s có icon (tạm dùng icon cùng môn)" % id)
	# bị khoá: không bao giờ xuất hiện
	var leaked := false
	for s in range(1, 200):
		var g = Game.new(s)
		for sect in VK.SECT_KEYS:
			var u: Dictionary = g.make_unit(sect)
			if NEW.has(u.skills.keys()[0]):
				leaked = true
			u.realm = 1
			for o in Passives.offer(u, g.skill_rng):
				if NEW.has(o):
					leaked = true
	check(not leaked, "Chưa mở: không vào make_unit và bảng chọn (199 seed)")
	var all_new: Array = NEW.keys()
	var seen := {}
	for s in range(1, 200):
		var g = Game.new(s, {"passives_unlocked": all_new})
		for sect in VK.SECT_KEYS:
			var u: Dictionary = g.make_unit(sect)
			seen[u.skills.keys()[0]] = true
			for o in Passives.offer(u, g.skill_rng, all_new):
				seen[o] = true
	check(all_new.all(func(id): return seen.has(id)), "Đã mở: cả 8 bị động đều xuất hiện")
	# Bác Lãm
	var gu = Game.new(5)
	var uu: Dictionary = gu.make_unit("kiem")
	check(Passives.offer(uu, gu.skill_rng, [], 1).size() == 4, "Bác Lãm: 3 môn + 1 ngũ hành")
	# Song Truyền
	var t := {"sect": "the", "skills": {"the.a": 1}}
	var d := {"sect": "kiem", "skills": {"kiem.a": 3, "kiem.b": 2}}
	var one: Dictionary = Game.merged_skills(t, d)
	var two: Dictionary = Game.merged_skills(t, d, true)
	check(one.has("kiem.a") and not one.has("kiem.b"), "Khác môn mặc định học 1 bị động")
	check(two.has("kiem.a") and two.has("kiem.b"), "Song Truyền: học 2 bị động")
	# Tái Ngộ
	var gr = Game.new(9, {"offer_reroll": true})
	var ur: Dictionary = gr.recruit("loi", 6)
	check(not ur.choice.is_empty() and gr.can_reroll_offer(ur.id), "Có bảng chọn → rút lại được")
	check(gr.reroll_offer(ur.id) and not ur.choice.is_empty(), "Rút lại ra bảng mới")
	check(not gr.can_reroll_offer(ur.id), "Mỗi ván 1 lần")
	var gn = Game.new(9)
	var un: Dictionary = gn.recruit("loi", 6)
	check(not gn.can_reroll_offer(un.id), "Không có nút: không rút lại")
```

- [ ] **Step 2: Chạy `passive_test` → hỏng.**

- [ ] **Step 3: `data.gd`.** Thêm **cuối** dict `PASSIVES` (sau `hanh.tho`):

```gdscript
	# ---------- Mở bằng cây Truyền Thừa (Công Pháp) — khai báo sau bộ cũ: thứ tự phá hoà của bộ cũ không đổi ----------
	"the.thiet_son": {"name": "Thiết Sơn Kháo", "tier": "luyen_khi", "sect": "the", "stats": {"hp": 14, "atk": 1}, "unlock": "cp.the_lk", "icon_of": "the.thiet_bo",
		"fx3": [{"type": "stun_on_hit", "rate": 0.10, "dur": 0.4, "boss_dur": 0.2}], "fx5": [{"type": "stun_on_hit", "rate": 0.20, "dur": 0.6, "boss_dur": 0.3}]},
	"the.ho_phap": {"name": "Hộ Pháp Kim Thân", "tier": "truc_co_mon", "sect": "the", "stats": {"hp": 30}, "unlock": "cp.the_tc", "icon_of": "the.dich_can",
		"fx3": [{"type": "low_hp_dr", "threshold": 0.5, "pct": 0.20}], "fx5": [{"type": "low_hp_dr", "threshold": 0.5, "pct": 0.35}]},
	"kiem.pha_giap": {"name": "Phá Giáp Kiếm", "tier": "luyen_khi", "sect": "kiem", "stats": {"atk": 3}, "unlock": "cp.kiem_lk", "icon_of": "kiem.a",
		"fx3": [{"type": "bonus_vs_status", "pct": 0.25}], "fx5": [{"type": "bonus_vs_status", "pct": 0.50}]},
	"kiem.van_hoa": {"name": "Vạn Hoa Kiếm Trận", "tier": "truc_co_mon", "sect": "kiem", "stats": {"atk": 3, "hp": 8}, "unlock": "cp.kiem_tc", "icon_of": "kiem.thanh_lien",
		"fx3": [{"type": "aura_aspd", "pct": 0.10, "radius": 2.0}], "fx5": [{"type": "aura_aspd", "pct": 0.20, "radius": 2.0}]},
	"loi.loi_hoa": {"name": "Lôi Hỏa Phù", "tier": "luyen_khi", "sect": "loi", "stats": {"atk": 3}, "unlock": "cp.loi_lk", "icon_of": "loi.b",
		"fx3": [{"type": "crit", "rate": 0.10, "mult": 2.0}], "fx5": [{"type": "crit", "rate": 0.20, "mult": 2.0}]},
	"loi.loi_nguc": {"name": "Cửu Thiên Lôi Ngục", "tier": "truc_co_mon", "sect": "loi", "stats": {"atk": 4}, "unlock": "cp.loi_tc", "icon_of": "loi.oanh_dinh",
		"fx3": [{"type": "execute", "pct": 0.50, "threshold": 0.25}], "fx5": [{"type": "execute", "pct": 1.00, "threshold": 0.35}]},
	"dan.dieu_dan": {"name": "Diệu Đan Bạo Phát", "tier": "luyen_khi", "sect": "dan", "stats": {"hp": 10, "heal": 2}, "unlock": "cp.dan_lk", "icon_of": "dan.a",
		"fx3": [{"type": "heal_crit", "rate": 0.15, "mult": 2.0}], "fx5": [{"type": "heal_crit", "rate": 0.30, "mult": 2.0}]},
	"dan.kim_dan": {"name": "Kim Đan Hộ Thể", "tier": "truc_co_mon", "sect": "dan", "stats": {"hp": 16, "heal": 1}, "unlock": "cp.dan_tc", "icon_of": "dan.b",
		"fx3": [{"type": "heal_dr", "pct": 0.15, "dur": 2.0}], "fx5": [{"type": "heal_dr", "pct": 0.25, "dur": 3.0}]},
```

  `pool`:
```gdscript
## Id các skill của một môn theo tầng, đúng thứ tự khai báo. Skill có "unlock" chỉ vào kho khi id nằm trong `unlocked`.
static func pool(sect: String, tier: String, unlocked: Array = []) -> Array:
	var out: Array = []
	for id in PASSIVES:
		var p: Dictionary = PASSIVES[id]
		if p.tier == tier and p.get("sect", "") == sect and (not p.has("unlock") or unlocked.has(id)):
			out.append(id)
	return out
```

- [ ] **Step 4: `passives.gd`.**
  - `icon(id)`: cuối hàm, trước `return null`:
    ```gdscript
    var alt: String = VK.PASSIVES.get(id, {}).get("icon_of", "")
    if alt != "":
        return icon(alt) # tạm dùng icon cùng môn tới khi có hàng icon mới
    ```
  - `offer`:
    ```gdscript
    ## Bảng chọn khi Trúc Cơ: (2 + extra) skill Trúc Cơ theo môn chưa sở hữu (trong kho đã mở) + skill ngũ hành đúng linh căn.
    static func offer(u, rng: RandomNumberGenerator, unlocked: Array = [], extra := 0) -> Array:
        var own: Array = VK.pool(u.sect, "truc_co_mon", unlocked).filter(func(id): return not u.skills.has(id))
        var picks: Array = []
        while picks.size() < 2 + extra and not own.is_empty():
    ```
    (phần còn lại giữ nguyên).

- [ ] **Step 5: `game.gd`.**
  - `make_unit`: `VK.pool(sect, "luyen_khi")` → `VK.pool(sect, "luyen_khi", mods.get("passives_unlocked", []))`.
  - `offer_truc_co`: `u.choice = Passives.offer(u, skill_rng, mods.get("passives_unlocked", []), int(mods.get("offer_add", 0)))`.
  - `merged_skills(t, d, two := false)`, nhánh khác môn:
    ```gdscript
    else:
        var picks := []
        for k in (2 if two else 1):
            var best := ""
            for id in VK.PASSIVES:
                if d.skills.has(id) and not picks.has(id) and (best == "" or int(d.skills[id]) > int(d.skills[best])):
                    best = id
            if best != "":
                picks.append(best)
        for best in picks:
            out[best] = mini(VK.MAX_LV, int(out.get(best, 0)) + 1)
    ```
  - Trong `merge_preview` và `merge`: `merged_skills(t, d)` → `merged_skills(t, d, bool(mods.get("cross_merge_two", false)))`.
  - Tái Ngộ:
    ```gdscript
    var offer_reroll_used := false


    func can_reroll_offer(unit_id: int) -> bool:
        var u = get_unit(unit_id)
        return bool(mods.get("offer_reroll", false)) and not offer_reroll_used and u != null and not u.choice.is_empty()


    ## Tái Ngộ: rút lại bảng chọn Trúc Cơ của đệ tử (1 lần mỗi ván, luồng skill_rng).
    func reroll_offer(unit_id: int) -> bool:
        if not can_reroll_offer(unit_id):
            return false
        offer_reroll_used = true
        offer_truc_co(get_unit(unit_id))
        return true
    ```
- [ ] **Step 6: Chạy `passive_test`, `sim_test`, `fx_test` → 0 FAIL.**
- [ ] **Step 7: Commit** `data.gd passives.gd game.gd passive_test.gd` — `feat(cây): 8 bị động mở bằng Công Pháp, Bác Lãm, Song Truyền, Tái Ngộ`.

---

### Task 9: ◇ Bàn khai quẻ — xoay hàng, Chủ Môn, Tiên Tri, Định Quẻ

**Files:** Modify `godot/scripts/game.gd` (`spin`, `sym_weights`, `spin_cost`, `respin_col`, `finish_wave`); Test `sim_test.gd`.

- [ ] **Step 1: Test hỏng.**

```gdscript
func test_tree_board_choice() -> void:
	print("== Cây v3: lựa chọn trên bàn khai quẻ")
	# không cờ: bàn y hệt bản cũ (rng không đổi)
	var a = Game.new(51)
	var b = Game.new(51, {"preview_col": true, "hold_col": true, "favored_sect": true, "respin_row": true})
	a.stones = 99
	b.stones = 99
	a.spin()
	b.spin()
	check(a.steps[0].grid == b.steps[0].grid, "Có cờ nhưng không dùng: bàn y hệt")
	# Tiên Tri
	var p = Game.new(52, {"preview_col": true})
	p.stones = 999
	var ok := true
	for i in 15:
		var pv: Array = p.preview_col()
		p.spin()
		var g0: Array = p.steps[0].grid
		ok = ok and pv == [g0[0], g0[3], g0[6]]
	check(ok, "Tiên Tri: cột xem trước trùng cột trái của lần khai quẻ thật (15 lần)")
	check(Game.new(52).preview_col().is_empty(), "Không có nút: không xem trước")
	# Định Quẻ
	var h = Game.new(53, {"hold_col": true})
	h.stones = 999
	h.spin()
	var before: Array = h.grid.duplicate()
	check(h.toggle_hold(2), "Giữ cột 3")
	check(h.spin_cost() == Game.SPIN_BASE + Game.SPIN_STEP * h.paid_spins + Game.HOLD_COST, "Giá +5 khi giữ cột")
	h.spin()
	var g1: Array = h.steps[0].grid
	check(g1[2] == before[2] and g1[5] == before[5] and g1[8] == before[8] or h.qi, "Cột 3 giữ nguyên ở bàn mới (trừ khi Khí vận đè hàng giữa)")
	check(h.held_col == -1, "Quay xong thì bỏ giữ")
	check(not Game.new(53).toggle_hold(0), "Không có nút: không giữ được")
	# Chủ Môn
	var f = Game.new(54, {"favored_sect": true})
	var w0: int = f.sym_weights().kiem
	check(f.set_favored("kiem") and f.sym_weights().kiem == roundi(w0 * 1.3), "Chủ Môn: trọng số ×1,3")
	f.stones = 99
	f.spin()
	check(not f.set_favored("dan"), "Đã khai quẻ trong đợt thì không đổi được")
	f.veins = 99
	f.finish_wave("lose")
	check(f.favored == "" and f.set_favored("dan"), "Đợt mới: xoá lựa chọn, chọn lại được")
	# Xoay hàng
	var r = Game.new(55, {"respin_row": true})
	r.stones = 99
	r.spin()
	var rb: Array = r.grid.duplicate()
	r.respin_row(1)
	var rg: Array = r.steps[0].grid
	check(rg.slice(0, 3) == rb.slice(0, 3) and rg.slice(6, 9) == rb.slice(6, 9), "Xoay hàng 2: hàng 1 và 3 giữ nguyên")
	check(not r.can_respin(), "Xoay hàng dùng chung lượt xoay lại")
	var r0 = Game.new(55)
	r0.stones = 99
	r0.spin()
	r0.respin_row(1)
	check(r0.can_respin(), "Không có nút: xoay hàng không làm gì")
```

- [ ] **Step 2: Chạy → hỏng.**

- [ ] **Step 3: Cài đặt.**

```gdscript
const HOLD_COST := 5
var held_col := -1 # Định Quẻ: cột giữ nguyên ở lần khai quẻ kế
var favored := "" # Chủ Môn: môn ưu tiên của đợt
var wave_spins := 0 # số lần khai quẻ trong đợt hiện tại


## Rút 9 ô cho lần khai quẻ kế trên rng (giữ cột held_col, Khí vận đè hàng giữa). Dùng chung cho spin và preview_col.
func _draw_grid() -> Array:
	var gr: Array = []
	for i in 9:
		if held_col >= 0 and i % 3 == held_col and grid.size() == 9:
			gr.append(grid[i])
		else:
			gr.append(roll_sym())
	if miss >= qi_need():
		var s: String = VK.SECT_KEYS[rng.randi_range(0, 3)]
		gr[3] = s
		gr[4] = s
		gr[5] = s
	return gr


## Tiên Tri: 3 ký hiệu cột trái (ô 0, 3, 6) của lần khai quẻ kế; không đổi trạng thái.
func preview_col() -> Array:
	if not bool(mods.get("preview_col", false)):
		return []
	var saved := rng.state
	var gr := _draw_grid()
	rng.state = saved
	return [gr[0], gr[3], gr[6]]


## Định Quẻ: chọn/bỏ cột c (0–2) giữ nguyên ở lần khai quẻ kế. Cần đã có bàn.
func toggle_hold(c: int) -> bool:
	if not bool(mods.get("hold_col", false)) or phase != "prep" or grid.size() != 9 or c < 0 or c > 2:
		return false
	held_col = -1 if held_col == c else c
	return true


## Chủ Môn: chọn môn ưu tiên (trọng số ×1,3) trước lần khai quẻ đầu của đợt.
func set_favored(sect: String) -> bool:
	if not bool(mods.get("favored_sect", false)) or phase != "prep" or wave_spins > 0 or not VK.SECT_KEYS.has(sect):
		return false
	favored = sect
	return true
```
  - `spin`: thay đoạn rút ô + Khí vận:
    ```gdscript
    stats.spins += 1
    wave_spins += 1
    qi = miss >= qi_need()
    var gr: Array = _draw_grid()
    held_col = -1
    ```
    (xoá vòng `for i in 9: gr.append(roll_sym())` và khối `if miss >= qi_need(): ...` cũ). Thứ tự gọi `rng` không đổi khi không giữ cột → test "bàn y hệt" qua.
  - `spin_cost`: trước `return`, `var hold := HOLD_COST if held_col >= 0 else 0`; `return maxi(1, roundi(base * k)) + hold`. Nhánh miễn phí đầu (`first_spin_free`) cũng cộng `hold`: `return hold`.
  - `sym_weights`: trong vòng môn: `var mul := 1.3 if k == favored else 1.0`; `w[k] = maxi(0, roundi(SECT_WEIGHT * (1.0 + shop.eff("sect_weight_pct", k) / 100.0) * mul))`.
  - Xoay hàng — tách phần chung của `respin_col`:
    ```gdscript
    func respin_col(c: int) -> void:
        if c < 0 or c > 2:
            return
        _respin_cells([c, c + 3, c + 6], "cột %d" % (c + 1))


    ## Hoành Chuyển: xoay lại hàng r (0–2), dùng chung lượt xoay lại.
    func respin_row(r: int) -> void:
        if not bool(mods.get("respin_row", false)) or r < 0 or r > 2:
            return
        _respin_cells([r * 3, r * 3 + 1, r * 3 + 2], "hàng %d" % (r + 1))


    func _respin_cells(cells_idx: Array, label: String) -> void:
        if not can_respin():
            return
        respins_used += 1
        stats["respins"] = int(stats.get("respins", 0)) + 1
        var gr: Array = grid.duplicate()
        for i in cells_idx:
            gr[i] = roll_sym()
        if not _resolve(gr):
            add_log("Xoay lại %s: trượt." % label)
    ```
    (cột rút theo thứ tự hàng 0→2 như cũ: `[c, c+3, c+6]` giữ đúng thứ tự `rng`).
  - `finish_wave` nhánh còn ván: thêm `held_col = -1`, `favored = ""`, `wave_spins = 0`.

- [ ] **Step 4: Chạy `sim_test` → `FAILS: 0`** (kể cả "Tái lập" và "Xoay lại 1 cột").
- [ ] **Step 5: Commit** — `feat(cây): lựa chọn trên bàn — xoay hàng, Chủ Môn, Tiên Tri, Định Quẻ`.

---

### Task 10: ◇ Đệ tử — Tẩy Linh Căn, Truyền Công

**Files:** Modify `godot/scripts/game.gd` (`tan_cong`, hàm mới, `finish_wave`); Test `sim_test.gd`.

- [ ] **Step 1: Test hỏng.**

```gdscript
func test_tree_unit_choice() -> void:
	print("== Cây v3: lựa chọn với đệ tử")
	var g = Game.new(61, {"change_element": true, "truyen_cong": true})
	g.units.clear()
	var u: Dictionary = g.recruit("kiem", 1, "Kim")
	check(g.can_change_element(u.id) and g.change_element(u.id, "Hỏa") and u.el == "Hỏa", "Tẩy Linh Căn: đổi Kim → Hỏa")
	var u2: Dictionary = g.recruit("dan", 1, "Thủy")
	check(not g.change_element(u2.id, "Mộc"), "1 lần mỗi đợt")
	var hi: Dictionary = g.recruit("loi", 6, "Kim")
	g.veins = 99
	g.finish_wave("lose")
	check(not g.change_element(hi.id, "Mộc"), "Chỉ đệ tử Luyện Khí")
	check(g.change_element(u2.id, "Mộc"), "Đợt mới đổi lại được")
	# Truyền Công
	var a: Dictionary = g.recruit("kiem", 3, "Kim")
	var mate: Dictionary = g.recruit("kiem", 2, "Mộc")
	var st0: int = g.stones
	check(g.can_truyen_cong(a.id), "Tu vi 3 + có đồng môn → truyền được")
	g.tan_cong(a.id, true)
	check(g.get_unit(a.id) == null and int(u.pts) + int(mate.pts) >= 3 and g.stones == st0, "Truyền Công: người bị phế biến mất, không nhận linh thạch")
	check(int(u.pts) == 2 or int(mate.pts) == 3, "Đồng môn tu vi cao nhất (hoà → id nhỏ) +1 tu vi")
	var lone: Dictionary = g.recruit("the", 4, "Thổ")
	check(not g.can_truyen_cong(lone.id), "Không có đồng môn → không truyền")
	var g0 = Game.new(61)
	var x: Dictionary = g0.recruit("kiem", 3)
	g0.recruit("kiem", 1)
	check(not g0.can_truyen_cong(x.id), "Không có nút: không truyền")
```

  Lưu ý: `u` (Kiếm tu tu vi 1) và `mate` (tu vi 2) cùng môn với `a`; đồng môn tu vi cao nhất là `mate` → `mate.pts` 2 → 3.

- [ ] **Step 2: Chạy → hỏng.**

- [ ] **Step 3: Cài đặt.**

```gdscript
var element_changed := false # Tẩy Linh Căn đã dùng trong đợt


func can_change_element(id: int) -> bool:
	var u = get_unit(id)
	return bool(mods.get("change_element", false)) and not element_changed and phase == "prep" and u != null and int(u.realm) == 0


## Tẩy Linh Căn: đổi linh căn 1 đệ tử Luyện Khí, 1 lần mỗi đợt.
func change_element(id: int, el: String) -> bool:
	var u = get_unit(id)
	if not can_change_element(id) or not VK.ELS.has(el) or el == u.el:
		return false
	u.el = el
	element_changed = true
	add_log("Tẩy Linh Căn: %s đổi linh căn sang %s." % [VK.SECT[u.sect].name, el])
	return true


## Đồng môn nhận Truyền Công: tu vi cao nhất, hoà → id nhỏ nhất; null nếu không có.
func _truyen_target(u):
	var best = null
	for o in units:
		if o.id != u.id and o.sect == u.sect and (best == null or int(o.pts) > int(best.pts) or (int(o.pts) == int(best.pts) and o.id < best.id)):
			best = o
	return best


func can_truyen_cong(id: int) -> bool:
	var u = get_unit(id)
	return bool(mods.get("truyen_cong", false)) and u != null and int(u.pts) >= 3 and _truyen_target(u) != null
```
  `tan_cong`:
```gdscript
## Phế bỏ đệ tử: nhận linh thạch; truyen = Truyền Công (nếu được): đồng môn +tu vi/3 thay vì linh thạch.
func tan_cong(id: int, truyen := false) -> void:
	var u = get_unit(id)
	if u == null:
		return
	if truyen and can_truyen_cong(id):
		var t = _truyen_target(u)
		var gain: int = int(u.pts) / 3
		remove_unit(id)
		set_pts(t, int(t.pts) + gain)
		add_log("Truyền Công: %s nhận +%d tu vi." % [VK.SECT[t.sect].name, gain])
		return
	remove_unit(id)
	var stones_gain: int = discard_gain(u)
	stones += stones_gain
	add_log("Phế bỏ %s (%s): +%d linh thạch." % [VK.SECT[u.sect].name, u.el, stones_gain])
```
  `finish_wave` nhánh còn ván: `element_changed = false`.

- [ ] **Step 4: Chạy `sim_test` → `FAILS: 0`.**
- [ ] **Step 5: Commit** — `feat(cây): lựa chọn với đệ tử — Tẩy Linh Căn, Truyền Công`.

---

### Task 11: Giao diện màn chơi cho nút ◇ + Home chọn môn

**Files:** Modify `godot/scripts/main.gd` (`_build_home`, `render_home`, `start_run`, `_build_play`, `render_play`, `do_spin`, `_render_shop`, `_render_bar_unit`, `_render_overlay`). Không có test tự động ngoài `ui_test.gd`; kiểm tra bằng mắt.

Quy tắc chung: mọi điều khiển tạo một lần trong `_build_*`, ẩn/hiện + bật/tắt trong `render_*` theo `G.mods.get(<cờ>, false)`; mọi hành động bọc `act(func(): ...)` như code hiện có.

- [ ] **Step 1: Home — chọn môn khởi đầu.** Biến `var starter_sect := ""` và `var home_sect_row: HBoxContainer`. Trong `_build_home`, ngay trên nút bắt đầu ván, tạo `home_sect_row` gồm label "Truyền nhân:" và 4 nút `btn(VK.SECT[k].short, func(): starter_sect = k; render_home())`. `render_home`: `home_sect_row.visible = meta.mods().get("choose_starter_sect", false)`; nút đang chọn dùng `primary(...)`, nếu `starter_sect == ""` thì mặc định `"the"`. `start_run`:
  ```gdscript
  var m: Dictionary = meta.mods()
  if m.get("choose_starter_sect", false):
      m["starter_sect"] = starter_sect if starter_sect != "" else "the"
  G = Game.new(randi() % 1000000, m)
  ```
- [ ] **Step 2: Bàn khai quẻ.** Trong `_build_play`, ngay dưới hàng nút `↻ Cột`:
  - `respin_row_box` (HBox) gồm 3 nút `"↻ Hàng %d" % (r + 1)` gọi `do_respin_row(r)`.
  - `hold_box` (HBox) gồm 3 nút `"Giữ cột %d" % (c + 1)` gọi `act(func(): G.toggle_hold(c))`.
  - `favored_box` (HBox) gồm 4 nút `VK.SYM[k]` gọi `act(func(): G.set_favored(k))`.
  - `preview_lbl` (Label, 12px, màu `C_GOLD`).
  Trong `render_play` (đoạn cập nhật `respin_btns`):
  ```gdscript
  respin_row_box.visible = G.mods.get("respin_row", false)
  for rb in respin_row_box.get_children(): rb.disabled = rolling or in_battle or not G.can_respin()
  hold_box.visible = G.mods.get("hold_col", false)
  for c in 3:
      var hb: Button = hold_box.get_child(c)
      hb.disabled = rolling or in_battle or G.grid.size() != 9
      hb.text = ("✓ Giữ cột %d" if G.held_col == c else "Giữ cột %d") % (c + 1)
  favored_box.visible = G.mods.get("favored_sect", false)
  for i in VK.SECT_KEYS.size():
      var fb: Button = favored_box.get_child(i)
      fb.disabled = rolling or in_battle or G.wave_spins > 0
      fb.text = ("★ " if G.favored == VK.SECT_KEYS[i] else "") + VK.SYM[VK.SECT_KEYS[i]]
  preview_lbl.visible = G.mods.get("preview_col", false)
  if preview_lbl.visible and not rolling:
      preview_lbl.text = "Tiên Tri · cột trái quẻ kế: " + " / ".join(G.preview_col().map(func(s): return VK.SYM[s]))
  ```
  `do_respin_row(r)`: chép `do_respin(c)`, đổi `G.respin_col(c)` → `G.respin_row(r)` và `var mine: bool = i / 3 == r`.
  `do_spin`: trước `G.spin()` lưu `var held: int = G.held_col`; trong vòng `for i in 9`: `roll_done.append(i == locked_idx or (held >= 0 and i % 3 == held))`; sau vòng, với mọi `i` có `i % 3 == held`: `_set_cell(i, roll_info.steps[0].grid[i])` và viền `C_GOLD`.
- [ ] **Step 3: Phường Thị.** Trong `_render_shop`:
  - Nút giá: `"%d ◆" % int(it.price)` → `"%s ◆" % ("Tặng" if sh.price(i) == 0 else str(sh.price(i)))`.
  - Nếu `G.mods.get("shop_hold", false)` và `not s.sold`: thêm nút nhỏ vào `foot` trước nút giá: `btn("📌" if sh.held == idx else "Ghim", func(): act(func(): G.shop.toggle_hold(idx)))`, tooltip `"Ký Gửi: giữ món này sang đợt sau"`.
  - Túi đan: nếu `G.mods.get("sell_pill", false)`, sau mỗi `pb` thêm `btn("Bán +%d" % (int(pit.price) / 2), func(): act(func(): G.shop.sell_pill(G, bi)))`, tắt khi `G.phase != "prep" or rolling`.
- [ ] **Step 4: Thanh đệ tử** (`_render_bar_unit`, khối phải `right`), sau nút "Phế bỏ":
  ```gdscript
  if G.can_truyen_cong(uid):
      right.add_child(btn("Truyền Công → đồng môn", func(): act(func(): G.tan_cong(uid, true))))
  if G.can_change_element(uid):
      var er := HBoxContainer.new()
      for el in VK.ELS:
          if el != u.el:
              var e2: String = el
              er.add_child(btn(e2, func(): act(func(): G.change_element(uid, e2))))
      right.add_child(label("Tẩy Linh Căn:", 11, Color(0.66, 0.6, 0.54)))
      right.add_child(er)
  ```
- [ ] **Step 5: Bảng chọn Trúc Cơ** (`_render_overlay`), sau vòng nút bị động:
  ```gdscript
  if G.can_reroll_offer(uid):
      modal_box.add_child(btn("Tái Ngộ · rút lại bảng chọn (1 lần/ván)", func():
          G.reroll_offer(uid)
          render_play()))
  ```
- [ ] **Step 6: Kiểm tra bằng mắt.** Tạm cho hồ sơ đủ Đạo Vận: trong game mở màn cây, mở tất cả nút ◇ (hoặc sửa `user://profile.json` thêm `"dao_van": 999`). Chạy `"$G" --path godot`, vào ván, kiểm tra: xoay hàng, giữ cột (cột đứng yên khi quay, giá +5), chọn môn ưu tiên (khóa sau lần quay đầu), dòng Tiên Tri trùng cột trái sau khi quay, ghim hàng qua đợt, bán đan, Truyền Công, Tẩy Linh Căn, Tái Ngộ, Home chọn môn khởi đầu. Chạy `ui_test.gd` → `FAILS: 0`.
- [ ] **Step 7: Commit** `godot/scripts/main.gd` — `feat(cây): giao diện cho nút lựa chọn và chọn môn khởi đầu`.

---

### Task 12: Chạy toàn bộ test

- [ ] **Step 1:** Chạy lần lượt `sim_test`, `passive_test`, `ui_test`, `audio_test`, `fx_test`:
  ```bash
  for t in sim_test passive_test ui_test audio_test fx_test; do echo "== $t"; "$G" --headless --path godot -s res://tests/$t.gd 2>&1 | grep -E "FAIL|FAILS|Kết quả|rror"; done
  ```
  Expected: mọi bộ 0 FAIL, không có `SCRIPT ERROR`.
- [ ] **Step 2:** Sửa lỗi nếu có (dùng skill superpowers:systematic-debugging), commit riêng `fix: ...`.

---

### Task 13: Cân bằng (theo skill `balancing-van-kiep`)

- [ ] **Step 1:** Chạy nền `balance.gd` và `tree_ablation.gd` (lâu → `run_in_background`, ghi log ra file trong scratchpad), ghi lại tỉ lệ thắng cây trống / cây đầy và 5 nút ablation kéo mạnh nhất.
- [ ] **Step 2:** So mục tiêu: cây trống ~88% (không đổi), cây đầy ≤ 99,5%. Nếu vượt: giảm số của nút đứng đầu ablation trong `skill_tree.json` (và bảng spec mục 5), chạy lại. **Không** đổi `HP_PER_WAVE`/`DMG_PER_WAVE`/`ENEMY_*_MULT` khi người dùng chưa duyệt.
- [ ] **Step 3:** Commit số đã chỉnh (nếu có) — `balance(cây): ...` kèm số liệu trong message.

---

### Task 14: Tài liệu

**Files:** `CLAUDE.md`, `cay-ky-nang-dac-ta.md`, `docs/superpowers/specs/2026-12-04-cay-truyen-thua-v3-design.md` (trạng thái → "đã triển khai").

- [ ] **Step 1: `CLAUDE.md`.** Mục Kiến trúc, dòng `meta.gd`: thêm "gộp hiệu ứng ở `scripts/tree_effects.gd` (hàm thuần: `mods(tree, owned)`, `summary(m)`)". Thêm dòng: "`data/skill_tree.json` v3: 7 nhánh theo loại kĩ năng, vị trí tự tính từ `ring`/`lane` (`tree_view.gd` `layout_pos`), nút `coming_soon` không mua được, `kind: "choice"` = nút lựa chọn (◇) — luật trong `game.gd`/`shop.gd`, bot bỏ qua." Cập nhật dòng số liệu cân bằng với kết quả Task 13.
- [ ] **Step 2: `cay-ky-nang-dac-ta.md`.** Thêm ở đầu: "> Cấu trúc cây từ 2026-12-04: xem `docs/superpowers/specs/2026-12-04-cay-truyen-thua-v3-design.md` (v3, 7 nhánh). Phần cấu trúc 3 nhánh dưới đây đã cũ."
- [ ] **Step 3: Commit** — `docs: cây truyền thừa v3 trong CLAUDE.md và đặc tả cây`.

---

## Tự rà kế hoạch so với spec

| Spec | Task |
|---|---|
| 1. JSON v3, nhánh, ring/lane, coming_soon, giữ id cũ | 2 |
| 2. tree_effects tách riêng, nút Sắp có | 1, 2 |
| 3. Kiểu hiệu ứng, caps, `Shop.new(seed, mods)` | 1, 4–8 |
| 4. Vị trí tự tính, zoom 0,35, vẽ Sắp có | 2, 3 |
| 5. Danh sách nút | 2 |
| 6. Luật ◇ | 7 (giữ hàng, bán đan), 8 (Tái Ngộ, Song Truyền), 9, 10, 6 (chọn môn) |
| 7. 8 bị động, `pool`, `offer`, icon tạm | 8 |
| 8. Giao diện | 3, 11 |
| 9. Kiểm thử | 1, 2, 4–10, 12 |
| 10. Cân bằng | 13 |
| 11. Việc sau | ngoài phạm vi; nút Sắp có ở Task 2 |
