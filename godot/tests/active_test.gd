extends SceneTree
## Chạy: godot --headless --path godot -s res://tests/active_test.gd
## Tuyệt kĩ chủ động: dữ liệu, cấp, hợp thành, chữ mô tả, nhịp dùng trong trận, tác dụng từng kiểu chiêu.

const VK = preload("res://scripts/data.gd")
const Game = preload("res://scripts/game.gd")
const Battle = preload("res://scripts/battle.gd")
const Actives = preload("res://scripts/actives.gd")
const PassiveFx = preload("res://scripts/passive_fx.gd")
const Passives = preload("res://scripts/passives.gd")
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
	Game.STAT_ROLL = false # số đo theo chỉ số gốc của môn
	TranslationServer.set_locale("vi") # so chữ tiếng Việt, không theo ngôn ngữ của máy
	test_data()
	test_buff_preview()
	test_unit_preview()
	test_transform_preview()
	test_game()
	test_timing()
	test_dan()
	test_loi()
	test_kiem()
	test_the()
	test_stampede()
	test_control()
	test_soul_link()
	test_mark()
	test_substitute()
	test_bomb()
	test_merge()
	test_devour()
	test_sua_loi()
	test_bao_khi()
	test_boons()
	test_hoa()
	test_tran_phap_v2()
	test_gd3()
	test_gd4()
	print("== Kết quả: %d FAIL" % fails)
	quit(1 if fails > 0 else 0)


func test_data() -> void:
	print("== Dữ liệu tuyệt kĩ")
	check(VK.ACTIVES.size() == 27, "27 tuyệt kĩ")
	var kinds := {}
	for sect in VK.SECT_KEYS:
		var want := 6 if sect in ["thu", "khoi"] else 3
		check(Actives.pool(sect).size() == want, "Môn %s có %d tuyệt kĩ" % [sect, want])
	for id in VK.ACTIVES:
		var a: Dictionary = VK.ACTIVES[id]
		kinds[a.kind] = true
		check(VK.Txt.has("name.skill." + id) and float(a.cd) > 0.0 and float(a.first) > 0.0 and String(id).begins_with(String(a.sect) + "."), "%s đủ trường name/cd/first, id theo môn" % id)
	check(kinds.size() == 23 and kinds.has_all(["soul_link", "mark", "substitute", "bomb", "merge", "devour"]), "23 kiểu chiêu")
	check(Actives.pool("thu")[0] == "thu.thu_hong" and Actives.pool("khoi")[0] == "khoi.thien_ti", "Chiêu mặc định của hai môn không đổi")
	for id in ["khoi.khien_hon", "thu.an_hon", "khoi.the_menh", "khoi.bao_liet", "thu.hop_nhat", "thu.phe_linh"]:
		check(VK.ACTIVES.has(id) and Actives.effect_text(id, 3) != "" and Actives.hoa_text(id, 3) != "", "Có mô tả " + id)
	check("84%" in Actives.effect_text("khoi.khien_hon", 3) and "30%" in Actives.effect_text("khoi.khien_hon", 3), "Khiên Hồn: số ở Luyện Khí")
	check("1,82" in Actives.effect_text("thu.an_hon", 3) and "18%" in Actives.effect_text("thu.an_hon", 3), "Ấn Hồn: số ở Luyện Khí")
	check(Actives.pool("kiem") == ["kiem.luu_tinh", "kiem.dai_canh", "kiem.luc_mach"], "Kho Kiếm đúng thứ tự khai báo")
	print("== Cấp và hồi chiêu")
	check(is_equal_approx(Actives.power(1), 1.0) and is_equal_approx(Actives.power(5), 1.8), "Sức mạnh Lv1 = 1, Lv5 = 1,8")
	check(is_equal_approx(Actives.cd("kiem.luu_tinh", 1), 6.0) and is_equal_approx(Actives.cd("kiem.luu_tinh", 5), 4.8), "CD Lv1 = 6s, Lv5 = 4,8s (−5%/cấp)")
	check(is_equal_approx(Actives.power(9), 2.0) and VK.TK_MAX_LV == 6, "Bậc tối đa 6 (Kết Đan + Thăng Cấp) = ×2")
	print("== Bậc theo cảnh giới (kĩ năng không còn cấp riêng)")
	check(Actives.unit_lv({"realm": 0}) == 3 and Actives.unit_lv({"realm": 1}) == 4 and Actives.unit_lv({"realm": 2}) == 5, "Bậc tuyệt kĩ = 3 + cảnh giới")
	check(Actives.unit_lv({"realm": 2, "tk_up": 1}) == 6 and Actives.unit_lv({"realm": 0, "tk_lv": 5}) == 3, "Thăng Cấp +1 bậc; trường tk_lv cũ bỏ qua")
	print("== Hợp thành")
	var a1 := {"sect": "kiem", "tk": "kiem.dai_canh", "tk_up": 0}
	check(Actives.merged(a1, {"sect": "kiem", "tk": "kiem.dai_canh", "tk_up": 0}) == ["kiem.dai_canh", 0], "Cùng chiêu: không lên bậc")
	check(Actives.merged(a1, {"sect": "kiem", "tk": "kiem.dai_canh", "tk_up": 1}) == ["kiem.dai_canh", 1], "Cùng chiêu: giữ Thăng Cấp nếu một bên có")
	check(Actives.merged(a1, {"sect": "kiem", "tk": "kiem.luc_mach", "tk_up": 1}) == ["kiem.luc_mach", 1], "Khác chiêu: chỉ nguồn đã Thăng Cấp thì lấy chiêu nguồn")
	check(Actives.merged(a1, {"sect": "kiem", "tk": "kiem.luc_mach", "tk_up": 0}) == ["kiem.dai_canh", 0], "Khác chiêu ngang nhau: giữ của người nhận")
	check(Actives.unit_tk({"sect": "loi"}) == "loi.tich_ta" and Actives.unit_lv({"sect": "loi"}) == 3, "Đệ tử không có trường tk: chiêu đầu kho, bậc Luyện Khí")
	print("== Chữ mô tả")
	var all_text := true
	for id in VK.ACTIVES:
		for lv in range(1, 6):
			if Actives.effect_text(id, lv) == "" or not Actives.text(id, lv).begins_with("Hồi chiêu "):
				all_text = false
	check(all_text, "Mọi tuyệt kĩ có mô tả ở mọi cấp")
	check(Actives.effect_text("dan.dai_hoan", 1).contains("+30% công") and Actives.effect_text("dan.dai_hoan", 5).contains("+54% công"), "Mô tả nhân sức mạnh theo cấp")
	check(Actives.text("kiem.luu_tinh", 3).begins_with("Hồi chiêu 5,4 giây."), "Chữ hồi chiêu dùng dấu phẩy thập phân")
	var tip: String = Actives.tooltip("loi.loi_tran", 1)
	check(tip.contains("▸ Trúc Cơ") and tip.contains("Kết Đan") and tip.begins_with("Lôi Trận") and not tip.contains("Lv"), "Tooltip: tên + theo cảnh giới, đánh dấu cảnh giới hiện tại")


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
	check(Actives.pool("kiem").has(u0.tk) and int(u0.tk_up) == 0 and not u0.has("tk_lv"), "Đệ tử mới có tuyệt kĩ thuộc kho môn, chưa Thăng Cấp")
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
	d.tk = "kiem.dai_canh"
	t.pos = 3.0
	d.pos = 4.0
	gm.units.append_array([t, d])
	var pre: Dictionary = gm.merge_preview(t.id, d.id)
	check(pre.tk_to == "kiem.dai_canh" and int(pre.tk_up_to) == 0, "Xem trước: Đại Canh Kiếm Trận giữ nguyên, không lên cấp")
	check(not "\n".join(Game.merge_preview_lines(pre)).contains("Tuyệt kĩ"), "Xem trước không có dòng tuyệt kĩ lên cấp")
	gm.merge(t.id, d.id)
	check(t.tk == "kiem.dai_canh" and Actives.unit_lv(t) == 3, "Hợp thành thật: tuyệt kĩ vẫn bậc Luyện Khí")
	var u2 = gm.make_unit("kiem")
	u2.tk = "kiem.luc_mach"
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


func test_tran_phap_v2() -> void:
	var fx = preload("res://scripts/tran_fx.gd")
	for key in ["tran.phong_an", "tran.cam_lo", "tran.huyen_mon", "kiem.dai_canh"]:
		for upgraded in [false,true]:
			var b = arena([[VK.ACTIVES[key].sect,key,3.0,1.0]])
			var u = b.units[0]
			u.tk_hoa = upgraded
			u.hp *= 0.5
			dummy(b,3.8)
			var ev := []
			check(Actives.cast(b,u,ev), key + " mở trận")
			ticks(b,1,ev)
			var seals: Array = b.vfx.filter(func(v): return v.has("floor_r"))
			var cfg := Actives.params(key,upgraded)
			check(seals.size()==1 and is_equal_approx(seals[0].floor_r,cfg.r) and is_equal_approx(seals[0].max,cfg.dur), key + " đúng bán kính và thời lượng")
			check(not b.vfx.any(func(v): return v.kind in ["loi_tran_pull","tu_linh_drain","nhuyen_can_mark"]), key + " không phát chồng hình cũ")
	for key in VK.SECT_ULTS.tran:
		var b = arena([["tran","tran.phong_an",3.0,1.0]])
		var u = b.units[0]
		u.ult = key
		dummy(b,3.8)
		b._school_ult(u,VK.ULTS[key],[])
		check(vfx_n(b,key)==1 and fx.MODES.has(key),key + " phát trận một lần")
	for key in ["tran.ho_phu","tran.dinh_an","tran.lien_hoan","tran.sinh_khi","tran.tran_nhan","tran.phuc_hy"]:
		var b = arena([["tran","tran.phong_an",3.0,1.0,1,{key:5}],["kiem","kiem.dai_canh",2.0,1.0]])
		var u = by_sect(b,"tran")
		dummy(b,3.7)
		dummy(b,4.0)
		dummy(b,4.3)
		PassiveFx.wave_start(b)
		PassiveFx.tick(b,0.1)
		u.acc["tran.dinh_an:stun"] = 0.99
		u.cnt["tran.phuc_hy:blast"] = 3
		PassiveFx.after_attack(b,u,b.enemies,[])
		if key=="tran.tran_nhan":
			check(PassiveFx.guard_dr(b,by_sect(b,"kiem"))>0.0 and fx.MODES.has(key),"Trận Nhãn che đồng đội phía sau")
		else:
			check(vfx_n(b,key)==(2 if key=="tran.lien_hoan" else 1) and fx.MODES.has(key),key+" phát đúng số hiệu ứng")


func arena(specs: Array):
	var g = Game.new(1)
	for s in specs:
		var u = g.make_unit(s[0])
		u.skills = s[5] if s.size() > 5 else {}
		# bị động không còn cấp: số cấp ghi trong spec (3..5) đổi thành cảnh giới cho bậc tương ứng
		var top := 0
		for key in u.skills:
			top = maxi(top, int(u.skills[key]))
		u.realm = clampi(top - VK.SKILL_BASE_LV, 0, 2)
		u.el = "Thổ"

		u.tk = s[1]
		u.pos = float(s[2])
		u.row = float(s[3])
		g.units.append(u)
	var b = g.begin_battle()
	b.q.clear()
	# kĩ năng không còn cấp (bậc theo cảnh giới): test đo công thức sức mạnh theo bậc nên đặt thẳng bậc của đệ tử trong trận
	for i in specs.size():
		b.units[i].tk_lv = int(specs[i][4]) if specs[i].size() > 4 else 1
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
	check(is_equal_approx(b.enemy_dmg(boss, 100.0), 109.0), "Khuếch đại 18%, boss kháng nửa còn 9%")
	boss.kv = 0.2
	check(is_equal_approx(b.enemy_dmg(boss, 100.0), 117.5), "Chung trần 35% với Kiếm Vực (boss: 17,5%)")
	boss.kv = 0.0
	boss.nc_t = 1.0
	boss.nc_amp = 0.15
	check(is_equal_approx(b.enemy_dmg(boss, 100.0), 116.5), "Cộng với Nhuyễn Cân (boss: nửa của 33%)")
	boss.kv = 0.2
	check(is_equal_approx(b.enemy_dmg(boss, 100.0), 117.5), "Cả ba nguồn vẫn không quá trần (boss: 17,5%)")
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


func test_substitute() -> void:
	print("== Thế Mệnh Khôi")
	var b = arena([["khoi", "khoi.the_menh", 1.0, 1.0, 3], ["the", "the.minh_vuong", 3.0, 1.0], ["kiem", "kiem.luu_tinh", 2.0, 1.0]])
	var u = b.units[0]
	var tank = b.units[1]
	var kt = b.units[2]
	var ev: Array = []
	tank.hp = tank.max_hp * 0.5
	kt.hp = kt.max_hp * 0.8
	check(Actives.cast(b, u, ev) and tank.tm_t > 0.0 and kt.tm_t <= 0.0 and b.companions.size() == 1, "Gắn cho người có tỉ lệ máu thấp nhất, mộc ngẫu không bắn thêm")
	Actives.cast(b, u, ev)
	check(kt.tm_t > 0.0 and u.tm_t <= 0.0, "Người đã có rối thì tới người thấp kế tiếp")
	var foe = dummy(b, 3.6)
	tank.ult = "kim_than"
	tank.shield = 0.0
	b.hit(foe, tank, 1e6)
	check(tank.alive and is_equal_approx(tank.hp, tank.max_hp * 0.14) and not tank.kt_used, "Còn 14% máu, dùng trước Kim Thân")
	b.hit(foe, tank, 1e6)
	check(tank.hp > 0.0 and not tank.kt_used, "Đòn chí tử thứ hai cùng bước không giết")
	tank.inv_t = 0.0
	b.hit(foe, tank, 1e6)
	check(tank.kt_used and is_equal_approx(tank.hp, 1.0), "Rối chỉ cứu một lần, sau đó tới Kim Thân")
	kt.hp = 0.0
	check(Actives.cheat_death(b, kt) and kt.hp > 0.0 and foe.stun_t <= 0.0, "Cứu cả khi máu về 0 ngoài đòn đánh; chưa Hoá thì không choáng")
	kt.hp = 0.0
	check(not Actives.cheat_death(b, kt), "Hết rối thì không cứu")
	kt.hp = kt.max_hp * 0.1
	Actives.cast(b, u, ev)
	ticks(b, 61, ev)
	kt.hp = 0.0
	check(not Actives.cheat_death(b, kt), "Hết 6 giây thì mất rối")
	check(is_equal_approx(Actives.keep_pct(VK.ACTIVES["khoi.the_menh"], 9.0), 0.4), "Trần 40% máu")
	# Hoá, qua step() thật
	b = arena([["khoi", "khoi.the_menh", 1.0, 1.0, 3]])
	u = b.units[0]
	u.tk_hoa = true
	Actives.cast(b, u, ev)
	var near = dummy(b, 2.0)
	var boss = dummy(b, 1.9, 1.0, true)
	var out = dummy(b, 4.0)
	u.act_next = 99.0
	u.hp = -5.0
	b.step()
	check(u.alive and u.hp > 0.0, "step(): được cứu lúc xét gục")
	check(near.stun_t > 0.7 and boss.stun_t > 0.3 and boss.stun_t < 0.5 and out.stun_t <= 0.0, "Hoá: choáng trong 1,2 ô, boss nửa thời gian")


func test_bomb() -> void:
	print("== Bạo Liệt Khôi")
	var b = arena([["khoi", "khoi.bao_liet", 1.0, 1.0, 3]])
	var u = b.units[0]
	var ev: Array = []
	check(not Actives.cast(b, u, ev), "Không có yêu: bỏ lượt")
	var lone = dummy(b, 2.0, 0.0)
	var c1 = dummy(b, 4.0)
	var c2 = dummy(b, 4.4)
	var far = dummy(b, 6.5)
	check(Actives.cast(b, u, ev) and ev.is_empty() and is_same(b.zones[0].tg, c1), "Nhắm cụm đông nhất, chưa gây sát thương")
	var p = b.companions[1]
	check(p.role == "bomber" and is_equal_approx(p.max_hp, u.max_hp * 0.7), "Rối 70% máu chủ ở Luyện Khí")
	ticks(b, 5, ev)
	check(ev.is_empty() and p.alive and p.pos > 1.5, "Rối đang chạy")
	ticks(b, 8, ev)
	check(ev.size() == 2 and is_equal_approx(ev[0][2], u.dmg * 2.59) and b.zones.is_empty() and not p.alive, "Tới nơi thì nổ trong 1,3 ô, 259% công")
	b.dmg_by.clear()
	resolve(b, ev)
	check(lost(c1) > 0.0 and lost(c2) > 0.0 and lost(lone) == 0.0 and lost(far) == 0.0 and b.dmg_by.has(u.u.id), "Trúng đúng cụm, ghi công cho chủ")
	# bị hạ giữa đường
	Actives.cast(b, u, ev)
	p = b.companions.back()
	p.pos = 2.0
	p.row = 0.0
	b.hit(c1, p, 1e6)
	check(not p.alive, "Yêu hạ được rối")
	ticks(b, 1, ev)
	check(ev.size() == 1 and is_same(ev[0][1], lone), "Bị hạ thì nổ tại chỗ")
	ev.clear()
	# chủ gục
	Actives.cast(b, u, ev)
	u.alive = false
	ticks(b, 45, ev)
	check(ev.is_empty() and b.zones.is_empty(), "Chủ gục: rối không nổ")
	u.alive = true
	# đổi mục tiêu
	Actives.cast(b, u, ev)
	c1.alive = false
	c2.alive = false
	ticks(b, 1, ev)
	check(is_same(b.zones[0].tg, lone), "Mục tiêu chết thì chuyển sang yêu gần rối nhất")
	# Hoá + Cơ Quan Trận
	b = arena([["khoi", "khoi.bao_liet", 1.0, 1.0, 3]])
	u = b.units[0]
	u.tk_hoa = true
	ev.clear()
	for i in 4:
		dummy(b, 3.0 + 0.1 * i)
	var side = dummy(b, 5.0)
	Actives.cast(b, u, ev)
	b.puppet_buffs.append({"until": 99.0, "atk": 0.5, "dr": 0.0})
	while ev.is_empty() and b.t < 5.0:
		ticks(b, 1, ev)
	check(ev.size() == 4 and is_equal_approx(ev[0][2], u.dmg * 2.59 * 1.5), "Cơ Quan Trận tăng sát thương nổ")
	ev.clear()
	ticks(b, 4, ev)
	check(ev.is_empty(), "Rối con chưa rơi")
	ticks(b, 1, ev)
	check(ev.size() == 12 and is_equal_approx(ev[0][2], u.dmg * 0.504 * 1.5) and not ev.any(func(x): return is_same(x[1], side)), "Hoá: 3 rối con, mỗi con nổ 0,7 ô")
	check(b.zones.is_empty(), "Hoá: chỉ một đợt rối con")


func test_merge() -> void:
	print("== Nhân Thú Hợp Nhất")
	var b = arena([["thu", "thu.hop_nhat", 1.0, 1.0, 3]])
	var u = b.units[0]
	var fox = b.companions[0]
	var foe = dummy(b, 3.0)
	var ev: Array = []
	fox.hp = 1.0
	check(Actives.cast(b, u, ev) and not fox.alive and b.companions.size() == 1, "Linh hồ rời sân, không gọi thêm linh hồ phụ")
	check(is_equal_approx(Actives.might(u), 0.7) and is_equal_approx(Actives.haste(u), 0.7), "+70% công, +70% tốc đánh ở Luyện Khí")
	u.dh_t = 1.0
	u.dh_atk = 0.3
	check(is_equal_approx(Actives.might(u), 1.0), "Cộng với Đại Hoàn Đan")
	u.dh_t = 0.0
	u.hp = 1.0
	b.hit(u, foe, 50.0)
	check(is_equal_approx(u.hp, 6.0), "Hút 10% sát thương")
	foe.hp = 10.0
	b.hit(u, foe, 500.0)
	check(is_equal_approx(u.hp, 7.0), "Không hút phần vượt máu còn lại")
	foe.hp = 1e9
	u.ult = "bach_ho"
	u.next_ult = 0.0
	b._ult_tick(u, [], ev)
	check(u.next_ult == 0.0, "Thần thông chờ hết hợp thể")
	ticks(b, 60, ev)
	b._tick_companions([foe])
	check(u.hn_t <= 0.0 and Actives.might(u) == 0.0 and fox.alive and is_equal_approx(fox.hp, fox.max_hp) and ev.is_empty(), "Hết 6 giây: linh hồ về đầy máu, chưa Hoá thì không vồ")
	b._ult_tick(u, [], ev)
	check(u.next_ult > 0.0, "Thần thông chạy lại")
	u.tk_hoa = true
	Actives.cast(b, u, ev)
	ticks(b, 60, ev)
	check(ev.size() == 1 and is_equal_approx(ev[0][2], u.dmg * 2.002), "Hoá: vồ một lần 200% công")
	ev.clear()
	Actives.cast(b, u, ev)
	u.alive = false
	ticks(b, 70, ev)
	check(ev.is_empty() and u.hn_t <= 0.0, "Chủ gục: hết hợp thể, không vồ")


func test_devour() -> void:
	print("== Phệ Linh")
	var b = arena([["thu", "thu.phe_linh", 1.0, 1.0, 3]])
	var u = b.units[0]
	var ev: Array = []
	var far = dummy(b, 9.0)
	far.hp = 1.0
	check(not Actives.cast(b, u, ev), "Yêu ngoài tầm: bỏ lượt")
	var near = dummy(b, 1.8)
	var weak = dummy(b, 3.0)
	weak.hp = 500.0
	check(Actives.cast(b, u, ev) and is_same(ev[0][1], weak) and is_equal_approx(ev[0][2], u.dmg * 2.198), "Cắn yêu ít máu nhất trong tầm, 220% công")
	check(b.companions.size() == 2, "Gọi thêm linh hồ")
	b.hit(u, weak, 1.0, false, 1)
	check(u.pl_n == 0 and not weak.has("phe_by"), "Chưa hạ được thì không lên tầng")
	# yêu đã hết máu vì đòn khác trong cùng bước
	weak.hp = 0.0
	b.hit(u, weak, 10.0, false, 1)
	b._enemy_dead(weak)
	check(u.pl_n == 0, "Yêu chết vì đòn khác: không lên tầng")
	for i in 7:
		var e = dummy(b, 2.0)
		e.hp = 1.0
		b.hit(u, e, 10.0, false, 1)
		b._enemy_dead(e)
		e.alive = false
		if i == 0:
			check(u.pl_n == 1 and is_equal_approx(Actives.might(u), 0.08), "Hạ yêu: +8% công")
	check(u.pl_n == 5 and is_equal_approx(Actives.might(u), 0.4), "Tối đa 5 tầng")
	var sx: Array = []
	b._companion_strike(b.companions[0], near, 1.0, sx)
	check(is_equal_approx(sx[0][2], u.dmg * 1.4), "Linh hồ cũng nhận tầng")
	# Hoá: hoàn hồi chiêu, trần chung
	u.tk_hoa = true
	u.act_next = 0.0
	b.t = 0.0
	Actives.try_cast(b, u, ev)
	var next: float = u.act_next
	for i in 3:
		var e = dummy(b, 2.0)
		e.hp = 1.0
		b.hit(u, e, 10.0, false, u.tk_cid)
		b._enemy_dead(e)
		if i == 0:
			check(is_equal_approx(next - u.act_next, u.tk_cdv * 0.4), "Hoá: hoàn 40% hồi chiêu")
	check(is_equal_approx(next - u.act_next, u.tk_cdv * VK.TK_REFUND_CAP), "Hoàn không quá trần 50%")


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


func test_stampede() -> void:
	print("== Vạn Thú Bôn Tập")
	var b = arena([["thu", "thu.thu_hong", 3.0, 0.2]])
	var u = b.units[0]
	var ev: Array = []
	dummy(b, 2.5, 0.2)
	dummy(b, 4.5, 1.9)
	check(not Actives.cast(b, u, ev), "Không đánh phía sau hoặc ngoài dải")
	var far = dummy(b, 9.9, 0.2)
	var wide := Actives._area(VK.ACTIVES["thu.thu_hong"], ["area"])
	check(is_equal_approx(wide.half_width, 1.1 * VK.TKB_AREA), "Quảng Vực mở rộng dải linh thú")
	var near = dummy(b, 4.0, 0.2)
	var boss = dummy(b, 5.5, 1.0, true)
	u.tk_hoa = true
	check(Actives.cast(b, u, ev) and ev.size() == 3 and far.stun_t > 0, "Đàn đầu trúng cả đích cuối sân")
	check(is_equal_approx(near.pos, 4.4) and is_equal_approx(boss.pos, 5.5), "Chỉ đẩy yêu thường")
	check(is_equal_approx(boss.stun_t, 0.3) and vfx_n(b, "tk_su_tu_hong") == 0, "Boss choáng nửa thời gian, không phát hống")
	u.pos = 8.0
	Actives.tick(b, ev, 0.59)
	check(ev.size() == 3, "Đàn sau chưa xuất hiện")
	Actives.tick(b, ev, 0.01)
	check(ev.size() == 6 and is_equal_approx(ev[3][2], ev[0][2] * 0.5) and vfx_n(b, "tk_thu_hong_echo") == 1, "Đàn sau đi đường cũ, nửa sát thương")


func test_control() -> void:
	print("== Điều khiển thú và khôi lỗi")
	var b = arena([["thu", "thu.linh_khe", 2.0, 1.0]])
	var u = b.units[0]
	var ev := []
	var boss = dummy(b, 2.5, 1.0, true)
	check(not Actives.cast(b,u,ev), "Không thu phục boss")
	var e = dummy(b, 3.0)
	e.dmg = 10.0
	u.tk_lv = 3
	for expected in [false, true]:
		var probe := RandomNumberGenerator.new()
		for seed_id in 100:
			probe.seed = seed_id
			if (probe.randf() < 0.6) == expected:
				b.tame_rng.seed = seed_id
				break
		check(Actives.cast(b,u,ev) and e.alive != expected, "Thu phục có cả thất bại và thành công")
	check(b.companions.size() == 2 and not e.alive and boss.alive, "Yêu đổi phe, không tạo thêm linh hồ")
	b._tick_companions([boss])
	check(boss.hp < boss.max_hp, "Yêu đã thu phục tấn công đồng loại")
	b.t = 5.9
	b._release_beasts()
	check(not e.alive, "Chưa hết khế")
	b.t = 6.0
	b._release_beasts()
	check(e.alive and not e.tamed and b.companions.size() == 1, "Hết 6 giây, yêu trở lại phe địch")
	u.tk = "thu.ho_anh"
	e.hp = 2.0
	b.companions[0].alive = false
	check(Actives.cast(b,u,ev) and is_same(u.hunt_target,e), "Ra lệnh săn mục tiêu ít máu")
	check(b.companions.size() == 2 and b.companions[1].fox and b.companions[1].alive and b.companions[1].until == b.t + 5.0, "Có linh hồ phụ khi hồ chính đang hồi sinh")
	b = arena([["khoi", "khoi.thien_ti", 2.0, 1.0], ["khoi", "khoi.lien_no", 1.5, 1.0], ["khoi", "khoi.co_quan", 1.0, 1.0]])
	var foe = dummy(b, 3.5)
	for caster in b.units:
		check(Actives.cast(b,caster,ev), "Thi triển " + caster.tk)
	var tank = b.companions.filter(func(p): return p.get("role","") == "guard")[0]
	var archer = b.companions.filter(func(p): return p.get("role","") == "archer")[0]
	check(tank.max_hp > archer.max_hp and tank.range < archer.range and archer.mult > tank.mult, "Hai vai trò riêng")
	check(is_same(b._enemy_target(foe,b.units),tank), "Hộ vệ thu hút yêu")
	check(b.puppet_bonus("atk") > 0 and b.puppet_bonus("dr") > 0, "Cường hóa toàn đội")
	b.t = 5.0
	check(b.puppet_bonus("atk") == 0, "Trận hết hạn")
	b.t = 8.0
	b._tick_companions([foe])
	check(b.companions.size() == 3, "Khôi lỗi triệu hồi hết hạn")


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
	check(not b3.vfx.any(func(v): return v.has("long_hanh_target")), "Long Trảo thường không có móng Hoá")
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
	var escape := {"prev_pos": 3.6, "prev_row": 1.0, "pos": 3.1, "row": 1.0}
	Actives.confine_enemies(b2.zones, [escape, lone])
	check(is_equal_approx(escape.pos, 3.5) and is_equal_approx(lone.pos, 3.0), "Đại Canh giữ yêu ở mép, không hút yêu ngoài trận")
	ticks(b2, 30, ev2)
	resolve(b2, ev2)
	check(b2.zones.is_empty(), "Trận hết sau 3s")
	escape.pos = 3.1
	Actives.confine_enemies(b2.zones, [escape])
	check(is_equal_approx(escape.pos, 3.1), "Hết trận thì yêu thoát được")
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
	check(is_equal_approx(lost(e1), 15.0) and is_equal_approx(lost(e2), 10.0) and is_equal_approx(lost(e3), 10.0) and is_equal_approx(lost(e4), 0.0), "3 yêu gần nhất 10 sát thương, yêu đánh xa ×1,5")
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
	check(is_equal_approx(lost(t1), 14.4) and is_equal_approx(lost(t2), 14.4) and is_equal_approx(lost(side), 0.0), "8 nhịp × 1,8 sát thương cho yêu trong bán kính 1,2")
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
	b2.units[0].taunt_t = float(b2.units[0].taunt_dur) * 0.5
	check(Actives.taunter(b2, bs, b2.units) == null, "Boss kháng 50%: hết bị khiêu khích sau nửa thời gian")
	bs.boss = false
	check(Actives.taunter(b2, bs, b2.units) == b2.units[0], "Yêu thường vẫn bị khiêu khích tới hết giờ")
	b2.units[0].taunt_t = b2.units[0].taunt_dur
	print("== Boss kháng 50% hiệu ứng xấu")
	var br = arena([["dan", "dan.nhuyen_can", 0.5, 1.0]])
	br.units[0].dmg = 0.0
	var loss := []
	var moved := []
	for is_b in [false, true]:
		var eb = dummy(br, 9.0, 1.0, is_b)
		eb.ai = ""
		PassiveFx.apply_poison(eb, br.units[0], 10.0, 1.0)
		PassiveFx.tick_poison(br, 0.1)
		loss.append(lost(eb))
		eb.psn_t = 0.0
		eb.sp = 1.0
		eb.slow_amt = 0.4
		eb.slow_t = 5.0
		var p0 := float(eb.pos)
		br.step()
		moved.append(p0 - float(eb.pos))
		eb.alive = false
	check(is_equal_approx(loss[1], loss[0] * 0.5) and loss[0] > 0.0, "Độc lên boss chỉ còn nửa (%s / %s)" % [loss[1], loss[0]])
	check(moved[0] > 0.0 and absf(moved[1] / moved[0] - 0.8 / 0.6) < 0.02, "Chậm 40%% lên boss chỉ còn 20%% (%s / %s)" % [moved[1], moved[0]])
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


## Kiểu lò đan cũ của Bạo Khí Đan Hương (nay là tk_ally_cdr): gắn tay để giữ kiểm thử mã lò.
func _inject_lo(u) -> void:
	PassiveFx.setup(u, [{"type": "lo_power", "pct": 0.20, "src": "test.lo"}])


func test_bao_khi() -> void:
	print("== Lò đan (lo_power gắn tay) sau mọi tuyệt kĩ + bán kính trận")
	var sk := {}
	var b = arena([["dan", "dan.dai_hoan", 3.0, 1.0, 1, sk], ["kiem", "kiem.luu_tinh", 3.0, 0.0], ["kiem", "kiem.luu_tinh", 3.0 + VK.DAN_LO_RADIUS + 0.5, 1.0]])
	var d = by_sect(b, "dan")
	_inject_lo(d)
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
	_inject_lo(by_sect(b3, "dan"))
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
		check(Actives.unit_lv(u) == lv0 + 1 and int(u.tk_up) == 1 and u.tk_buffs.is_empty(), "Thăng Cấp: +1 bậc, không chiếm ô")
	else:
		check(Actives.unit_buffs(u) == [b] and int(u.tk_buffs[0].realm) == 1, "Buff ghi kèm mốc nhận (Trúc Cơ)")
	check(u.boons.size() == 1 and u.boons[0].kind == "pas" and u.choice.size() > 0 and VK.PASSIVES.has(String(u.choice[0])), "Sang lượt bị động: thẻ là công pháp Trúc Cơ")
	check(not g.pick_boon(u.id, u.choice[0]), "Lượt bị động: pick_boon từ chối")
	check(g.choose_passive(u.id, u.choice[0]) and u.boons.is_empty() and u.choice.is_empty() and g.pending_choice_ids().is_empty(), "Chọn bị động xong: hết lượt")
	# ---- Admin/test lên thẳng Kết Đan: tk1, pas1, tk2, pas2 (giai đoạn 3: lượt bị động Kết Đan = thần thông) ----
	var g2 = Game.new(22)
	var w = g2.make_unit("loi")
	g2.units.append(w)
	g2.set_pts(w, Game.KET_DAN_PTS, true)
	var seq: Array = w.boons.map(func(e): return "%s%d" % [e.kind, int(e.realm)])
	check(w.realm == 2 and seq == ["tk1", "pas1", "tk2", "pas2"], "Nhảy thẳng Kết Đan: lượt tk1, pas1, tk2, pas2")
	g2.auto_choose_all()
	check(String(w.ult) == String(VK.SECT_ULTS.loi[0]) and g2.stats.ket_dan == [VK.ult_name(w.ult)], "Lượt pas2: chọn thần thông đầu, ghi thống kê lúc chọn")
	check(w.boons.is_empty() and w.choice.is_empty() and Actives.unit_buffs(w).size() + Actives.unit_up(w) == 2, "auto_choose_all đi hết các lượt (chọn thẻ đầu: 2 Tăng lực)")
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
	check(sw != "" and g3.pick_boon(k.id, sw) and k.tk == to_tk and Actives.unit_up(k) == 0, "Đổi chiêu: sang chiêu khác cùng môn, không cộng bậc")
	if to_tk == "kiem.luu_tinh" or to_tk == "kiem.luc_mach":
		check(not Actives.unit_buffs(k).has("area") and Actives.unit_buffs(k).size() >= 1, "Quảng Vực không hợp chiêu mới: đổi sang buff hợp lệ (đổi chiêu còn ô thì được tặng thêm buff)")

	check(Actives.fix_buffs("kiem.luu_tinh", [{"id": "area", "realm": 1}]) == [{"id": "cd", "realm": 1}], "fix_buffs: Quảng Vực → buff hợp lệ đầu tiên (Tốc Thành), giữ mốc")
	# ---- đã Thăng Cấp ----
	var mx = {"sect": "dan", "tk": "dan.tu_linh", "tk_up": 1, "tk_buffs": []}
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var mc: Array = Actives.offer_tk(mx, r)
	check(not mc.has("tkb:lv") and not mc.has("tkb:crit"), "Đã Thăng Cấp: không rút lại; chiêu hồi máu không rút Bạo Phát")
	check(mc.any(func(c): return String(c).begins_with("tks:") and String(c).contains("+")), "Đổi chiêu khi còn ô: tặng buff")
	var full = {"sect": "the", "tk": "the.su_tu_hong", "tk_buffs"
: [{"id": "cd", "realm": 1}, {"id": "pow", "realm": 2}]}
	var fc: Array = Actives.offer_tk(full, r)
	check(fc.size() == 3 and fc.filter(func(c): return String(c).begins_with("tkb:")).size() == 1 and not fc.has("tkb:cd") and not fc.has("tkb:pow"), "Hết ô buff: vẫn 1 thẻ Tăng lực (buff chưa có → thay buff cũ) + Hoá + Đổi chiêu")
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
	check(VK.TK_HOA.size() == 27 and VK.TK_HOA.keys().all(func(id): return VK.ACTIVES.has(id)), "Đủ 27 bản Hoá, mỗi tuyệt kĩ một bản")
	var all_txt := true
	for id in VK.TK_HOA:
		if Actives.hoa_text(id, 1) == "":
			all_txt = false
	check(all_txt, "Mọi bản Hoá có mô tả")
	check(VK.hoa_name("kiem.dai_canh") == "Kiếm Trận Di Hình" and is_equal_approx(float(Actives.params("kiem.dai_canh", true).r), 2.0), "Đại Canh Hoá: bán kính 2 ô")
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
	ticks(b, 5, ev)
	check(vfx_n(b, "tk_hong_chan") == 0, "Chưa gầm lần hai ở 0,5s")
	ticks(b, 1, ev)
	resolve(b, ev)
	check(is_equal_approx(lost(near), 15.0) and is_equal_approx(float(near.pos), 4.4), "Hống Chấn: gầm lần hai sau 0,6s, 50% sát thương, không đẩy")
	check(b.vfx.filter(func(v): return v.kind == "tk_hong_chan" and v.has("extra")).size() == 1, "Nhịp phụ đánh dấu extra (không đóng băng)")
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
	check(vfx_n(b, "tk_minh_vuong_phan_chan") == 1 and vfx_n(b, "tk_su_tu_hong") == 0, "Hết hạn: chuông vỡ riêng, không gầm")
	b = arena([["the", "the.minh_vuong", 3.0, 1.0]])
	e = dummy(b, 4.0)
	mv = b.units[0]
	mv.tk_hoa = true
	Actives.cast(b, mv, ev)
	sh = float(mv.shield)
	mv.shield = 0.0
	ticks(b, 1, ev)
	check(vfx_n(b, "tk_minh_vuong_phan_chan") == 1, "Vỡ giáp: phát mảnh chuông ngay")
	ticks(b, 41, ev)
	resolve(b, ev)
	check(is_equal_approx(lost(e), 0.5 * sh), "Giáp vỡ: nổ ngay, chỉ nổ một lần")
	check(vfx_n(b, "tk_minh_vuong_phan_chan") == 1, "Hết hạn sau vỡ giáp không phát lại mảnh chuông")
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
	var impacts := (b.vfx as Array).filter(func(v): return v.kind == "tk_khang_long_hit")
	check(impacts.size() == 1 and is_same(impacts[0].get("long_hanh_target"), ta), "Long Hành: một hiệu ứng nhắm đúng yêu chính khi kéo trùng vị trí")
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
	var rain := (b.vfx as Array).filter(func(v): return v.kind == "tk_luu_tinh" and not v.has("extra"))
	check(rain.size() == 3 and is_same(rain[0].get("rain_target"), es[0]) and is_same(rain[1].get("rain_target"), es[1]) and is_same(rain[2].get("rain_target"), es[2]), "Lưu Tinh Vũ: ba kiếm cùng cảnh theo thứ tự máu")
	check(is_equal_approx(h0[0] - es[0].hp, 0.55 * dl) and is_equal_approx(h0[2] - es[2].hp, 0.55 * dl) and is_equal_approx(h0[3] - es[3].hp, 0.0), "Lưu Tinh Vũ: 3 kiếm vào 3 yêu nhiều máu nhất, mỗi kiếm 55%")
	b = arena([["kiem", "kiem.luu_tinh", 1.0, 1.0]])
	var boss = dummy(b, 6.0, 1.0, true)
	b.units[0].tk_hoa = true
	Actives.cast(b, b.units[0], ev)
	resolve(b, ev)
	check(is_equal_approx(lost(boss), 1.25 * 3.0 * float(b.units[0].dmg)), "Lưu Tinh Vũ một boss: 55% + 35% + 35%")
	check(b.vfx.filter(func(v): return is_same(v.get("rain_target"), boss)).size() == 3, "Một boss nhận đủ ba hình kiếm")
	b = arena([["kiem", "kiem.dai_canh", 3.6, 1.0]])
	var c1 = dummy(b, 5.0)
	b.units[0].tk_hoa = true
	Actives.cast(b, b.units[0], ev)
	var z: Dictionary = b.zones[0]
	var seal = b.vfx.filter(func(v): return v.kind == "tk_dai_canh_tran")[0]
	check(not z.has("follow") and is_equal_approx(z.r, 2.0) and is_equal_approx(seal.floor_r, z.r), "Bán kính hình và trận đều 2 ô")
	c1.pos = 5.4
	var trapped = dummy(b, 6.8)
	var outside = dummy(b, 7.1)
	trapped.prev_pos = 6.8
	trapped.pos = 7.4
	Actives.confine_enemies(b.zones, [c1, trapped])
	check(is_equal_approx(trapped.pos, 7.0), "Nhốt yêu ở mép vùng mở rộng")
	ticks(b, 1, ev)
	check(is_equal_approx(z.pos, 5.0) and is_equal_approx(seal.to, 5.0), "Yêu di chuyển, tâm và hình đứng yên")
	c1.alive = false
	c1.pos = 6.0
	ticks(b, 29, ev)
	resolve(b, ev)
	check(is_equal_approx(z.pos, 5.0) and b.zones.is_empty(), "Tâm giữ nguyên đến hết 3 giây")
	check(is_equal_approx(lost(trapped), 9 * 0.5 * float(b.units[0].dmg)) and lost(outside) == 0.0, "Sau khi đích chết, 9 nhát còn lại chém yêu ở mép, không chém ngoài trận")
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
	check(is_equal_approx(float(p2.pos), float(p1.pos) + 0.5) and is_equal_approx(lost(p1), 1.8 * 0.85 * float(lu.pm)), "Lôi Trận Hấp Dẫn: kéo về tâm 0,3, sát thương ×0,85")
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


## Giai đoạn 3 (spec 2026-12-16 v2 §4–5): công pháp Trúc Cơ làm lại, thần thông Kết Đan, tương tác §5.4.
func test_gd3() -> void:
	print("== GĐ3: dữ liệu công pháp / thần thông")
	var tc_types := {}
	var lk_ok := true
	for id in VK.PASSIVES:
		var p: Dictionary = VK.PASSIVES[id]
		for e in p.fx3:
			if p.tier == "truc_co_mon":
				tc_types[e.type] = true
			elif p.tier == "luyen_khi" and not VK.LK_TYPES.has(e.type):
				lk_ok = false
	check(lk_ok, "Mọi bị động Luyện Khí chỉ dùng kiểu trong VK.LK_TYPES")
	check(VK.LK_TYPES.all(func(t): return not tc_types.has(t)), "Kiểu Luyện Khí và công pháp Trúc Cơ môn rời nhau")
	var all_txt := true
	for id in VK.PASSIVES:
		for lv in range(1, 6):
			for e in Passives.fx_at(id, lv):
				all_txt = all_txt and Passives.fx_text(e) != ""
	check(all_txt, "Mọi bị động có mô tả ở mọi cấp")
	check(VK.PASSIVES["the.dich_can"].stats == {} and VK.PASSIVES["kiem.lang_ba"].stats == {"aspd_pct": 10}, "Công pháp làm lại giữ chỉ số cũ")
	var ult_ok := true
	for sect in VK.SECT_KEYS:
		var ids: Array = VK.SECT_ULTS[sect]
		ult_ok = ult_ok and ids.size() == 3
		for id in ids:
			ult_ok = ult_ok and VK.ULTS.has(id) and String(VK.ULTS[id].sect) == sect and VK.ult_name(id) != "" and VK.Txt.has("ult." + id)
	check(ult_ok, "Mỗi môn 3 thần thông đủ tên/mô tả, đúng môn")
	check(Game.unit_ult({"sect": "kiem", "realm": 2}) == "van_kiem" and Game.unit_ult({"sect": "kiem", "realm": 1}) == "" and Game.unit_ult({"sect": "kiem", "realm": 2, "ult": "kiem_vuc"}) == "kiem_vuc", "unit_ult: mặc định khi Kết Đan chưa chọn, rỗng dưới Kết Đan")
	check(Game.unit_ult({"sect": "kiem", "realm": 2, "ult": "loi_bao"}) == "van_kiem", "unit_ult: thần thông khác môn không có hiệu lực")

	print("== GĐ3: lượt thần thông Kết Đan + hợp thành")
	var g = Game.new(31)
	var w = g.make_unit("the")
	g.units.append(w)
	g.set_pts(w, Game.KET_DAN_PTS, true)
	var guard := 0
	while not w.boons.is_empty() and int(Game.boon_head(w).realm) < 2 and guard < 10:
		guard += 1
		if String(Game.boon_head(w).kind) == "tk":
			g.pick_boon(w.id, w.choice[0])
		else:
			g.choose_passive(w.id, w.choice[0])
		while not w.get("swap", []).is_empty():
			g.resolve_swap(w.id, "")
	g.pick_boon(w.id, w.choice[0]) # lượt tk Kết Đan
	check(w.choice == ["ult:kim_than", "ult:ban_thach", "ult:ho_giao"], "Lượt bị động Kết Đan: 3 thần thông của môn")
	check(not g.can_begin_battle() or not g.pending_choice_ids().is_empty(), "Còn lượt thần thông: chưa vào trận")
	check(g.choose_passive(w.id, "ult:ho_giao") and w.ult == "ho_giao" and w.boons.is_empty() and g.stats.ket_dan == ["Hộ Giáo Pháp Tướng"], "Chọn Hộ Giáo: lưu u.ult, ghi thống kê")
	check(Game.merged_ult({"sect": "the", "realm": 2, "ult": "kim_than"}, {"sect": "the", "ult": "ho_giao"}) == "kim_than", "Hợp thành: đích có thần thông thì giữ")
	check(Game.merged_ult({"sect": "the", "realm": 2, "ult": ""}, {"sect": "the", "ult": "ho_giao"}) == "ho_giao", "Đích Kết Đan chưa có: lấy của nguồn")
	check(Game.merged_ult({"sect": "the", "realm": 1, "ult": ""}, {"sect": "the", "ult": "ho_giao"}) == "", "Đích dưới Kết Đan: bỏ thần thông nguồn (cách (a))")
	var gm = Game.new(32)
	var t1 = gm.make_unit("the")
	var d1 = gm.make_unit("the")
	t1.pos = 3.0
	d1.pos = 4.0
	t1.realm = 1
	d1.realm = 2
	d1.ult = "ban_thach"
	gm.units.append_array([t1, d1])
	var pv: Dictionary = gm.merge_preview(t1.id, d1.id)
	check(String(pv.ult_lost) == "Bàn Thạch Trấn Địa" and "\n".join(Game.merge_preview_lines(pv)).contains("Mất:"), "Xem trước: ghi Mất thần thông của nguồn")

	print("== GĐ3: Long Tượng (guard_behind)")
	var b = arena([["the", "the.su_tu_hong", 3.5, 1.0, 1, {"the.long_tuong": 5}], ["kiem", "kiem.luu_tinh", 3.0, 1.0], ["kiem", "kiem.luu_tinh", 4.5, 1.0]])
	var e = dummy(b, 6.0)
	var back = at(b, 3.0, 1.0)
	var front = at(b, 4.5, 1.0)
	check(is_equal_approx(PassiveFx.guard_dr(b, back), 0.25) and is_equal_approx(PassiveFx.guard_dr(b, front), 0.0), "Lv5: người đứng sau giảm 25%, người đứng trước không")
	back.max_hp = 1000.0
	back.hp = 1000.0
	b.hit(e, back, 10.0)
	check(is_equal_approx(1000.0 - back.hp, 7.5), "Đòn 10 vào người sau lưng → 7,5")
	back.row = 0.2
	check(is_equal_approx(PassiveFx.guard_dr(b, back), 0.0), "Lệch hàng > 0,6: không được che")

	print("== GĐ3: Dịch Cân (tk_cast_heal) + Bạo Khí (tk_ally_cdr)")
	var b2 = arena([["the", "the.su_tu_hong", 3.0, 1.0, 1, {"the.dich_can": 5}]])
	dummy(b2, 3.5)
	var th = b2.units[0]
	th.hp = th.max_hp * 0.5
	var sh0: float = th.shield
	check(Actives.cast(b2, th, []), "Sư Tử Hống dùng được")
	check(is_equal_approx(th.hp, th.max_hp * 0.68) and is_equal_approx(th.shield - sh0, th.max_hp * 0.18), "Lv5: hồi 18% máu và nhận giáp cùng lượng")
	var b3 = arena([["dan", "dan.dai_hoan", 3.0, 1.0, 1, {"dan.kim_dan": 5}], ["kiem", "kiem.luu_tinh", 3.0, 0.0], ["kiem", "kiem.luu_tinh", 6.0, 1.0]])
	var near = at(b3, 3.0, 0.0)
	var far = at(b3, 6.0, 1.0)
	for o in [near, far]:
		o.act_next = 10.0
		o.tk_last = 0.0
	Actives.cast(b3, by_sect(b3, "dan"), [])
	check(is_equal_approx(near.act_next, 8.2) and is_equal_approx(far.act_next, 10.0), "Bạo Khí Lv5: đồng đội trong 2,0 giảm 1,8s hồi chiêu")

	print("== GĐ3: Kim Cang Phục Ma / Vạn Hoa (kin_bond)")
	var b4 = arena([["the", "the.su_tu_hong", 3.0, 1.0, 1, {"the.phuc_ma": 5}], ["the", "the.su_tu_hong", 3.0, 0.0], ["the", "the.su_tu_hong", 4.0, 1.0], ["the", "the.su_tu_hong", 5.0, 1.0]])
	var e4 = dummy(b4, 3.5)
	var pm = at(b4, 3.0, 1.0)
	check(PassiveFx.kin_count(b4, pm, Passives.fx_at("the.phuc_ma", 5)[0]) == 2, "2 Thể tu trong 1,5 (người ở 5,0 ngoài tầm)")
	check(is_equal_approx(PassiveFx.strike(b4, pm, e4, 10.0)[0], 12.0), "Lv5: +10% công mỗi người → 12")
	pm.max_hp = 1000.0
	pm.hp = 1000.0
	b4.hit(e4, pm, 10.0)
	check(is_equal_approx(1000.0 - pm.hp, 8.0), "Lv5: giảm 10% sát thương mỗi người → 8")
	var b5 = arena([["kiem", "kiem.luu_tinh", 3.0, 1.0, 1, {"kiem.van_hoa": 5}], ["kiem", "kiem.luu_tinh", 3.0, 0.0], ["kiem", "kiem.luu_tinh", 4.0, 2.0]])
	var e5 = dummy(b5, 3.5)
	var vh = at(b5, 3.0, 1.0)
	var tot := 0.0
	for i in 7:
		tot += PassiveFx.strike(b5, vh, e5, 10.0)[0]
	check(is_equal_approx(tot, 6 * 10.0 + 25.0), "Vạn Hoa Lv5 với 2 đồng môn: 16% → đòn thứ 7 bạo ×2,5")

	print("== Luật chung: bị đánh giảm hồi tuyệt kĩ (Battle.HURT_CDR)")
	var bh = arena([["kiem", "kiem.luu_tinh", 3.0, 1.0]])
	var eh = dummy(bh, 6.0)
	var uh = bh.units[0]
	uh.max_hp = 100.0
	uh.hp = 100.0
	uh.act_next = 10.0
	uh.tk_last = 0.0
	bh.hit(eh, uh, 10.0)
	check(is_equal_approx(uh.act_next, 10.0 - Battle.HURT_CDR * 0.1), "Mất 10% máu: hồi chiêu giảm HURT_CDR × 10% (không cần bị động)")
	uh.tk_last = 9.5
	uh.act_next = 11.1
	bh.hit(eh, uh, 50.0)
	check(is_equal_approx(uh.act_next, 11.0), "Vẫn chịu sàn lần thi triển + TK_CD_FLOOR")
	var keep_h := Battle.HURT_CDR
	Battle.HURT_CDR = 0.0
	uh.hp = 100.0
	uh.act_next = 20.0
	bh.hit(eh, uh, 10.0)
	check(is_equal_approx(uh.act_next, 20.0), "HURT_CDR = 0: tắt")

	print("== GĐ3: Hộ Pháp Kim Thân (tk_charge_on_hurt) + sàn hồi chiêu")
	var b6 = arena([["the", "the.su_tu_hong", 3.0, 1.0, 1, {"the.ho_phap": 5}]])
	var e6 = dummy(b6, 6.0)
	var hp6 = b6.units[0]
	hp6.max_hp = 100.0
	hp6.hp = 100.0
	hp6.act_next = 10.0
	hp6.tk_last = 0.0
	b6.hit(e6, hp6, 10.0)
	check(is_equal_approx(hp6.act_next, 9.3), "Mất 10% máu: hồi chiêu −0,7s")
	b6.hit(e6, hp6, 25.0)
	check(is_equal_approx(hp6.act_next, 7.9) and is_equal_approx(hp6.hurt_acc, 5.0), "Mất 25%: −1,4s, giữ phần dư 5%")
	hp6.tk_last = 9.0
	hp6.act_next = 10.6
	b6.hit(e6, hp6, 20.0)
	check(is_equal_approx(hp6.act_next, 10.5), "Không về trước lần thi triển + 1,5s")
	Battle.HURT_CDR = keep_h


	print("== GĐ3: Lăng Ba Vi Bộ (alone_bonus)")
	var b7 = arena([["kiem", "kiem.luu_tinh", 3.0, 1.0, 1, {"kiem.lang_ba": 5}], ["the", "the.su_tu_hong", 1.0, 1.0]])
	var e7 = dummy(b7, 6.0)
	var lb = by_sect(b7, "kiem")
	check(is_equal_approx(PassiveFx.aspd_bonus(b7, lb), 0.25), "Một mình: +25% tốc đánh")
	lb.max_hp = 1000.0
	lb.hp = 1000.0
	for i in 10:
		b7.hit(e7, lb, 1.0)
	check(is_equal_approx(1000.0 - lb.hp, 6.0), "Lv5: né 40% → 10 đòn chỉ trúng 6")
	by_sect(b7, "the").pos = 3.5
	check(is_equal_approx(PassiveFx.aspd_bonus(b7, lb), 0.0), "Có đồng đội trong 1,0: mất thưởng")

	print("== GĐ3: Tru Tiên Kiếm Ý (tk_execute)")
	var b8 = arena([["kiem", "kiem.luu_tinh", 3.0, 1.0, 1, {"kiem.tru_tien": 5}]])
	var tt = b8.units[0]
	var e8 = dummy(b8, 3.5)
	e8.max_hp = 100.0
	e8.hp = 40.0
	b8.hit(tt, e8, 5.0)
	check(is_equal_approx(e8.hp, 35.0), "Đòn thường không kết liễu")
	b8.hit(tt, e8, 6.0, false, 1)
	check(e8.hp <= 0.0 and e8.has("tk_kill"), "Đòn tuyệt kĩ đưa yêu dưới 30% → kết liễu, ghi người hạ")
	var eb = dummy(b8, 3.5, 1.0, true)
	eb.max_hp = 100.0
	eb.hp = 35.0
	b8.hit(tt, eb, 6.0, false, 1)
	check(is_equal_approx(eb.hp, 29.0), "Boss không bị kết liễu")
	tt.tk_cid = 1
	tt.tk_cdv = 6.0
	tt.tk_ref = 0.0
	tt.tk_last = 0.0
	tt.act_next = 6.0
	var ks: Array = []
	for i in 3:
		var ek = dummy(b8, 3.5)
		ek["tk_kill"] = [tt, 1]
		b8._enemy_dead(ek)
		ks.append(snappedf(float(tt.act_next), 0.001))
	check(ks == [4.5, 3.0, 3.0], "Mỗi yêu hoàn 25%%, trần 50%% mỗi lần thi triển (%s)" % str(ks))
	var eo = dummy(b8, 3.5)
	eo["tk_kill"] = [tt, 0]
	tt.tk_ref = 0.0
	b8._enemy_dead(eo)
	check(is_equal_approx(tt.act_next, 3.0), "Yêu hạ bởi lần thi triển cũ: không hoàn")

	print("== GĐ3: Chưởng Tâm Lôi (tk_charge_stacks) + nhãn tuyệt kĩ")
	var b9 = arena([["loi", "loi.tich_ta", 3.0, 1.0, 1, {"loi.ho_the": 5}]])
	var e9 = dummy(b9, 3.5)
	var ct = b9.units[0]
	for i in 12:
		PassiveFx.after_attack(b9, ct, [e9], [])
	check(int(ct.lt_st) == 10, "Mỗi đòn thường 1 lôi ấn, tối đa 10")
	PassiveFx.on_tk_cast(b9, ct)
	check(is_equal_approx(ct.tk_mul, 1.8) and int(ct.lt_st) == 0, "Ra tuyệt kĩ: dùng hết 10 ấn → ×1,8")
	ct.tk_cid = 4
	var ev9: Array = [[ct, e9, 10.0], [e9, ct, 3.0]]
	b9._tag_tk(ev9, 0)
	check(is_equal_approx(ev9[0][2], 18.0) and int(ev9[0][4]) == 4 and ev9[1].size() == 3, "Nhãn tuyệt kĩ: nhân hệ số, gắn số lần thi triển; bỏ qua đòn của yêu")

	print("== GĐ3: Cửu Thiên Lôi Ngục (kin_link)")
	var b10 = arena([["loi", "loi.tich_ta", 3.0, 0.0, 1, {"loi.loi_nguc": 5}], ["loi", "loi.tich_ta", 3.0, 2.0]])
	var on = dummy(b10, 3.0, 1.0)
	var off = dummy(b10, 4.0, 1.0)
	b10.t = 1.0
	var ev10: Array = []
	PassiveFx.links(b10, ev10)
	var src = at(b10, 3.0, 0.0)
	check(ev10.size() == 1 and ev10[0][1] == on and is_equal_approx(ev10[0][2], src.dmg * 0.5), "Sét nối trúng yêu trên đường nối, 50% công đầu có công pháp")
	check(is_equal_approx(b10.link_next, 2.0), "Nhịp kế sau 1s")
	var ev10b: Array = []
	PassiveFx.links(b10, ev10b)
	check(ev10b.is_empty(), "Chưa tới nhịp: không đánh")
	check(off != null and is_equal_approx(PassiveFx.seg_dist(off, src, at(b10, 3.0, 2.0)), 1.0), "Khoảng cách tới đoạn nối")

	print("== GĐ3: thần thông trong trận")
	var b11 = arena([["the", "the.su_tu_hong", 3.0, 1.0], ["kiem", "kiem.luu_tinh", 3.5, 1.0], ["kiem", "kiem.luu_tinh", 5.0, 1.0]])
	var hg = by_sect(b11, "the")
	hg.ult = "ho_giao"
	var e11 = dummy(b11, 6.0)
	var kn = at(b11, 3.5, 1.0)
	var kf = at(b11, 5.0, 1.0)
	for o in [hg, kn, kf]:
		o.max_hp = 1000.0
		o.hp = 1000.0
	b11.hit(e11, kn, 10.0)
	check(is_equal_approx(1000.0 - kn.hp, 7.5) and is_equal_approx(1000.0 - hg.hp, 1.75), "Hộ Giáo: đồng đội gần chịu 75%, Thể tu chịu 25% × (1 − 30%)")
	b11.hit(e11, kf, 10.0)
	check(is_equal_approx(1000.0 - kf.hp, 10.0), "Đồng đội ngoài 1,5: không chuyển")
	hg.hp = 1000.0
	b11.hit(e11, hg, 10.0)
	check(is_equal_approx(1000.0 - hg.hp, 7.0), "Thể tu Hộ Giáo tự giảm 30%")
	var b12 = arena([["the", "the.su_tu_hong", 3.0, 1.0]])
	var bt = b12.units[0]
	bt.ult = "ban_thach"
	var en = dummy(b12, 4.0)
	var ef = dummy(b12, 5.0)
	var ebs = dummy(b12, 3.5, 1.0, true)
	var ev12: Array = []
	b12._ult_tick(bt, [], ev12)
	check(is_equal_approx(en.stun_t, 1.0) and is_equal_approx(ebs.stun_t, 0.5) and is_equal_approx(ef.stun_t, 0.0), "Bàn Thạch: choáng 1s trong 1,2 (boss 0,5s)")
	check(ev12.size() == 2 and is_equal_approx(ev12[0][2], bt.max_hp * 0.08), "Bàn Thạch: sát thương 8% máu tối đa")
	var b13 = arena([["kiem", "kiem.luu_tinh", 3.0, 1.0]])
	var dh = b13.units[0]
	dh.ult = "doan_hon"
	var e1 = dummy(b13, 3.5)
	var e2 = dummy(b13, 4.0)
	e1.hp = 100.0
	e2.hp = 200.0
	var ev13: Array = []
	b13._ult_tick(dh, [e1, e2], ev13)
	check(ev13.size() == 1 and ev13[0][1] == e2 and is_equal_approx(ev13[0][2], dh.dmg * 4.0), "Đoạn Hồn: chém yêu nhiều máu nhất ×4")
	dh.ult = "kiem_vuc"
	b13.step()
	check(is_equal_approx(e1.kv, 0.2), "Kiếm Vực: yêu trong tầm +20%")
	var ek0 := {"kv": 0.2}
	check(is_equal_approx(b13.enemy_dmg(ek0, 10.0), 12.0), "Kiếm Vực: 10 → 12")
	var ek1 := {"kv": 0.2, "nc_amp": 0.3, "nc_t": 1.0}
	check(is_equal_approx(b13.enemy_dmg(ek1, 10.0), 13.5), "Kiếm Vực + Nhuyễn Cân: trần chung +35%")
	var b14 = arena([["loi", "loi.tich_ta", 3.0, 1.0]])
	var lk = b14.units[0]
	lk.ult = "loi_kiep"
	var hs: Array = []
	for i in 4:
		var x = dummy(b14, 4.0 + i * 0.3)
		x.hp = 10.0 * (i + 1)
		hs.append(x)
	var ev14: Array = []
	b14._ult_tick(lk, [], ev14)
	check(ev14.size() == 3 and ev14[0][1] == hs[3] and ev14[2][1] == hs[1] and is_equal_approx(ev14[0][2], 15.0 * lk.pm), "Lôi Kiếp: 3 yêu nhiều máu nhất, 15 × hệ số tu vi")
	var gl = Game.new(33)
	var ul = gl.make_unit("loi")
	ul.realm = 2
	var a0: float = gl.u_aspd(ul)
	ul.ult = "loi_bao"
	check(is_equal_approx(gl.u_aspd(ul), a0 * 1.4), "Lôi Bạo Thể: +40% tốc đánh")
	var b15 = arena([["loi", "loi.tich_ta", 3.0, 1.0]])
	var lb2 = b15.units[0]
	var tg15 = dummy(b15, 4.0)
	var far15 = dummy(b15, 4.0 + VK.LOI_SPLASH_R * 1.5)
	var ev15: Array = []
	b15._loi_splash(lb2, tg15, 0.25, ev15)
	var n_off := ev15.size()
	lb2.ult = "loi_bao"
	ev15.clear()
	b15._loi_splash(lb2, tg15, 0.25, ev15)
	check(n_off == 0 and ev15.size() == 1 and ev15[0][1] == far15, "Lôi Bạo Thể: nổ lan rộng gấp đôi")
	var b16 = arena([["dan", "dan.dai_hoan", 3.0, 1.0], ["kiem", "kiem.luu_tinh", 6.0, 1.0]])
	var vl = by_sect(b16, "dan")
	vl.ult = "van_linh"
	for o in b16.units:
		o.hp = o.max_hp * 0.5
	b16._ult_tick(vl, [], [])
	check(b16.units.all(func(o): return is_equal_approx(o.hp, o.max_hp * 0.7)), "Vạn Linh: cả đội +20% máu tối đa")

	print("== GĐ3: Độc Kinh")
	var b17 = arena([["dan", "dan.dai_hoan", 3.0, 1.0], ["kiem", "kiem.luu_tinh", 3.5, 1.0], ["kiem", "kiem.luu_tinh", 6.0, 1.0]])
	var dk = by_sect(b17, "dan")
	dk.ult = "doc_kinh"
	var e17 = dummy(b17, 3.6)
	for i in 4:
		PassiveFx.after_attack(b17, dk, [e17], [])
	check(e17.get("dk", []).size() == 3 and float(e17.get("psn_t", 0.0)) <= 0.0, "Độc Kinh: tối đa 3 lớp, không dùng ô độc thường")
	PassiveFx.apply_poison(e17, dk, 99.0, 3.0)
	check(float(e17.get("psn_t", 0.0)) <= 0.0, "Đủ 3 lớp: độc thường mới không chen vào")
	var w0: float = float(e17.dk[0].ps)
	PassiveFx.apply_dk(e17, dk, w0 * 2.0, 1.0)
	check(e17.dk.size() == 3 and e17.dk.any(func(l): return is_equal_approx(float(l.ps), w0 * 2.0)), "Lớp mạnh hơn thay lớp yếu nhất")
	var hp0: float = e17.hp
	var sum := 0.0
	for l in e17.dk:
		sum += float(l.ps) * 0.1
	PassiveFx.tick_poison(b17, 0.1)
	check(absf((hp0 - e17.hp) - sum) < 1e-6, "Mỗi lớp trừ máu riêng")
	var nk = at(b17, 3.5, 1.0)
	var fk = at(b17, 6.0, 1.0)
	nk.hp = nk.max_hp * 0.5
	fk.hp = fk.max_hp * 0.5
	dk.hp = dk.max_hp * 0.5
	b17._enemy_dead(e17)
	check(is_equal_approx(nk.hp, nk.max_hp * 0.53) and is_equal_approx(fk.hp, fk.max_hp * 0.5) and e17.dk.is_empty(), "Yêu chết còn Độc Kinh: đồng đội trong 1,5 hồi 3% (một lần)")
	var b18 = arena([["the", "the.su_tu_hong", 3.0, 1.0]])
	var kt = b18.units[0]
	kt.ult = "kim_than"
	b18.hit(dummy(b18, 6.0), kt, kt.max_hp * 2.0)
	check(is_equal_approx(kt.hp, 1.0) and kt.kt_used, "Kim Thân vẫn giữ 1 máu (ult là id)")
	print("== GĐ3: bot chọn thần thông mới đi trọn ván")
	var was := Game.BOON_ON
	Game.BOON_ON = true
	for k in [1, 2]:
		Bot.ULT_PICK = k
		var bg = Bot.play(40 + k, {})
		var picked: Array = bg.units.filter(func(x): return String(x.get("ult", "")) != "").map(func(x): return String(x.ult))
		check(bg.phase == "end" and bg.pending_choice_ids().is_empty() and picked.all(func(id): return VK.SECT_ULTS[VK.ULTS[id].sect][k] == id), "Bot chọn thần thông thứ %d chơi hết ván (%s, đợt %d)" % [k + 1, ", ".join(picked), bg.wave])
	Bot.ULT_PICK = 0
	Game.BOON_ON = was


## Id bị động đầu tiên có hiệu ứng kiểu t (Lv5).
func _pid(t: String) -> String:
	for id in VK.PASSIVES:
		if VK.PASSIVES[id].fx5.any(func(e): return e.type == t):
			return id
	return ""


func test_gd4() -> void:
	print("== GĐ4: bậc bị động theo cảnh giới (thay Đại Thành / bình cảnh cấp)")
	var es := _pid("extra_strike")
	var r5: float = float(Passives.fx_at(es, 5)[0].rate)
	var u := {"sect": String(VK.PASSIVES[es].get("sect", "the")), "realm": 2, "q": 0, "skills": {es: 1}}
	var eff: Array = Passives.effects(u).filter(func(e): return e.src == es)
	check(is_equal_approx(float(eff[0].rate), r5), "Kết Đan: hiệu ứng Lv5, không nhân Đại Thành")
	u.realm = 1
	check(is_equal_approx(float(Passives.effects(u).filter(func(e): return e.src == es)[0].rate), float(Passives.fx_at(es, 4)[0].rate)), "Trúc Cơ: hiệu ứng Lv4")
	check(not Passives.fx_at(_pid("tk_execute"), 5)[0].has("dai_thanh"), "fx_at bỏ trường dai_thanh cũ")
	var st := ""
	for id in VK.PASSIVES:
		if int(VK.PASSIVES[id].stats.get("aspd_pct", 0)) > 0 and VK.PASSIVES[id].has("sect"):
			st = id
			break
	var w := {"sect": String(VK.PASSIVES[st].get("sect", "")), "realm": 0, "q": 0, "skills": {st: 5}}
	check(Passives.eff_lv(w, st) == 3 and Passives.eff_lv(w, "khong_co") == 0, "Luyện Khí: bậc 3 dù giá trị cũ là 5; không sở hữu = 0")
	var a0 := Game.skill_bonus(w, "aspd_pct")
	w.realm = 2
	check(a0 > 0 and Game.skill_bonus(w, "aspd_pct") * 3 == a0 * 5, "Chỉ số bị động × bậc theo cảnh giới")

	print("== GĐ4: thay buff khi đủ ô")
	var g = Game.new(41)
	var k = g.make_unit("kiem")
	g.units.append(k)
	k.tk = "kiem.dai_canh"
	k.tk_buffs = [{"id": "cd", "realm": 1}, {"id": "pow", "realm": 1}]
	k.boons = [{"realm": 2, "kind": "tk"}]
	var free := ""
	for b in VK.TK_BUFFS:
		if b != "lv" and not ["cd", "pow"].has(b) and Actives.buff_ok("kiem.dai_canh", b, 0):
			free = b
			break
	var card := "tkb:" + free
	k.choice = [card, "tkb:lv", "tks:kiem.luu_tinh"]
	check(Game.needs_replace(k, card) and not Game.needs_replace(k, "tkb:lv"), "Đủ 2 buff: Tăng lực mới cần thay, Thăng Cấp thì không")
	check(Actives.card_text(card, k)[1].contains("thay"), "Chữ thẻ báo phải thay buff cũ")
	check(not g.pick_boon(k.id, card) and k.choice.size() == 3, "Không nêu buff bị thay: từ chối, không tiêu lượt")
	var ver := Game.choice_ver(k)
	check(not g.pick_boon(k.id, card, "pow", ver + 1) and k.choice.size() == 3, "Sai phiên bản bảng: từ chối")
	check(g.pick_boon(k.id, card, "pow", ver), "Thay Uy Lực bằng buff mới")
	var ids: Array = Actives.unit_buffs(k)
	check(ids == ["cd", free] and int(k.tk_buffs[1].realm) == 2, "Buff mới vào chỗ buff cũ, mốc nhận = cảnh giới lượt")
	check(not g.pick_boon(k.id, card, "cd", ver), "Nhấn kép sau khi đã chọn: từ chối")
	var hits := 0
	var r := RandomNumberGenerator.new()
	for i in 30:
		r.seed = i
		if Actives.offer_tk(k, r).any(func(c): return String(c).begins_with("tkb:") and c != "tkb:lv"):
			hits += 1
	check(hits > 0, "Đủ ô buff vẫn có thể rút Tăng lực (thay buff)")

	print("== GĐ4: Tái Ngộ ở bảng thần thông cố định")
	var g2 = Game.new(42, {"offer_reroll": true})
	var t = g2.make_unit("the")
	g2.units.append(t)
	t.realm = 2
	t.boons = [{"realm": 2, "kind": "pas"}]
	t.choice = Passives.offer_ult(t)
	check(not g2.can_reroll_offer(t.id) and not g2.offer_reroll_used, "Bảng thần thông: không Tái Ngộ, không tiêu lượt")

	print("== GĐ4: bot 4 chiến lược")
	var keep_p: String = Bot.BOON_PICK
	var keep_b := Game.BOON_ON
	Game.BOON_ON = true
	for mode in ["first", "hoa", "random", "synergy"]:
		Bot.BOON_PICK = mode
		var ga = Bot.play(7, {})
		var gb = Bot.play(7, {})
		check(ga.phase == "end" and ga.wave == gb.wave and ga.stones == gb.stones and ga.units.size() == gb.units.size(), "Bot %s chơi hết ván, cùng seed cùng kết quả" % mode)
	Bot.BOON_PICK = keep_p
	Game.BOON_ON = keep_b

func test_buff_preview() -> void:
	print("== So sánh thẻ tăng lực")
	var u := {"tk":"thu.linh_khe", "realm":0, "tk_buffs":[]} # Luyện Khí = bậc 3
	var pair := Actives.buff_preview(u, "pow")
	check("60%" in pair[0].detail and "78%" in pair[1].detail, "Uy Lực nhân chỉ số đúng bậc")
	pair = Actives.buff_preview(u, "area")
	check("3,75 ô" in pair[1].detail and "6 giây" in pair[1].detail, "Quảng Vực tăng tầm, giữ thời hạn khế")
	pair = Actives.buff_preview(u, "cd")
	check(pair[0].cd == "9 giây" and pair[1].cd == "7,2 giây" and pair[0].first == "3 giây" and pair[1].first == "2 giây", "Tốc Thành giảm cả hai mốc thời gian")
	u.tk_buffs = [{"id":"cd"}, {"id":"pow"}]
	var snapshot := u.duplicate(true)
	pair = Actives.buff_preview(u, "lv")
	check(pair[1].cd == "6,8 giây" and "89%" in pair[1].detail, "Thăng Cấp (+1 bậc) giữ các tăng lực cũ")
	pair = Actives.buff_preview(u, "area", "pow")
	check("78%" in pair[0].detail and "60%" in pair[1].detail and pair[1].cd == "7,2 giây", "Bỏ đúng tăng lực bị thay")
	check(u == snapshot, "Xem trước không đổi đệ tử")
	u = {"tk":"the.khang_long", "realm":0}
	pair = Actives.buff_preview(u, "crit")
	check("20%" in pair[1].detail and "5,25 lần công" in pair[1].detail, "Bạo Phát tính đòn bạo kích")
	pair = Actives.buff_preview(u, "first_power")
	check("5,6 lần công" in pair[1].detail, "Tiên Cơ tính lần đầu")

func test_unit_preview() -> void:
	print("== Tuyệt kỹ trong panel Nhân vật")
	var u := {"tk":"dan.dai_hoan", "tk_lv":2, "tk_hoa":true, "tk_buffs":[{"id":"cd"}, {"id":"pow"}]}
	var now := Actives.unit_preview(u, 2)
	var later := Actives.unit_preview(u, 3)
	check(now.cd == "7,6 giây" and later.cd == "7,2 giây" and "sau 2 giây" in later.detail, "Tốc Thành ở cả hai cấp")
	check("+47%" in now.detail and "+55%" in later.detail and "+45%" in later.detail, "Uy Lực ở cả hai cấp")
	u.tk_buffs = [{"id":"area"}, {"id":"pow"}]
	later = Actives.unit_preview(u, 3)
	check("4 đồng đội" in later.detail and "3,75 ô" in later.detail and "6,25 giây" in later.detail and "+55%" in later.detail, "Kết hợp Quảng Vực và Uy Lực")
	u.tk = "dan.nhuyen_can"
	check("60%" in Actives.unit_preview(u, 5).detail, "Giữ trần suy yếu khi tăng cấp")
	u.tk = "the.khang_long"
	u.tk_buffs = [{"id":"first_power"}, {"id":"crit"}]
	u["acc"] = {"tk_crit":0.8}
	var snapshot := u.duplicate(true)
	now = Actives.unit_preview(u, 2)
	later = Actives.unit_preview(u, 3)
	check("3 lần công" in now.detail and "4,8 lần công" in now.detail and "4,5 lần công" in now.detail, "Tách đòn thường, lần đầu và bạo kích")
	check("3,5 lần công" in later.detail and "5,6 lần công" in later.detail and "5,25 lần công" in later.detail, "Tính lại từng trường hợp ở cấp kế tiếp")
	check(snapshot == u, "Xem trước không thay đổi bộ tích luỹ bạo kích hay đệ tử")
	for id in VK.ACTIVES:
		var plain := Actives.unit_preview({"tk":id}, 1)
		check(plain.detail == Actives.effect_text(id, 1), "Giữ nguyên mô tả gốc khi chưa có tăng lực %s" % id)

func test_transform_preview() -> void:
	var hero := {"tk":"kiem.dai_canh", "realm":0, "tk_buffs":[{"id":"area","realm":1},{"id":"pow","realm":1}]}
	var snapshot := hero.duplicate(true)
	var hoa := Actives.transform_preview(hero, "tkh", 2)
	check(hoa.title == "Kiếm Trận Di Hình" and "2,5 ô" in hoa.detail and "0,91 lần công" in hoa.detail, "Hoá tính bán kính và sát thương đã tăng")
	check("Giữ lại · Quảng Vực, Uy Lực" in hoa.notes, "Hoá giữ cả hai tăng lực")
	var swap := Actives.transform_preview(hero, "tks:kiem.luu_tinh", 2)
	check("Giữ lại · Uy Lực" in swap.notes and "Thay · Quảng Vực → Tốc Thành" in swap.notes, "Nêu rõ tăng lực thay thế")
	check(swap.lv == 3 and swap.cd == "4,32 giây" and "5,46 lần công" in swap.detail, "Đổi chiêu tính cả tăng lực giữ lại và thay thế (không cộng bậc)")
	check(hero == snapshot, "Xem thẻ không đổi dữ liệu gốc")
	hero.realm = 2
	hero.tk_hoa = true
	hero.tk_buffs.pop_back()
	var maxed := Actives.transform_preview(hero, "tks:kiem.luu_tinh+pow", 2)
	check(maxed.title == "Lưu Tinh Vũ" and maxed.lv == 5 and "Nhận thêm · Uy Lực" in maxed.notes and "3,86 lần công" in maxed.detail, "Đổi chiêu ở Kết Đan giữ Hoá và tính quà tặng")
