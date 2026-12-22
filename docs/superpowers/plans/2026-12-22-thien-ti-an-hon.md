# Thiên Ti Khiên Hồn và Linh Hồ Ấn Hồn Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Thêm hai tuyệt kĩ `khoi.khien_hon` (nối tơ, san sát thương) và `thu.an_hon` (đánh dấu, tăng sát thương nhận), kèm bản Hoá, hình và test.

**Architecture:** Luật nằm ở `actives.gd` (thi triển, đồng hồ, bản Hoá). `battle.gd` chỉ gọi ba điểm móc: `enemy_dmg`, `hit`, `_enemy_dead`. Trạng thái lưu trên dict của yêu. Hình ra chiêu ở `tk_scene.gd`, hình thường trực ở `battle_view_fx.gd`, dùng lại shader có sẵn.

**Tech Stack:** Godot 4.7 / GDScript, shader canvas_item, test `SceneTree`.

**Đặc tả:** `docs/superpowers/specs/2026-12-22-thien-ti-an-hon-design.md`

---

## Trước khi bắt đầu

- Cây làm việc đang có phần sửa `thu`/`khoi` chưa commit, và có file khác đang được sửa song song (`ui_play.gd`, `wiki_data.gd`, `assets/shop/relics.png`). Người dùng cần commit phần `thu`/`khoi` trước. Nếu chưa, bỏ mọi bước Commit; không gộp phần của họ vào commit của mình.
- Không chạy `balance.gd`, `tree_ablation.gd`, `passive_power.gd`, `VK_FULL=1`.
- Không so sánh hai dict yêu/đệ tử bằng `==` trong code mới; dùng `is_same` hoặc `ord` (dict có tham chiếu vòng). Vì vậy yêu lưu `ord` của người ra chiêu, không lưu dict.

Lệnh dùng chung (Git Bash, từ gốc repo). Các bộ chạy song song:

```bash
G="/c/Users/KienBui/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"
OUT=$(mktemp -d)
run() { for t in "$@"; do (timeout 170 "$G" --headless --path godot -s res://tests/$t.gd >"$OUT/$t.txt" 2>&1; echo "$t exit $?"; grep -E "FAIL |ERROR" "$OUT/$t.txt" | head -20) & done; wait; }
```

## File

| File | Việc |
|---|---|
| `godot/scripts/data.gd` | số liệu hai chiêu, bản Hoá, tăng lực |
| `godot/scripts/actives.gd` | luật, đồng hồ, mô tả |
| `godot/scripts/battle.gd` | ba điểm móc, trường mặc định của yêu |
| `godot/assets/fx/shader/ngu_thu.gdshader` | mode 3: ấn vuốt hổ phách |
| `godot/assets/fx/shader/nhuyen_can_mark.gdshader` | màu thành uniform |
| `godot/scripts/tk_scene.gd` | cảnh ra chiêu; Thiết Giáp Vệ đổi sang mode 2 |
| `godot/scripts/battle_view_fx.gd`, `battle_view.gd` | tơ và dấu thường trực |
| `godot/scripts/ui/ui_result.gd` | nhãn thẻ |
| `godot/tests/{active,fx,ui,wiki}_test.gd`, `tk_demo.gd` | kiểm thử, demo |

---

### Task 1: Dữ liệu và mô tả

**Files:** Modify `godot/scripts/data.gd`, `godot/scripts/actives.gd`, `godot/scripts/ui/ui_result.gd`; Test `godot/tests/active_test.gd`, `ui_test.gd`, `wiki_test.gd`

- [ ] **Step 1: Sửa test cho khớp kho mới**

`active_test.gd`, trong `test_data`:

```gdscript
	check(VK.ACTIVES.size() == 23, "23 tuyệt kĩ")
	var kinds := {}
	for sect in VK.SECT_KEYS:
		var want := 4 if sect in ["thu", "khoi"] else 3
		check(Actives.pool(sect).size() == want, "Môn %s có %d tuyệt kĩ" % [sect, want])
```

```gdscript
	check(kinds.size() == 19 and kinds.has("soul_link") and kinds.has("mark"), "19 kiểu chiêu, gồm nối tơ và đánh dấu")
	check(Actives.pool("thu")[0] == "thu.thu_hong" and Actives.pool("khoi")[0] == "khoi.thien_ti", "Chiêu mặc định của hai môn không đổi")
	for id in ["khoi.khien_hon", "thu.an_hon"]:
		check(Actives.effect_text(id, 3) != "" and Actives.hoa_text(id, 3) != "", "Có mô tả " + id)
	check("84%" in Actives.effect_text("khoi.khien_hon", 3) and "30%" in Actives.effect_text("khoi.khien_hon", 3), "Khiên Hồn: số ở Luyện Khí")
	check("1,82" in Actives.effect_text("thu.an_hon", 3) and "18%" in Actives.effect_text("thu.an_hon", 3), "Ấn Hồn: số ở Luyện Khí")
```

Trong `test_hoa`: `VK.TK_HOA.size() == 23`, tên test "Đủ 23 bản Hoá, mỗi tuyệt kĩ một bản".

`wiki_test.gd`: thay `s.actives.size() == 3` bằng:

```gdscript
		check(s.actives.size() == (4 if s.id in ["thu", "khoi"] else 3), "môn %s đủ tuyệt kĩ" % s.id)
```

`ui_test.gd`: thêm hằng ở đầu file và thay đầu vòng lặp `for skill_id in VK.ACTIVES`:

```gdscript
## Chưa có tranh thẻ (docs/TODO.md): thẻ dùng sprite của môn. Có tranh thì xoá id khỏi đây.
const NO_CAST_ART := ["khoi.khien_hon", "thu.an_hon"]
```

```gdscript
		if skill_id in NO_CAST_ART:
			check(figure != null and not cards._is_cast_art(figure), "Tranh lùi " + skill_id)
			continue
```

(đặt ngay sau dòng `var figure := ...`)

- [ ] **Step 2: Chạy, xác nhận hỏng**

Run: `run active_test ui_test wiki_test`
Expected: `active_test` và `wiki_test` FAIL ở số lượng tuyệt kĩ.

- [ ] **Step 3: Thêm dữ liệu trong `data.gd`**

Trong `ACTIVES`, sau `thu.ho_anh` và sau `khoi.co_quan`:

```gdscript
	"thu.an_hon": {"name": "Linh Hồ Ấn Hồn", "sect": "thu", "kind": "mark", "cd": 9.0, "first": 3.0, "extra": 2.0, "mult": 1.3, "amp": 0.18, "dur": 5.0},
```

```gdscript
	"khoi.khien_hon": {"name": "Thiên Ti Khiên Hồn", "sect": "khoi", "kind": "soul_link", "cd": 9.0, "first": 3.0, "n": 3, "mult": 0.6, "dur": 4.0, "share": 0.215, "share_cap": 0.5},
```

Trong `TK_HOA`, cùng vị trí:

```gdscript
	"thu.an_hon": {"name": "Truy Hồn Ấn", "jump_r": 3.0},
```

```gdscript
	"khoi.khien_hon": {"name": "Vạn Ti Đoạn Mệnh", "n": 5, "death_stun": 0.5},
```

Đầu `TKB_AREA_FIELDS` thêm `"soul_link": ["+n", "dur"], "mark": ["dur"],`. Đầu `TKB_CRIT_KINDS` thêm `"soul_link", "mark",`.

- [ ] **Step 4: Thêm mô tả trong `actives.gd`**

`hoa_text`, trong `match`:

```gdscript
		"soul_link": return "Nối tối đa %d yêu. Khi một yêu bị nối chết, các yêu còn lại choáng %s giây. Boss chỉ choáng nửa thời gian." % [int(h.n), num(h.death_stun)]
		"mark": return "Khi mục tiêu chết, ấn nhảy sang yêu khác trong %s ô với thời gian còn lại." % num(h.jump_r)
```

`buff_text`, dict `effect` của `"pow"`:

```gdscript
				"soul_link": "sát thương và phần san (tối đa 50%)", "mark": "sát thương đòn vồ",
```

`_effect_text`:

```gdscript
		"soul_link":
			return "Nối tơ tối đa %d yêu gần nhất trong tầm, gây sát thương bằng %s công cho mỗi con. Trong %s giây, khi một yêu bị nối trúng đòn, các yêu còn lại chịu %s sát thương đó. Boss chỉ chịu một nửa phần san." % [int(a.n), _pct(a.mult * pw), num(a.dur), _pct(link_share(a, pw))]
		"mark":
			return "Linh hồ vồ yêu nhiều máu nhất trong tầm đánh mở rộng thêm %s ô, ưu tiên boss, gây sát thương bằng %s lần công. Mục tiêu chịu thêm %s sát thương từ mọi nguồn trong %s giây." % [num(a.extra), num(a.mult * pw), _pct(a.amp), num(a.dur)]
```

`_conditional_effect` (`mark` dùng câu mặc định):

```gdscript
		"soul_link": return "%s công mỗi yêu, san %s sát thương." % [_pct(a.mult * pw), _pct(link_share(a, pw))]
```

Cạnh `tame_chance`:

```gdscript
## Phần sát thương Thiên Ti Khiên Hồn san sang mỗi yêu cùng nhóm.
static func link_share(a: Dictionary, pw: float) -> float:
	return minf(float(a.share_cap), float(a.share) * pw)
```

Trong `_describe_effect`, đổi danh sách loại trừ thành `["tame", "puppet", "overdrive", "soul_link"]`.

- [ ] **Step 5: Nhãn thẻ trong `ui_result.gd`**

`ENCOUNTER_TYPES`: `"soul_link": ["Nối tơ", "68e1dc"], "mark": ["Đánh dấu", "ffbc74"],`

`_buff_title`, dict `"area"`: `"soul_link": "Nối thêm một yêu", "mark": "Kéo dài ấn",`; dict `"pow"`: `"soul_link": "Tăng sát thương và phần san",`

- [ ] **Step 6: Chạy lại**

Run: `run active_test ui_test wiki_test`
Expected: cả ba exit 0.

- [ ] **Step 7: Commit**

```bash
git add godot/scripts/data.gd godot/scripts/actives.gd godot/scripts/ui/ui_result.gd godot/tests/active_test.gd godot/tests/ui_test.gd godot/tests/wiki_test.gd
git commit -m "feat(tuyệt kĩ): dữ liệu Thiên Ti Khiên Hồn và Linh Hồ Ấn Hồn"
```

---

### Task 2: Luật Thiên Ti Khiên Hồn

**Files:** Modify `godot/scripts/actives.gd`, `godot/scripts/battle.gd`; Test `godot/tests/active_test.gd`

- [ ] **Step 1: Viết test**

Gọi `test_soul_link()` trong `_init` sau `test_control()`:

```gdscript
func test_soul_link() -> void:
	print("== Thiên Ti Khiên Hồn")
	var b = arena([["khoi", "khoi.khien_hon", 2.0, 1.0, 3]])
	var u = b.units[0]
	var ev: Array = []
	check(not Actives.cast(b, u, ev), "Không có yêu: bỏ lượt")
	var es := [dummy(b, 2.5), dummy(b, 3.0), dummy(b, 3.5), dummy(b, 4.0)]
	check(Actives.cast(b, u, ev) and ev.size() == 3 and es[3].kh_t <= 0.0, "Nối 3 yêu gần nhất")
	check(is_equal_approx(ev[0][2], u.dmg * 0.84), "Đòn đầu 84% công ở Luyện Khí")
	resolve(b, ev)
	check(is_equal_approx(es[0].max_hp - es[0].hp, u.dmg * 0.84), "Đòn đầu không san chéo")
	b.t += 0.1
	for e in es:
		e.hp = 1000.0
		e.max_hp = 1000.0
	b.dmg_by.clear()
	b.hit(u, es[0], 100.0)
	check(is_equal_approx(es[0].hp, 900.0) and is_equal_approx(es[1].hp, 969.9) and is_equal_approx(es[2].hp, 969.9), "San 30,1% một lần, không san vòng hai")
	check(is_equal_approx(es[3].hp, 1000.0), "Yêu không bị nối không nhận san")
	check(is_equal_approx(float(b.dmg_by[u.u.id]), 160.2), "Ghi công cả phần san")
	es[1].boss = true
	es[2].shell_t = 1.0
	b.hit(u, es[0], 100.0)
	check(is_equal_approx(es[1].hp, 969.9 - 15.05), "Boss nhận một nửa")
	check(is_equal_approx(es[2].hp, 969.9 - 30.1 * (1.0 - Battle.SHELL_CUT)), "Huyền Giáp của yêu nhận áp một lần")
	es[2].shell_t = 0.0
	es[0].hp = 10.0
	var before: float = es[2].hp
	b.hit(u, es[0], 100.0)
	check(is_equal_approx(before - es[2].hp, 3.01), "Không san phần dư")
	es[0].hp = 1000.0
	u.alive = false
	before = es[2].hp
	b.hit(u, es[0], 100.0)
	check(is_equal_approx(es[2].hp, before), "Chủ gục thì tơ đứt")
	u.alive = true
	ticks(b, 41, ev)
	b.hit(u, es[0], 100.0)
	check(is_equal_approx(es[2].hp, before), "Hết 4 giây thì thôi san")
	check(is_equal_approx(Actives.link_share(VK.ACTIVES["khoi.khien_hon"], 9.0), 0.5), "Phần san không vượt 50%")
	# hai người nối: lần sau thay lần trước
	b = arena([["khoi", "khoi.khien_hon", 2.0, 1.0, 3], ["khoi", "khoi.khien_hon", 2.0, 1.0, 3]])
	var x = dummy(b, 3.0)
	Actives.cast(b, b.units[0], ev)
	var first: int = x.kh_id
	Actives.cast(b, b.units[1], ev)
	check(x.kh_id != first and x.kh_src == b.units[1].ord, "Lần nối sau thay lần trước")
	ev.clear()
	# Hoá
	b = arena([["khoi", "khoi.khien_hon", 2.0, 1.0, 3]])
	u = b.units[0]
	u.tk_hoa = true
	es = []
	for i in 6:
		es.append(dummy(b, 2.5 + 0.3 * i))
	es[1].boss = true
	Actives.cast(b, u, ev)
	check(ev.size() == 5, "Hoá: nối 5 yêu")
	es[0].hp = 0.0
	es[0].alive = false
	b._enemy_dead(es[0])
	check(is_equal_approx(es[2].stun_t, 0.5) and is_equal_approx(es[1].stun_t, 0.25) and es[5].stun_t <= 0.0, "Hoá: yêu chết làm cả nhóm choáng, boss nửa thời gian")
```

Sát thương thử 100 chỉ đúng khi ngũ hành là ×1: `arena` và `dummy` đều dùng Thổ.

- [ ] **Step 2: Chạy, xác nhận hỏng**

Run: `run active_test`
Expected: FAIL/ERROR ở `kh_t` hoặc "Nối 3 yêu gần nhất".

- [ ] **Step 3: Trường mặc định trong `battle.gd` `spawn`**, sau dòng `"nc_t"`:

```gdscript
		"kh_id": 0, "kh_t": 0.0, "kh_dur": 0.0, "kh_on": 0.0, "kh_share": 0.0, "kh_stun": 0.0, "kh_src": -1, "kh_hit": -1.0, # Thiên Ti Khiên Hồn
```

Cạnh `var puppet_buffs`:

```gdscript
var kh_seq := 0 # số nhóm nối tơ gần nhất (Actives._soul_link)
```

- [ ] **Step 4: Luật trong `actives.gd`**

Trong `cast`: `"soul_link": ok = _soul_link(b, u, a, pw, ev)`, và đổi danh sách không gọi `school_cast` thành `["tame", "hunt", "puppet", "overdrive", "soul_link"]`.

Trong `tick`, sau dòng giảm `nc_t`:

```gdscript
		e.kh_t = maxf(0.0, float(e.get("kh_t", 0.0)) - dt)
```

Sau `link_share`:

```gdscript
static func _unit_by_ord(b, ord_id: int):
	for u in b.units:
		if int(u.ord) == ord_id:
			return u
	return null


## Thiên Ti Khiên Hồn: nối n yêu gần nhất trong tầm thành một nhóm. Yêu đang ở nhóm khác thì chuyển sang nhóm này.
static func _soul_link(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var in_r: Array = b.in_range(u, b.enemies, float(u.range))
	if in_r.is_empty():
		return false
	b.kh_seq += 1
	for i in mini(int(a.n), in_r.size()):
		var e = in_r[i]
		e.kh_id = b.kh_seq
		e.kh_t = float(a.dur)
		e.kh_dur = float(a.dur)
		e.kh_on = float(b.t)
		e.kh_share = link_share(a, pw)
		e.kh_stun = float(a.get("death_stun", 0.0))
		e.kh_src = int(u.ord)
		ev.append([u, e, float(u.dmg) * float(a.mult) * pw])
		_vfx(b, "khien_hon", u, e, String(u.el), 0.6, false, e)
	return true


## Các yêu còn sống khác cùng nhóm tơ với e; rỗng nếu tơ đã hết hạn hoặc chủ đã gục.
static func link_group(b, e) -> Array:
	if float(e.get("kh_t", 0.0)) <= 0.0:
		return []
	var src = _unit_by_ord(b, int(e.kh_src))
	if src == null or not src.alive:
		return []
	return b.enemies.filter(func(o): return not is_same(o, e) and o.alive and o.hp > 0.0 and float(o.get("kh_t", 0.0)) > 0.0 and int(o.kh_id) == int(e.kh_id))


## Yêu e vừa nhận d sát thương (trước enemy_dmg) khi còn hp0 máu. Trừ máu thẳng nên không san tiếp vòng hai.
static func share_damage(b, e, d: float, hp0: float) -> void:
	if float(e.get("kh_t", 0.0)) <= 0.0 or b.t <= float(e.kh_on) + EPS: # đòn đầu của chính chiêu này không san
		return
	var part := minf(d, maxf(hp0, 0.0)) * float(e.kh_share)
	if part <= EPS:
		return
	var src = _unit_by_ord(b, int(e.kh_src))
	for o in link_group(b, e):
		var dd: float = b.enemy_dmg(o, part * (0.5 if o.boss else 1.0))
		b.credit(src, o, dd)
		o["last_src"] = src
		o.last_khac = false
		o.hp -= dd
		b.react(o, "hit", String(src.el))
		b.add_num(o, dd, "", Color.WHITE)
		if b.t >= float(o.kh_hit) + 0.2 - EPS: # chỉ hiển thị: tơ loé
			o.kh_hit = b.t


## Yêu e vừa gục (Battle._enemy_dead): cơ chế Hoá của chiêu đang bám trên nó.
static func enemy_dead(b, e) -> void:
	if float(e.get("kh_stun", 0.0)) > 0.0:
		for o in link_group(b, e):
			_stun(o, float(e.kh_stun))
	e.kh_t = 0.0
```

- [ ] **Step 5: Điểm móc trong `battle.gd`**

`hit`, nhánh `else` (đánh yêu): thay `d = enemy_dmg(tgt, d)` bằng

```gdscript
		var raw := d
		var hp0: float = tgt.hp
		d = enemy_dmg(tgt, d)
```

và ngay sau `tgt.hp -= d`:

```gdscript
		if src.is_unit:
			Actives.share_damage(self, tgt, raw, hp0)
```

`_enemy_dead`, dòng đầu: `Actives.enemy_dead(self, e)`

- [ ] **Step 6: Chạy lại**

Run: `run active_test sim_test passive_test`
Expected: cả ba exit 0.

- [ ] **Step 7: Commit**

```bash
git add godot/scripts/actives.gd godot/scripts/battle.gd godot/tests/active_test.gd
git commit -m "feat(khôi lỗi): luật Thiên Ti Khiên Hồn"
```

---

### Task 3: Luật Linh Hồ Ấn Hồn

**Files:** Modify `godot/scripts/actives.gd`, `godot/scripts/battle.gd`; Test `godot/tests/active_test.gd`

- [ ] **Step 1: Viết test**, gọi `test_mark()` sau `test_soul_link()`:

```gdscript
func test_mark() -> void:
	print("== Linh Hồ Ấn Hồn")
	var b = arena([["thu", "thu.an_hon", 1.0, 1.0, 3]])
	var u = b.units[0]
	var ev: Array = []
	var far = dummy(b, 9.0, 1.0, true)
	check(not Actives.cast(b, u, ev) and far.ah_t <= 0.0, "Boss ngoài tầm: bỏ lượt")
	var weak = dummy(b, 2.0)
	var strong = dummy(b, 3.0)
	weak.hp = 500.0
	check(Actives.cast(b, u, ev) and strong.ah_t > 0.0 and weak.ah_t <= 0.0, "Không có boss: chọn yêu nhiều máu nhất")
	check(is_equal_approx(ev[0][2], u.dmg * 1.82), "Đòn vồ 182% công ở Luyện Khí")
	check(b.companions.any(func(p): return p.fox and p.until < INF), "Gọi thêm linh hồ")
	var boss = dummy(b, 4.0, 1.0, true)
	boss.hp = 100.0
	ev.clear()
	Actives.cast(b, u, ev)
	check(boss.ah_t > 0.0, "Boss được ưu tiên dù ít máu hơn")
	check(is_equal_approx(b.enemy_dmg(boss, 100.0), 118.0), "Khuếch đại 18%")
	boss.kv = 0.2
	check(is_equal_approx(b.enemy_dmg(boss, 100.0), 135.0), "Chung trần 35% với Kiếm Vực")
	boss.kv = 0.0
	boss.nc_t = 1.0
	boss.nc_amp = 0.15
	check(is_equal_approx(b.enemy_dmg(boss, 100.0), 133.0), "Cộng với Nhuyễn Cân")
	boss.kv = 0.2
	check(is_equal_approx(b.enemy_dmg(boss, 100.0), 135.0), "Cả ba nguồn vẫn không quá 35%")
	boss.kv = 0.0
	boss.nc_t = 0.0
	u.alive = false
	check(Actives.mark_amp(boss) > 0.0, "Ấn còn khi chủ gục")
	ticks(b, 51, ev)
	check(is_equal_approx(b.enemy_dmg(boss, 100.0), 100.0), "Hết 5 giây thì mất ấn")
	# Hoá
	b = arena([["thu", "thu.an_hon", 1.0, 1.0, 3]])
	u = b.units[0]
	u.tk_hoa = true
	ev.clear()
	var a = dummy(b, 3.0, 1.0, true)
	var near = dummy(b, 5.0)
	var out = dummy(b, 7.0)
	Actives.cast(b, u, ev)
	ev.clear()
	ticks(b, 20, ev)
	var left: float = a.ah_t
	a.hp = 0.0
	a.alive = false
	b._enemy_dead(a)
	check(is_equal_approx(near.ah_t, left) and is_equal_approx(near.ah_amp, 0.18) and out.ah_t <= 0.0, "Hoá: ấn nhảy với thời gian còn lại, trong 3 ô")
	near.pos = 1.0
	near.hp = 0.0
	near.alive = false
	b._enemy_dead(near)
	check(out.ah_t <= 0.0, "Hoá: không có yêu trong 3 ô thì ấn mất")
```

- [ ] **Step 2: Chạy, xác nhận hỏng**

Run: `run active_test`
Expected: FAIL/ERROR ở `ah_t`.

- [ ] **Step 3: Viết luật**

`battle.gd` `spawn`:

```gdscript
		"ah_t": 0.0, "ah_amp": 0.0, "ah_jump": 0.0, "ah_src": -1, # Linh Hồ Ấn Hồn
```

`battle.gd` `enemy_dmg`:

```gdscript
	d *= 1.0 + minf(VK.AMP_CAP, Actives.amp(e) + Actives.mark_amp(e) + float(e.get("kv", 0.0))) # Nhuyễn Cân + Ấn Hồn + Kiếm Vực, trần chung
```

`actives.gd` `cast`: `"mark": ok = _mark(b, u, a, pw, ev)`. `tick`: `e.ah_t = maxf(0.0, float(e.get("ah_t", 0.0)) - dt)`.

Sau `amp`:

```gdscript
## Linh Hồ Ấn Hồn: yêu e nhận thêm bao nhiêu phần sát thương.
static func mark_amp(e) -> float:
	return float(e.get("ah_amp", 0.0)) if float(e.get("ah_t", 0.0)) > 0.0 else 0.0
```

Sau `enemy_dead`:

```gdscript
## Mục tiêu của ấn trong danh sách: boss trước, rồi nhiều máu hiện tại nhất, rồi ord nhỏ. null nếu rỗng.
static func _mark_target(list: Array):
	var best = null
	for e in list:
		if not e.alive or e.hp <= 0.0:
			continue
		if best == null or (e.boss and not best.boss):
			best = e
		elif e.boss == best.boss and (e.hp > best.hp + EPS or (absf(e.hp - best.hp) <= EPS and e.ord < best.ord)):
			best = e
	return best


static func _set_mark(b, src, e, amount: float, left: float, jump: float) -> void:
	e.ah_amp = maxf(mark_amp(e), amount)
	e.ah_t = maxf(float(e.ah_t), left)
	e.ah_jump = jump
	e.ah_src = int(src.ord)
	if b.show_fx("an_hon_mark", src, e, 0.0, float(e.ah_t)): # chỉ hình (battle_view_fx._ncm_update)
		b.vfx[b.vfx.size() - 1].ent = e


static func _mark(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var e = _mark_target(b.in_range(u, b.enemies, float(u.range) + float(a.extra)))
	if e == null:
		return false
	_set_mark(b, u, e, float(a.amp), float(a.dur), float(a.get("jump_r", 0.0)))
	ev.append([u, e, float(u.dmg) * float(a.mult) * pw])
	_vfx(b, "an_hon", u, e, String(u.el), 0.6, false, e)
	return true
```

Cuối `enemy_dead`:

```gdscript
	if float(e.get("ah_t", 0.0)) > 0.0 and float(e.ah_jump) > 0.0:
		var src = _unit_by_ord(b, int(e.ah_src))
		var next = _mark_target(b.enemies.filter(func(o): return not is_same(o, e) and b.dist(o, e) <= float(e.ah_jump) + EPS))
		if src != null and next != null:
			_set_mark(b, src, next, float(e.ah_amp), float(e.ah_t), float(e.ah_jump))
	e.ah_t = 0.0
```

- [ ] **Step 4: Chạy lại**

Run: `run active_test sim_test passive_test`
Expected: cả ba exit 0.

- [ ] **Step 5: Commit**

```bash
git add godot/scripts/actives.gd godot/scripts/battle.gd godot/tests/active_test.gd
git commit -m "feat(ngự thú): luật Linh Hồ Ấn Hồn"
```

---

### Task 4: Shader và cảnh ra chiêu

**Files:** Modify `ngu_thu.gdshader`, `nhuyen_can_mark.gdshader` (trong `godot/assets/fx/shader/`), `godot/scripts/tk_scene.gd`; Test `godot/tests/fx_test.gd`

- [ ] **Step 1: Test** — `fx_test.gd`, thêm hai khoá vào danh sách `for key in [...]`:

```gdscript
	for key in ["tk_thu_hong", "tk_linh_khe", "tk_ho_anh", "tk_an_hon", "tk_thien_ti", "tk_lien_no", "tk_co_quan", "tk_khien_hon"]:
```

- [ ] **Step 2: Chạy, xác nhận hỏng**

Run: `run fx_test`
Expected: FAIL "Cảnh shader nhận tk_an_hon" và "tk_khien_hon".

- [ ] **Step 3: Shader**

`ngu_thu.gdshader`: đổi `if (mode == 1) {` thành `if (mode == 1 || mode == 3) {`; ngay sau dòng `light = vec3(.19,1.,.69);`:

```glsl
		if (mode == 3) { // Ấn Hồn: cùng ấn vuốt, sắc hổ phách
			base = vec3(.30,.13,.01);
			light = vec3(1.,.66,.16);
		}
```

`nhuyen_can_mark.gdshader`: sau `uniform float life = 5.;`

```glsl
uniform vec3 main_col = vec3(.65,.13,1.);
uniform vec3 hot_col = vec3(1.,.42,.84);
uniform vec3 dark_col = vec3(.18,.025,.32);
```

và thay `vec3 violet=vec3(.65,.13,1.);` → `vec3 violet=main_col;`, `vec3 pink=vec3(1.,.42,.84);` → `vec3 pink=hot_col;`, `mix(vec3(.18,.025,.32),violet,` → `mix(dark_col,violet,`. Mặc định giữ nguyên hình Nhuyễn Cân.

- [ ] **Step 4: Cảnh trong `tk_scene.gd`**

```gdscript
# POSE
	"thu.an_hon": ["../characters/ngu_thu", 0.38, 1.35, Vector2(224, 70), 0.0, 0.0],
	"khoi.khien_hon": ["../characters/khoi_loi", 0.3, 1.4, Vector2(200, 60), 0.04, 0.0],
# TIMING
	"thu.an_hon": {"impact": 1.28, "end": 1.65},
	"khoi.khien_hon": {"impact": 1.18, "end": 1.75},
```

`OWNS`: thêm `"tk_an_hon", "tk_khien_hon",`.

Thiết Giáp Vệ đổi sang mode 2, giữ cao độ âm:

```gdscript
func _s_thien_ti() -> void:
	_puppet_intro("tk_thien_ti", 2, 0.82)
```

```gdscript
func _s_lien_no() -> void:
	_puppet_intro("tk_lien_no", 1, 1.4)


func _puppet_intro(kind: String, mode: int, pitch: float) -> void:
```

Trong `_puppet_intro`: bỏ tham số cuối `(1 - k) * PI if mode == 0 else 0.0` của `_place_spirit`, và đổi âm thành `snd("blade", 0.65, pitch)`.

Thêm sau `_target_signs`:

```gdscript
## Một ấn shader siết vào từng yêu trúng chiêu: con thoi tơ (Khiên Hồn) hoặc ấn vuốt (Ấn Hồn).
func _seal_targets(kind: String, shader: String, mode: int, hue: Color, size: float, text: String) -> void:
	for v in _vfx(kind):
		var target = v.get("ent")
		if target == null:
			continue
		rel[view._rkey(target)] = impact
		var p := P(target)
		focus = focus.lerp(Vector2(p.x, p.mid), 0.4)
		_spirit(shader, mode, impact + 0.48, func(q, age):
			var o := P(target)
			var k := smoothstep(0, impact, age)
			var fade := smoothstep(impact, impact + 0.46, age)
			var alpha := smoothstep(0, 0.2, age) * (1 - fade)
			_place_spirit(q, Vector2(o.x, o.mid), Vector2.ONE * size * (1.4 - 0.4 * k), age, k, alpha, (1 - k) * PI * 0.5)
		)
		at(impact + SHIFT, func():
			var o := P(target)
			_ignite(Vector2(o.x, o.mid), hue, 16)
			status(target, text, hue)
		)
	at(impact + SHIFT, func(): snd("blade", 0.6, 1.2))


func _s_khien_hon() -> void:
	_seal_targets("tk_khien_hon", "khoi_loi", 0, JADE, 92, "Nối tơ")


func _s_an_hon() -> void:
	_seal_targets("tk_an_hon", "ngu_thu", 3, Color("ffb443"), 78, "Ấn Hồn")
```

- [ ] **Step 5: Kiểm cú pháp và chạy lại**

```bash
"$G" --headless --path godot --check-only -s res://scripts/tk_scene.gd
run fx_test active_test
```
Expected: không lỗi cú pháp; cả hai exit 0.

- [ ] **Step 6: Commit**

```bash
git add godot/assets/fx/shader/ngu_thu.gdshader godot/assets/fx/shader/nhuyen_can_mark.gdshader godot/scripts/tk_scene.gd godot/tests/fx_test.gd
git commit -m "feat(hình): cảnh ra chiêu Khiên Hồn và Ấn Hồn"
```

---

### Task 5: Tơ và dấu thường trực

**Files:** Modify `godot/scripts/battle_view_fx.gd`, `godot/scripts/battle_view.gd`

- [ ] **Step 1: Dấu Ấn Hồn trong `_ncm_update`**

Thay phần lọc:

```gdscript
			var v = battle.vfx[i]
			if v.kind != "nhuyen_can_mark" and v.kind != "an_hon_mark":
				continue
			var e = v.get("ent")
			if e == null or not e.alive or seen.has(e.ord):
				continue
			if (Actives.mark_amp(e) if v.kind == "an_hon_mark" else Actives.amp(e)) <= 0.0:
				continue
```

Trong vòng đặt ColorRect: đổi `cr.visible = t >= 0.0` thành

```gdscript
		var amber: bool = v.kind == "an_hon_mark"
		cr.visible = t > 0.001 if amber else t >= 0.0 # Ấn Hồn: chờ cảnh ra chiêu xong (trận đứng hình thì t = 0)
```

và cuối vòng:

```gdscript
		mt.set_shader_parameter("main_col", Vector3(1.0, 0.56, 0.08) if amber else Vector3(0.65, 0.13, 1.0))
		mt.set_shader_parameter("hot_col", Vector3(1.0, 0.8, 0.36) if amber else Vector3(1.0, 0.42, 0.84))
		mt.set_shader_parameter("dark_col", Vector3(0.3, 0.13, 0.02) if amber else Vector3(0.18, 0.025, 0.32))
```

- [ ] **Step 2: Tơ nối**, sau `_ncm_update` trong `battle_view_fx.gd`:

```gdscript
## Thiên Ti Khiên Hồn: tơ ngọc nối các yêu cùng nhóm (e.kh_*) theo ord; loé khi san sát thương (e.kh_hit), mờ dần 0,3 s cuối.
## Lúc cảnh ra chiêu đứng hình thì kh_t còn đầy nên tơ chưa hiện.
func _kh_draw() -> void:
	if battle == null:
		return
	var groups := {}
	for e in battle.enemies:
		if e.alive and float(e.get("kh_t", 0.0)) > 0.0 and not Actives.link_group(battle, e).is_empty():
			if not groups.has(e.kh_id):
				groups[e.kh_id] = []
			groups[e.kh_id].append(e)
	var jade := Color("56efe5")
	for id in groups:
		var g: Array = groups[id]
		g.sort_custom(func(x, y): return x.ord < y.ord)
		for i in g.size() - 1:
			var x = g[i]
			var y = g[i + 1]
			var left := minf(float(x.kh_t), float(y.kh_t))
			var alpha := clampf((float(x.kh_dur) - left) / 0.2, 0.0, 1.0) * clampf(left / 0.3, 0.0, 1.0)
			var hit := maxf(float(x.kh_hit), float(y.kh_hit))
			var flash := clampf(1.0 - (float(battle.t) - hit) / 0.25, 0.0, 1.0) if hit >= 0.0 else 0.0
			var p0 := Vector2(ex(float(x.pos)), gy(x.row) - 34.0 * sc(x.row))
			var p1 := Vector2(ex(float(y.pos)), gy(y.row) - 34.0 * sc(y.row))
			var side := (p1 - p0).orthogonal().normalized()
			var pts := PackedVector2Array()
			for j in 13:
				var k := j / 12.0
				pts.append(p0.lerp(p1, k) + side * sin(k * PI) * sin(clock * 5.0 + k * 7.0) * 4.0)
			draw_polyline(pts, Color(jade, alpha * (0.22 + 0.3 * flash)), 5.0 + 3.0 * flash, true)
			draw_polyline(pts, Color(jade.lightened(0.45), alpha * (0.7 + 0.3 * flash)), 1.4 + flash, true)
```

- [ ] **Step 3: Gọi trong `battle_view.gd` `_draw_battle`**, ngay sau vòng `sc_.draw_pass(self, "floor")`:

```gdscript
	_kh_draw() # Thiên Ti Khiên Hồn: tơ dưới lớp nhân vật
```

- [ ] **Step 4: Kiểm cú pháp**

```bash
"$G" --headless --path godot --check-only -s res://scripts/battle_view_fx.gd & "$G" --headless --path godot --check-only -s res://scripts/battle_view.gd & wait
run fx_test ui_test
```
Expected: không lỗi; cả hai exit 0.

- [ ] **Step 5: Commit**

```bash
git add godot/scripts/battle_view_fx.gd godot/scripts/battle_view.gd
git commit -m "feat(hình): tơ nối và dấu Ấn Hồn trong trận"
```

---

### Task 6: Demo, xem hình, tài liệu

**Files:** Modify `godot/tests/tk_demo.gd`, `docs/TODO.md`, `wiki/data/*`

- [ ] **Step 1: Thêm hai cảnh vào cuối `SCENES`** (giữ số thứ tự cảnh cũ):

```gdscript
	{"id": "khoi.khien_hon", "el": "Mộc", "at": [2.2, 1.0], "t": 8.0,
		"allies": [["the", "Thổ", 2.8, 0.2, 0.5], ["kiem", "Kim", 2.8, 1.8, 0.45]],
		"enemies": [["lang", "Hỏa", 3.6, 0.1], ["ho", "Mộc", 3.9, 1.7], ["quy", "Thổ", 4.3, 1.0], ["lang", "Kim", 4.6, 0.5]]},
	{"id": "thu.an_hon", "el": "Thủy", "at": [2.2, 1.0], "t": 8.0,
		"allies": [["the", "Thổ", 2.9, 0.4, 0.7], ["kiem", "Kim", 2.9, 1.6, 0.7]],
		"enemies": [["lang_vuong", "Thổ", 3.9, 1.0], ["lang", "Kim", 4.3, 0.3], ["ho", "Hỏa", 4.5, 1.8]]},
```

- [ ] **Step 2: Chụp và xem khung hình**

Cần cửa sổ, không headless. `N1`, `N2` là số thứ tự (từ 1) của hai cảnh vừa thêm, `N3` là cảnh `khoi.thien_ti`:

```bash
VK_DEMO_ONLY=N1,N2,N3 VK_DEMO_CAPTURE=1 timeout 120 "$G" --path godot --resolution 1920x1080 -s res://tests/tk_demo.gd
```

Mở các khung và kiểm tra:
- Con thoi siết quanh đúng 3 yêu; tơ chỉ hiện sau cảnh, bám theo yêu, mờ khi hết hạn.
- Ấn vuốt và dấu trên đầu boss màu hổ phách, đúng chỗ, không che thanh máu.
- Thiết Giáp Vệ hiện bánh răng, không còn con thoi.

Sai chỗ nào thì sửa cỡ/vị trí ở `_seal_targets` hoặc `_kh_draw` rồi chụp lại.

- [ ] **Step 3: `docs/TODO.md`**, trong danh sách "Ba môn mới: phần còn thiếu":

```markdown
- **Tranh thẻ:** Thiên Ti Khiên Hồn và Linh Hồ Ấn Hồn chưa có tranh, đang lùi về sprite của môn. Cần 4 file trong `godot/assets/skills/`: `khoi_khien_hon_cast.png`, `khoi_khien_hon_hoa_cast.png`, `thu_an_hon_cast.png`, `thu_an_hon_hoa_cast.png`. Có tranh thì xoá hai id khỏi `NO_CAST_ART` trong `tests/ui_test.gd`.
- **Cân bằng hai chiêu này** chưa đo; núm đầu tiên là `share` của `khoi.khien_hon`.
```

- [ ] **Step 4: Xuất wiki và chạy toàn bộ bộ nhanh**

```bash
"$G" --headless --path godot -s res://tools/export_wiki.gd
run active_test sim_test passive_test
run ui_test fx_test wiki_test audio_test
git diff --stat wiki
```
Expected: tất cả exit 0. Phần đổi trong `wiki/` phải gồm hai chiêu mới; nếu còn đổi khác (từ phần `thu`/`khoi` có sẵn hoặc việc cổ vật đang làm song song) thì nêu rõ với người dùng.

- [ ] **Step 5: Commit**

```bash
git add godot/tests/tk_demo.gd docs/TODO.md docs/superpowers wiki/data wiki/public/img
git commit -m "feat(tuyệt kĩ): demo, wiki và tài liệu cho Khiên Hồn, Ấn Hồn"
```
