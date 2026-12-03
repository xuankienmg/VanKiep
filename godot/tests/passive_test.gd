extends SceneTree
## Chạy: godot --headless --path godot -s res://tests/passive_test.gd
## Kiểm thử bộ bị động 5 cấp (đặc tả docs/superpowers/specs/2026-12-02-passive-skills-design.md).

const VK = preload("res://scripts/data.gd")
const Passives = preload("res://scripts/passives.gd")
const Game = preload("res://scripts/game.gd")

var fails := 0


func check(cond: bool, name: String) -> void:
	if cond:
		print("  PASS ", name)
	else:
		fails += 1
		print("  FAIL ", name)


func _init() -> void:
	test_data()
	test_passives()
	test_game_stats()
	test_truc_co()
	test_set_pts()
	print("== Kết quả: %d FAIL" % fails)
	quit(1 if fails > 0 else 0)


func test_data() -> void:
	print("== Dữ liệu bị động")
	check(VK.PASSIVES.size() == 29, "Có 29 skill")
	var tiers := {"luyen_khi": 0, "truc_co_mon": 0, "truc_co_hanh": 0}
	for id in VK.PASSIVES:
		tiers[VK.PASSIVES[id].tier] += 1
	check(tiers.luyen_khi == 12 and tiers.truc_co_mon == 12 and tiers.truc_co_hanh == 5, "12 Luyện Khí + 12 Trúc Cơ theo môn + 5 ngũ hành")
	for sect in VK.SECT_KEYS:
		check(VK.pool(sect, "luyen_khi").size() == 3, "%s: 3 skill Luyện Khí" % sect)
		check(VK.pool(sect, "truc_co_mon").size() == 3, "%s: 3 skill Trúc Cơ theo môn" % sect)
	for el in VK.ELS:
		check(VK.PASSIVES.has(VK.HANH_ID[el]) and VK.PASSIVES[VK.HANH_ID[el]].element == el, "Có skill ngũ hành %s" % el)
	var ids_ok := true
	for id in ["the.a", "the.b", "kiem.a", "kiem.b", "loi.a", "loi.b", "dan.a", "dan.b"]:
		if not VK.PASSIVES.has(id):
			ids_ok = false
	check(ids_ok, "Giữ nguyên 8 id cũ")
	check(VK.pool("the", "luyen_khi")[0] == "the.a" and VK.pool("the", "luyen_khi")[1] == "the.b", "a, b đứng đầu kho của môn")
	check(VK.PASSIVES["dan.b"].tier == "truc_co_mon", "Hộ Tâm Đan chuyển sang Trúc Cơ")
	var fx_ok := true
	var stat_ok := true
	for id in VK.PASSIVES:
		var p: Dictionary = VK.PASSIVES[id]
		for k in p.stats:
			if not ["atk", "hp", "heal", "aspd_pct"].has(k):
				stat_ok = false
		check(p.fx3.size() > 0 and p.fx5.size() > 0, "%s có hiệu ứng Lv3 và Lv5" % id)
		for key in ["fx3", "fx5"]:
			for e in p[key]:
				if not VK.FX_TYPES.has(e.type):
					fx_ok = false
	check(stat_ok, "Chỉ số chỉ gồm atk/hp/heal/aspd_pct (không có thủ)")
	check(fx_ok, "Mọi kiểu hiệu ứng nằm trong FX_TYPES")
	for type in VK.FX_VFX:
		check(VK.FX_TYPES.has(type), "FX_VFX chỉ chứa kiểu hợp lệ: %s" % type)


func test_passives() -> void:
	print("== Passives: hiệu ứng đang hiệu lực")
	var lv1 := {"sect": "kiem", "skills": {"kiem.doc_co": 2}}
	check(Passives.effects(lv1).is_empty(), "Lv2: chưa có hiệu ứng")
	var lv3 := {"sect": "kiem", "skills": {"kiem.doc_co": 3}}
	var e3: Array = Passives.effects(lv3)
	check(e3.size() == 1 and e3[0].type == "extra_strike" and is_equal_approx(e3[0].rate, 0.20) and e3[0].src == "kiem.doc_co", "Lv3: hiệu ứng Lv3, gắn id nguồn")
	var lv4 := {"sect": "kiem", "skills": {"kiem.doc_co": 4}}
	check(Passives.effects(lv4)[0].rate == 0.20, "Lv4 vẫn dùng tham số Lv3")
	var lv5 := {"sect": "kiem", "skills": {"kiem.doc_co": 5}}
	check(is_equal_approx(Passives.effects(lv5)[0].rate, 0.35) and is_equal_approx(Passives.effects(lv5)[0].dmg_pct, 1.0), "Lv5 THAY Lv3 (không cộng chồng)")
	check(Passives.effects({"sect": "kiem", "skills": {"kiem.doc_co": 9}})[0].rate == 0.35, "Cấp quá 5 vẫn tính như Lv5")
	var cross := {"sect": "the", "skills": {"kiem.doc_co": 5}}
	check(Passives.effects(cross).is_empty(), "Skill theo môn: khác môn không có hiệu ứng")
	var hanh := {"sect": "dan", "skills": {"hanh.kim": 3}}
	check(Passives.effects(hanh).size() == 1 and Passives.effects(hanh)[0].type == "wave_buff", "Skill ngũ hành: mọi môn đều có hiệu ứng")
	check(Passives.effect_active(cross, "kiem.doc_co") == false and Passives.effect_active(hanh, "hanh.kim"), "effect_active theo môn / ngũ hành")

	print("== Passives: bảng chọn Trúc Cơ")
	var rng := RandomNumberGenerator.new()
	rng.seed = 123
	var u := {"sect": "kiem", "el": "Hỏa", "skills": {"kiem.a": 1}}
	var offer: Array = Passives.offer(u, rng)
	check(offer.size() == 3 and offer[2] == "hanh.hoa", "Bảng chọn: 2 skill theo môn + 1 skill theo linh căn (đứng cuối)")
	check(VK.PASSIVES[offer[0]].tier == "truc_co_mon" and VK.PASSIVES[offer[1]].tier == "truc_co_mon" and offer[0] != offer[1], "2 skill đầu là Trúc Cơ theo môn, khác nhau")
	check(VK.PASSIVES[offer[0]].sect == "kiem" and VK.PASSIVES[offer[1]].sect == "kiem", "Skill theo môn đúng môn của đệ tử")
	var u2 := {"sect": "kiem", "el": "Hỏa", "skills": {"kiem.thanh_lien": 1, "hanh.hoa": 1}}
	var offer2: Array = Passives.offer(u2, rng)
	check(offer2.size() == 2 and not offer2.has("kiem.thanh_lien") and not offer2.has("hanh.hoa"), "Không đưa skill đã sở hữu")
	var u3 := {"sect": "kiem", "el": "Hỏa", "skills": {"kiem.thanh_lien": 1, "kiem.lang_ba": 1, "kiem.tru_tien": 1, "hanh.hoa": 1}}
	check(Passives.offer(u3, rng).is_empty(), "Sở hữu hết thì không còn lựa chọn")
	var r1 := RandomNumberGenerator.new()
	var r2 := RandomNumberGenerator.new()
	r1.seed = 77
	r2.seed = 77
	check(Passives.offer(u, r1) == Passives.offer(u, r2), "Cùng seed → cùng bảng chọn (tất định)")

	print("== Passives: mô tả")
	check(Passives.stat_text("the.a", 2) == "+48 máu", "stat_text một chỉ số")
	check(Passives.stat_text("loi.a", 1) == "+1 công +8 máu", "stat_text nhiều chỉ số")
	check(Passives.stat_text("kiem.doc_co", 2) == "+2 công +10% tốc đánh", "stat_text có tốc đánh")
	check(Passives.stat_text("dan.a", 3) == "+36 máu +12 hồi máu", "stat_text có hồi máu")
	var all_text := true
	for id in VK.PASSIVES:
		for key in ["fx3", "fx5"]:
			for e in VK.PASSIVES[id][key]:
				if Passives.fx_text(e) == "":
					all_text = false
	check(all_text, "Mọi hiệu ứng đều có mô tả")
	check(Passives.fx_text({"type": "extra_strike", "rate": 0.2, "dmg_pct": 0.6}) == "khoảng mỗi 5 lần đánh thêm 1 đòn (60% sát thương)", "Mô tả theo nhịp, không theo phần trăm xác suất")
	check(Passives.fx_text({"type": "extra_strike", "rate": 0.35, "dmg_pct": 1.0}) == "khoảng mỗi 3 lần đánh thêm 1 đòn (100% sát thương)", "Nhịp làm tròn: 0,35 → mỗi 3 lần")
	var tip: String = Passives.tooltip("kiem.doc_co", 3)
	check(tip.contains("Lv3 (đã mở)") and tip.contains("Lv5 (chưa mở)"), "Tooltip ghi trạng thái từng mốc")


func test_game_stats() -> void:
	print("== Game: chỉ số 4 loại")
	var g = Game.new(5)
	var u = g.make_unit("kiem")
	u.skills = {"kiem.doc_co": 2}
	u.pts = 1
	check(is_equal_approx(g.u_dmg(u), (VK.SECT.kiem.dmg + 2.0) * g.pts_mult(u)), "Công: +1 mỗi cấp Độc Cô")
	check(is_equal_approx(g.u_aspd(u), VK.SECT.kiem.aspd * 1.10), "Tốc đánh: +5% mỗi cấp, 2 cấp = ×1,10")
	u.skills = {"kiem.lang_ba": 5, "kiem.doc_co": 5, "loi.dan_loi": 5, "loi.tu_tieu": 5}
	check(is_equal_approx(g.u_aspd(u), VK.SECT.kiem.aspd * 2.0), "Tốc đánh: tổng %% bị chặn ở +100%% (FX_CAPS)")
	var d = g.make_unit("dan")
	d.skills = {"dan.a": 2, "dan.dieu_thu": 1}
	check(is_equal_approx(g.u_heal(d), (VK.DAN_HEAL_BASE + 8.0 + 4.0) * g.pts_mult(d)), "Hồi máu = nền + Σ chỉ số heal của mọi bị động")
	check(is_equal_approx(g.u_max_hp(d), (VK.SECT.dan.hp + 24.0 + 10.0) * g.pts_mult(d)), "Máu cộng từ bị động của cả hai skill")
	var cap := {"sect": "the", "skills": {"the.a": 9}}
	check(Game.skill_bonus(cap, "hp") == 24 * 5, "Cấp quá 5 chỉ tính 5 cấp")
	check(Game.skill_name("kiem.doc_co") == "Độc Cô Cửu Kiếm", "skill_name đọc từ PASSIVES")

	print("== Game: chiêu mộ rút trong 3 skill Luyện Khí")
	for sect in VK.SECT_KEYS:
		var seen := {}
		var shape_ok := true
		for i in 80:
			var nu = g.make_unit(sect)
			if nu.skills.size() != 1 or not VK.pool(sect, "luyen_khi").has(nu.skills.keys()[0]) or nu.skills.values()[0] != 1 or not nu.choice.is_empty():
				shape_ok = false
			seen[nu.skills.keys()[0]] = true
		check(shape_ok, "%s mới: 1 skill Luyện Khí Lv1, chưa có lựa chọn" % sect)
		check(seen.size() == 3, "%s: cả 3 skill Luyện Khí đều có thể được rút" % sect)
	var ga = Game.new(9)
	var gb = Game.new(9)
	var seq_a := []
	var seq_b := []
	for i in 10:
		seq_a.append(ga.rng.randi())
		seq_b.append(gb.rng.randi())
	check(seq_a == seq_b, "rng của bàn vẫn tất định theo seed")

	print("== Game: hợp thành, cấp tối đa 5")
	var gm = Game.new(11)
	var t = gm.make_unit("the")
	var dn = gm.make_unit("the")
	t.skills = {"the.a": 5}
	dn.skills = {"the.a": 1}
	gm.units.append_array([t, dn])
	var pv: Dictionary = gm.merge_preview(t.id, dn.id)
	check(pv.capped == ["the.a"], "Xem trước: báo skill đã đạt cấp tối đa")
	gm.merge(t.id, dn.id)
	check(t.skills == {"the.a": 5} and t.pts == 2, "Hợp thành vượt Lv5: giữ Lv5, vẫn cộng tu vi")
	var t2 = gm.make_unit("the")
	var d2 = gm.make_unit("the")
	t2.skills = {"the.a": 2}
	d2.skills = {"the.a": 1}
	gm.units.append_array([t2, d2])
	var pv2: Dictionary = gm.merge_preview(t2.id, d2.id)
	check(pv2.unlocks == [["the.a", 3]], "Xem trước: Lv2→3 báo mở hiệu ứng Lv3")
	check(Game.merge_preview_lines(pv2).has("Bất Hoại Thể: mở hiệu ứng Lv3"), "Dòng xem trước 'mở hiệu ứng Lv3'")
	var t3 = gm.make_unit("kiem")
	var d3 = gm.make_unit("the")
	t3.skills = {"kiem.a": 1}
	d3.skills = {"the.a": 2, "hanh.kim": 2}
	gm.units.append_array([t3, d3])
	gm.merge(t3.id, d3.id)
	check(t3.skills == {"kiem.a": 1, "the.a": 1}, "Khác môn: học 1 skill của người bị hợp ở cấp 1; hoà cấp (the.a Lv2, hanh.kim Lv2) thì lấy the.a đứng trước trong kho")
	var t4 = gm.make_unit("kiem")
	var d4 = gm.make_unit("the")
	t4.skills = {"kiem.a": 1}
	d4.skills = {"the.a": 2, "hanh.kim": 3}
	gm.units.append_array([t4, d4])
	gm.merge(t4.id, d4.id)
	check(t4.skills.has("hanh.kim") and t4.skills["hanh.kim"] == 1 and not t4.skills.has("the.a"), "Khác môn: chọn skill cấp cao nhất ở MỌI tầng (kể cả ngũ hành)")
	var t5 = gm.make_unit("kiem")
	var d5 = gm.make_unit("the")
	t5.skills = {"kiem.a": 1}
	d5.skills = {"the.b": 2, "the.a": 2}
	gm.units.append_array([t5, d5])
	gm.merge(t5.id, d5.id)
	check(t5.skills.has("the.a") and not t5.skills.has("the.b"), "Khác môn: hoà cấp thì lấy skill đứng trước trong kho (a trước b)")


func test_truc_co() -> void:
	print("== Trúc Cơ: bảng chọn")
	var g = Game.new(21)
	var a = g.make_unit("kiem")
	a.skills = {"kiem.a": 1}
	a.pts = 5
	var b = g.make_unit("kiem")
	b.skills = {}
	g.units.append_array([a, b])
	check(a.choice.is_empty(), "Trước khi đột phá: chưa có lựa chọn")
	g.merge(a.id, b.id)
	check(a.realm == 1 and a.choice.size() == 3, "Đột phá Trúc Cơ: 3 lựa chọn (2 theo môn + 1 theo hành)")
	check(a.choice[2] == VK.HANH_ID[a.el], "Lựa chọn thứ 3 là skill ngũ hành đúng linh căn")
	check(g.pending_choice_ids() == [a.id], "pending_choice_ids liệt kê đệ tử còn lựa chọn")
	check(not g.choose_passive(a.id, "the.a"), "Không chọn được skill ngoài bảng")
	check(not g.choose_passive(b.id, a.choice[0]), "Không chọn được cho người không có bảng chọn")
	var pick: String = a.choice[1]
	check(g.choose_passive(a.id, pick), "Chọn một skill trong bảng")
	check(a.skills.get(pick, 0) == 1 and a.choice.is_empty() and g.pending_choice_ids().is_empty(), "Skill được chọn nhận Lv1, bảng chọn đóng")
	check(not g.choose_passive(a.id, pick), "Không chọn lại lần hai")

	print("== Trúc Cơ: tự chọn cho bot")
	var g2 = Game.new(22)
	var c = g2.make_unit("loi")
	c.pts = 5
	var e = g2.make_unit("loi")
	g2.units.append_array([c, e])
	g2.merge(c.id, e.id)
	var first: String = c.choice[0]
	g2.auto_choose_all()
	check(c.skills.has(first) and c.choice.is_empty(), "auto_choose_all chọn skill theo môn đầu tiên trong bảng")

	print("== Trúc Cơ: nhảy thẳng lên Kết Đan vẫn có bảng chọn")
	var g3 = Game.new(23)
	var f = g3.make_unit("the")
	var big = g3.make_unit("the")
	big.pts = 10
	g3.units.append_array([f, big])
	g3.merge(f.id, big.id)
	check(f.realm == 2 and f.choice.size() > 0, "Từ Luyện Khí lên thẳng Kết Đan: vẫn được chọn bị động")

	print("== Trúc Cơ: skill_rng không làm lệch luồng của bàn")
	var s1 = Game.new(30)
	var s2 = Game.new(30)
	for gg in [s1, s2]:
		gg.units.append(gg.make_unit("kiem"))
		gg.units.append(gg.make_unit("kiem"))
		gg.units[0].pts = 5
	s1.merge(s1.units[0].id, s1.units[1].id) # s1 đột phá Trúc Cơ (dùng skill_rng), s2 thì không
	check(s1.units[0].realm == 1 and s2.units[0].realm == 0, "s1 Trúc Cơ, s2 vẫn Luyện Khí")
	check(s1.rng.randi() == s2.rng.randi(), "Sau khi đột phá, rng của bàn vẫn cùng dãy với ván không đột phá")
	var s3 = Game.new(31)
	var s4 = Game.new(31)
	var x1 = s3.make_unit("the")
	var x2 = s4.make_unit("the")
	x1.pts = 5
	x2.pts = 5
	var y1 = s3.make_unit("the")
	var y2 = s4.make_unit("the")
	s3.units.append_array([x1, y1])
	s4.units.append_array([x2, y2])
	s3.merge(x1.id, y1.id)
	s4.merge(x2.id, y2.id)
	check(x1.choice == x2.choice, "Cùng seed, cùng thao tác → cùng bảng chọn Trúc Cơ")


func test_set_pts() -> void:
	print("== Trúc Cơ qua set_pts (jackpot/đan dược)")
	var g = Game.new(40)
	var u = g.make_unit("dan")
	g.units.append(u)
	var before: int = u.skills.size()
	g.set_pts(u, Game.TRUC_CO_PTS)
	check(u.realm == 1 and u.choice.size() == 3, "set_pts lên Trúc Cơ: có bảng chọn 3 phần tử")
	check(u.skills.size() == before, "set_pts lên Trúc Cơ: không tự cấp thêm skill")
	var snap: Array = u.choice.duplicate()
	g.set_pts(u, Game.TRUC_CO_PTS + 1)
	check(u.choice == snap, "Đã ở Trúc Cơ: không tạo lại bảng chọn")
	g.choose_passive(u.id, snap[0])
	g.set_pts(u, Game.TRUC_CO_PTS + 2)
	check(u.choice.is_empty(), "Đã chọn xong, tăng tu vi trong Trúc Cơ: không mở bảng mới")
	var g2 = Game.new(41)
	var w = g2.make_unit("loi")
	g2.set_pts(w, Game.KET_DAN_PTS)
	check(w.realm == 2 and w.choice.size() > 0, "set_pts nhảy thẳng Kết Đan: vẫn có bảng chọn")
	var g3 = Game.new(40)
	var u3 = g3.make_unit("dan")
	g3.set_pts(u3, Game.TRUC_CO_PTS)
	check(u3.choice == snap, "Cùng seed → cùng bảng chọn qua set_pts")
	var g4 = Game.new(42)
	var r = g4.recruit("kiem", Game.TRUC_CO_PTS)
	check(r.choice.size() == 3 and r.realm == 1, "recruit pts>1 (jackpot) lên Trúc Cơ: có bảng chọn")
