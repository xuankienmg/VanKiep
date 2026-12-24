# Bỏ hệ thống ngũ hành Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Game không còn hành ở luật, dữ liệu, giao diện, chữ và wiki; nội dung dính ngũ hành được thay hiệu ứng, giữ id và giá.

**Architecture:** Trường luật `el` biến mất. Phần hình cần màu dùng trường chỉ-hiển-thị `tone`, một trong 5 khoá bảng màu, suy ra từ môn (đệ tử) hoặc loài (yêu). Sheet hiệu ứng giữ nguyên tên file, tra qua `VK.TONE_FILE`. Nhóm yêu nhận diện bằng loài + pha.

**Tech Stack:** Godot 4.7 / GDScript, JSON, gettext `.po`, VitePress.

**Spec:** `docs/superpowers/specs/2026-12-24-bo-ngu-hanh-design.md`

---

## Điều kiện bắt đầu

- [ ] Phần yêu mới (Ảnh Báo, Chu Mẫu, U Minh Lộc) đã xong và **đã commit**: `git log -- godot/scripts/yeu_skills.gd` có kết quả, `git status --short godot/scripts/battle.gd godot/scripts/data.gd` rỗng.
- [ ] Phần vòng quay (`bat_quai_dial.gd`, `dial_fx.gd`, `dial_reel.gd`, `ui_board.gd`) đã commit.
- [ ] `sim_test`, `elite_test`, `stage_test`, `locale_test` đang `FAILS: 0`. Ghi lại nếu có bài trượt sẵn.

Chưa đủ thì dừng: hai bên cùng sửa `battle.gd` và `data.gd`.

## Quy ước

- Lệnh test: `godot --headless --path godot -s res://tests/<tên>.gd`, timeout 3 phút, `APPDATA` trỏ thư mục tạm. Không chạy `balance.gd`, `tree_ablation.gd`, `passive_power.gd`, `VK_FULL=1`.
- Giữ kiểu xuống dòng của từng file (`ui_board.gd`, `bat_quai_dial.gd` là CRLF).
- Task 1–4 để cây mã ở trạng thái chưa chạy được trọn vẹn giữa các bước; chỉ commit khi test nêu ở cuối task qua.
- Bỏ lượt rút hành làm lệch luồng `rng`: test ghi cứng kết quả theo seed phải tính lại kì vọng **từ luật**, không chép kết quả mới vào cho qua.

## Bản đồ file

| File | Việc |
|---|---|
| `scripts/data.gd` | Bỏ `ELS`, `EL_COLOR`, `KHAC`, `HANH_ID`, `mult`, `counter_of`, `el_name`, `el_tag`, `wave_els`; thêm `TONE*`, `sect_tone`, `enemy_tone`; `WAVES` ba cột; `hanh.*` thành `truc_co_chung` |
| `scripts/game.gd` | Bỏ `els`, `line_el`, linh căn; Thiên Phú, Tẩy Tủy, Hoành Chuyển mới; `merged_q` |
| `scripts/battle.gd`, `yeu_skills.gd` | Bỏ hệ số hành; `phase` cho yêu; `tone`; nổ theo số yêu hạ; hệ số sát thương mới |
| `scripts/tree_effects.gd`, `data/skill_tree.json`, `data/items.json`, `data/relics.json`, `data/relic_pairs.json` | Hiệu ứng thay thế |
| `scripts/passives.gd`, `passive_fx.gd`, `actives.gd`, `formations.gd`, `shop.gd` | Theo dữ liệu mới |
| `scripts/battle_view*.gd`, `skill_vfx.gd`, `summon_fx.gd`, `tk_scene.gd`, `sfx.gd` | `el` → `tone` |
| `scripts/play_ui.gd`, `scripts/ui/*` | Bỏ nhãn hành, mũi tên khắc, vòng năm hành |
| `locale/*.po`, `tools/wiki_data.gd`, `wiki/*` | Chữ và wiki |
| `scripts/run_save.gd` | `VERSION` + 1 |
| `tests/no_el_test.gd` | Mới: quét còn sót, kiểm bảng màu và nhóm yêu |

---

### Task 1: Bảng màu và dữ liệu yêu

**Files:** Modify `godot/scripts/data.gd`; Create `godot/tests/no_el_test.gd`

- [ ] **Step 1: Test thất bại**

```gdscript
extends SceneTree
## Ngũ hành đã bỏ (spec 2026-12-24-bo-ngu-hanh): bảng màu, nhóm yêu, không còn sót chữ / khoá cũ.
## Chạy: godot --headless --path godot -s res://tests/no_el_test.gd

const VK = preload("res://scripts/data.gd")
var fails := 0


func check(cond: bool, name: String) -> void:
	if not cond:
		fails += 1
		print("  FAIL ", name)


func _init() -> void:
	test_tone()
	test_waves()
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)


func test_tone() -> void:
	for s in VK.SECT:
		check(VK.TONE.has(VK.sect_tone(s)), "Môn %s có màu" % s)
	for e in VK.ENEMY:
		check(VK.TONE.has(VK.enemy_tone(e)), "Loài %s có màu" % e)
	for k in VK.TONE:
		check(VK.TONE_FILE.has(k), "Màu %s có hậu tố sheet" % k)


## Khung yêu và dự báo đếm theo loài + pha, nên cặp này không được trùng trong một đợt.
func test_waves() -> void:
	for w in range(1, VK.WAVES.size() + 1):
		var seen := {}
		for g in VK.WAVES[w - 1]:
			check(g[1] is int, "Đợt %d: nhóm %s dạng [loài, số, pha]" % [w, g[0]])
			var key := "%s/%d" % [g[0], VK.group_phase(g)]
			check(not seen.has(key), "Đợt %d không trùng nhóm %s" % [w, key])
			seen[key] = true
```

Chạy, mong đợi: lỗi biên dịch vì chưa có `VK.sect_tone`.

- [ ] **Step 2: Bảng màu** — thay `ELS`, `EL_COLOR`, `KHAC` ở đầu `data.gd`:

```gdscript
## Bảng màu của hiệu ứng (chỉ hình, không có luật). Đệ tử theo môn, yêu theo loài.
const TONE := {
	"vang": Color(0.88, 0.76, 0.35),
	"luc": Color(0.36, 0.72, 0.36),
	"lam": Color(0.29, 0.64, 0.91),
	"do": Color(0.91, 0.34, 0.29),
	"dat": Color(0.69, 0.48, 0.27),
}
## Hậu tố tên file sheet (assets/fx/*_<hậu tố>.png) của từng màu.
const TONE_FILE := {"vang": "kim", "luc": "moc", "lam": "thuy", "do": "hoa", "dat": "tho"}
const SECT_TONE := {"the": "dat", "kiem": "vang", "loi": "lam", "dan": "luc", "thu": "do", "tran": "lam", "khoi": "vang"}
const ENEMY_TONE := {
	"bang_lang": "lam", "hoa_ho": "do", "ngoc_quy": "luc", "tu_lang": "dat", "kim_ho": "vang",
	"lang": "luc", "ho": "do", "quy": "dat", "nha": "vang", "thi": "do", "vu": "luc",
	"anh_bao": "vang", "chu_mau": "luc", "u_minh_loc": "lam", "nhen_con": "luc",
	"lang_vuong": "luc", "ho_vuong": "do", "huyen_quy": "dat",
}


static func sect_tone(sect: String) -> String:
	return SECT_TONE.get(sect, "vang")


static func enemy_tone(type: String) -> String:
	return ENEMY_TONE.get(type, "dat")
```

Test ở Step 1 dùng `.get` nên không bắt được loài quên khai; thêm vào `test_tone`: `check(VK.ENEMY_TONE.has(e), "Loài %s khai màu" % e)` và tương tự `VK.SECT_TONE.has(s)`.

Xoá `el_name`, `HANH_ID`, `mult`, `counter_of`, `el_tag`, `wave_els`.

- [ ] **Step 3: `WAVES` ba cột.** Bỏ cột hành bằng script chỉ đụng khối `const WAVES`:

```python
import re, io
p = "godot/scripts/data.gd"
s = io.open(p, encoding="utf-8", newline="").read()
a = s.index("const WAVES := ["); b = s.index("\n]", a)
s = s[:a] + re.sub(r'(\["\w+"), "(?:Kim|Mộc|Thủy|Hỏa|Thổ)"', r"\1", s[a:b]) + s[b:]
io.open(p, "w", encoding="utf-8", newline="").write(s)
```

Rồi đổi chỉ số cột:

```gdscript
static func group_phase(g: Array) -> int:
	return int(g[2]) if g.size() > 2 else 0
```

Trong `group_count`: `int(g[2])` → `int(g[1])`, `float(g[2])` → `float(g[1])`. Sửa chú thích "đơn hành ★" trong khối `WAVES`. Nếu `test_waves` báo trùng nhóm do lịch yêu mới, gộp hai nhóm trùng thành một, cộng số lượng.

- [ ] **Step 4:** `no_el_test` → `FAILS: 0`. Chưa commit (các file khác còn gọi hàm cũ).

### Task 2: Trận đấu

**Files:** Modify `battle.gd`, `yeu_skills.gd`, `passive_fx.gd`, `actives.gd`, `formations.gd`; Test `sim_test.gd`, `elite_test.gd`, `active_test.gd`, `passive_test.gd`

- [ ] **Step 1: Test thất bại** — thay ba dòng kiểm `VK.mult` trong `sim_test.gd`:

```gdscript
	# Không còn khắc chế: đòn của yêu loài nào lên đệ tử môn nào cũng đúng công gốc
	for type in ["lang", "hoa_ho", "quy"]:
		for sect in ["kiem", "loi", "dan"]:
			var gm := Game.new(7)
			gm.recruit(sect)
			var bm = gm.begin_battle()
			var em = bm.spawn({"type": type, "row": 1.0}, 9.0)
			var um = bm.units[-1]
			um.max_hp = 1000.0
			um.hp = 1000.0
			um.shield = 0.0
			um.dr_base = 0.0
			um.skills = {}
			bm.hit(em, um, 10.0)
			check(is_equal_approx(um.hp, 990.0), "%s đánh %s đúng 10 sát thương" % [type, sect])
```

- [ ] **Step 2: `hit`.** Xoá `mul`, `KHAC_SFX`, khối `g.stats.khac/bi/neu`, `last_khac`. `d` khởi tạo bằng `base`. Nhánh đệ tử đánh yêu thành:

```gdscript
		if src.is_unit:
			d *= 1.0 + float(m.get("dmg_add", 0.0)) # Công Pháp Tinh Thông
			if tgt.hp > tgt.max_hp * HEALTHY_AT:
				d *= 1.0 + g.shop.eff("healthy_dmg_pct") / 100.0 # Phá Thế Châu
```

với `const HEALTHY_AT := 0.8`. Số bay của đòn thường luôn dùng kiểu `""`; bỏ khoá `"khac"`, `"bi"` ở `DAMAGE_SIZE` và nhánh tương ứng trong `add_num`/`num_hidden`. `react(tgt, "hit", src.tone, false)`.

- [ ] **Step 3: `tone` và `phase`.** Đệ tử vào trận: `"tone": VK.sect_tone(u.sect)`. Yêu (`spawn`): `"tone": VK.enemy_tone(sp.type), "phase": int(sp.get("phase", 0))`. `_build_queue`: bỏ `"el"`, thêm `"phase": ph`. Con do boss / Chu Mẫu gọi: bỏ `"el"`, không khai `phase` (0). Linh thú, khôi lỗi: `"tone": owner.tone`; yêu bị thuần: `"tone": e.tone`.
  Chữ kí: `add_vfx(..., tone := "")` ghi `"tone"`, `react(tgt, kind, tone := "", heavy := false)`.
  Đổi máy móc trong 5 file của task: `VK.EL_COLOR[x.el]` → `VK.TONE[x.tone]`, `String(u.el)` → `String(u.tone)`, `v["el"]` → `v["tone"]`, `u.ven_el` → `u.ven_tone`, `"Hỏa"` trong `react` → `"do"`. Sét tịch tà "luôn sắc Kim" → `"vang"`.

- [ ] **Step 4: Phần Thiên.** Test trong `passive_test.gd` thay bài `last_khac`: hạ lần lượt 4 yêu cạnh một yêu thứ năm, bài kiểm máu yêu thứ năm chỉ giảm ở lần hạ thứ 4 và yêu cách hơn 1 ô không mất máu. Luật:

```gdscript
const BURST_EVERY := 4
var kill_n := 0 # số yêu đã hạ trong trận (Phần Thiên)
```

Trong vòng gom yêu gục, sau `killed.append(e)`: `kill_n += 1` rồi `e["bursts"] = kill_n % BURST_EVERY == 0`; vòng nổ thay điều kiện `last_khac` bằng `if not k.bursts: continue`; khoá mods đọc là `kill_burst`. Yêu bị vụ nổ hạ được xử lý ở bước sau nên không nổ dây chuyền trong cùng bước. Nhật ký chỉ còn `log.kill`.

- [ ] **Step 5: Tứ Môn Trận.** `formations.gd`: đếm `sects[u.sect] = true`, điều kiện `m.get("four_sects", false) and sects.size() >= 4`, khoá nhóm `"four_sects"`; `battle.gd` đọc `buffs.get("four_sects", 0)`.

- [ ] **Step 6:** Gỡ tham số `el` khỏi các lệnh `spawn`/`group_count` trong test. Chưa chạy được tới khi xong Task 3.

### Task 3: Ván chơi

**Files:** Modify `game.gd`, `passives.gd`, `shop.gd`, `run_save.gd`, `tests/bot.gd`; Test `sim_test.gd`, `passive_test.gd`

- [ ] **Step 1: Bàn chiêu mộ.** Bỏ `els`, `line_el`, 9 lượt rút hành trong `_draw_grid` (trả thẳng `gr`) và mọi nơi đọc `d.grid`/`d.els`. Test: cùng seed → cùng bàn và cùng đệ tử; xác suất ký hiệu không đổi (bài cũ).

- [ ] **Step 2: Đệ tử.** `make_unit` bỏ lượt rút và trường `el`. Chữ kí mới `recruit(sect, pts := 1, r: RandomNumberGenerator = null, q := 0)`; sửa các chỗ gọi: `game.gd` (đường trúng), `shop.gd` (`g.recruit(s.sect, int(it.pts), rng)`), `ui_admin.gd`, test. `merged_q_el` → `merged_q(t, d) -> int: return maxi(int(t.get("q", 0)), int(d.get("q", 0)))`; xem trước bỏ `el_from`/`el_to`. Ô hàng cửa hàng bỏ khoá `"el"`. `stats` bỏ `khac`, `bi`, `neu`.

- [ ] **Step 3: Thiên Phú.** Test: có cờ → đệ tử đầu `q >= 1`, phẩm rút được cao hơn thì giữ; đệ tử thứ hai không đổi. Luật:

```gdscript
## Thiên Phú: đệ tử đầu tiên của ván ít nhất là Nội môn.
func _apply_first_quality(u: Dictionary) -> void:
	if first_quality_used or not bool(mods.get("starter_quality", false)):
		return
	first_quality_used = true
	if int(u.q) < 1:
		u.q = 1
		add_log(Txt.t("log.talent_quality", {"sect": VK.sect_name(u.sect), "quality": VK.quality_name(1)}))
```

- [ ] **Step 4: Hoành Chuyển.** Test: bật cờ, 300 lần Cải vận qua nhiều seed không ra `"tap"` và luôn khác ký hiệu cũ; tắt cờ vẫn có lần ra `"tap"`; Cải Mệnh (`change_fate`) không đổi luật. Luật:

```gdscript
func _redraw_cell(i: int, no_tap := false) -> Array:
	var gr := grid.duplicate()
	for attempt in REROLL_TRIES + 1:
		gr[i] = roll_cell(i)
		if gr[i] != grid[i] and not (no_tap and gr[i] == "tap"):
			return gr
	if no_tap: # hết lượt thử: rút đều trong các môn khác
		var pool: Array = sects.filter(func(s): return s != grid[i])
		if not pool.is_empty():
			gr[i] = pool[rng.randi_range(0, pool.size() - 1)]
	return gr
```

`reroll_cell` gọi `_redraw_cell(i, bool(mods.get("reroll_no_tap", false)))`.

- [ ] **Step 5: Tẩy Tủy.** Test: chỉ Luyện Khí, một lần mỗi đợt, có lại ở đợt sau, `u.roll` đổi, `wash_undo` trả đúng bộ cũ, sau khi vào trận không trả lại được, không làm lệch `rng`/`q_rng`. Luật thay `change_element`:

```gdscript
var washed := false # Tẩy Tủy đã dùng trong đợt
var wash_old := {} # {uid, roll}: bộ chỉ số trước khi tẩy, đổi lại được tới khi vào trận


func can_wash(id: int) -> bool:
	var u = get_unit(id)
	return bool(mods.get("wash_roll", false)) and not washed and phase == "prep" and u != null and int(u.realm) == 0


func wash(id: int) -> bool:
	if not can_wash(id):
		return false
	var u = get_unit(id)
	wash_old = {"uid": id, "roll": u.roll.duplicate()}
	u.roll = _roll_stats()
	washed = true
	add_log(Txt.t("log.wash", {"sect": VK.sect_name(u.sect)}))
	return true


func can_wash_undo(id: int) -> bool:
	return phase == "prep" and int(wash_old.get("uid", -1)) == id and get_unit(id) != null


func wash_undo(id: int) -> bool:
	if not can_wash_undo(id):
		return false
	get_unit(id).roll = wash_old.roll
	wash_old = {}
	return true
```

`washed = false` và `wash_old = {}` ở chỗ cũ đặt lại `element_changed`; `begin_battle` đặt `wash_old = {}`.

- [ ] **Step 6: Thái Cực Đồ.** `_relic_stats`: đếm môn khác nhau của người trên sân, đủ 4 thì cộng `shop.eff("four_sect_pct")`. Test cả hai phía ngưỡng (3 môn, 4 môn).

- [ ] **Step 7: Bị động chung.** `data.gd`: 5 mục `hanh.*` đổi `tier` thành `"truc_co_chung"`, bỏ `element`. `passives.gd`: `stat_active` và dòng 335 so với `"truc_co_chung"`; cuối `offer`:

```gdscript
	var shared: Array = VK.pool("", "truc_co_chung").filter(func(id): return not u.skills.has(id))
	if not shared.is_empty():
		picks.append(shared[rng.randi_range(0, shared.size() - 1)])
	return picks
```

Test: bảng có đúng một chiêu chung đứng cuối; đã có 4 chiêu chung thì ra chiêu còn lại; đủ 5 thì không có; qua nhiều seed cả 5 chiêu đều xuất hiện.

- [ ] **Step 8:** `RunSave.VERSION` = 3 (hoặc giá trị đang có + 1).

### Task 4: Cây và cổ vật

**Files:** Modify `tree_effects.gd`, `data/skill_tree.json`, `data/relics.json`, `data/relic_pairs.json`; Test `sim_test.gd`

- [ ] **Step 1: JSON** (giữ id, giá, vị trí, điều kiện):

| id | effects mới |
|---|---|
| `hoa.ngu_hanh_tinh_thong` | `[{"type": "team.dmg", "add": 0.02}]` |
| `hoa.phan_thien` | `[{"type": "rule.flag", "flag": "kill_burst", "dmg": 6, "radius": 1}]` |
| `moc.can_cot` | `[{"type": "rule.flag", "flag": "starter_quality"}]` |
| `tm.doi_linh_can` | `[{"type": "rule.flag", "flag": "wash_roll"}]` |
| `tc.xoay_hang` | `[{"type": "rule.flag", "flag": "reroll_no_tap"}]` |
| `tp.elements` | `[{"type": "talent", "key": "four_sects"}]` |
| `ngu_hanh_chau` | `stat: "healthy_dmg_pct", value: 12` |
| `thai_cuc_do` | `stat: "four_sect_pct", value: 15` |
| cặp `luan_chuyen` | `stat: "healthy_dmg_pct", value: 8` |

Bỏ `element.mult.ally.khac` khỏi `caps`.

- [ ] **Step 2: `tree_effects.gd`.** `BOOL_FLAGS`: `respin_row` → `reroll_no_tap`, `change_element` → `wash_roll`, thêm `starter_quality`. `defaults`: bỏ `choose_starter_el`, `khac_add`, `khac_burst`; thêm `"dmg_add": 0.0, "kill_burst": 0.0`. `_apply`: `"team.dmg": m.dmg_add += float(e.add)` và cờ `"kill_burst": m.kill_burst += float(e.dmg)`. Bỏ dòng kẹp trần `khac_add`. `summary`: dòng `stat.dmg_add` (+2%), `stat.kill_burst`, `stat.starter_quality`.

- [ ] **Step 3: Test.** Mua từng nút → đúng khoá mods; +2% đo bằng một nhát `hit`; Phá Thế Châu: yêu 81% máu nhận ×1,12, 80% nhận ×1; có cặp thì ×1,20.

- [ ] **Step 4:** `sim_test`, `passive_test`, `active_test`, `elite_test`, `no_el_test` đều `FAILS: 0`. Commit: `refactor(luật): bỏ ngũ hành, thay hiệu ứng nút cây, cổ vật, bị động`.

### Task 5: Hình trong trận và âm thanh

**Files:** Modify `battle_view.gd`, `battle_view_fx.gd`, `skill_vfx.gd`, `summon_fx.gd`, `tk_scene.gd`, `sfx.gd`; Test `fx_test.gd`, `audio_test.gd`

- [ ] **Step 1:** `skill_vfx.gd`, `summon_fx.gd`: bỏ `EL_KEY`, dùng `VK.TONE_FILE.get(tone, "kim")`; tham số `el` → `tone`. `tk_scene.gd`: biến `el` → `tone`, lấy từ `VK.sect_tone(u.sect)`. `battle_view.gd`: `v.get("el")` → `v.get("tone")`, `h.el` → `h.tone`, `BOSS_FX` khoá ép `el` → `tone` (Huyết Trảo `"do"`), `u.el == "Thổ"` → `VK.sect_tone(u.sect) == "dat"`. Lúc chuẩn bị `u` là dict của `Game` (không có `tone`), nên các chỗ vẽ ngoài trận gọi `VK.sect_tone(u.sect)`.
- [ ] **Step 2:** `sfx.gd`: bỏ 5 âm `khac_*` khỏi `CAT` và danh sách nạp; `audio_test.gd` bỏ khỏi danh sách. Giữ file `.wav`, báo người dùng là không còn dùng.
- [ ] **Step 3:** `fx_test.gd` lặp `for tone in VK.TONE`. Chạy `fx_test`, `audio_test`, `active_test` → qua. Commit: `refactor(hình ảnh): màu hiệu ứng theo môn và loài`.

### Task 6: Giao diện

**Files:** Modify `play_ui.gd`, `scripts/ui/{bat_quai_dial,ui_board,ui_stage,ui_dock,ui_pick,ui_result,ui_admin,ui_base,unit_tip,eclipse_reveal}.gd`; Test `ui_test.gd`, `stage_test.gd`, `dock_test.gd`, `aim_test.gd`

- [ ] **Step 1: Đếm yêu.** Test: đợt 2 có hai nhóm `lang`; hạ một con pha 0 thì chỉ nhóm pha 0 giảm. `PlayUI.wave_groups` so `e.type == g[0] and int(e.phase) == VK.group_phase(g)` và tương tự với `battle.q`; nhóm bỏ `el`, thêm `"tone": VK.enemy_tone(g[0])`. Hồ con do Hồ Vương gọi có `phase` 0, giữ `mini(alive, n)`.
- [ ] **Step 2:** Bỏ `khac_mark`; `team_summary` còn "X/Y đệ tử trên sân". `unit_card`/`foe_card`: bỏ viên hành; màu nhấn `VK.TONE[tone]`.
- [ ] **Step 3: Vòng Bát Quái.** Xoá `WX_*`, `_wx_flash`, `_target_index`, `flash_el`, phần vẽ vòng năm hành và mũi tên; giữ Thái Cực. `ui_board.gd`: `_cell_el`, `_set_el` → `_set_rim(i, hit := false, hit_col := C_GOLD)`, viền thường `C_GOLD.darkened(0.3)`, trúng thì màu môn; màu chốt cung lấy `VK.TONE[VK.sect_tone(sym)]`, Tạp khí giữ `C_TAP`; `summon_fx.spawn` nhận `VK.sect_tone(nu.sect)`; `_nudge_cell` bỏ `keep_el`.
- [ ] **Step 4: Dock, bảng chọn, tooltip.** Bỏ `el_pill`, `KHAC_COLOR`, vạch khắc ở hàng yêu và nhãn ở hàng thẻ; `unit_tip` tính lại bề rộng đầu thẻ không có viên hành. Nút Tẩy Linh Căn thay bằng hai nút: "Tẩy Tủy" (`G.can_wash`) và "Giữ bộ cũ" (`G.can_wash_undo`). Bảng Trúc Cơ: thẻ chung mang nhãn "Công pháp chung". Màn kết quả bỏ ô tỉ lệ đòn khắc, các ô còn lại giãn đều. Bảng Admin bỏ chọn hành. `eclipse_reveal` bỏ dòng linh căn, màu theo môn. `ui_stage` bỏ tranh `vong_khac`.
- [ ] **Step 5:** `ui_test`, `stage_test`, `dock_test`, `aim_test`, `resume_test`, `hover_test` → qua. Chụp `shot.gd` và `ui_shot.gd` (1920×1080 và 1440×810), xem: vòng quay, dock, tooltip, bảng Trúc Cơ, màn kết quả, trận đấu. Commit: `refactor(giao diện): gỡ ngũ hành`.

### Task 7: Chữ, wiki, tài liệu

**Files:** Modify `locale/vi.po`, `locale/en.po`, `tests/locale_test.gd`, `tools/wiki_data.gd`, `tests/wiki_test.gd`, `wiki/{cach-choi,index}.md`, `CLAUDE.md`, `van-kiep-dac-ta.md`, `docs/ban-chieu-mo.md`, `docs/balance.md`; Delete `wiki/ngu-hanh.md`

- [ ] **Step 1: Test quét** — thêm vào `no_el_test.gd`:

```gdscript
func test_leftover() -> void:
	var code := RegEx.create_from_string("VK\\.(ELS|EL_COLOR|KHAC|HANH_ID|mult|el_name|counter_of|wave_els)\\b|\\bline_el\\b|\\.el\\b")
	for dir in ["res://scripts", "res://scripts/ui", "res://tools"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				var hit := code.search(FileAccess.get_file_as_string(dir + "/" + f))
				check(hit == null, "%s còn %s" % [f, hit.get_string() if hit else ""])
	var words := {"vi": "(?i)ngũ hành|linh căn|tương khắc|bị khắc|đòn khắc|\\{el\\}", "en": "(?i)five elements|spirit root|\\{el\\}"}
	for lang in words:
		var hit := RegEx.create_from_string(words[lang]).search(FileAccess.get_file_as_string("res://locale/%s.po" % lang))
		check(hit == null, "%s.po còn '%s'" % [lang, hit.get_string() if hit else ""])
```

- [ ] **Step 2: Chữ mới** (vi / en):

| Khoá | vi | en |
|---|---|---|
| `name.node.hoa.ngu_hanh_tinh_thong` | Công Pháp Tinh Thông | Art Mastery |
| `tree.hoa.ngu_hanh_tinh_thong` | Cả đội gây thêm 2% sát thương. | The whole team deals 2% more damage. |
| `tree.hoa.phan_thien` | Cứ 4 yêu bị hạ thì con thứ 4 nổ, gây 6 sát thương cho các yêu trong 1 ô xung quanh. | Every 4th enemy slain explodes, dealing 6 damage to enemies within 1 tile. |
| `tree.moc.can_cot` | Đệ tử đầu tiên của ván ít nhất là Nội môn. | Your first disciple each run is at least Inner Sect. |
| `name.node.tm.doi_linh_can` | Tẩy Tủy | Marrow Cleansing |
| `tree.tm.doi_linh_can` | Mỗi đợt một lần, rút lại chỉ số bẩm sinh của 1 đệ tử Luyện Khí. Có thể giữ bộ cũ. | Once per wave, reroll the innate stats of 1 Qi Refining disciple. You may keep the old set. |
| `tree.tc.xoay_hang` | Cải vận không ra Tạp khí. | Rerolling a cell never yields Stray Qi. |
| `name.node.tp.elements`, `name.formation.four_sects` | Tứ Môn Trận | Four Sects Formation |
| `tree.tp.elements` | Khi trên sân có đủ 4 môn khác nhau, cả đội gây thêm 12% sát thương. | With 4 different sects on the field, the whole team deals 12% more damage. |
| `name.item.ngu_hanh_chau` | Phá Thế Châu | Vanguard Pearl |
| `item.ngu_hanh_chau` | Gây thêm 12% sát thương lên yêu còn trên 80% máu. | Deal 12% more damage to enemies above 80% health. |
| `item.thai_cuc_do` | Đội ra trận có đủ 4 môn khác nhau: cả đội tăng 15% công và máu tối đa. | With 4 different sects in battle, the whole team gains 15% attack and max health. |
| `name.pair.luan_chuyen` | Thái Cực Luân Chuyển | Taiji Cycle |
| `relic_pair.luan_chuyen` | Gây thêm 8% sát thương nữa lên yêu còn trên 80% máu. | Deal a further 8% damage to enemies above 80% health. |
| `log.talent_quality` | Thiên Phú: {sect} đạt phẩm {quality}. | Innate Talent: {sect} is raised to {quality}. |
| `log.wash` | Tẩy Tủy: {sect} rút lại chỉ số bẩm sinh. | Marrow Cleansing: {sect} rerolls innate stats. |

Thuật ngữ tiếng Anh (Inner Sect, Qi Refining, Stray Qi) phải khớp câu đang có trong `en.po`; khác thì theo `en.po`. Các câu còn lại chứa `{el}` hoặc nhắc hành: bỏ phần đó, giữ phần còn lại; khoá không còn nơi dùng thì xoá ở cả hai file (`locale_test` liệt kê). Bỏ dòng `VK.HANH_ID` trong `locale_test.gd`.

- [ ] **Step 3: Wiki.** Bỏ `elements()` và khoá `"elements"`, `"el"` của nhóm yêu trong `wiki_data.gd`; sửa `wiki_test.gd`; xoá `wiki/ngu-hanh.md` và liên kết trong menu `.vitepress`; sửa `cach-choi.md`, `index.md` và component đọc `elements`. Chạy `wiki_test`, `export_wiki.gd`, `npm run build` trong `wiki/`.
- [ ] **Step 4: Tài liệu.** Cập nhật `CLAUDE.md`, đặc tả (mục Ngũ hành ghi "đã bỏ 2026-12-24"), `docs/ban-chieu-mo.md`; `docs/balance.md` thêm dòng "bỏ ngũ hành, chưa đo".
- [ ] **Step 5: Chạy tổng.** `no_el_test`, `sim_test`, `passive_test`, `active_test`, `elite_test`, `ui_test`, `fx_test`, `audio_test`, `locale_test`, `wiki_test`, `stage_test`, `dock_test`, `aim_test`, `resume_test`, `hover_test`. Commit: `docs: bỏ ngũ hành khỏi chữ, wiki, tài liệu`.

## Sau khi xong

Hỏi người dùng có chạy `balance.gd` (N = 60) không: bỏ ×1,3 / ×0,8, thêm nút +2% và các hiệu ứng thay thế đều làm lệch tỉ lệ thắng.
