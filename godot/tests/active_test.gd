extends SceneTree
## Chạy: godot --headless --path godot -s res://tests/active_test.gd
## Tuyệt kĩ chủ động: dữ liệu, cấp, hợp thành, chữ mô tả, nhịp dùng trong trận, tác dụng từng kiểu chiêu.

const VK = preload("res://scripts/data.gd")
const Game = preload("res://scripts/game.gd")
const Battle = preload("res://scripts/battle.gd")
const Actives = preload("res://scripts/actives.gd")
const PassiveFx = preload("res://scripts/passive_fx.gd")
const Bot = preload("res://tests/bot.gd")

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
	test_boons()
	test_hoa()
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


## Đệ tử môn sect ở Luyện Khí Viên Mãn (tu vi 5) trong ván g, sẵn sàng đột phá.
func _boon_unit(g, sect: String, tk := ""):
	var u = g.make_unit(sect)
	if tk != "":
		u.tk = tk
	g.units.append(u)
	g.set_pts(u, Game.TRUC_CO_PTS)
	return u


func test_boons() -> void:
	print("== Thẻ đột phá (Boon) — giai đoạn 1")
	var was: bool = Game.BOON_ON
	Game.BOON_ON = true
	# ---- luồng hai lượt ----
	var g = Game.new(21)
	var u = _boon_unit(g, "kiem", "kiem.dai_canh")
	check(u.realm == 0 and Game.bottleneck(u) and u.choice.is_empty() and u.boons.is_empty(), "Viên Mãn chưa đột phá: chưa có lượt")
	check(g.breakthrough(u) and u.realm == 1, "Đột phá bằng đan → Trúc Cơ")
	check(u.boons.size() == 2 and u.boons[0].kind == "tk" and u.boons[1].kind == "pas" and int(u.boons[0].realm) == 1, "Đột phá: 2 lượt, tuyệt kĩ rồi bị động")
	check(u.choice.size() == 3 and String(u.choice[0]).begins_with("tkb:") and u.choice[1] == "tkh" and String(u.choice[2]).begins_with("tks:"), "Lượt tuyệt kĩ: Tăng lực · Hoá · Đổi chiêu")
	var uniq := {}
	for c in u.choice:
		uniq[c] = true
	check(uniq.size() == u.choice.size(), "Không trùng thẻ")
	check(not g.can_begin_battle() and g.pending_choice_ids() == [u.id], "Còn lượt: chưa vào trận được")
	var v = g.make_unit("kiem")
	g.units.append(v)
	check(g.merge_block_reason(u.id, v.id) == "Còn lựa chọn đột phá chưa xong" and not g.merge(v.id, u.id), "Còn lượt: không hợp thành được (cả hai chiều)")
	var snap: Array = u.choice.duplicate()
	check(not g.pick_boon(u.id, "tkb:khong_co") and u.choice == snap, "Thẻ ngoài bảng: không đổi gì")
	check(not g.choose_passive(u.id, snap[0]), "Lượt tuyệt kĩ: không chọn bằng choose_passive")
	var card: String = snap[0]
	var b := card.substr(4)
	var lv0: int = Actives.unit_lv(u)
	check(g.pick_boon(u.id, card), "Chọn thẻ Tăng lực")
	if b == "lv":
		check(int(u.tk_lv) == lv0 + 1 and u.tk_buffs.is_empty(), "Thăng Cấp: +1 cấp, không chiếm ô")
	else:
		check(Actives.unit_buffs(u) == [b] and int(u.tk_buffs[0].realm) == 1, "Buff ghi kèm mốc nhận (Trúc Cơ)")
	check(u.boons.size() == 1 and u.boons[0].kind == "pas" and u.choice.size() > 0 and VK.PASSIVES.has(String(u.choice[0])), "Sang lượt bị động: thẻ là công pháp Trúc Cơ")
	check(not g.pick_boon(u.id, u.choice[0]), "Lượt bị động: pick_boon từ chối")
	check(g.choose_passive(u.id, u.choice[0]) and u.boons.is_empty() and u.choice.is_empty() and g.pending_choice_ids().is_empty(), "Chọn bị động xong: hết lượt")
	# ---- Admin/test lên thẳng Kết Đan: tk1, pas1, tk2 (giai đoạn 1: Kết Đan không có lượt bị động) ----
	var g2 = Game.new(22)
	var w = g2.make_unit("loi")
	g2.units.append(w)
	g2.set_pts(w, Game.KET_DAN_PTS, true)
	var seq: Array = w.boons.map(func(e): return "%s%d" % [e.kind, int(e.realm)])
	check(w.realm == 2 and seq == ["tk1", "pas1", "tk2"], "Nhảy thẳng Kết Đan: lượt tk1, pas1, tk2")
	g2.auto_choose_all()
	check(w.boons.is_empty() and w.choice.is_empty() and Actives.unit_buffs(w).size() + int(w.tk_lv) - 1 == 2, "auto_choose_all đi hết các lượt (chọn thẻ đầu: 2 Tăng lực)")
	# ---- Đổi chiêu ----
	var g3 = Game.new(23)
	var k = _boon_unit(g3, "kiem", "kiem.dai_canh")
	k.tk_buffs = [{"id": "area", "realm": 1}]
	g3.breakthrough(k)
	var sw := ""
	for c in k.choice:
		if String(c).begins_with("tks:"):
			sw = c
	var to_tk := sw.substr(4).get_slice("+", 0)
	check(sw != "" and g3.pick_boon(k.id, sw) and k.tk == to_tk and int(k.tk_lv) == 2, "Đổi chiêu: sang chiêu khác cùng môn, +1 cấp")
	if to_tk == "kiem.luu_tinh" or to_tk == "kiem.luc_mach":
		check(not Actives.unit_buffs(k).has("area") and Actives.unit_buffs(k).size() == 1, "Quảng Vực không hợp chiêu mới: đổi sang buff hợp lệ")
	check(Actives.fix_buffs("kiem.luu_tinh", [{"id": "area", "realm": 1}]) == [{"id": "cd", "realm": 1}], "fix_buffs: Quảng Vực → buff hợp lệ đầu tiên (Tốc Thành), giữ mốc")
	# ---- chiêu tối đa cấp ----
	var mx = {"sect": "dan", "tk": "dan.tu_linh", "tk_lv": VK.TK_MAX_LV, "tk_buffs": []}
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var mc: Array = Actives.offer_tk(mx, r)
	check(not mc.has("tkb:lv") and not mc.has("tkb:crit"), "Tối đa cấp: không rút Thăng Cấp; chiêu hồi máu không rút Bạo Phát")
	check(mc.any(func(c): return String(c).begins_with("tks:") and String(c).contains("+")), "Đổi chiêu khi đã tối đa cấp và còn ô: tặng buff")
	var full = {"sect": "the", "tk": "the.su_tu_hong", "tk_lv": 2, "tk_buffs": [{"id": "cd", "realm": 1}, {"id": "pow", "realm": 2}]}
	var fc: Array = Actives.offer_tk(full, r)
	check(fc.has("tkb:lv") and fc.filter(func(c): return String(c).begins_with("tkb:")).size() == 1 and fc.size() == 3, "Hết ô buff: Tăng lực chỉ còn Thăng Cấp (+ Hoá + Đổi chiêu)")
	# ---- hợp thành cách (a) ----
	var g4 = Game.new(24)
	var lo = g4.make_unit("the")
	var hi = g4.make_unit("the")
	g4.units.append_array([lo, hi])
	hi.realm = 2
	hi.pts = 10
	hi.tk = lo.tk
	hi.tk_buffs = [{"id": "cd", "realm": 1}, {"id": "pow", "realm": 2}]
	var pv: Dictionary = g4.merge_preview(lo.id, hi.id)
	check(pv.get("buffs_lost", []) == ["cd", "pow"] and pv.get("buffs_to", []) == [], "Xem trước: đích Luyện Khí mất mọi buff của nguồn Kết Đan")
	check(Game.merge_preview_lines(pv).any(func(l): return String(l).begins_with("Mất:")), "Xem trước ghi dòng Mất")
	check(g4.merge(lo.id, hi.id) and lo.tk_buffs.is_empty(), "Hợp thật trùng xem trước")
	var g5 = Game.new(25)
	var t1 = g5.make_unit("the")
	var d1 = g5.make_unit("the")
	g5.units.append_array([t1, d1])
	t1.realm = 1
	t1.pts = 6
	t1.tk = "the.su_tu_hong"
	d1.tk = "the.su_tu_hong"
	d1.realm = 2
	d1.pts = 10
	d1.tk_buffs = [{"id": "cd", "realm": 1}, {"id": "area", "realm": 2}]
	check(g5.merge(t1.id, d1.id) and Actives.unit_buffs(t1) == ["cd"], "Đích Trúc Cơ: giữ buff mốc Trúc Cơ, bỏ buff mốc Kết Đan")
	# ---- luồng ngẫu nhiên riêng ----
	var ga = Game.new(26)
	var gb = Game.new(26)
	var ua = _boon_unit(ga, "dan")
	var ub = _boon_unit(gb, "dan")
	ga.breakthrough(ua)
	ga.auto_choose_all()
	check(ga.make_unit("kiem").tk == gb.make_unit("kiem").tk and ga.make_unit("loi").tk == gb.make_unit("loi").tk, "Rút thẻ đột phá không làm lệch tuyệt kĩ khi chiêu mộ (boon_rng riêng)")
	var gc = Game.new(26)
	var uc = _boon_unit(gc, "dan")
	gc.breakthrough(uc)
	var gd = Game.new(26)
	var ud = _boon_unit(gd, "dan")
	gd.breakthrough(ud)
	check(ud.choice == uc.choice, "Cùng seed, cùng thao tác → cùng thẻ")
	# ---- Tái Ngộ ở lượt tuyệt kĩ ----
	var gr = Game.new(27, {"offer_reroll": true})
	var ur = _boon_unit(gr, "loi")
	gr.breakthrough(ur)
	var before: Array = ur.choice.duplicate()
	check(gr.can_reroll_offer(ur.id) and gr.reroll_offer(ur.id) and ur.choice.size() > 0 and String(Game.boon_head(ur).kind) == "tk", "Tái Ngộ rút lại lượt tuyệt kĩ")
	check(not gr.can_reroll_offer(ur.id), "Tái Ngộ 1 lần mỗi ván")
	# ---- tác dụng trong trận ----
	check(is_equal_approx(float(Actives._area(VK.ACTIVES["the.su_tu_hong"], ["area"]).r), 2.5), "Quảng Vực: Sư Tử Hống bán kính ×1,25")
	check(int(Actives._area(VK.ACTIVES["loi.tich_ta"], ["area"]).n) == 4, "Quảng Vực: Tịch Tà +1 mục tiêu")
	check(Actives._area(VK.ACTIVES["kiem.luu_tinh"], ["area"]) == VK.ACTIVES["kiem.luu_tinh"], "Quảng Vực không áp cho Lưu Tinh")
	var fu := {"tkb": ["pow", "first_power"], "tk_n": 0, "acc": {}}
	check(is_equal_approx(Actives._buff_pw(fu, VK.ACTIVES["kiem.luu_tinh"]), 1.3 * 1.6), "Uy Lực × Tiên Cơ ở lần đầu trong đợt")
	fu.tk_n = 1
	check(is_equal_approx(Actives._buff_pw(fu, VK.ACTIVES["kiem.luu_tinh"]), 1.3), "Hết lần đầu: chỉ còn Uy Lực")
	var cu := {"tkb": ["crit"], "tk_n": 1, "acc": {}}
	var crits := 0
	for i in 10:
		if Actives._buff_pw(cu, VK.ACTIVES["the.su_tu_hong"]) > 1.0:
			crits += 1
	check(crits == 2, "Bạo Phát: bộ tích luỹ tất định, 20% = 2 lần / 10")
	check(is_equal_approx(Actives._buff_pw({"tkb": ["crit"], "tk_n": 1, "acc": {"tk_crit": 0.9}}, VK.ACTIVES["dan.tu_linh"]), 1.0), "Bạo Phát không áp cho chiêu hồi máu")
	var sf := {}
	Actives.setup_unit(sf, {"sect": "kiem", "tk": "kiem.luu_tinh", "tk_lv": 1, "tk_buffs": [{"id": "cd", "realm": 1}]})
	check(is_equal_approx(float(sf.act_next), float(VK.ACTIVES["kiem.luu_tinh"].first) - VK.TKB_FIRST), "Tốc Thành: lần đầu sớm 1 giây")
	# ---- bot đi trọn ván với thẻ đột phá ----
	var bg = Bot.play(31, {})
	var any_buff := false
	for x in bg.units:
		if not x.get("tk_buffs", []).is_empty():
			any_buff = true
	check(bg.phase == "end" and bg.pending_choice_ids().is_empty(), "Bot chơi hết ván, không kẹt lượt chọn")
	if VERBOSE: print("  (bot: có buff tuyệt kĩ = %s, đợt %d)" % [any_buff, bg.wave])
	# ---- tắt BOON_ON: hành vi cũ ----
	Game.BOON_ON = false
	var go = Game.new(28)
	var uo = _boon_unit(go, "the")
	go.breakthrough(uo)
	check(uo.boons.is_empty() and uo.choice.size() == 3 and VK.PASSIVES.has(String(uo.choice[0])), "BOON_ON = false: chỉ bảng chọn Trúc Cơ như cũ")
	Game.BOON_ON = was


## Ghi máu đầu của các yêu (dummy có thể đổi máu) để đo sát thương.
func _hp0(es: Array) -> Array:
	return es.map(func(e): return float(e.hp))


func test_hoa() -> void:
	print("== Hoá tuyệt kĩ — giai đoạn 2")
	var was: bool = Game.BOON_ON
	Game.BOON_ON = true
	check(VK.TK_HOA.size() == 12 and VK.TK_HOA.keys().all(func(id): return VK.ACTIVES.has(id)), "Đủ 12 bản Hoá, mỗi tuyệt kĩ một bản")
	var all_txt := true
	for id in VK.TK_HOA:
		if Actives.hoa_text(id, 1) == "":
			all_txt = false
	check(all_txt, "Mọi bản Hoá có mô tả")
	check(Actives.params("kiem.dai_canh", true).name == "Kiếm Trận Di Hình" and is_equal_approx(float(Actives.params("kiem.dai_canh", true).r), 1.5 * 0.85), "params: đè tên, bán kính ×0,85")
	check(Actives.params("kiem.dai_canh", false) == VK.ACTIVES["kiem.dai_canh"] and not VK.ACTIVES["kiem.dai_canh"].has("hoa"), "Chưa Hoá: tham số gốc, không sửa bảng gốc")
	check(is_equal_approx(float(Actives._area(Actives.params("dan.dai_hoan", true), ["area"]).r), 3.0 * 1.25), "Áp Hoá trước rồi Quảng Vực")
	# ---- thẻ Hoá ----
	var g = Game.new(41)
	var u = _boon_unit(g, "loi", "loi.tich_ta")
	g.breakthrough(u)
	check(u.choice.has("tkh") and Actives.card_text("tkh", u)[0] == "Hoá · Lôi Võng Lan", "Lượt Trúc Cơ có thẻ Hoá")
	check(g.pick_boon(u.id, "tkh") and Actives.is_hoa(u) and int(u.tk_hoa_realm) == 1, "Chọn Hoá: ghi cờ + mốc nhận")
	check(Actives.unit_tk_name(u) == "Lôi Võng Lan", "Tên chiêu đổi sang tên Hoá")
	g.choose_passive(u.id, u.choice[0]) if not u.choice.is_empty() else null
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var oc: Array = Actives.offer_tk(u, r)
	check(not oc.has("tkh") and oc.filter(func(c): return String(c).begins_with("tkb:")).size() == 2, "Đã Hoá: chỗ Hoá thành Tăng lực khác")
	var sw := ""
	for c in oc:
		if String(c).begins_with("tks:"):
			sw = c
	check(sw != "" and Actives.card_text(sw, u)[1].contains("giữ Hoá"), "Thẻ Đổi chiêu báo giữ Hoá")
	# Admin nhảy Kết Đan, chọn Hoá ở tk1 → tk2 không còn thẻ Hoá
	var g2 = Game.new(42)
	var w = g2.make_unit("dan")
	g2.units.append(w)
	g2.set_pts(w, Game.KET_DAN_PTS, true)
	check(g2.pick_boon(w.id, "tkh"), "tk1: chọn Hoá")
	g2.choose_passive(w.id, w.choice[0]) if Game.boon_head(w).get("kind", "") == "pas" else null
	check(String(Game.boon_head(w).get("kind", "")) == "tk" and int(Game.boon_head(w).realm) == 2 and not w.choice.has("tkh"), "tk2 không còn thẻ Hoá")
	# Đổi chiêu khi đã Hoá: Hoá chuyển sang chiêu mới
	var s2 := ""
	for c in w.choice:
		if String(c).begins_with("tks:"):
			s2 = c
	check(s2 != "" and g2.pick_boon(w.id, s2) and Actives.is_hoa(w) and w.tk == s2.substr(4).get_slice("+", 0), "Đổi chiêu: giữ Hoá ở chiêu mới")
	# ---- hợp thành ----
	var g3 = Game.new(43)
	var t = g3.make_unit("the")
	var d = g3.make_unit("the")
	g3.units.append_array([t, d])
	t.tk = "the.su_tu_hong"
	d.tk = "the.su_tu_hong"
	t.realm = 1
	t.pts = 6
	d.realm = 1
	d.pts = 6
	d.tk_hoa = true
	d.tk_hoa_realm = 1
	var pv: Dictionary = g3.merge_preview(t.id, d.id)
	check(pv.hoa_to and Game.merge_preview_lines(pv).has("Nhận Hoá: Hống Chấn Tam Giới"), "Cùng chiêu: nhận Hoá của nguồn (xem trước)")
	check(g3.merge(t.id, d.id) and Actives.is_hoa(t) and int(t.tk_hoa_realm) == 1, "Hợp thật trùng xem trước")
	var g4 = Game.new(44)
	var lo = g4.make_unit("the")
	var hi = g4.make_unit("the")
	g4.units.append_array([lo, hi])
	lo.tk = "the.su_tu_hong"
	hi.tk = "the.su_tu_hong"
	hi.realm = 2
	hi.pts = 10
	hi.tk_hoa = true
	hi.tk_hoa_realm = 2
	var pv4: Dictionary = g4.merge_preview(lo.id, hi.id)
	check(not pv4.hoa_to and pv4.hoa_lost == ["Hống Chấn Tam Giới"] and Game.merge_preview_lines(pv4).any(func(l): return String(l).contains("Hoá Hống Chấn")), "Cách (a): Hoá mốc Kết Đan của nguồn bị bỏ khi đích Luyện Khí, xem trước ghi Mất")
	check(g4.merge(lo.id, hi.id) and not Actives.is_hoa(lo), "Hợp thật: không có Hoá")
	check(Actives.merged_hoa({"tk": "the.su_tu_hong", "tk_hoa": true, "tk_hoa_realm": 1, "realm": 1}, {"tk": "the.minh_vuong", "tk_lv": 3, "realm": 1}, "the.minh_vuong").lost == ["Hống Chấn Tam Giới"], "Khác chiêu, chiêu nguồn thắng: Hoá của đích mất")
	check(Actives.merged_hoa({"tk": "the.su_tu_hong", "realm": 1}, {"tk": "the.minh_vuong", "tk_hoa": true, "tk_hoa_realm": 1, "realm": 1}, "the.su_tu_hong").lost == ["Minh Vương Phản Chấn"], "Khác chiêu, chiêu đích thắng: Hoá của nguồn mất")
	# ---- từng Hoá trong trận ----
	print("== Hoá trong trận")
	var ev: Array = []
	var b = arena([["the", "the.su_tu_hong", 3.0, 1.0]])
	var near = dummy(b, 4.0)
	b.units[0].tk_hoa = true
	Actives.cast(b, b.units[0], ev)
	resolve(b, ev)
	check(is_equal_approx(lost(near), 10.0), "Hống Chấn: lần gầm đầu như gốc")
	ticks(b, 6, ev)
	resolve(b, ev)
	check(is_equal_approx(lost(near), 15.0) and is_equal_approx(float(near.pos), 4.4), "Hống Chấn: gầm lần hai sau 0,6s, 50% sát thương, không đẩy")
	check(b.vfx.filter(func(v): return v.kind == "tk_su_tu_hong" and v.has("extra")).size() == 1, "Nhịp phụ đánh dấu extra (không đóng băng)")
	b = arena([["the", "the.minh_vuong", 3.0, 1.0]])
	var e = dummy(b, 4.0)
	var mv = b.units[0]
	mv.tk_hoa = true
	Actives.cast(b, mv, ev)
	var sh: float = float(mv.shield)
	mv.shield = sh * 0.5
	ticks(b, 41, ev)
	resolve(b, ev)
	check(is_equal_approx(lost(e), 0.25 * sh), "Minh Vương Phản Chấn: hết hạn nổ 50% lượng giáp đã đỡ")
	b = arena([["the", "the.minh_vuong", 3.0, 1.0]])
	e = dummy(b, 4.0)
	mv = b.units[0]
	mv.tk_hoa = true
	Actives.cast(b, mv, ev)
	sh = float(mv.shield)
	mv.shield = 0.0
	ticks(b, 1, ev)
	ticks(b, 41, ev)
	resolve(b, ev)
	check(is_equal_approx(lost(e), 0.5 * sh), "Giáp vỡ: nổ ngay, chỉ nổ một lần")
	b = arena([["the", "the.khang_long", 1.0, 1.0]])
	var ta = dummy(b, 3.5, 0.0)
	var tb = dummy(b, 4.2, 0.0)
	var tc = dummy(b, 5.0, 0.0)
	var ku = b.units[0]
	ku.tk_hoa = true
	var dd: float = 2.5 * float(ku.dmg)
	Actives.cast(b, ku, ev)
	resolve(b, ev)
	check(is_equal_approx(float(tb.pos), float(ta.pos)) and is_equal_approx(float(tb.row), float(ta.row)), "Long Hành: kéo yêu đã trúng về cuối đường lao")
	check(is_equal_approx(lost(ta), 1.4 * dd) and is_equal_approx(lost(tb), 0.9 * dd) and is_equal_approx(lost(tc), 0.4 * dd), "Long Hành: nổ thêm 40% trong bán kính 1")
	b = arena([["kiem", "kiem.luu_tinh", 1.0, 1.0]])
	var es: Array = [dummy(b, 5.0), dummy(b, 6.0), dummy(b, 7.0), dummy(b, 8.0)]
	for i in es.size():
		es[i].hp = 1e9 - 10.0 * float(i) # yêu sau ít máu hơn
	var h0: Array = _hp0(es)
	ku = b.units[0]
	ku.tk_hoa = true
	Actives.cast(b, ku, ev)
	resolve(b, ev)
	var dl: float = 3.0 * float(ku.dmg)
	check(is_equal_approx(h0[0] - es[0].hp, 0.55 * dl) and is_equal_approx(h0[2] - es[2].hp, 0.55 * dl) and is_equal_approx(h0[3] - es[3].hp, 0.0), "Lưu Tinh Vũ: 3 kiếm vào 3 yêu nhiều máu nhất, mỗi kiếm 55%")
	b = arena([["kiem", "kiem.luu_tinh", 1.0, 1.0]])
	var boss = dummy(b, 6.0, 1.0, true)
	b.units[0].tk_hoa = true
	Actives.cast(b, b.units[0], ev)
	resolve(b, ev)
	check(is_equal_approx(lost(boss), 1.25 * 3.0 * float(b.units[0].dmg)), "Lưu Tinh Vũ một boss: 55% + 35% + 35%")
	b = arena([["kiem", "kiem.dai_canh", 3.6, 1.0]])
	var c1 = dummy(b, 5.0)
	b.units[0].tk_hoa = true
	Actives.cast(b, b.units[0], ev)
	var z: Dictionary = b.zones[0]
	check(is_equal_approx(float(z.r), 1.275), "Kiếm Trận Di Hình: bán kính ×0,85")
	c1.pos = 5.4
	ticks(b, 1, ev)
	check(is_equal_approx(float(z.pos), 5.4) and is_equal_approx(float(z.v.to), 5.4), "Trận đi theo yêu (cả hình)")
	c1.alive = false
	c1.pos = 6.0
	ticks(b, 1, ev)
	check(is_equal_approx(float(z.pos), 5.4), "Yêu chết: trận đứng lại")
	ev.clear()
	b = arena([["kiem", "kiem.luc_mach", 2.6, 1.0]])
	var f1 = dummy(b, 4.0)
	var f2 = dummy(b, 4.8)
	var k3 = b.units[0]
	k3.tk_hoa = true
	var d3: float = 0.6 * float(k3.dmg)
	Actives.cast(b, k3, ev)
	ticks(b, 6, ev)
	resolve(b, ev)
	check(is_equal_approx(lost(f1), 7.0 * d3) and is_equal_approx(lost(f2), 3.5 * d3), "Lục Mạch Quy Nhất: 6 đạo vào một yêu, đạo cuối ×2 (xuyên giữ 50%)")
	b = arena([["kiem", "kiem.luc_mach", 2.6, 1.0]])
	f1 = dummy(b, 4.0)
	f2 = dummy(b, 4.8)
	k3 = b.units[0]
	k3.tk_hoa = true
	Actives.cast(b, k3, ev)
	ticks(b, 3, ev)
	f1.alive = false
	ticks(b, 3, ev)
	resolve(b, ev)
	check(is_equal_approx(lost(f2), 3.0 * d3 * 0.5 + 3.0 * d3), "Mục tiêu chết giữa chừng: đổi sang yêu gần nhất, mất thưởng ×2")
	b = arena([["loi", "loi.tich_ta", 1.0, 1.0]])
	var lu = b.units[0]
	var n1 = dummy(b, 1.0 + float(lu.range) - 0.2)
	var n2 = dummy(b, float(n1.pos) + 1.0)
	var n3 = dummy(b, float(n2.pos) + 1.0)
	lu.tk_hoa = true
	Actives.cast(b, lu, ev)
	ev.clear()
	check(float(n2.slow_t) <= 0.0 and n1.ln_ok, "Lôi Võng Lan: yêu ngoài tầm chưa dính lưới")
	ticks(b, 5, ev)
	n1.alive = false
	ticks(b, 1, ev)
	check(is_equal_approx(float(n2.slow_t), 0.75) and not n2.ln_ok and is_equal_approx(float(n1.ln_t), 0.0), "Yêu dính lưới chết: lưới lan sang yêu gần, nửa thời gian còn lại")
	n2.alive = false
	ticks(b, 1, ev)
	check(float(n3.slow_t) <= 0.0, "Lưới đã lan không lan tiếp")
	b = arena([["loi", "loi.loi_tran", 1.0, 1.0]])
	lu = b.units[0]
	var p1 = dummy(b, 1.0 + float(lu.range) - 0.3)
	var p2 = dummy(b, float(p1.pos) + 0.8)
	lu.tk_hoa = true
	Actives.cast(b, lu, ev)
	ticks(b, 1, ev)
	resolve(b, ev)
	check(is_equal_approx(float(p2.pos), float(p1.pos) + 0.5) and is_equal_approx(lost(p1), 3.0 * 0.85 * float(lu.pm)), "Lôi Trận Hấp Dẫn: kéo về tâm 0,3, sát thương ×0,85")
	b = arena([["loi", "loi.ngu_loi", 1.0, 1.0]])
	lu = b.units[0]
	var s1 = dummy(b, 1.0 + float(lu.range) - 0.2)
	var s2e = dummy(b, float(s1.pos), 2.4) # xa hơn splash_r 1
	s2e.hp = 1e9 - 5.0
	var hs: Array = _hp0([s1, s2e])
	lu.tk_hoa = true
	Actives.cast(b, lu, ev)
	ticks(b, 5, ev)
	resolve(b, ev)
	var ds: float = 4.0 * float(lu.dmg)
	check(is_equal_approx(hs[0] - s1.hp, ds) and is_equal_approx(hs[1] - s2e.hp, 0.6 * ds), "Song Lôi: tia thứ hai 60% vào yêu nhiều máu nhất khác")
	b = arena([["dan", "dan.dai_hoan", 1.0, 1.0], ["the", "the.su_tu_hong", 6.0, 1.0]])
	var du = b.units[0]
	var far_u = b.units[1]
	du.tk_hoa = true
	Actives.cast(b, du, ev)
	check(is_equal_approx(float(du.dh_regen), 0.02) and du.dh_spread and float(far_u.get("dh_t", 0.0)) <= 0.0, "Đại Hoàn Lưu Chuyển: người được đan có hồi máu + lan")
	du.hp = float(du.max_hp) * 0.5
	var hp_a: float = float(du.hp)
	ticks(b, 10, ev)
	check(is_equal_approx(float(du.hp) - hp_a, 0.02 * float(du.max_hp)), "Hồi 2% máu tối đa mỗi giây")
	far_u.pos = float(du.pos) + 1.0
	ticks(b, 41, ev)
	check(float(far_u.dh_t) > 2.0 and float(far_u.dh_t) <= 2.5 + 1e-6 and is_equal_approx(float(far_u.dh_regen), 0.02), "Hết hạn: đan lan sang đồng đội kề bên, nửa thời gian (2,5s, đã trôi vài bước)")
	check(not far_u.dh_spread, "Đan đã lan không lan tiếp")
	b = arena([["dan", "dan.tu_linh", 2.0, 1.0]])
	var te = dummy(b, 3.5)
	b.units[0].tk_hoa = true
	Actives.cast(b, b.units[0], ev)
	var heal: float = float(b.zones[0].heal)
	ticks(b, 1, ev)
	resolve(b, ev)
	check(heal > 0.0 and is_equal_approx(lost(te), 0.5 * heal), "Tụ Linh Phản Sát: yêu mất 50% lượng hồi danh nghĩa mỗi nhịp (không cần đồng đội mất máu)")
	b = arena([["dan", "dan.nhuyen_can", 2.0, 1.0]])
	var ne = dummy(b, 2.8)
	b.units[0].tk_hoa = true
	Actives.cast(b, b.units[0], ev)
	check(is_equal_approx(b.enemy_dmg(ne, 100.0), 115.0), "Nhuyễn Cân Thực Cốt: yêu nhận thêm 15%")
	ne.nc_amp = 0.6
	check(is_equal_approx(b.enemy_dmg(ne, 100.0), 135.0), "Khuếch đại chịu trần 35%")
	ne.nc_t = 0.0
	check(is_equal_approx(b.enemy_dmg(ne, 100.0), 100.0), "Hết suy yếu: hết khuếch đại")
	# ---- callout tên Hoá ----
	check(b.fx.any(func(f): return String(f.get("text", "")) == "Nhuyễn Cân Thực Cốt"), "Tên nổi khi ra chiêu là tên Hoá")
	# ---- bot ưu tiên Hoá đi trọn ván ----
	Bot.BOON_PICK = "hoa"
	var bg = Bot.play(32, {})
	Bot.BOON_PICK = "first"
	check(bg.phase == "end" and bg.pending_choice_ids().is_empty(), "Bot ưu tiên Hoá chơi hết ván, không kẹt lượt")
	if VERBOSE: print("  (bot Hoá: %d đệ tử đã Hoá, đợt %d)" % [bg.units.filter(func(x): return Actives.is_hoa(x)).size(), bg.wave])
	Game.BOON_ON = was
