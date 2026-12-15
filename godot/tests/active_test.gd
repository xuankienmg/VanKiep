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
	test_game()
	test_timing()
	test_dan()
	test_loi()
	test_kiem()
	test_the()
	test_sua_loi()
	test_bao_khi()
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


## Trận thử: specs = [[môn, id tuyệt kĩ, pos, row], ...]; hàng đợi yêu trống.
## Battle xếp đệ tử theo hàng rồi vị trí (không theo thứ tự khai báo): tìm theo môn / toạ độ.
func by_sect(b, sect: String):
	for u in b.units:
		if u.sect == sect:
			return u
	return null


func at(b, pos: float, row: float):
	for u in b.units:
		if is_equal_approx(float(u.pos), pos) and is_equal_approx(float(u.row), row):
			return u
	return null


func arena(specs: Array):
	var g = Game.new(1)
	for s in specs:
		var u = g.make_unit(s[0])
		u.skills = s[5] if s.size() > 5 else {}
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
		var t0: float = b.t # step() đặt t = n/10 ở đầu bước và tăng lên bước sau ở cuối: lấy t trước khi chạy
		b.step()
		var c := vfx_n(b, kind)
		if c > seen:
			times.append(snappedf(t0, 0.01))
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
	print("== Long Trảo")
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
	var b2 = arena([["kiem", "kiem.dai_canh", 3.6, 1.0]]) # Kiếm tu cận chiến (tầm 1,6): c1 trong tầm, c2 ngoài tầm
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
	var b3 = arena([["kiem", "kiem.luc_mach", 2.6, 1.0]]) # tầm 1,6 + extra 1 = 2,6: cả hai yêu trong tầm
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


func test_dan() -> void:
	print("== Đại Hoàn Đan")
	var b = arena([["dan", "dan.dai_hoan", 3.0, 1.0], ["kiem", "kiem.luu_tinh", 3.5, 1.0], ["kiem", "kiem.luu_tinh", 3.0, 0.0], ["kiem", "kiem.luu_tinh", 3.0, 2.0], ["kiem", "kiem.luu_tinh", 8.0, 1.0]])
	var e = dummy(b, 9.5)
	var du = by_sect(b, "dan")
	var k1 = at(b, 3.5, 1.0)
	Actives.cast(b, du, [])
	check(is_equal_approx(Actives.might(k1), 0.3) and is_equal_approx(Actives.haste(k1), 0.25), "3 đồng đội công cao nhất trong bán kính 3: +30% công, +25% tốc đánh")
	check(is_equal_approx(Actives.might(du), 0.0) and is_equal_approx(Actives.might(at(b, 8.0, 1.0)), 0.0), "Đan sư công thấp và người ngoài bán kính không nhận")
	check(is_equal_approx(PassiveFx.strike(b, k1, e, 10.0)[0], 13.0) and is_equal_approx(PassiveFx.power(k1), 1.0), "Đòn đánh 10 → 13; không đổi hệ số hồi máu")
	ticks(b, 51, [])
	check(is_equal_approx(Actives.haste(k1), 0.0), "Hết 5s mất buff")
	print("== Tụ Linh Trận")
	var b2 = arena([["dan", "dan.tu_linh", 3.0, 1.0], ["kiem", "kiem.luu_tinh", 3.0, 0.0], ["kiem", "kiem.luu_tinh", 9.0, 1.0]])
	var near = at(b2, 3.0, 0.0)
	var far = at(b2, 9.0, 1.0)
	var dan2 = by_sect(b2, "dan")
	for o in [near, far]:
		o.max_hp = 1000.0
		o.hp = 100.0
	var ev2: Array = []
	Actives.cast(b2, dan2, ev2)
	check(is_equal_approx(float(b2.zones[0].pos), 3.0) and is_equal_approx(float(dan2.lo_t), 5.0) and is_equal_approx(float(dan2.lo_pos), 3.0), "Trận đặt chỗ đông đồng đội; Bạo Khí Đan Hương đọc trận như lò")
	ticks(b2, 50, ev2)
	check(is_equal_approx(near.hp - 100.0, 15.0) and is_equal_approx(far.hp, 100.0), "10 nhịp × 1,5 = 15 máu trong trận; ngoài bán kính 2,5 không hồi")
	print("== Thập Hương Nhuyễn Cân Tán")
	var b3 = arena([["dan", "dan.nhuyen_can", 2.0, 1.0]])
	var n1 = dummy(b3, 4.0)
	var nb = dummy(b3, 4.2, 1.0, true)
	var n2 = dummy(b3, 4.5)
	var out = dummy(b3, 7.0)
	var dn = by_sect(b3, "dan")
	Actives.cast(b3, dn, [])
	check(is_equal_approx(Actives.weak(n1), 0.3) and is_equal_approx(Actives.weak(n2), 0.3) and is_equal_approx(Actives.weak(nb), 0.15) and is_equal_approx(Actives.weak(out), 0.0), "Yêu trúng hương −30% (boss −15%), ngoài vùng không")
	var hp0: float = dn.hp
	b3.hit(n1, dn, 10.0)
	check(is_equal_approx(hp0 - dn.hp, 7.0), "Yêu trúng hương đánh 10 chỉ còn 7")
	ticks(b3, 51, [])
	check(is_equal_approx(Actives.weak(n1), 0.0), "Hết 5s hết hương")
	var b5 = arena([["dan", "dan.nhuyen_can", 2.0, 1.0, 5]])
	var n5 = dummy(b5, 4.0)
	Actives.cast(b5, by_sect(b5, "dan"), [])
	check(is_equal_approx(Actives.weak(n5), 0.54), "Lv5: 30% × 1,8 = 54% (dưới trần 60%)")


func test_sua_loi() -> void:
	print("== Sửa lỗi tuyệt kĩ")
	# 1. Giáp Minh Vương hấp thụ trước: hết giờ không ăn mất giáp nơi khác
	var b = arena([["the", "the.minh_vuong", 3.0, 1.0]])
	var e = dummy(b, 4.0)
	e.dmg = 10.0
	var mv = b.units[0]
	mv.shield = 20.0 # giáp từ nguồn khác
	Actives.cast(b, mv, [])
	mv.dr_pct = 0.0 # bỏ giảm sát thương để đo thẳng phần giáp
	var part: float = 0.3 * float(mv.max_hp)
	b.hit(e, mv, part)
	check(is_equal_approx(float(mv.shield), 20.0) and is_equal_approx(float(mv.tk_sh), 0.0), "Giáp Minh Vương hấp thụ trước, tk_sh giảm theo: giáp %s / tk_sh %s" % [mv.shield, mv.tk_sh])
	ticks(b, 41, [])
	check(is_equal_approx(float(mv.shield), 20.0), "Hết pháp tướng: không ăn giáp nơi khác (còn %s)" % mv.shield)
	# 2. Tầm khiêu khích trừ thân boss
	var b2 = arena([["the", "the.minh_vuong", 3.0, 1.0]])
	var bs = dummy(b2, 5.3, 1.0, true)
	bs["body"] = 0.5
	Actives.cast(b2, b2.units[0], [])
	check(Actives.taunter(b2, bs, b2.units) == b2.units[0], "Boss có body 0,5 cách 2,3: khiêu khích tới (d - body <= 2)")
	var bn = dummy(b2, 5.3, 1.0, true)
	check(Actives.taunter(b2, bn, b2.units) == null, "Không có body cách 2,3: ngoài tầm")
	# 3. Hẹn giờ không mất 0,1s ở bước thi triển (đo bằng step)
	var b3 = arena([["loi", "loi.ngu_loi", 2.0, 1.0]])
	var m = dummy(b3, 3.0)
	b3.units[0].act_next = 0.5
	var cast_n := -1
	var hit_n := -1
	for i in 40:
		b3.step()
		if cast_n < 0 and vfx_n(b3, "tk_charge") > 0:
			cast_n = b3.n
		if hit_n < 0 and float(m.stun_t) > 0.0:
			hit_n = b3.n
	check(cast_n > 0 and hit_n - cast_n == 5, "Ngự Lôi giáng đúng 5 bước (0,5s) sau bước thi triển: cast %d, hit %d" % [cast_n, hit_n])
	var b4 = arena([["the", "the.minh_vuong", 3.0, 1.0]])
	dummy(b4, 4.0)
	b4.units[0].act_next = 0.3
	var cnt := 0
	var started := false
	for i in 60:
		b4.step()
		if float(b4.units[0].taunt_t) > 0.0:
			started = true
		if started and float(b4.units[0].taunt_t) > 0.01:
			cnt += 1
	check(started and cnt == 40, "Khiêu khích kéo đủ 4,0s qua step (%d bước)" % cnt)
	# 4. Đại Hoàn Đan yếu không đè mạnh
	var b5 = arena([["dan", "dan.dai_hoan", 3.0, 1.0, 5], ["kiem", "kiem.luu_tinh", 3.5, 1.0]])
	var du = by_sect(b5, "dan")
	var k = by_sect(b5, "kiem")
	Actives.cast(b5, du, [])
	du.tk_lv = 1
	Actives.cast(b5, du, [])
	check(is_equal_approx(Actives.might(k), 0.54) and is_equal_approx(Actives.haste(k), 0.25 * 1.8), "Lv5 rồi Lv1: giữ buff mạnh hơn (%s)" % Actives.might(k))


func test_bao_khi() -> void:
	print("== Bạo Khí Đan Hương sau mọi tuyệt kĩ + bán kính trận")
	var sk := {"dan.kim_dan": 5}
	var b = arena([["dan", "dan.dai_hoan", 3.0, 1.0, 1, sk], ["kiem", "kiem.luu_tinh", 3.0, 0.0], ["kiem", "kiem.luu_tinh", 3.0 + VK.DAN_LO_RADIUS + 0.5, 1.0]])
	var d = by_sect(b, "dan")
	var kin = at(b, 3.0, 0.0)
	var kout = at(b, 3.0 + VK.DAN_LO_RADIUS + 0.5, 1.0)
	check(Actives.cast(b, d, []), "Đại Hoàn Đan dùng được")
	PassiveFx.tick(b, 0.1)
	check(is_equal_approx(kin.lo_pow, 0.20), "Đại Hoàn Đan: đồng đội gần Đan sư +20% công (Bạo Khí Lv5)")
	check(is_equal_approx(kout.lo_pow, 0.0), "Đại Hoàn Đan: ngoài bán kính 2,5 không nhận")
	for i in 53:
		PassiveFx.tick(b, 0.1)
	check(is_equal_approx(kin.lo_pow, 0.0), "Sau 5 giây hương tan")
	var b2 = arena([["dan", "dan.dai_hoan", 3.0, 1.0], ["kiem", "kiem.luu_tinh", 3.0, 0.0]])
	Actives.cast(b2, by_sect(b2, "dan"), [])
	PassiveFx.tick(b2, 0.1)
	check(is_equal_approx(by_sect(b2, "kiem").lo_pow, 0.0), "Đan sư không có Bạo Khí: không buff")
	var b3 = arena([["dan", "dan.nhuyen_can", 3.0, 1.0, 1, sk], ["kiem", "kiem.luu_tinh", 3.0, 0.0]])
	dummy(b3, 3.0, 1.0)
	check(Actives.cast(b3, by_sect(b3, "dan"), []), "Nhuyễn Cân Tán dùng được")
	PassiveFx.tick(b3, 0.1)
	check(is_equal_approx(by_sect(b3, "kiem").lo_pow, 0.20), "Nhuyễn Cân Tán cũng kích hoạt Bạo Khí")
	print("== floor_r trên vfx vùng")
	var b4 = arena([["kiem", "kiem.dai_canh", 3.0, 1.0]])
	dummy(b4, 3.0, 1.0)
	Actives.cast(b4, by_sect(b4, "kiem"), [])
	var vs: Array = b4.vfx.filter(func(v): return v.kind == "tk_dai_canh_tran")
	check(vs.size() == 1 and is_equal_approx(float(vs[0].get("floor_r", -1.0)), float(VK.ACTIVES["kiem.dai_canh"].r)), "dai_canh_tran mang floor_r = bán kính trận")
	var b5 = arena([["dan", "dan.tu_linh", 3.0, 1.0]])
	Actives.cast(b5, by_sect(b5, "dan"), [])
	var vt: Array = b5.vfx.filter(func(v): return v.kind == "tk_tu_linh")
	check(vt.size() == 1 and is_equal_approx(float(vt[0].get("floor_r", -1.0)), float(VK.ACTIVES["dan.tu_linh"].r)), "tu_linh mang floor_r = bán kính trận")
