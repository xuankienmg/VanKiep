# Hợp thành: giữ phẩm, bị động lên cấp khi trùng, bình cảnh — kế hoạch triển khai

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Sửa luật hợp thành theo spec `docs/superpowers/specs/2026-12-11-hop-thanh-binh-canh-design.md`: kết quả giữ phẩm/linh căn cao hơn, bị động cùng môn chỉ lên cấp khi cả hai cùng có, thêm bình cảnh đối xứng theo cảnh giới của người tu vi cao hơn.

**Architecture:** Toàn bộ luật nằm trong `godot/scripts/game.gd` (hàm tĩnh thuần `merge_min_pts`/`merge_ok`/`merged_q_el`, `merged_skills` sửa nhánh cùng môn, `can_merge`/`merge_block_reason`/`merge`/`merge_preview`/`fit_cap_plan`). `battle_view.gd` chỉ thêm trạng thái thả "blocked" để hiện lý do màu đỏ. Bot không đổi (đã gọi `can_merge`).

**Tech Stack:** Godot 4.7 / GDScript, test là `SceneTree` script với `check(cond, name)`.

**Quy ước chung:**
- Godot không có trong PATH. Trong các lệnh dưới, `$GODOT` = `/c/Users/KienBui/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe` (Git Bash), chạy từ thư mục gốc repo. Luôn đặt `timeout 180`; quá giờ thì dừng và báo lại.
- Comment, chuỗi UI, tên test bằng tiếng Việt.
- **Không commit trong từng task:** `game.gd`, `battle_view.gd`, `sim_test.gd` đang có thay đổi chưa commit khác của nhánh `feat/hop-thanh-trang-thai-yeu`. Commit gộp một lần ở Task 6, chỉ khi người dùng đồng ý.
- **Không chạy** `balance.gd` / `VK_FULL=1` (chậm) — Task 6 chỉ báo cần đo lại.

---

## File Structure

| File | Trách nhiệm trong thay đổi này |
|---|---|
| `godot/scripts/game.gd` | Núm `MERGE_MIN_TRUC_CO`/`MERGE_MIN_KET_DAN`; `merge_min_pts`, `merge_ok`, `merge_block_reason`, `merged_q_el`; sửa `can_merge`, `merged_skills`, `merge`, `merge_preview`, `merge_preview_lines`, `fit_cap_plan` |
| `godot/scripts/battle_view.gd` | `blocked_candidate`, chế độ thả `"blocked"`, `_draw_merge_preview(..., bad)` |
| `godot/tests/sim_test.gd` | Hàm mới `test_hop_thanh_binh_canh()`; sửa 4 test cũ theo luật bị động/phẩm mới |
| `godot/tests/passive_test.gd` | Sửa 2 test cũ vi phạm bình cảnh |
| `CLAUDE.md`, `docs/balance.md` | Ghi núm mới và luật mới |

---

### Task 1: Bình cảnh (`can_merge`, `merge_block_reason`, `fit_cap_plan`)

**Files:**
- Modify: `godot/scripts/game.gd` (khối núm ~dòng 83–93; `can_merge` ~858; `fit_cap_plan` ~1097)
- Test: `godot/tests/sim_test.gd` (hàm mới cuối file + gọi trong `_init`), `godot/tests/passive_test.gd:312-349`

- [ ] **Step 1: Viết test (thất bại)**

Thêm vào cuối `godot/tests/sim_test.gd`:

```gdscript
## Hợp thành: bình cảnh, giữ phẩm/linh căn, bị động lên cấp khi trùng (spec 2026-12-11).
func test_hop_thanh_binh_canh() -> void:
	print("== Hợp thành: bình cảnh")
	check(Game.MERGE_MIN_TRUC_CO == 3 and Game.MERGE_MIN_KET_DAN == 6, "Ngưỡng bình cảnh mặc định 3 / 6")
	check(Game.merge_min_pts(5) == 0 and Game.merge_min_pts(6) == 3 and Game.merge_min_pts(11) == 6, "Ngưỡng theo cảnh giới của người tu vi cao hơn")
	check(Game.merge_ok(5, 1) and Game.merge_ok(1, 5), "Luyện Khí: hợp tự do")
	var g = Game.new(201)
	g.units.clear()
	var tc = g.make_unit("kiem"); tc.pts = 6
	var y2 = g.make_unit("kiem"); y2.pts = 2
	var y3 = g.make_unit("kiem"); y3.pts = 3
	var kd = g.make_unit("kiem"); kd.pts = 11
	var y5 = g.make_unit("kiem"); y5.pts = 5
	var y6 = g.make_unit("kiem"); y6.pts = 6
	var tan = g.make_unit("kiem") # tân binh tu vi 1
	g.units.append_array([tc, y2, y3, kd, y5, y6, tan])
	check(not g.can_merge(tc.id, y2.id) and g.can_merge(tc.id, y3.id), "Trúc Cơ: tu vi 2 bị chặn, tu vi 3 hợp được")
	check(not g.can_merge(kd.id, y5.id) and g.can_merge(kd.id, y6.id), "Kết Đan: tu vi 5 bị chặn, tu vi 6 hợp được")
	check(not g.can_merge(tan.id, kd.id), "Chiều ngược: tân binh làm người nhận, Kết Đan làm người bị hợp → vẫn chặn")
	check(g.merge_block_reason(kd.id, y5.id) == "Kết Đan chỉ hợp với người tu vi ≥ 6", "Lý do chặn: Kết Đan")
	check(g.merge_block_reason(tan.id, tc.id) == "Trúc Cơ chỉ hợp với người tu vi ≥ 3", "Lý do chặn chiều ngược: Trúc Cơ")
	check(g.merge_block_reason(tc.id, y3.id) == "" and g.merge_block_reason(tc.id, tc.id) == "", "Hợp được / cùng người → lý do rỗng")
	check(g.merge_preview(kd.id, y5.id).is_empty() and not g.merge(kd.id, y5.id) and g.get_unit(y5.id) != null, "Bị chặn: không xem trước, không hợp")
	var old_tc: int = Game.MERGE_MIN_TRUC_CO
	var old_kd: int = Game.MERGE_MIN_KET_DAN
	Game.MERGE_MIN_TRUC_CO = 0
	Game.MERGE_MIN_KET_DAN = 0
	check(g.can_merge(kd.id, tan.id) and g.can_merge(tc.id, y2.id), "Ngưỡng 0 = tắt bình cảnh")
	Game.MERGE_MIN_TRUC_CO = old_tc
	Game.MERGE_MIN_KET_DAN = old_kd
	# Tự sắp xếp không sinh bước hợp vi phạm bình cảnh: chỉ có cặp Trúc Cơ + tân binh → tán công
	var base0: int = Game.MAX_UNITS_BASE
	Game.MAX_UNITS_BASE = 1
	var gf = Game.new(202)
	gf.units.clear()
	var ftc = gf.make_unit("the"); ftc.pts = 6; ftc.pos = 1.0
	var ft1 = gf.make_unit("the"); ft1.pos = 1.0
	gf.units.append_array([ftc, ft1])
	var plan: Array = gf.fit_cap_plan()
	check(plan.size() == 1 and plan[0].op == "tan" and plan[0].id == ft1.id, "Tự sắp xếp: cặp vi phạm bình cảnh → tán công thay vì hợp")
	Game.MAX_UNITS_BASE = base0
```

Trong `_init()` của `sim_test.gd`, ngay sau dòng `test_yeu_moi()` (~dòng 1551), thêm:

```gdscript
	test_hop_thanh_binh_canh()
```

- [ ] **Step 2: Chạy, xác nhận thất bại**

Run: `timeout 180 "$GODOT" --headless --path godot -s res://tests/sim_test.gd`
Expected: lỗi parse/runtime vì `Game.MERGE_MIN_TRUC_CO` / `Game.merge_min_pts` chưa có (script lỗi → exit khác 0).

- [ ] **Step 3: Cài đặt trong `game.gd`**

Sau dòng `static var MAX_UNITS_EVERY := 6` thêm:

```gdscript
## Bình cảnh hợp thành: người tu vi thấp hơn trong cặp phải có tu vi ≥ ngưỡng theo cảnh giới của người tu vi cao hơn
## (Luyện Khí: không giới hạn). Đối xứng theo tu vi, không theo vai nhận/bị hợp. 0 = tắt.
static var MERGE_MIN_TRUC_CO := 3
static var MERGE_MIN_KET_DAN := 6
```

Thay hàm `can_merge` (cả comment cuối dòng) bằng:

```gdscript
## Tu vi tối thiểu của người yếu hơn khi người mạnh hơn có tu vi hi_pts (bình cảnh; 0 = không giới hạn).
static func merge_min_pts(hi_pts: int) -> int:
	match realm_for(hi_pts):
		2:
			return MERGE_MIN_KET_DAN
		1:
			return MERGE_MIN_TRUC_CO
	return 0


## Hai người tu vi a, b có qua được bình cảnh không (dùng chung cho can_merge và fit_cap_plan).
static func merge_ok(pts_a: int, pts_b: int) -> bool:
	return mini(pts_a, pts_b) >= merge_min_pts(maxi(pts_a, pts_b))


## Lý do không hợp được vì bình cảnh; rỗng nếu hợp được (hoặc thiếu người / cùng người — can_merge lo).
func merge_block_reason(target_id: int, donor_id: int) -> String:
	var t = get_unit(target_id)
	var d = get_unit(donor_id)
	if t == null or d == null or t.id == d.id or merge_ok(int(t.pts), int(d.pts)):
		return ""
	var hi: int = maxi(int(t.pts), int(d.pts))
	return "%s chỉ hợp với người tu vi ≥ %d" % [VK.REALMS[realm_for(hi)], merge_min_pts(hi)]


## Khác môn cũng hợp được (người nhận giữ môn của mình); phải qua bình cảnh.
func can_merge(target_id: int, donor_id: int) -> bool:
	var t = get_unit(target_id)
	var d = get_unit(donor_id)
	return t != null and d != null and t.id != d.id and merge_ok(int(t.pts), int(d.pts))
```

Trong `fit_cap_plan`, sửa điều kiện chọn cặp:

```gdscript
				if t.id != d.id and t.sect == d.sect and merge_ok(int(t.pts), int(d.pts)):
```

và comment đầu hàm thêm dòng: `## Chỉ chọn cặp qua bình cảnh (merge_ok trên tu vi giả lập).`

- [ ] **Step 4: Sửa 2 test cũ của `passive_test.gd` vi phạm bình cảnh**

`godot/tests/passive_test.gd` ~dòng 319 (Trúc Cơ tu vi 6 hợp người tu vi 1 → giờ bị chặn): sau `h3.skills = {"kiem.tru_tien": 2}` thêm

```gdscript
	h3.pts = Game.MERGE_MIN_TRUC_CO # qua bình cảnh: Trúc Cơ chỉ hợp với người tu vi ≥ 3
```

~dòng 344 (tân binh hợp Trúc Cơ tu vi 10 → giờ bị chặn): sau `var f = g3.make_unit("the")` thêm

```gdscript
	f.pts = Game.MERGE_MIN_TRUC_CO # vẫn Luyện Khí; qua bình cảnh với người tu vi 10
```

(f tu vi 3 + 10 = 13 ≥ 11 → vẫn lên thẳng Kết Đan, test giữ nguyên ý.)

- [ ] **Step 5: Chạy test**

Run: `timeout 180 "$GODOT" --headless --path godot -s res://tests/sim_test.gd`
Expected: các check `== Hợp thành: bình cảnh` không FAIL. (Các check phẩm/bị động ở Task 2–3 chưa thêm.) Nếu có FAIL ở test cũ khác do bình cảnh, kiểm tra cặp đó có tu vi vi phạm không và sửa dữ liệu test (không nới luật).

Run: `timeout 180 "$GODOT" --headless --path godot -s res://tests/passive_test.gd`
Expected: không có FAIL ở `== Trúc Cơ: …` (FAIL ở hợp cùng môn sẽ xử lý Task 3 — hiện chưa đổi luật bị động nên không có).

---

### Task 2: Giữ phẩm và linh căn

**Files:**
- Modify: `godot/scripts/game.gd` (`merge` ~998, `merge_preview` ~902, `merge_preview_lines` ~963)
- Test: `godot/tests/sim_test.gd` (`test_hop_thanh_binh_canh`, test cũ ~dòng 2090–2098)

- [ ] **Step 1: Viết test (thất bại)**

Cuối hàm `test_hop_thanh_binh_canh()` thêm:

```gdscript
	print("== Hợp thành: giữ phẩm và linh căn")
	var gq = Game.new(203)
	gq.units.clear()
	var qt = gq.make_unit("kiem"); qt.q = 0; qt.el = "Kim"
	var qd = gq.make_unit("kiem"); qd.q = 3; qd.el = "Hỏa"
	gq.units.append_array([qt, qd])
	var qpv: Dictionary = gq.merge_preview(qt.id, qd.id)
	check(qpv.q_from == 0 and qpv.q_to == 3 and qpv.el_from == "Kim" and qpv.el_to == "Hỏa", "Xem trước: phẩm 0→3, linh căn Kim→Hỏa")
	check(Game.merge_preview_lines(qpv).has("Phẩm %s · linh căn Hỏa" % VK.QUALITY[3].name), "Dòng xem trước báo phẩm và linh căn mới")
	gq.merge(qt.id, qd.id)
	check(int(qt.q) == 3 and qt.el == "Hỏa" and qt.sect == "kiem", "Hợp vào người phẩm thấp: lấy phẩm và linh căn người phẩm cao, giữ môn")
	check(is_equal_approx(qpv.atk_to, gq.u_dmg(qt)) and int(qpv.hp_to) == ceili(gq.u_max_hp(qt)), "Xem trước tính chỉ số với phẩm mới")
	var qe = gq.make_unit("kiem"); qe.q = 3; qe.el = "Thủy"
	gq.units.append(qe)
	var qepv: Dictionary = gq.merge_preview(qt.id, qe.id)
	check(not Game.merge_preview_lines(qepv).any(func(l): return String(l).begins_with("Phẩm ")), "Phẩm và linh căn không đổi → không có dòng phẩm")
	gq.merge(qt.id, qe.id)
	check(int(qt.q) == 3 and qt.el == "Hỏa", "Cùng phẩm: giữ linh căn người nhận")
	var qx = gq.make_unit("the"); qx.q = 2; qx.el = "Thổ"
	var qy = gq.make_unit("loi"); qy.q = 1; qy.el = "Mộc"
	gq.units.append_array([qx, qy])
	gq.merge(qy.id, qx.id)
	check(qy.sect == "loi" and int(qy.q) == 2 and qy.el == "Thổ", "Khác môn cũng kế thừa phẩm/linh căn cao hơn, giữ môn người nhận")
```

Lưu ý tên linh căn phải đúng hằng trong `VK.ELS` — kiểm tra bằng `grep -n "const ELS" godot/scripts/data.gd`; nếu viết khác (vd "Hoả") thì đổi chuỗi test cho khớp.

Sửa test cũ ở `test_pham_chat` (~dòng 2097):

```gdscript
	check(int(t.q) == 3, "Hợp thành: người nhận lấy phẩm cao hơn (Thiên kiêu từ người bị hợp)")
```

- [ ] **Step 2: Chạy, xác nhận thất bại**

Run: `timeout 180 "$GODOT" --headless --path godot -s res://tests/sim_test.gd`
Expected: FAIL ở các check "Xem trước: phẩm 0→3…" (thiếu khoá `q_from` → lỗi runtime hoặc FAIL) và "người nhận lấy phẩm cao hơn".

- [ ] **Step 3: Cài đặt**

Trong `game.gd`, ngay trên `## Xem trước kết quả hợp thành` thêm:

```gdscript
## Phẩm và linh căn sau khi d hợp vào t: phẩm cao hơn; linh căn theo người phẩm cao hơn (cùng phẩm giữ của t). Trả [q, el].
static func merged_q_el(t, d) -> Array:
	var qt: int = int(t.get("q", 0))
	var qd: int = int(d.get("q", 0))
	return [qd, d.el] if qd > qt else [qt, t.el]
```

Trong `merge_preview`: sau dòng `var cross: bool = t.sect != d.sect` thêm `var qe := merged_q_el(t, d)`; sửa dòng `sim`:

```gdscript
	var sim := {"sect": t.sect, "skills": after, "pts": pts_to, "realm": realm_to, "q": int(qe[0]), "el": qe[1]}
```

và trong dict trả về thêm dòng:

```gdscript
		"q_from": int(t.get("q", 0)), "q_to": int(qe[0]), "el_from": t.el, "el_to": qe[1],
```

Cập nhật comment đầu `merge_preview`: thêm `q_from/q_to, el_from/el_to (phẩm, linh căn sau khi hợp)`.

Trong `merge_preview_lines`, ngay trước `return lines` cuối hàm thêm:

```gdscript
	if int(p.get("q_to", 0)) != int(p.get("q_from", 0)) or String(p.get("el_to", "")) != String(p.get("el_from", "")):
		lines.append("Phẩm %s · linh căn %s" % [VK.QUALITY[int(p.q_to)].name, p.el_to])
```

Trong `merge`: ngay sau `t.skills = after` thêm (phải trước `offer_truc_co`, vì bảng chọn Trúc Cơ có lựa chọn theo linh căn):

```gdscript
	var qe := merged_q_el(t, d)
	if int(qe[0]) != int(t.get("q", 0)) or qe[1] != t.el:
		changes.append("phẩm %s, linh căn %s" % [VK.QUALITY[int(qe[0])].name, qe[1]])
	t.q = int(qe[0])
	t.el = qe[1]
```

Sửa comment đầu `merge`: `## Khác môn vẫn hợp được: người nhận giữ môn phái; phẩm/linh căn lấy theo người phẩm cao hơn (merged_q_el); học 1 bị động (bản chung) của người bị hợp.`

- [ ] **Step 4: Chạy test**

Run: `timeout 180 "$GODOT" --headless --path godot -s res://tests/sim_test.gd`
Expected: không FAIL ở `== Hợp thành: giữ phẩm và linh căn` và `test_pham_chat`.

---

### Task 3: Bị động cùng môn chỉ lên cấp khi trùng

**Files:**
- Modify: `godot/scripts/game.gd` (`merged_skills` ~872–894, nhánh `capped` trong `merge_preview` ~932)
- Test: `godot/tests/sim_test.gd` (`test_hop_thanh_binh_canh`; test cũ ~dòng 926, 936, 980, 1039)

- [ ] **Step 1: Viết test (thất bại)**

Cuối `test_hop_thanh_binh_canh()` thêm:

```gdscript
	print("== Hợp thành: bị động lên cấp khi trùng")
	var t1 := {"sect": "the", "skills": {"the.a": 2, "the.b": 1}}
	var d1 := {"sect": "the", "skills": {"the.a": 1, "the.thiet_bo": 1}}
	check(Game.merged_skills(t1, d1) == {"the.a": 3, "the.b": 1, "the.thiet_bo": 1}, "Trùng: max+1; chỉ người nhận có: giữ; chỉ người bị hợp có: học ở cấp của họ")
	var t2 := {"sect": "the", "skills": {"the.a": 1}}
	var d2 := {"sect": "the", "skills": {"the.a": 4}}
	check(Game.merged_skills(t2, d2) == {"the.a": 5}, "Trùng: lấy cấp cao hơn của hai bên rồi +1")
	var t3 := {"sect": "the", "skills": {"the.a": 5}}
	check(Game.merged_skills(t3, {"sect": "the", "skills": {"the.a": 5}}) == {"the.a": 5}, "Trùng cả hai Lv5: giữ Lv5")
	check(Game.merged_skills({"sect": "the", "skills": {"the.a": 2}}, {"sect": "the", "skills": {}}) == {"the.a": 2}, "Người bị hợp không có bị động: không lên cấp")
```

Sửa 4 test cũ theo luật mới:

1. ~dòng 926 (`lk1 {loi.a:1}` + `lk2 {loi.b:1}`):

```gdscript
	check(lk1.realm == 0 and lk1.skills.get("loi.a", 0) == 1 and lk1.skills.get("loi.b", 0) == 1, "Luyện Khí thừa kế bị động khi hợp thành (bị động không trùng giữ cấp)")
```

2. ~dòng 934 (Xem trước hợp thành): đổi `p2.skills = {"kiem.b": 1}` thành

```gdscript
	p2.skills = {"kiem.a": 1, "kiem.b": 1} # trùng kiem.a → Lv2; kiem.b học mới
```

(các check `pre.learned == [["kiem.b", 1]] and pre.leveled == [["kiem.a", 2]]…` giữ nguyên.)

3. ~dòng 973–980: sửa comment thành `# cùng môn: bị động trùng → max(cấp hai bên)+1; chỉ người nhận có → giữ; chỉ người bị hợp có → học ở cấp của họ` và check:

```gdscript
	check(sa.skills == {"the.a": 3, "loi.a": 1, "the.b": 3}, "Cùng môn: trùng lên cấp, không trùng giữ nguyên, học bị động người bị hợp ở cấp của họ")
```

4. ~dòng 1039: đổi `cap5d.skills = {"kiem.doc_co": 3, "kiem.a": 1}` thành

```gdscript
	cap5d.skills = {"kiem.doc_co": 3, "kiem.a": 1, "kiem.b": 1} # trùng kiem.a, kiem.b → cả hai lên cấp
```

(check `cap5.skills["kiem.a"] == 3 and cap5.skills["kiem.b"] == 2` giữ nguyên.)

- [ ] **Step 2: Chạy, xác nhận thất bại**

Run: `timeout 180 "$GODOT" --headless --path godot -s res://tests/sim_test.gd`
Expected: FAIL ở "Trùng: max+1…", "Luyện Khí thừa kế…", "Cùng môn: trùng lên cấp…", "Người bị hợp không có bị động…".

- [ ] **Step 3: Cài đặt**

Thay comment + nhánh cùng môn của `merged_skills`:

```gdscript
## Bị động sau khi d hợp vào t (không đổi trạng thái). Cấp tối đa MAX_LV.
## Cùng môn: bị động cả hai cùng có → max(cấp hai bên) + 1; chỉ d có → học ở cấp của d; chỉ t có → giữ nguyên.
## Khác môn: t học 1 bị động của d (cấp cao nhất ở MỌI tầng; hoà → đứng trước trong kho): cấp 1 nếu mới, có rồi thì +1 cấp.
static func merged_skills(t, d, two := false) -> Dictionary:
	var out: Dictionary = t.skills.duplicate()
	if t.sect == d.sect:
		for id in d.skills:
			var lv_d: int = int(d.skills[id])
			if out.has(id):
				out[id] = mini(VK.MAX_LV, maxi(int(out[id]), lv_d) + 1)
			else:
				out[id] = mini(VK.MAX_LV, lv_d)
	else:
```

(phần `else` khác môn giữ nguyên.)

Trong `merge_preview`, dòng `capped` chỉ tính bị động trùng:

```gdscript
		if before_lv >= VK.MAX_LV and t.sect == d.sect and d.skills.has(id):
```

- [ ] **Step 4: Chạy test**

Run: `timeout 180 "$GODOT" --headless --path godot -s res://tests/sim_test.gd`
Expected: dòng tổng kết không có FAIL (exit 0).

Run: `timeout 180 "$GODOT" --headless --path godot -s res://tests/passive_test.gd`
Expected: không FAIL (test `capped` dùng `{the.a:5}` + `{the.a:1}` → trùng, vẫn báo capped; `unlocks` dùng `{the.a:2}` + `{the.a:1}` → Lv3, vẫn đúng). Nếu FAIL ở test hợp cùng môn khác, sửa dữ liệu test cho có bị động trùng (giữ ý test), không nới luật.

---

### Task 4: Giao diện — thả lên người bị bình cảnh chặn

**Files:**
- Modify: `godot/scripts/battle_view.gd` (`merge_candidate` ~601, `_draw_merge_preview` ~613, `_can_drop_data`/`_drop_data` ~640–665, vẽ xem trước ~1186–1190)

- [ ] **Step 1: Thêm `blocked_candidate`**

Ngay sau hàm `merge_candidate` thêm:

```gdscript
## Người dưới điểm thả mà bình cảnh chặn hợp (để hiện lý do đỏ); null nếu không có.
func blocked_candidate(p: Vector2, did: int):
	var f: Array = game.on_field()
	f.sort_custom(func(a, b): return float(a.row) > float(b.row))
	for u in f:
		if u.id == did or summon_fx.reveal(u.id) <= 0.0 or game.merge_block_reason(u.id, did) == "":
			continue
		if body_rect(u).grow(4).has_point(p):
			return u
	return null
```

- [ ] **Step 2: Chế độ thả `"blocked"`**

Trong `_can_drop_data`, ngay sau khối `if tgt != null: … return true` thêm:

```gdscript
	var blk = blocked_candidate(at, did) # bình cảnh chặn: nhận thả nhưng không làm gì, hiện lý do
	if blk != null:
		drop_hover = {"mode": "blocked", "id": blk.id, "unit": did}
		return true
```

Trong `_drop_data`, ngay sau `drop_hover = {}` thêm:

```gdscript
	if h.mode == "blocked":
		return # đệ tử về chỗ cũ
```

- [ ] **Step 3: Bảng xem trước màu đỏ**

Đổi chữ ký và màu của `_draw_merge_preview`:

```gdscript
## Bảng xem trước kết quả hợp thành, nổi phía trên đầu người nhận. bad = bị bình cảnh chặn (viền/chữ đỏ).
func _draw_merge_preview(t, lines: Array, bad := false) -> void:
```

Thay hai dòng viền và màu chữ:

```gdscript
	var edge := Color(1, 0.4, 0.35) if bad else Color(1, 0.85, 0.4)
	draw_rect(r, edge, false, 1.5)
	for i in lines.size():
		var col := edge if i == 0 else (Color(0.62, 0.9, 0.55) if String(lines[i]).begins_with("Đột phá") else Color(0.93, 0.88, 0.8))
```

Ở khối vẽ xem trước (~dòng 1186), sau nhánh `"merge"` thêm:

```gdscript
			elif drop_hover.get("mode", "") == "blocked":
				var bt = game.get_unit(int(drop_hover.id))
				if bt != null:
					_draw_merge_preview(bt, [game.merge_block_reason(bt.id, drag_id)], true)
```

- [ ] **Step 4: Kiểm tra cú pháp + test UI**

Run: `timeout 180 "$GODOT" --headless --path godot --check-only -s res://scripts/battle_view.gd`
Expected: không lỗi parse.

Run: `timeout 180 "$GODOT" --headless --path godot -s res://tests/ui_test.gd`
Expected: không FAIL.

- [ ] **Step 5: Thử tay trong game**

Chạy `"$GODOT" --path godot`, chơi tới khi có đệ tử Trúc Cơ, kéo một tân binh tu vi 1 lên người Trúc Cơ: phải hiện bảng đỏ "Trúc Cơ chỉ hợp với người tu vi ≥ 3", thả xuống thì tân binh về chỗ cũ, không đổi chỗ. Kéo lên người Luyện Khí vẫn hiện xem trước vàng như cũ. Ghi lại nếu bố cục lệch. (Bước này cần cửa sổ; nếu không làm được thì báo người dùng tự thử.)

---

### Task 5: Tài liệu

**Files:**
- Modify: `CLAUDE.md` (mục "Quy ước quan trọng" — danh sách núm), `docs/balance.md` (mục 4 + bảng lịch sử)

- [ ] **Step 1: CLAUDE.md**

Trong đoạn liệt kê núm `static var`, sau cụm `Game.MAX_UNITS_BASE / Game.MAX_UNITS_EVERY (…)` thêm:

```
`Game.MERGE_MIN_TRUC_CO` / `Game.MERGE_MIN_KET_DAN` (bình cảnh hợp thành: người tu vi thấp hơn trong cặp cần tu vi ≥ 3 / 6 khi người cao hơn ở Trúc Cơ / Kết Đan, đối xứng hai chiều; 0 = tắt — `merge_ok`, `merge_block_reason`),
```

Trong mô tả `scripts/game.gd`, sau `hợp thành (merge_preview/merge)` thêm: `— kết quả giữ phẩm/linh căn cao hơn (merged_q_el), bị động cùng môn chỉ lên cấp khi cả hai cùng có, có bình cảnh`.

- [ ] **Step 2: docs/balance.md**

Cuối mục `## 4. Hệ số tu vi (hợp thành)` thêm đoạn:

```markdown
Từ 2026-12-11 (spec `docs/superpowers/specs/2026-12-11-hop-thanh-binh-canh-design.md`): hợp cùng môn chỉ nâng bị động **cả hai cùng có** (max cấp + 1), kết quả giữ phẩm/linh căn cao hơn, và có bình cảnh (`Game.MERGE_MIN_TRUC_CO` = 3, `MERGE_MIN_KET_DAN` = 6). Bị động lên cấp chậm hơn → tỉ lệ thắng bot dự kiến giảm; **chưa đo lại**.
```

Thêm một dòng vào bảng lịch sử (cột số đo ghi `chưa đo`).

---

### Task 6: Kiểm tra cuối và bàn giao

- [ ] **Step 1: Chạy các bộ test nhanh liên quan**

Run (từng lệnh, timeout 180 mỗi lệnh):
- `timeout 180 "$GODOT" --headless --path godot -s res://tests/sim_test.gd`
- `timeout 180 "$GODOT" --headless --path godot -s res://tests/passive_test.gd`
- `timeout 180 "$GODOT" --headless --path godot -s res://tests/ui_test.gd`

Expected: cả ba exit 0, không dòng FAIL. Bot trong `sim_test` vẫn chạy hết ván (bot chỉ hợp khi `can_merge`, `fit_cap` tán công khi hết cặp hợp lệ).

- [ ] **Step 2: Báo người dùng và hỏi**

Báo: luật đổi → tỉ lệ thắng bot sẽ lệch khỏi 20,7% / 59,3%; hỏi có muốn đo lại `balance.gd` (chậm) không. Hỏi có commit không — nhắc rằng `game.gd`, `battle_view.gd`, `sim_test.gd` còn thay đổi chưa commit khác của nhánh, nên commit sẽ gộp cả những thay đổi đó (hoặc người dùng tự commit phần kia trước).

- [ ] **Step 3: Commit (chỉ khi người dùng đồng ý)**

```bash
git add godot/scripts/game.gd godot/scripts/battle_view.gd godot/tests/sim_test.gd godot/tests/passive_test.gd CLAUDE.md docs/balance.md docs/superpowers/specs/2026-12-11-hop-thanh-binh-canh-design.md docs/superpowers/plans/2026-12-11-hop-thanh-binh-canh.md
git commit -m "feat(hop-thanh): giữ phẩm/linh căn, bị động lên cấp khi trùng, bình cảnh theo cảnh giới

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```
