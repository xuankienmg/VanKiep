extends SceneTree
## Yêu mới: Ảnh Báo, Chu Mẫu, U Minh Lộc, nhện con.
## Chạy: godot --headless --path godot -s res://tests/elite_test.gd

const VK = preload("res://scripts/data.gd")
const Game = preload("res://scripts/game.gd")
const Battle = preload("res://scripts/battle.gd")
const YS = preload("res://scripts/yeu_skills.gd")

var fails := 0
var VERBOSE := OS.get_environment("VK_VERBOSE") != ""


func check(cond: bool, name: String) -> void:
	if cond:
		if VERBOSE: print("  PASS ", name)
	else:
		fails += 1
		print("  FAIL ", name)


## Trận trống: n Thể tu không bị động đứng ở pos 1,0 / 2,5 / 4,0…, không gây sát thương, máu rất nhiều.
func arena(n := 3) -> Object:
	var g = Game.new(900)
	g.wave = 16
	g.veins = 99
	g.units.clear()
	for i in n:
		var u = g.make_unit("the")
		u.skills = {}
		u.pos = 1.0 + 1.5 * i
		u.row = 1.0
		g.units.append(u)
	var b = g.begin_battle()
	b.q.clear()
	for u in b.units:
		u.dmg = 0.0
		u.hp = 1e6
		u.max_hp = 1e6
	return b


func put(b, type: String, pos: float, el := "Mộc", row := 1.0) -> Dictionary:
	return b.spawn({"type": type, "el": el, "row": row}, pos)


func test_data() -> void:
	print("== Dữ liệu")
	for t in ["anh_bao", "chu_mau", "u_minh_loc", "nhen_con"]:
		check(VK.ENEMY.has(t) and VK.ENEMY_ROLE.has(t), "%s có chỉ số và vai trò" % t)
		check(VK.tex(VK.enemy_tex(t)) != null, "%s có ảnh" % t)
		check(VK.enemy_name(t) != "" and VK.enemy_desc(t) != "", "%s có tên và mô tả" % t)
	for t in ["chu_mau", "u_minh_loc"]:
		check(VK.group_count([t, "Thổ", 2], 28, 1.6) == 2, "%s không nhân số lượng" % t)
	check(VK.group_count(["anh_bao", "Mộc", 1], 26) == 5, "Ảnh Báo nhân số lượng như yêu thường")


func test_leap() -> void:
	print("== Ảnh Báo nhảy")
	var b = arena()
	var e = put(b, "anh_bao", 9.0)
	var jumps := 0
	var was := 0
	var tg = null
	var land_ok := false
	for i in 120:
		b.step()
		if int(e.leap) == 2 and was != 2:
			jumps += 1
			tg = YS.rearmost(b.units)
			check(int(e.leap_tg) == int(tg.ord), "Nhắm người sau cùng")
		if int(e.leap) == 3 and was == 2:
			land_ok = float(e.pos) <= float(tg.pos) + 1e-6
		was = int(e.leap)
	check(jumps == 1, "Nhảy đúng một lần (%d)" % jumps)
	check(land_ok, "Đáp sau lưng mục tiêu")
	check(tg != null and float(e.pos) < float(tg.pos), "Ở lại phía sau mục tiêu")
	check(tg != null and b._enemy_target(e, b.units).ord == tg.ord, "Đáp xong bám đúng người đó")
	tg.alive = false
	YS.tick_leap(b, b.units, [e])
	check(int(e.leap_tg) == -1 and b._enemy_target(e, b.units).ord != tg.ord, "Mục tiêu gục: về nhắm người gần nhất")
	for how in ["stun", "taunt", "confine"]:
		var c = arena()
		var x = put(c, "anh_bao", 6.0)
		YS.tick_leap(c, c.units, [x])
		check(int(x.leap) == 1, "Trong 2,5 ô thì thu mình (%s)" % how)
		match how:
			"stun": x.stun_t = 1.0
			"taunt":
				c.units[1].taunt_t = 3.0
				c.units[1].taunt_dur = 3.0
				c.units[1].taunt_r = 9.0
			"confine": c.zones.append({"confine": true, "pos": 6.0, "row": 1.0, "r": 1.0})
		YS.tick_leap(c, c.units, [x])
		check(int(x.leap) == 3 and int(x.leap_tg) == -1, "Hủy nhảy: %s" % how)
	# sát thương lúc đáp = LEAP_MULT × công
	var d = arena(1)
	var y = put(d, "anh_bao", 1.0)
	y.leap_hit = true
	y.leap_tg = d.units[0].ord
	var h0: float = d.units[0].hp
	d.hit(y, d.units[0], y.dmg)
	var one: float = h0 - d.units[0].hp
	var ev: Array = []
	YS.tick_ev(d, ev)
	check(ev.size() == 1 and is_equal_approx(ev[0][2], y.dmg * YS.LEAP_MULT) and one > 0.0, "Đòn đáp 150% công")
	# thuần phục giữa lúc thu mình
	y.leap = 1
	d.tame(d.units[0], y, 3.0)
	check(int(y.leap) == 3, "Thuần phục: hết lượt nhảy")
	# choáng giữa lúc bay: vẫn đáp, choáng chỉ bắt đầu tính giờ sau khi đáp
	var f = arena()
	var z = put(f, "anh_bao", 6.0)
	for i in 30:
		f.step()
		if int(z.leap) == 2:
			break
	check(int(z.leap) == 2, "Đang bay")
	z.stun_t = 0.5
	for i in 4:
		f.step()
	check(int(z.leap) == 3 and int(z.leap_n) == f.n - 1, "Choáng khi bay: vẫn đáp sau 0,4 giây")
	check(is_equal_approx(z.stun_t, 0.5), "Choáng khi bay: chờ đáp mới tính giờ")
	f.step()
	check(is_equal_approx(z.stun_t, 0.4), "Đáp xong choáng mới giảm")
	# tất định
	var runs := []
	for r in 2:
		var h = arena()
		var x = put(h, "anh_bao", 9.0)
		var tr := []
		for i in 80:
			h.step()
			tr.append([x.pos, x.row, x.leap, h.units.map(func(u): return u.hp)])
		runs.append(tr)
	check(runs[0] == runs[1], "Cùng trận hai lần cho kết quả giống nhau")


func kids(b, mom) -> Array:
	return b.enemies.filter(func(e): return e.alive and int(e.mom) == int(mom.ord))


func test_brood() -> void:
	print("== Chu Mẫu")
	var b = arena()
	var e = put(b, "chu_mau", 9.0)
	var c: Vector2 = YS.center(b.units)
	check(is_equal_approx(c.x, 2.5) and is_equal_approx(c.y, 1.0), "Tâm đội = trung bình pos / row")
	for i in 29:
		YS.tick_elite(b)
	check(float(e.brood_c) <= 0.0, "Chưa gọi trước 3 giây")
	YS.tick_elite(b)
	check(float(e.brood_c) > 0.0 and YS.busy(e), "Giây 3: bắt đầu gọi, đứng yên")
	b.units[0].pos = 5.0 # đội dời đi, chỗ gọi không đổi
	for i in 10:
		YS.tick_elite(b)
	var k := kids(b, e)
	check(k.size() == 2 and k.all(func(o): return is_equal_approx(o.pos, 2.5) and o.el == e.el), "Hết 1 giây: 2 nhện con cùng hành tại chỗ đã chốt")
	check(is_equal_approx(absf(k[0].row - k[1].row), 0.8), "Lệch hàng ±0,4")
	for i in 50:
		YS.tick_elite(b)
	check(kids(b, e).size() == 2 and float(e.brood_c) > 0.0, "Lượt kế sau 6 giây")
	for i in 200:
		YS.tick_elite(b)
	check(kids(b, e).size() == YS.BROOD_CAP, "Trần 4 con mỗi mẹ")
	kids(b, e)[0].alive = false
	for i in 11:
		YS.tick_elite(b)
	check(kids(b, e).size() == YS.BROOD_CAP, "Thiếu 1 thì chỉ gọi 1")
	# choáng
	var s = arena()
	var m = put(s, "chu_mau", 9.0)
	for i in 31:
		YS.tick_elite(s)
	m.stun_t = 0.5
	YS.tick_elite(s)
	check(float(m.brood_c) <= 0.0 and is_equal_approx(m.brood_t, YS.BROOD_EVERY) and kids(s, m).is_empty(), "Choáng: hủy lượt, tính lại 6 giây")
	# mẹ chết
	for e2 in b.enemies:
		if int(e2.ord) != int(e.ord) and e2.alive:
			e2.hp = 1e6
	e.hp = 0.0
	b.step()
	check(not e.alive and kids(b, e).size() == YS.BROOD_CAP and b.over == "", "Mẹ chết: con còn sống, trận chưa thắng")
	var v0: int = b.g.veins
	b._lose()
	check(b.g.veins == v0, "Thua: nhện con không trừ linh mạch")
	# qua step(): đứng yên lúc gọi, con bị thuần phục vẫn tính vào trần, mẹ chết giữa lúc gọi thì hủy
	var w = arena()
	for u in w.units:
		u.range = 20.0 # đứng tại chỗ, không áp sát đẩy lùi mẹ (keep_gap)
	var n1 = put(w, "chu_mau", 10.0)
	for i in 31:
		w.step()
	var p0: float = n1.pos
	check(YS.busy(n1) and p0 < 10.0 and w.dist(n1, w.units[2]) > float(n1.range), "step(): đang gọi, chưa tới tầm đánh")
	for i in 5:
		w.step()
	check(is_equal_approx(n1.pos, p0) and YS.busy(n1), "step(): đứng yên suốt lúc gọi")
	for i in 5:
		w.step()
	check(kids(w, n1).size() == 2, "step(): gọi được 2 con")
	w.tame(w.units[0], kids(w, n1)[0], 99.0)
	for i in 300:
		YS.tick_elite(w)
	check(kids(w, n1).size() == YS.BROOD_CAP - 1, "Con đang bị thuần phục vẫn tính vào trần")
	var x = arena()
	var n2 = put(x, "chu_mau", 9.0)
	for i in 31:
		x.step()
	n2.hp = 0.0
	for i in 15:
		x.step()
	check(not n2.alive and not YS.busy(n2) and kids(x, n2).is_empty() and x.over == "win", "Mẹ chết giữa lúc gọi: hủy lượt")


func test_array() -> void:
	print("== U Minh Lộc")
	var b = arena()
	b.units[0].pos = 0.0
	b.units[1].pos = 2.5
	b.units[2].pos = 5.0 # tâm 2,5; hai người ngoài cách 2,5 > 1,8
	for u in b.units:
		u["act_next"] = 50.0
	var e = put(b, "u_minh_loc", 9.0)
	for i in 30:
		YS.tick_elite(b)
	check(float(e.array_c) > 0.0 and not e.array_on, "Giây 3: giậm móng, trận chưa mở")
	for i in 10:
		YS.tick_elite(b)
	check(e.array_on, "Hết 1 giây: trận mở")
	b.units[1].act_next = 50.0
	for i in 10:
		YS.tick_elite(b)
	check(is_equal_approx(b.units[1].act_next, 50.4), "Trong trận: 1 giây lùi 0,4 giây")
	check(is_equal_approx(b.units[0].act_next, 50.0) and is_equal_approx(b.units[2].act_next, 50.0), "Ngoài trận không đổi")
	var e2 = put(b, "u_minh_loc", 9.0)
	e2.array_on = true
	e2.array_pos = Vector2(2.5, 1.0)
	b.units[1].act_next = 50.0
	YS.slow_tk(b)
	check(is_equal_approx(b.units[1].act_next, 50.04), "Hai trận không cộng dồn")
	e2.alive = false
	e.stun_t = 1.0
	b.units[1].act_next = 50.0
	YS.slow_tk(b)
	check(is_equal_approx(b.units[1].act_next, 50.0), "Choáng: trận tắt tạm")
	e.stun_t = 0.0
	b.units[1].act_next = 0.0
	YS.slow_tk(b)
	check(is_equal_approx(b.units[1].act_next, 0.0), "Tuyệt kĩ đã hồi xong thì không lùi")
	e.array_c = 0.5
	e.stun_t = 1.0
	YS.tick_elite(b)
	check(float(e.array_c) <= 0.0 and is_equal_approx(e.array_t, YS.ARRAY_EVERY), "Choáng khi giậm: hủy lượt, tính lại 8 giây")
	e.stun_t = 0.0
	b.tame(b.units[0], e, 3.0)
	check(not e.array_on, "Thuần phục: trận tan")
	e.alive = true
	e.array_on = true
	e.hp = 0.0
	b.companions.clear()
	b.step()
	check(not e.alive and not YS.in_array(b, b.units[1]), "Chết: trận tan")
	# qua step(): đứng yên lúc giậm móng, thuần phục phát hình trận tan, chết giữa lúc giậm thì hủy
	var w = arena()
	for u in w.units:
		u.range = 20.0
	var n1 = put(w, "u_minh_loc", 10.0)
	for i in 31:
		w.step()
	var p0: float = n1.pos
	check(YS.busy(n1) and p0 < 10.0 and w.dist(n1, w.units[2]) > float(n1.range), "step(): đang giậm móng, chưa tới tầm đánh")
	for i in 5:
		w.step()
	check(is_equal_approx(n1.pos, p0) and YS.busy(n1), "step(): đứng yên suốt lúc giậm móng")
	for i in 5:
		w.step()
	check(n1.array_on and not YS.busy(n1), "step(): trận mở")
	var at0: Vector2 = n1.array_pos
	for u in w.units:
		u.pos = 0.5
	for i in 70:
		YS.tick_elite(w)
	check(YS.busy(n1) and n1.array_on and n1.array_pos == at0, "Lượt kế sau 8 giây, trận cũ còn trong lúc giậm")
	for i in 10:
		YS.tick_elite(w)
	check(is_equal_approx(n1.array_pos.x, 0.5) and not YS.in_array(w, {"pos": 2.5, "row": 1.0}), "Trận mới thay trận cũ")
	w.vfx.clear()
	w.tame(w.units[0], n1, 3.0)
	check(w.vfx.any(func(v): return v.kind == "minh_tan"), "Thuần phục: phát hình trận tan")
	var x = arena()
	var n2 = put(x, "u_minh_loc", 9.0)
	for i in 31:
		x.step()
	n2.hp = 0.0
	for i in 15:
		x.step()
	check(not n2.alive and not YS.busy(n2) and not n2.array_on, "Chết giữa lúc giậm: hủy lượt")
	# tất định: cả hai tinh anh cùng trận
	var runs := []
	for r in 2:
		var h = arena()
		put(h, "chu_mau", 9.0)
		put(h, "u_minh_loc", 9.0, "Thủy", 0.0)
		var tr := []
		for i in 200:
			h.step()
			tr.append([h.enemies.map(func(o): return [o.pos, o.row, o.hp, o.alive]), h.units.map(func(u): return [u.pos, u.hp, u.get("act_next", 0.0)])])
		runs.append(tr)
	check(runs[0] == runs[1], "Cùng trận hai lần cho kết quả giống nhau")


func test_basic() -> void:
	print("== Đòn thường")
	var b = arena(1)
	var u = b.units[0]
	var e = put(b, "anh_bao", 1.6)
	e.leap = 3
	var h: float = u.hp
	b.hit(e, u, e.dmg)
	var full: float = h - u.hp
	h = u.hp
	for i in 4: # nhỏ hơn một nhịp đánh (1/1,1 s)
		b.step()
	check(absf((h - u.hp) - full) < 0.01, "Song Ảnh Trảo: hai nhát đủ 100%% công (%.2f / %.2f)" % [h - u.hp, full])
	# Triền Ti
	var c = put(b, "chu_mau", 9.0)
	u.inv_t = 1.0
	b.hit(c, u, c.dmg, false, -1, true)
	check(is_equal_approx(YS.web_k(u), 1.0), "Miễn / né thì không dính tơ")
	u.inv_t = 0.0
	b.hit(c, u, c.dmg, false, -1, true)
	b.hit(c, u, c.dmg, false, -1, true)
	check(is_equal_approx(YS.web_k(u), 0.85), "Triền Ti −15% tốc đánh, không cộng dồn")
	for i in 20:
		YS.tick_status(b)
	check(is_equal_approx(YS.web_k(u), 1.0), "Hết sau 2 giây")
	# U Hỏa
	var d = put(b, "u_minh_loc", 9.0)
	u["act_next"] = b.t + 20.0
	var a0: float = u.act_next
	b.hit(d, u, d.dmg, false, -1, true)
	b.hit(d, u, d.dmg, false, -1, true)
	check(is_equal_approx(u.act_next, a0 + 0.3), "U Hỏa lùi 0,3 giây, tối đa một lần mỗi giây")
	u["act_next"] = b.t
	u.uh_last = -9.0
	b.hit(d, u, d.dmg, false, -1, true)
	check(is_equal_approx(u.act_next, b.t), "Tuyệt kĩ đã sẵn sàng thì không lùi")
	# Độc Nha
	var k = put(b, "nhen_con", 9.0)
	b.hit(k, u, k.dmg, false, -1, true)
	b.hit(k, u, k.dmg, false, -1, true)
	h = u.hp
	for i in 30:
		YS.tick_status(b)
	check(absf((h - u.hp) - 2.0 * YS.VEN_PCT * k.dmg) < 0.01, "Độc 20% công mỗi giây trong 2 giây, không cộng dồn")
	# giáp nuốt hết / choáng giữa hai nhát / đang độc bị cắn lại
	u.ven_t = 0.0
	u["shield"] = 1e6
	b.hit(k, u, k.dmg, false, -1, true)
	check(float(u.ven_t) <= 0.0, "Giáp nuốt hết thì không dính độc")
	u["shield"] = 0.0
	b.hit(k, u, k.dmg, false, -1, true)
	h = u.hp
	for i in 15:
		YS.tick_status(b)
	b.hit(k, u, 0.001, false, -1, true)
	h -= 0.001 * VK.mult(k.el, u.el)
	for i in 30:
		YS.tick_status(b)
	check(absf((h - u.hp) - 3.0 * YS.VEN_PCT * k.dmg) < 0.01, "Cắn lại lúc đang độc: tính lại giờ, giữ nhịp trừ máu")
	var ev: Array = []
	YS.basic(e, u, ev)
	e.stun_t = 1.0
	YS.tick_ev(b, ev)
	check(ev.size() == 1 and int(e.claw2) == -1, "Choáng giữa hai nhát: mất nhát hai")
	# tốc đánh thật qua step(): nhịp đánh và nhịp hồi máu của Đan sư dài ra 1 / 0,85
	for sect in ["the", "dan"]:
		var ck := "acd" if sect == "dan" else "cd"
		var cds := []
		for web in [0.0, 2.0]:
			var g = Game.new(901)
			g.wave = 16
			g.units.clear()
			var gu = g.make_unit(sect)
			gu.skills = {}
			gu.pos = 1.0
			gu.row = 1.0
			g.units.append(gu)
			var c2 = g.begin_battle()
			c2.q.clear()
			var o = put(c2, "quy", 1.6)
			o.hp = 1e6
			o.max_hp = 1e6
			c2.units[0]["web_t"] = web
			c2.step()
			cds.append(float(c2.units[0][ck]))
		check(cds[0] > 0.0 and is_equal_approx(cds[0] / cds[1], 0.85), "Dính tơ: nhịp đánh %s chậm đi 15%% tốc đánh (%s)" % [sect, cds])


func test_same() -> void:
	print("== Tất định")
	var sig := []
	for r in 2:
		var b = arena(4)
		for s in [["anh_bao", 0.0], ["chu_mau", 1.0], ["u_minh_loc", 2.0]]:
			put(b, s[0], 9.0, "Thủy", s[1])
		for i in 250:
			b.step()
		sig.append(str(b.enemies.map(func(e): return [e.type, e.pos, e.row, e.hp])) + str(b.units.map(func(u): return [u.pos, u.hp])))
	check(sig[0] == sig[1], "Cùng trận hai lần cho kết quả giống nhau")


func test_arc() -> void:
	print("== Cung nhảy (chỉ hình)")
	var e := {"leap": 2, "leap_t": 0.2, "leap_n": -1}
	check(is_equal_approx(YS.air_f(e, 10, 1.0), 0.5), "Giữa đường bay")
	e.leap = 3
	e.leap_t = 0.0
	e.leap_n = 9
	check(YS.air_f(e, 10, 0.0) < 1.0 and is_equal_approx(YS.air_f(e, 10, 1.0), 1.0), "Bước vừa đáp vẽ nốt phần rơi")
	check(YS.air_f(e, 11, 0.0) < 0.0, "Sau đó đứng đất")


func test_waves() -> void:
	print("== Lịch xuất hiện")
	var at := {}
	for w in range(1, VK.WAVES.size() + 1):
		var types: Array = VK.WAVES[w - 1].map(func(g): return g[0])
		check(types.size() <= 3, "Đợt %d tối đa 3 nhóm" % w)
		for t in ["anh_bao", "chu_mau", "u_minh_loc"]:
			if types.has(t):
				at.get_or_add(t, []).append(w)
				check(not types.has("vu") and not types.any(func(x): return VK.is_boss(x)), "Đợt %d: không chung Yêu Vu / boss" % w)
		check(not types.has("nhen_con"), "Nhện con không xếp vào đợt")
	check(at == {"anh_bao": [5, 9, 16, 23, 26], "u_minh_loc": [7, 13, 18, 25], "chu_mau": [11, 21, 28]}, "Đúng lịch: %s" % at)
	check(VK.wave_els(9) == ["Kim"], "Đợt 9 vẫn đơn hành Kim")


func _init() -> void:
	Game.STAT_ROLL = false
	Game.BOON_ON = false
	Battle.TK_ON = false
	Battle.HURT_CDR = 0.0
	test_data()
	test_leap()
	test_brood()
	test_array()
	test_basic()
	test_same()
	test_waves()
	test_arc()
	print("XONG elite_test: ", "ĐẠT" if fails == 0 else "%d FAIL" % fails)
	quit(1 if fails > 0 else 0)
