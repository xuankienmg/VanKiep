extends SceneTree
## Chạy: godot --headless --path godot -s res://tests/passive_test.gd
## Kiểm thử bộ bị động 5 cấp (đặc tả docs/superpowers/specs/2026-12-02-passive-skills-design.md).

const VK = preload("res://scripts/data.gd")
const Passives = preload("res://scripts/passives.gd")
const Game = preload("res://scripts/game.gd")
const Battle = preload("res://scripts/battle.gd")
const PassiveFx = preload("res://scripts/passive_fx.gd")

var fails := 0
## Mặc định chỉ in FAIL + tổng kết (đỡ ồn log); đặt VK_VERBOSE=1 để in cả PASS.
var VERBOSE := OS.get_environment("VK_VERBOSE") != ""


func check(cond: bool, name: String) -> void:
	if cond:
		if VERBOSE: print("  PASS ", name)
	else:
		fails += 1
		print("  FAIL ", name)


## Dựng một trận thử: mỗi phần tử specs = [môn, {kĩ năng}, pos, row]. Một yêu đứng im (không đánh, rất nhiều máu) ở (3,5; 1,0).
## Trả về [battle, yêu].
func arena(specs: Array) -> Array:
	var g = Game.new(1)
	for s in specs:
		var u = g.make_unit(s[0])
		u.skills = s[1]
		# kĩ năng không còn cấp riêng: số cấp ghi trong spec (3..5) đổi thành cảnh giới cho bậc tương ứng (Lv4 = Trúc Cơ, Lv5 = Kết Đan)
		var top := 0
		for k in s[1]:
			top = maxi(top, int(s[1][k]))
		u.realm = clampi(top - VK.SKILL_BASE_LV, 0, 2)

		u.pos = float(s[2])
		u.row = float(s[3])
		g.units.append(u)
	var b = g.begin_battle()
	b.q.clear()
	return [b, add_dummy(b, 3.5, 1.0)]


## Gắn tay hiệu ứng effs cho đệ tử u trong trận (kiểu cũ không còn bị động nào dùng sau khi làm lại công pháp,
## spec 2026-12-16 v2 §4.2 — vẫn giữ mã và kiểm thử).
func inject(u, effs: Array) -> void:
	for e in effs:
		e["src"] = "test." + String(e.type)
	PassiveFx.setup(u, effs)


## Thêm một yêu đứng im, không đánh, máu khổng lồ.
func add_dummy(b, pos: float, row: float):
	var e = b.spawn({"type": "quy", "row": row}, pos)
	e.hp = 1e9
	e.max_hp = 1e9
	e.dmg = 0.0
	e.sp = 0.0
	return e


## Chạy từng bước tới khi đệ tử u đã đánh đủ n đòn (tối đa 600 bước).
func run_attacks(b, u, n: int) -> void:
	var guard := 0
	while u.atks < n and guard < 600:
		b.step()
		guard += 1


func vfx_count(b, kind: String) -> int:
	return b.vfx.filter(func(v): return v.kind == kind).size()


func _init() -> void:
	Game.ROUTES_ON = false # ngã rẽ có bài riêng ở route_test.gd
	Game.KIEP_ON = false # độ kiếp có bài riêng ở kiep_test.gd
	Game.STAT_ROLL = false # số đo theo chỉ số gốc của môn; chỉ số bẩm sinh có bài riêng (sim_test test_chi_so_bam_sinh)
	TranslationServer.set_locale("vi") # so chữ tiếng Việt, không theo ngôn ngữ của máy
	Game.BOON_ON = false # bảng chọn Trúc Cơ kiểu cũ; thẻ đột phá (Boon) có bài riêng trong active_test.gd
	Battle.TK_ON = false # tuyệt kĩ có bài riêng (active_test.gd); tắt để số đo bị động không lệch
	test_data()
	test_passives()
	test_game_stats()
	test_truc_co()
	test_fx_attack()
	test_fx_defense()
	test_fx_review()
	test_fx_heal()
	test_vfx_assets()
	test_set_pts()
	test_tree_unlock()
	test_innate()
	print("== Kết quả: %d FAIL" % fails)
	quit(1 if fails > 0 else 0)


func test_data() -> void:
	print("== Dữ liệu bị động")
	check(VK.PASSIVES.size() == 55, "Có 55 skill (47 + 8 mở bằng cây)")
	var tiers := {"luyen_khi": 0, "truc_co_mon": 0, "truc_co_chung": 0}
	for id in VK.PASSIVES:
		tiers[VK.PASSIVES[id].tier] += 1
	check(tiers.luyen_khi == 25 and tiers.truc_co_mon == 25 and tiers.truc_co_chung == 5, "25 Luyện Khí + 25 Trúc Cơ theo môn + 5 công pháp chung")
	for sect in VK.SECT_KEYS:
		check(VK.pool(sect, "luyen_khi").size() == 3, "%s: 3 skill Luyện Khí" % sect)
		check(VK.pool(sect, "truc_co_mon").size() == 3, "%s: 3 skill Trúc Cơ theo môn" % sect)
	check(VK.pool("", "truc_co_chung").size() == 5, "5 công pháp chung không thuộc môn nào")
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
			if not ["heal", "aspd_pct"].has(k):
				stat_ok = false
		check(p.fx3.size() > 0 and p.fx5.size() > 0, "%s có hiệu ứng Lv3 và Lv5" % id)
		for key in ["fx3", "fx5"]:
			for e in p[key]:
				if not VK.FX_TYPES.has(e.type):
					fx_ok = false
	check(stat_ok, "Chỉ số chỉ gồm heal/aspd_pct (bị động không cộng công/máu phẳng)")
	check(fx_ok, "Mọi kiểu hiệu ứng nằm trong FX_TYPES")
	for type in VK.FX_VFX:
		check(VK.FX_TYPES.has(type), "FX_VFX chỉ chứa kiểu hợp lệ: %s" % type)


func test_passives() -> void:
	print("== Passives: hiệu ứng đang hiệu lực")
	check(is_equal_approx(Passives.fx_at("kiem.doc_co", 2)[0].rate, 0.20 * 2.0 / 3.0) and is_equal_approx(Passives.fx_at("kiem.doc_co", 2)[0].dmg_pct, 0.60), "fx_at Lv2: xác suất = 2/3 mức Lv3")
	check(is_equal_approx(Passives.fx_at("kiem.doc_co", 1)[0].rate, 0.20 / 3.0), "fx_at Lv1: xác suất = 1/3 mức Lv3")
	# kĩ năng không còn cấp riêng: bậc theo cảnh giới (Luyện Khí = Lv3, Trúc Cơ = Lv4, Kết Đan = Lv5), giá trị trong skills bỏ qua
	check([Passives.realm_lv(0), Passives.realm_lv(1), Passives.realm_lv(2)] == [3, 4, 5], "Bậc bị động theo cảnh giới: 3 / 4 / 5")
	check(Passives.realm_lv(3) == VK.MAX_LV and Passives.realm_lv(3) == Passives.realm_lv(2), "Nguyên Anh dùng bị động bậc 5 như Kết Đan")
	var lv3 := {"sect": "kiem", "realm": 0, "skills": {"kiem.doc_co": 1}}
	var e3: Array = Passives.effects(lv3)
	check(e3.size() == 1 and e3[0].type == "extra_strike" and is_equal_approx(e3[0].rate, 0.20) and e3[0].src == "kiem.doc_co", "Luyện Khí: hiệu ứng Lv3, gắn id nguồn")
	check(is_equal_approx(Passives.effects({"sect": "kiem", "realm": 0, "skills": {"kiem.doc_co": 9}})[0].rate, 0.20), "Giá trị cấp cũ trong skills không ảnh hưởng")
	var lv4 := {"sect": "kiem", "realm": 1, "skills": {"kiem.doc_co": 1}}
	check(is_equal_approx(Passives.effects(lv4)[0].rate, 0.25) and is_equal_approx(Passives.effects(lv4)[0].dmg_pct, 0.70), "Trúc Cơ: giữa Lv3 và Lv5")
	check(Passives.fx_at("kiem.b", 4)[0].n == 1 and Passives.fx_at("kiem.b", 5)[0].n == 2, "Số mục tiêu (nguyên) chỉ đổi ở Lv5")
	check(Passives.fx_at("dan.b", 1)[0].n == 2, "heal_targets: Lv1 đã hồi 2 người như Lv3")
	var lv5 := {"sect": "kiem", "realm": 2, "skills": {"kiem.doc_co": 1}}
	check(is_equal_approx(Passives.effects(lv5)[0].rate, 0.30) and is_equal_approx(Passives.effects(lv5)[0].dmg_pct, 0.8), "Kết Đan: Lv5 THAY Lv3 (không cộng chồng, không còn Đại Thành)")
	var cross := {"sect": "the", "skills": {"kiem.doc_co": 5}}
	check(Passives.effects(cross).size() == 1, "Bị động kế thừa từ môn khác vẫn có hiệu ứng")
	var hanh := {"sect": "dan", "skills": {"hanh.kim": 3}}
	check(Passives.effects(hanh).size() == 1 and Passives.effects(hanh)[0].type == "wave_buff", "Công pháp chung: mọi môn đều có hiệu ứng")
	check(Passives.effect_active(cross, "kiem.doc_co") and Passives.effect_active(hanh, "hanh.kim"), "effect_active: mọi bị động")
	print("== Passives: phẩm Chân truyền / Thiên kiêu mạnh bị động")
	check(Passives.Q_SKILL == [1.0, 1.0, 1.2, 1.4], "Hệ số bị động theo phẩm: Ngoại/Nội ×1, Chân truyền ×1,2, Thiên kiêu ×1,4")
	for q in 4:
		var uq := {"sect": "kiem", "q": q, "realm": 2, "skills": {"kiem.doc_co": 1}}
		var eq: Dictionary = Passives.effects(uq)[0]
		check(is_equal_approx(eq.rate, 0.30 * Passives.Q_SKILL[q]) and is_equal_approx(eq.dmg_pct, 0.8),
			"Phẩm %d: xác suất (trường chính) × hệ số phẩm, trường phụ giữ nguyên" % q)
	var stun := {"sect": "kiem", "q": 3, "realm": 2, "skills": {}}
	for id in VK.PASSIVES:
		stun.skills[id] = 1
	var capped := true
	for e in Passives.effects(stun):
		if e.has("rate") and float(e.rate) > 1.0 + 1e-6:
			capped = false
	check(capped, "Xác suất sau hệ số phẩm không vượt 100%")
	var base_thorns: Array = Passives.effects({"sect": "the", "skills": {"the.thiet_bo": 5}})
	var tk_thorns: Array = Passives.effects({"sect": "the", "q": 3, "skills": {"the.thiet_bo": 5}})
	check(not base_thorns.is_empty() and base_thorns[0].type == "thorns", "the.thiet_bo là phản đòn (thorns)")
	if not base_thorns.is_empty() and base_thorns[0].type == "thorns":
		check(is_equal_approx(float(tk_thorns[0].get("pct", 0.0)), float(base_thorns[0].get("pct", 0.0)) * 1.4)
			and is_equal_approx(float(tk_thorns[0].get("flat", 0.0)), float(base_thorns[0].get("flat", 0.0)) * 1.4),
			"Phản đòn (thorns) Thiên kiêu: pct/flat ×1,4")
	var no_q: Array = Passives.effects({"sect": "kiem", "realm": 2, "skills": {"kiem.doc_co": 1}})
	check(is_equal_approx(no_q[0].rate, 0.30), "Thiếu trường q = Ngoại môn (không đổi)")
	check(not Passives.stat_active(cross, "kiem.doc_co") and Passives.stat_active(hanh, "hanh.kim") and Passives.stat_active(lv5, "kiem.doc_co"), "stat_active: cùng môn / công pháp chung có, kế thừa khác môn không")

	print("== Passives: bảng chọn Trúc Cơ")
	var rng := RandomNumberGenerator.new()
	rng.seed = 123
	var u := {"sect": "kiem", "skills": {"kiem.a": 1}}
	var offer: Array = Passives.offer(u, rng)
	check(offer.size() == 3 and VK.PASSIVES[offer[2]].tier == "truc_co_chung", "Bảng chọn: 2 skill theo môn + 1 công pháp chung (đứng cuối)")
	check(VK.PASSIVES[offer[0]].tier == "truc_co_mon" and VK.PASSIVES[offer[1]].tier == "truc_co_mon" and offer[0] != offer[1], "2 skill đầu là Trúc Cơ theo môn, khác nhau")
	check(VK.PASSIVES[offer[0]].sect == "kiem" and VK.PASSIVES[offer[1]].sect == "kiem", "Skill theo môn đúng môn của đệ tử")
	var u2 := {"sect": "kiem", "skills": {"kiem.thanh_lien": 1, "hanh.hoa": 1}}
	var offer2: Array = Passives.offer(u2, rng)
	check(offer2.size() == 3 and not offer2.has("kiem.thanh_lien") and not offer2.has("hanh.hoa"), "Không đưa skill đã sở hữu")
	var u3 := {"sect": "kiem", "skills": {"kiem.thanh_lien": 1, "kiem.lang_ba": 1, "kiem.tru_tien": 1, "hanh.kim": 1, "hanh.moc": 1, "hanh.thuy": 1, "hanh.hoa": 1}}
	check(Passives.offer(u3, rng) == ["hanh.tho"], "Đã có 4 công pháp chung: ra chiêu còn lại")
	u3.skills["hanh.tho"] = 1
	check(Passives.offer(u3, rng).is_empty(), "Sở hữu hết thì không còn lựa chọn")
	var shared := {}
	for sd in 100:
		rng.seed = sd
		var of: Array = Passives.offer(u, rng)
		if of.filter(func(id): return VK.PASSIVES[id].tier == "truc_co_chung").size() == 1:
			shared[of[-1]] = true
	check(shared.size() == 5, "Qua nhiều seed: cả 5 công pháp chung đều xuất hiện")
	var r1 := RandomNumberGenerator.new()
	var r2 := RandomNumberGenerator.new()
	r1.seed = 77
	r2.seed = 77
	check(Passives.offer(u, r1) == Passives.offer(u, r2), "Cùng seed → cùng bảng chọn (tất định)")

	print("== Passives: mô tả")
	check(Passives.stat_text("the.a", 2) == "", "stat_text bị động chỉ có hiệu ứng: rỗng")
	check(Passives.stat_text("kiem.doc_co", 2) == "+10% tốc đánh", "stat_text có tốc đánh")
	check(Passives.stat_text("dan.a", 3) == "+12 hồi máu", "stat_text có hồi máu")
	check(Passives.stat_note("the.a", 1, false) == "" and Passives.stat_note("dan.a", 1, false) == "kế thừa: không cộng chỉ số", "stat_note: không chỉ số thì không ghi kế thừa")
	check(not Passives.summary("loi.a", 1, true).begins_with(" ·"), "summary không mở đầu bằng dấu ·")
	var all_text := true
	for id in VK.PASSIVES:
		for key in ["fx3", "fx5"]:
			for e in VK.PASSIVES[id][key]:
				if Passives.fx_text(e) == "":
					all_text = false
	check(all_text, "Mọi hiệu ứng đều có mô tả")
	check(Passives.fx_text({"type": "extra_strike", "rate": 0.2, "dmg_pct": 0.6}) == "Khoảng mỗi 5 lần đánh, tung thêm một đòn gây 60% sát thương.", "Mô tả theo nhịp, không theo phần trăm xác suất")
	check(Passives.fx_text({"type": "extra_strike", "rate": 0.35, "dmg_pct": 1.0}) == "Khoảng mỗi 3 lần đánh, tung thêm một đòn gây 100% sát thương.", "Nhịp làm tròn: 0,35 → mỗi 3 lần")
	var tip: String = Passives.tooltip("kiem.doc_co", 1)
	check(tip.contains("▸ Trúc Cơ:") and tip.contains("Luyện Khí:") and tip.contains("Kết Đan:") and not tip.contains("Lv"), "Tooltip liệt kê hiệu ứng theo cảnh giới, đánh dấu cảnh giới hiện tại, không ghi Lv")

	check(Passives.summary("the.a", 2, true) == Passives.fx_text(Passives.fx_at("the.a", 2)[0]), "Tóm tắt Lv2: bị động không chỉ số chỉ ghi hiệu ứng Lv2")
	check(Passives.summary("kiem.doc_co", 3, true).contains(Passives.fx_text(VK.PASSIVES["kiem.doc_co"].fx3[0])), "Tóm tắt Lv3: ghi hiệu ứng Lv3")
	var inh: String = Passives.summary("kiem.doc_co", 5, false)
	check(inh.begins_with("kế thừa: không cộng chỉ số") and inh.contains(Passives.fx_text(VK.PASSIVES["kiem.doc_co"].fx5[0])), "Tóm tắt kế thừa: không chỉ số, ghi hiệu ứng Lv5")


func test_game_stats() -> void:
	print("== Game: chỉ số 4 loại")
	var g = Game.new(5)
	var u = g.make_unit("kiem")
	u.skills = {"kiem.doc_co": 2}
	u.pts = 1
	check(is_equal_approx(g.u_dmg(u), VK.SECT.kiem.dmg * g.pts_mult(u)), "Công: bị động không cộng công phẳng")
	check(is_equal_approx(g.u_aspd(u), VK.SECT.kiem.aspd * 1.15), "Tốc đánh: +5% mỗi bậc, Luyện Khí bậc 3 = ×1,15")
	u.skills = {"kiem.lang_ba": 1, "kiem.doc_co": 1, "loi.dan_loi": 1, "loi.tu_tieu": 1}
	u.realm = 2
	check(is_equal_approx(g.u_aspd(u), VK.SECT.kiem.aspd * 1.75), "Tốc đánh: bị động kế thừa (Lôi) không cộng, môn mình +75%")
	var gc = Game.new(5, {"sect_stats": {"kiem": {"aspd_pct": 50.0}}})
	check(is_equal_approx(gc.u_aspd(u), VK.SECT.kiem.aspd * 2.0), "Tốc đánh: tổng %% bị chặn ở +100%% (FX_CAPS)")
	var d = g.make_unit("dan")
	d.skills = {"dan.a": 2, "dan.hoa_huong": 1}
	check(is_equal_approx(g.u_heal(d), (VK.DAN_HEAL_BASE + 18.0) * VK.DAN_HEAL_MULT * g.pts_mult(d)), "Đan sư hồi 70% tổng chỉ số hồi (chỉ từ bị động, bậc 3: 4×3 + 2×3)")
	var d0 = g.make_unit("dan")
	d0.skills = {"dan.doc_dan": 1}
	check(is_equal_approx(g.u_heal(d0), 0.0), "Đan sư không có bị động hồi máu: hồi = 0 (không có hồi mặc định)")
	check(is_equal_approx(g.u_max_hp(d), VK.SECT.dan.hp * g.pts_mult(d)), "Bị động không cộng máu phẳng")
	var cap := {"sect": "dan", "realm": 2, "skills": {"dan.a": 9}}
	check(Game.skill_bonus(cap, "heal") == 4 * 5, "Kết Đan: chỉ số bị động × bậc 5 (giá trị cũ trong skills bỏ qua)")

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

	print("== Game: hợp thành không tăng cấp bị động")
	var gm = Game.new(11)
	var t = gm.make_unit("the")
	var dn = gm.make_unit("the")
	t.skills = {"the.a": 1}
	dn.skills = {"the.a": 1, "the.b": 1}
	gm.units.append_array([t, dn])
	var pv: Dictionary = gm.merge_preview(t.id, dn.id)
	check(pv.learned == [["the.b", 1]] and not pv.has("leveled"), "Xem trước: chỉ báo bị động học mới, không có lên cấp")
	check(not Game.merge_preview_lines(pv).any(func(l): return String(l).contains("Lv")), "Dòng xem trước không ghi Lv")
	gm.merge(t.id, dn.id)
	check(t.skills == {"the.a": 1, "the.b": 1} and t.pts == 2, "Hợp thành: bị động trùng giữ nguyên, học bị động mới, vẫn cộng tu vi")
	var t3 = gm.make_unit("kiem")
	var d3 = gm.make_unit("the")
	t3.skills = {"kiem.a": 1}
	d3.skills = {"the.a": 2, "hanh.kim": 2}
	gm.units.append_array([t3, d3])
	check(not gm.can_merge(t3.id, d3.id) and gm.merge_block_reason(t3.id, d3.id) == "Chỉ hợp được đệ tử cùng môn", "Khác môn không hợp được (luật 2026-12-11)")
	# nhánh khác môn của merged_skills (giữ cho Song Truyền) — kiểm tra trực tiếp hàm thuần
	t3.skills = Game.merged_skills(t3, d3)
	check(t3.skills == {"kiem.a": 1, "the.a": 1}, "Khác môn: học 1 skill của người bị hợp, lấy skill đứng trước trong kho (the.a trước hanh.kim)")
	var t4 = gm.make_unit("kiem")
	var d4 = gm.make_unit("the")
	t4.skills = {"kiem.a": 1, "the.a": 1}
	d4.skills = {"the.a": 2, "hanh.kim": 3}
	gm.units.append_array([t4, d4])
	t4.skills = Game.merged_skills(t4, d4)
	check(t4.skills.has("hanh.kim") and t4.skills["hanh.kim"] == 1 and t4.skills["the.a"] == 1, "Khác môn: bỏ qua skill đã có, học skill kế (kể cả ngũ hành)")
	var t5 = gm.make_unit("kiem")
	var d5 = gm.make_unit("the")
	t5.skills = {"kiem.a": 1}
	d5.skills = {"the.b": 2, "the.a": 2}
	gm.units.append_array([t5, d5])
	t5.skills = Game.merged_skills(t5, d5)
	check(t5.skills.has("the.a") and not t5.skills.has("the.b"), "Khác môn: lấy skill đứng trước trong kho (a trước b)")


func test_truc_co() -> void:
	print("== Trúc Cơ: bảng chọn")
	var g = Game.new(21)
	var a = g.make_unit("kiem")
	a.skills = {"kiem.a": 1}
	a.pts = 4
	var b = g.make_unit("kiem")
	b.skills = {}
	g.units.append_array([a, b])
	g.merge(a.id, b.id)
	check(a.choice.is_empty() and a.realm == 0, "Viên Mãn, trước khi đột phá: chưa có lựa chọn")
	g.breakthrough(a)
	check(a.realm == 1 and a.choice.size() == 3, "Đột phá Trúc Cơ: 3 lựa chọn (2 theo môn + 1 công pháp chung)")
	check(VK.PASSIVES[a.choice[2]].tier == "truc_co_chung", "Lựa chọn thứ 3 là công pháp chung")
	check(g.pending_choice_ids() == [a.id], "pending_choice_ids liệt kê đệ tử còn lựa chọn")
	check(not g.choose_passive(a.id, "the.a"), "Không chọn được skill ngoài bảng")
	check(not g.choose_passive(b.id, a.choice[0]), "Không chọn được cho người không có bảng chọn")
	var pick: String = a.choice[1]
	check(g.choose_passive(a.id, pick), "Chọn một skill trong bảng")
	check(a.skills.get(pick, 0) == 1 and a.choice.is_empty() and g.pending_choice_ids().is_empty(), "Skill được chọn nhận Lv1, bảng chọn đóng")
	check(not g.choose_passive(a.id, pick), "Không chọn lại lần hai")

	print("== Trúc Cơ: chọn skill đã có (do hợp thành giữa chừng) không hạ cấp")
	var g4 = Game.new(24)
	var h = g4.make_unit("kiem")
	h.skills = {"kiem.a": 1}
	h.pts = 4
	var h2 = g4.make_unit("kiem")
	h2.skills = {}
	var h3 = g4.make_unit("kiem")
	h3.skills = {"kiem.tru_tien": 2}
	h3.pts = 3
	g4.units.append_array([h, h2, h3])
	g4.merge(h.id, h2.id)
	g4.breakthrough(h)
	h.choice = ["kiem.tru_tien"]
	g4.merge(h.id, h3.id)
	check(h.skills.has("kiem.tru_tien"), "Hợp thành xong: đã có kiem.tru_tien")
	var n_before: int = h.skills.size()
	check(g4.choose_passive(h.id, "kiem.tru_tien") and h.skills["kiem.tru_tien"] == 1 and h.skills.size() == n_before, "Chọn skill đã có: giữ nguyên, không thêm")


	print("== Trúc Cơ: tự chọn cho bot")
	var g2 = Game.new(22)
	var c = g2.make_unit("loi")
	c.pts = 4
	var e = g2.make_unit("loi")
	g2.units.append_array([c, e])
	g2.merge(c.id, e.id)
	g2.breakthrough(c)
	var first: String = c.choice[0]
	g2.auto_choose_all()
	check(c.skills.has(first) and c.choice.is_empty(), "auto_choose_all chọn skill theo môn đầu tiên trong bảng")

	print("== Trúc Cơ: đột phá liên tiếp lên Kết Đan vẫn có bảng chọn")
	var g3 = Game.new(23)
	var f = g3.make_unit("the")
	f.pts = 3
	var big = g3.make_unit("the")
	big.pts = 10
	g3.units.append_array([f, big])
	g3.merge(f.id, big.id)
	check(f.realm == 0 and g3.breakthrough(f) and g3.breakthrough(f), "Tu vi 13 ở Luyện Khí: hai lần đột phá liên tiếp")
	check(f.realm == 2 and f.choice.size() > 0, "Từ Luyện Khí lên Kết Đan: vẫn được chọn bị động")

	print("== Trúc Cơ: skill_rng không làm lệch luồng của bàn")
	var s1 = Game.new(30)
	var s2 = Game.new(30)
	for gg in [s1, s2]:
		gg.units.append(gg.make_unit("kiem"))
		gg.units.append(gg.make_unit("kiem"))
		gg.units[0].pts = 4
	s1.merge(s1.units[0].id, s1.units[1].id)
	s1.breakthrough(s1.units[0]) # s1 đột phá Trúc Cơ (dùng skill_rng), s2 thì không
	check(s1.units[0].realm == 1 and s2.units[0].realm == 0, "s1 Trúc Cơ, s2 vẫn Luyện Khí")
	check(s1.rng.randi() == s2.rng.randi(), "Sau khi đột phá, rng của bàn vẫn cùng dãy với ván không đột phá")
	var s3 = Game.new(31)
	var s4 = Game.new(31)
	var x1 = s3.make_unit("the")
	var x2 = s4.make_unit("the")
	x1.pts = 4
	x2.pts = 4
	var y1 = s3.make_unit("the")
	var y2 = s4.make_unit("the")
	s3.units.append_array([x1, y1])
	s4.units.append_array([x2, y2])
	s3.merge(x1.id, y1.id)
	s4.merge(x2.id, y2.id)
	s3.breakthrough(x1)
	s4.breakthrough(x2)
	check(x1.choice == x2.choice, "Cùng seed, cùng thao tác → cùng bảng chọn Trúc Cơ")


func test_set_pts() -> void:
	print("== Trúc Cơ qua set_pts auto_realm (Admin/test)")
	var g = Game.new(40)
	var u = g.make_unit("dan")
	g.units.append(u)
	var before: int = u.skills.size()
	g.set_pts(u, Game.TRUC_CO_PTS, true)
	check(u.realm == 1 and u.choice.size() == 3, "set_pts lên Trúc Cơ: có bảng chọn 3 phần tử")
	check(u.skills.size() == before, "set_pts lên Trúc Cơ: không tự cấp thêm skill")
	var snap: Array = u.choice.duplicate()
	g.set_pts(u, Game.TRUC_CO_PTS + 1, true)
	check(u.choice == snap, "Đã ở Trúc Cơ: không tạo lại bảng chọn")
	g.choose_passive(u.id, snap[0])
	g.set_pts(u, Game.TRUC_CO_PTS + 2, true)
	check(u.choice.is_empty(), "Đã chọn xong, tăng tu vi trong Trúc Cơ: không mở bảng mới")
	var g2 = Game.new(41)
	var w = g2.make_unit("loi")
	g2.set_pts(w, Game.KET_DAN_PTS, true)
	check(w.realm == 2 and w.choice.size() > 0, "set_pts nhảy thẳng Kết Đan: vẫn có bảng chọn")
	var g3 = Game.new(40)
	var u3 = g3.make_unit("dan")
	g3.set_pts(u3, Game.TRUC_CO_PTS, true)
	check(u3.choice == snap, "Cùng seed → cùng bảng chọn qua set_pts")
	var g4 = Game.new(42)
	var r = g4.recruit("kiem", Game.TRUC_CO_PTS)
	check(r.realm == 0 and r.choice.is_empty() and g4.breakthrough(r) and r.choice.size() == 3 and r.realm == 1, "recruit tu vi 5: Viên Mãn, đột phá mới có bảng chọn")


func test_fx_attack() -> void:
	var splash0: float = VK.LOI_SPLASH_PCT
	VK.LOI_SPLASH_PCT = 0.0 # test riêng từng bị động: tắt nổ lan bẩm sinh (test ở test_innate)
	print("== Hiệu ứng: bộ tích lũy tất định")
	var f := {"acc": {}}
	var hits := 0
	for i in 10:
		if PassiveFx.proc(f, "k", 0.2):
			hits += 1
	check(hits == 2, "Tỉ lệ 20%: đúng 2 lần kích hoạt trong 10 cơ hội")
	var f2 := {"acc": {}}
	var seq := []
	for i in 12:
		seq.append(PassiveFx.proc(f2, "k", 0.35))
	check(seq.count(true) == 4 and seq[2] and seq[5] and seq[8] and seq[11], "Tỉ lệ 35%: 4 lần trong 12 cơ hội, vào cơ hội 3, 6, 9, 12")
	check(not PassiveFx.proc({"acc": {}}, "k", 0.0), "Tỉ lệ 0 không bao giờ kích hoạt")

	print("== Hiệu ứng: đánh thêm 2 đòn (Độc Cô Lv3)")
	var a1 := arena([["kiem", {"kiem.doc_co": 3}, 3.0, 1.0]])
	var b1 = a1[0]
	var e1 = a1[1]
	run_attacks(b1, b1.units[0], 10)
	check(vfx_count(b1, "sk_double_slash") == 2, "10 đòn → đúng 2 lần đánh thêm (đòn 5 và 10)")
	var lost1: float = 1e9 - e1.hp
	var dk1: float = b1.units[0].dmg
	check(absf(lost1 - (10.0 * dk1 + 2.0 * dk1 * 0.6)) < 0.01, "Sát thương: 10 đòn × dmg + 2 đòn thêm × 60%% (= %.1f)" % lost1)
	var a1b := arena([["kiem", {"kiem.doc_co": 3}, 3.0, 1.0]])
	run_attacks(a1b[0], a1b[0].units[0], 10)
	check(absf((1e9 - a1b[1].hp) - lost1) < 0.001, "Chạy lại cùng cấu hình: cùng kết quả (tất định)")
	var a1c := arena([["kiem", {"kiem.doc_co": 5}, 3.0, 1.0]])
	run_attacks(a1c[0], a1c[0].units[0], 12)
	check(vfx_count(a1c[0], "sk_double_slash") == 3, "Lv5 (30%): 12 đòn → 3 lần đánh thêm")
	var a1d := arena([["kiem", {"kiem.doc_co": 1}, 3.0, 1.0]])
	run_attacks(a1d[0], a1d[0].units[0], 10)
	check(vfx_count(a1d[0], "sk_double_slash") == 2, "Luyện Khí (Lv3, 20%): 10 đòn → 2 lần đánh thêm")
	var a1e := arena([["the", {"kiem.doc_co": 5}, 3.0, 1.0]])
	run_attacks(a1e[0], a1e[0].units[0], 10)
	check(vfx_count(a1e[0], "sk_double_slash") == 3, "Kế thừa: Thể tu giữ Độc Cô Lv5 có hiệu ứng đánh thêm")

	print("== Hiệu ứng: nảy (Phân Quang Kiếm Lv3 / Lv5)")
	var a2 := arena([["kiem", {"kiem.b": 3}, 3.0, 1.0]])
	var e2b = add_dummy(a2[0], 4.0, 1.0)
	a2[0].step()
	check(absf((1e9 - a2[1].hp) - a2[0].units[0].dmg) < 0.01 and absf((1e9 - e2b.hp) - 0.6 * a2[0].units[0].dmg) < 0.01, "Lv3: đòn chính đủ dmg lên yêu gần nhất, nảy ×1 sang yêu kế 60%")
	var a2b := arena([["kiem", {"kiem.b": 5}, 3.0, 1.0]])
	var e2c = add_dummy(a2b[0], 4.0, 1.0)
	var e2d = add_dummy(a2b[0], 4.5, 1.0)
	a2b[0].step()
	check(absf((1e9 - e2c.hp) - 0.55 * a2b[0].units[0].dmg) < 0.01 and absf((1e9 - e2d.hp) - 0.55 * a2b[0].units[0].dmg) < 0.01, "Lv5: nảy ×2, mỗi đòn nảy 55%")

	print("== Hiệu ứng: bạo kích (gắn tay 10%)")
	var a3 := arena([["kiem", {}, 3.0, 1.0]])
	inject(a3[0].units[0], [{"type": "crit", "rate": 0.10, "mult": 2.5}])
	run_attacks(a3[0], a3[0].units[0], 10)
	check(vfx_count(a3[0], "sk_crit_hit") == 1 and absf((1e9 - a3[1].hp) - 11.5 * a3[0].units[0].dmg) < 0.01, "10 đòn: đúng 1 lần bạo kích (đòn 10), ×2,5 → 9d + 2,5d")

	print("== Hiệu ứng: đòn mở màn (Nhất Kiếm Phá)")
	var a3f := arena([["kiem", {"kiem.a": 3}, 3.0, 1.0]])
	var e3f2 = add_dummy(a3f[0], 3.6, 1.0)
	var uf = a3f[0].units[0]
	var df: float = uf.dmg
	run_attacks(a3f[0], uf, 3)
	check(absf((1e9 - a3f[1].hp) - (3.0 * df + 1.2 * df)) < 0.01, "Lv3: chỉ đòn đầu lên yêu được +120% (3 đòn = 3d + 1,2d)")
	check(vfx_count(a3f[0], "sk_crit_hit") == 1, "Đòn mở màn phát 1 vfx")
	check(is_equal_approx(PassiveFx.strike(a3f[0], uf, e3f2, 10.0)[0], 22.0), "Yêu khác chưa bị đánh: đòn đầu lại được +120%")
	check(is_equal_approx(PassiveFx.strike(a3f[0], uf, e3f2, 10.0)[0], 10.0), "Đòn thứ hai lên cùng yêu: không còn cộng")
	check(is_equal_approx(Passives.fx_at("kiem.a", 1)[0].pct, 0.40) and is_equal_approx(Passives.fx_at("kiem.a", 5)[0].pct, 2.0), "Lv1 +40%, Lv5 +200%")
	var a3g := arena([["kiem", {"kiem.a": 3}, 3.0, 1.0], ["kiem", {"kiem.a": 3}, 3.0, 0.0]])
	var ug1 = a3g[0].units[0]
	var ug2 = a3g[0].units[1]
	PassiveFx.strike(a3g[0], ug1, a3g[1], 10.0)
	check(is_equal_approx(PassiveFx.strike(a3g[0], ug2, a3g[1], 10.0)[0], 22.0), "Mỗi Kiếm tu có đòn mở màn riêng lên cùng một yêu")

	print("== Hiệu ứng: xuyên (Thanh Liên Kiếm Ca Lv3)")
	var a4 := arena([["kiem", {"kiem.thanh_lien": 3}, 3.0, 1.0]])
	var e4b = add_dummy(a4[0], 4.0, 1.0)
	var e4c = add_dummy(a4[0], 4.5, 1.0)
	var e4d = add_dummy(a4[0], 4.0, 0.0) # khác hàng
	run_attacks(a4[0], a4[0].units[0], 6)
	check(absf((1e9 - a4[1].hp) - 6.0 * a4[0].units[0].dmg) < 0.01, "Yêu gần nhất: 6 đòn chính")
	check(absf((1e9 - e4b.hp) - 0.8 * a4[0].units[0].dmg) < 0.01 and absf((1e9 - e4c.hp) - 0.8 * a4[0].units[0].dmg) < 0.01, "Đòn thứ 6 xuyên mọi yêu cùng hàng (80%)")
	check(e4d.hp == 1e9, "Yêu khác hàng không bị xuyên")

	print("== Hiệu ứng: sét nổ (Ngũ Lôi Oanh Đỉnh Lv3)")
	var a5 := arena([["loi", {"loi.oanh_dinh": 3}, 3.0, 1.0]])
	var e5b = add_dummy(a5[0], 4.0, 1.0)
	var e5c = add_dummy(a5[0], 5.2, 1.0)
	var d5: float = a5[0].units[0].dmg
	run_attacks(a5[0], a5[0].units[0], 5)
	check(absf((1e9 - a5[1].hp) - (5.0 * d5 + 0.6 * d5)) < 0.01, "Mục tiêu: 5 đòn + nổ 60%")
	check(absf((1e9 - e5b.hp) - 0.6 * d5) < 0.01 and e5c.hp == 1e9, "Nổ bán kính 1: yêu cách 0,5 trúng, yêu cách 1,7 không")

	print("== Hiệu ứng: lan sét (Ngũ Lôi Chính Pháp Lv3)")
	var a6 := arena([["loi", {"loi.b": 3}, 3.0, 1.0]])
	var e6b = add_dummy(a6[0], 4.0, 1.0)
	a6[0].step()
	check(absf((1e9 - e6b.hp) - 0.3 * a6[0].units[0].dmg) < 0.01, "Lan ×1 sang yêu gần mục tiêu, 30% sát thương")

	print("== Hiệu ứng: choáng (Tử Tiêu Thần Lôi Lv3)")
	var a7 := arena([["loi", {"loi.tu_tieu": 3}, 3.0, 1.0]])
	run_attacks(a7[0], a7[0].units[0], 6)
	check(a7[1].stun_t == 0.0, "6 đòn đầu chưa choáng")
	run_attacks(a7[0], a7[0].units[0], 7)
	check(is_equal_approx(a7[1].stun_t, 0.5) and vfx_count(a7[0], "sk_stun") == 1, "Đòn 7 (15% × 7 ≥ 1): choáng 0,5s")

	print("== Hiệu ứng: làm chậm (Định Thân Phù)")
	for pair in [[3, 0.45], [4, 0.525], [5, 0.60]]: # bậc 3/4/5 = Luyện Khí / Trúc Cơ / Kết Đan
		var a8 := arena([["loi", {"loi.a": pair[0]}, 3.0, 1.0]])
		a8[0].step()
		check(is_equal_approx(a8[1].slow_amt, pair[1]), "Định Thân Phù bậc %d: chậm %d%%" % [pair[0], int(pair[1] * 100)])
	check(is_equal_approx(Passives.fx_at("loi.a", 1)[0].amt, 0.25 + 0.20 / 3.0), "fx_at Lv1 vẫn nội suy từ làm chậm gốc")


	print("== Hiệu ứng: sát thương theo trạng thái mục tiêu")
	var a9 := arena([["the", {}, 3.0, 1.0]])
	var u9 = a9[0].units[0]
	inject(u9, [{"type": "bonus_vs_status", "pct": 0.30}])
	check(is_equal_approx(PassiveFx.strike(a9[0], u9, a9[1], 10.0)[0], 10.0), "Phục Ma: yêu bình thường → 10")
	a9[1].stun_t = 1.0
	check(is_equal_approx(PassiveFx.strike(a9[0], u9, a9[1], 10.0)[0], 13.0), "Phục Ma Lv3: yêu đang choáng +30% → 13")
	var a9b := arena([["the", {}, 3.0, 1.0]])
	inject(a9b[0].units[0], [{"type": "bonus_vs_status", "pct": 0.60}])
	a9b[1].slow_t = 1.0
	check(is_equal_approx(PassiveFx.strike(a9b[0], a9b[0].units[0], a9b[1], 10.0)[0], 16.0), "Phục Ma Lv5: yêu đang chậm +60% → 16")
	var a10 := arena([["kiem", {}, 3.0, 1.0]])
	inject(a10[0].units[0], [{"type": "execute", "pct": 0.50, "threshold": 0.30}])
	a10[1].hp = a10[1].max_hp * 0.2
	check(is_equal_approx(PassiveFx.strike(a10[0], a10[0].units[0], a10[1], 10.0)[0], 15.0), "Tru Tiên Lv3: yêu dưới 30% máu +50% → 15")
	a10[1].hp = a10[1].max_hp * 0.35
	check(is_equal_approx(PassiveFx.strike(a10[0], a10[0].units[0], a10[1], 10.0)[0], 10.0), "Tru Tiên Lv3: 35% máu chưa tới ngưỡng 30%")
	var a10b := arena([["kiem", {}, 3.0, 1.0]])
	inject(a10b[0].units[0], [{"type": "execute", "pct": 1.00, "threshold": 0.40}])
	a10b[1].hp = a10b[1].max_hp * 0.35
	check(is_equal_approx(PassiveFx.strike(a10b[0], a10b[0].units[0], a10b[1], 10.0)[0], 20.0), "Tru Tiên Lv5: ngưỡng 40%, +100% → 20")

	print("== Hiệu ứng: hồi máu khi đánh (gắn tay 3 máu)")
	var a11 := arena([["the", {}, 3.0, 1.0]])
	var u11 = a11[0].units[0]
	inject(u11, [{"type": "on_hit_heal", "flat": 3.0}])
	u11.hp = u11.max_hp - 10.0
	a11[0].step()
	check(is_equal_approx(u11.hp, u11.max_hp - 7.0), "Mỗi đòn đánh hồi 3 máu")
	VK.LOI_SPLASH_PCT = splash0


func test_fx_defense() -> void:
	print("== Phòng thủ: giáp đầu đợt (Kim Chung Tráo Lv3)")
	var a1 := arena([["the", {"the.b": 3}, 3.0, 1.0]])
	var b1 = a1[0]
	var u1 = b1.units[0]
	b1.step()
	check(is_equal_approx(u1.shield, u1.max_hp * 0.20), "Đầu đợt có giáp = 20%% máu tối đa (%.1f)" % u1.shield)
	var hp0: float = u1.hp
	var sh0: float = u1.shield
	b1.hit(a1[1], u1, 5.0)
	check(is_equal_approx(u1.hp, hp0) and is_equal_approx(u1.shield, sh0 - 5.0), "Giáp hấp thụ sát thương trước máu")
	b1.hit(a1[1], u1, sh0)
	check(is_equal_approx(u1.shield, 0.0) and is_equal_approx(u1.hp, hp0 - 5.0), "Giáp hết thì phần dư trừ máu")

	print("== Phòng thủ: né (Lăng Ba Vi Bộ Lv3)")
	var a2 := arena([["kiem", {"kiem.lang_ba": 3}, 3.0, 1.0]])
	var u2 = a2[0].units[0]
	u2.hp = 1000.0
	u2.max_hp = 1000.0
	for i in 20:
		a2[0].hit(a2[1], u2, 5.0)
	check(is_equal_approx(1000.0 - u2.hp, 16.0 * 5.0), "20 đòn, né 20%: đúng 4 đòn bị né (5, 10, 15, 20)")
	check(vfx_count(a2[0], "lang_ba") >= 1, "Phát vfx né (Lăng Ba Vi Bộ: lang_ba)")

	print("== Phòng thủ: giảm sát thương khi máu thấp (Hậu Thổ Lv3 / Lv5)")
	var a3 := arena([["the", {"hanh.tho": 3}, 3.0, 1.0]])
	var u3 = a3[0].units[0]
	u3.max_hp = 100.0
	u3.hp = 100.0
	a3[0].hit(a3[1], u3, 10.0)
	check(is_equal_approx(u3.hp, 90.0), "Máu ≥ 50%: nhận đủ")
	u3.hp = 40.0
	a3[0].hit(a3[1], u3, 10.0)
	check(is_equal_approx(u3.hp, 40.0 - 8.5), "Máu < 50%: giảm 15% → 8,5")
	var a3b := arena([["the", {"hanh.tho": 5}, 3.0, 1.0]])
	var u3b = a3b[0].units[0]
	u3b.max_hp = 100.0
	u3b.hp = 40.0
	a3b[0].hit(a3b[1], u3b, 10.0)
	check(is_equal_approx(u3b.hp, 40.0 - 7.5), "Lv5: giảm 25% → 7,5")
	var a3c := arena([["dan", {"hanh.tho": 3}, 3.0, 1.0]])
	var u3c = a3c[0].units[0]
	u3c.max_hp = 100.0
	u3c.hp = 40.0
	a3c[0].hit(a3c[1], u3c, 10.0)
	check(is_equal_approx(u3c.hp, 40.0 - 8.5), "Công pháp chung hoạt động cả với Đan sư")

	print("== Phòng thủ: phản sát thương")
	var a4 := arena([["the", {"the.thiet_bo": 3}, 3.0, 1.0]])
	a4[0].hit(a4[1], a4[0].units[0], 10.0)
	check(is_equal_approx(1e9 - a4[1].hp, 2.0), "Thiết Bố Sam Lv3: phản 20% của 10 = 2")

	print("== Phòng thủ: làm chậm kẻ đánh (Quý Thủy Lv3)")
	var a5 := arena([["the", {"hanh.thuy": 3}, 3.0, 1.0]])
	a5[0].hit(a5[1], a5[0].units[0], 1.0)
	check(is_equal_approx(a5[1].slow_t, 2.0) and is_equal_approx(a5[1].slow_amt, 0.25), "Kẻ đánh mình bị chậm 25% trong 2s")

	print("== Làm chậm: slow_amt cũ đã hết hạn không còn sót")
	var a5b := arena([["the", {"hanh.thuy": 3}, 3.0, 1.0]])
	a5b[1].slow_t = 0.0
	a5b[1].slow_amt = 0.6
	a5b[0].hit(a5b[1], a5b[0].units[0], 1.0)
	check(is_equal_approx(a5b[1].slow_amt, 0.25) and is_equal_approx(a5b[1].slow_t, 2.0), "Chậm cũ hết hạn (60%): chậm mới đặt đúng 25% / 2s")
	var a5c := arena([["the", {"hanh.thuy": 3}, 3.0, 1.0]])
	a5c[1].slow_t = 1.0
	a5c[1].slow_amt = 0.6
	a5c[0].hit(a5c[1], a5c[0].units[0], 1.0)
	check(is_equal_approx(a5c[1].slow_amt, 0.6) and is_equal_approx(a5c[1].slow_t, 2.0), "Đang chậm 60%: giữ 60%, kéo dài tới 2s")

	print("== Đầu đợt: buff công (Canh Kim Lv3)")
	var a6 := arena([["kiem", {"hanh.kim": 3}, 3.0, 1.0]])
	a6[0].step()
	var u6 = a6[0].units[0]
	check(is_equal_approx(u6.buff_pct, 0.25) and u6.buff_t > 5.5, "Đầu đợt: +25% trong 6s")
	check(is_equal_approx(PassiveFx.strike(a6[0], u6, a6[1], 10.0)[0], 12.5), "Sát thương ×1,25 khi còn buff")
	for i in 62:
		a6[0].step()
	check(is_equal_approx(PassiveFx.strike(a6[0], u6, a6[1], 10.0)[0], 10.0), "Hết 6s: buff mất")

	print("== Hồi dần (Bất Hoại Thể Lv3)")
	var a7 := arena([["the", {"the.a": 3}, 3.0, 1.0]])
	var u7 = a7[0].units[0]
	u7.hp = u7.max_hp * 0.5
	var before: float = u7.hp
	for i in 10:
		a7[0].step()
	check(absf((u7.hp - before) - u7.max_hp * 0.01) < 0.01, "Hồi 1% máu tối đa mỗi giây")

	print("== Aura")
	var a8 := arena([["loi", {"loi.dan_loi": 3}, 3.0, 0.0], ["loi", {}, 3.0, 1.0], ["loi", {}, 5.5, 1.0], ["kiem", {}, 3.0, 0.5]])
	a8[0].step()
	# begin_battle sắp lại thứ tự đệ tử → tìm theo môn và vị trí
	var us = a8[0].units
	var l_self = us.filter(func(o): return o.sect == "loi" and o.row == 0.0)[0]
	var l_near = us.filter(func(o): return o.sect == "loi" and o.row == 1.0 and o.pos == 3.0)[0]
	var l_far = us.filter(func(o): return o.sect == "loi" and o.pos == 5.5)[0]
	var k_near = us.filter(func(o): return o.sect == "kiem")[0]
	check(is_equal_approx(l_self.aura_aspd, 0.15) and is_equal_approx(l_near.aura_aspd, 0.15), "Dẫn Lôi: đồng môn trong 2,5 ô (kể cả chính mình) +15% tốc đánh")
	check(is_equal_approx(l_far.aura_aspd, 0.0), "Đồng môn ngoài 2,5 ô không nhận")
	check(is_equal_approx(k_near.aura_aspd, 0.0), "Khác môn không nhận aura của Dẫn Lôi")
	var a9 := arena([["dan", {"hanh.hoa": 3}, 3.0, 1.0], ["kiem", {}, 3.0, 0.0], ["kiem", {}, 5.0, 1.0]])
	a9[0].step()
	var us9 = a9[0].units
	check(is_equal_approx(us9[1].aura_pow, 0.10) and is_equal_approx(us9[0].aura_pow, 0.10), "Ly Hỏa: đồng đội trong 1,5 ô +10% công và hồi máu (mọi môn)")
	check(is_equal_approx(us9[2].aura_pow, 0.0), "Ngoài 1,5 ô không nhận")
	check(is_equal_approx(PassiveFx.power(us9[1]), 1.10), "power() cộng aura")

	print("== Giáp cả đội mỗi 5s (Bách Thảo Quyết Lv3)")
	var a10 := arena([["dan", {"dan.bach_thao": 3}, 3.0, 1.0], ["kiem", {}, 3.0, 0.0]])
	for i in 49:
		a10[0].step()
	check(is_equal_approx(a10[0].units[1].shield, 0.0), "Trước 5s: chưa có giáp")
	a10[0].step()
	a10[0].step()
	check(is_equal_approx(a10[0].units[1].shield, 10.0) and is_equal_approx(a10[0].units[0].shield, 10.0), "Giây 5: cả đội trong tầm được 10 giáp")

	print("== Diệt yêu hồi máu (Ất Mộc Trường Sinh Lv3)")
	var a11 := arena([["the", {"hanh.moc": 3}, 3.0, 1.0]])
	var u11 = a11[0].units[0]
	u11.hp = u11.max_hp * 0.5
	var h11: float = u11.hp
	PassiveFx.on_kill(a11[0])
	check(is_equal_approx(u11.hp, h11 + u11.max_hp * 0.05), "Mỗi yêu bị diệt: hồi 5% máu tối đa")
	var a12 := arena([["the", {"hanh.moc": 3}, 3.0, 1.0]])
	var u12 = a12[0].units[0]
	a12[1].hp = 1.0
	u12.hp = u12.max_hp * 0.5
	var h12: float = u12.hp
	a12[0].step()
	check(not a12[1].alive and is_equal_approx(u12.hp, h12 + u12.max_hp * 0.05), "Trong trận: diệt yêu thật cũng hồi máu")


## Tìm đệ tử theo vị trí/hàng đã đặt (begin_battle sắp lại thứ tự units).
func at(b, sect: String, pos: float, row: float):
	return b.units.filter(func(o): return o.sect == sect and o.pos == pos and o.row == row)[0]


func test_fx_review() -> void:
	print("== Giáp nuốt hết đòn vẫn kích hoạt phản ứng khi bị đánh")
	var r1 := arena([["the", {"the.b": 3, "the.thiet_bo": 3}, 3.0, 1.0]])
	var ur1 = r1[0].units[0]
	r1[0].step()
	var e_hp: float = r1[1].hp
	var sh_before: float = ur1.shield
	r1[0].hit(r1[1], ur1, 1.0)
	check(is_equal_approx(ur1.shield, sh_before - 1.0), "Đòn nhỏ hơn giáp: giáp nuốt hết")
	check(is_equal_approx(e_hp - r1[1].hp, 0.2), "Giáp nuốt hết đòn vẫn phản 20%% của đòn (%.3f)" % (e_hp - r1[1].hp))
	var r2 := arena([["the", {"the.b": 3, "hanh.thuy": 3}, 3.0, 1.0]])
	r2[0].step()
	r2[1].slow_t = 0.0
	r2[1].slow_amt = 0.0
	r2[0].hit(r2[1], r2[0].units[0], 1.0)
	check(is_equal_approx(r2[1].slow_t, 2.0), "Quý Thủy: giáp nuốt hết đòn vẫn làm chậm kẻ đánh")
	var r3 := arena([["kiem", {"kiem.lang_ba": 3, "hanh.thuy": 3}, 3.0, 1.0]])
	var ur3 = r3[0].units[0]
	ur3.max_hp = 1000.0
	ur3.hp = 1000.0
	for i in 4:
		r3[0].hit(r3[1], ur3, 1.0)
	r3[1].slow_t = 0.0
	var u_hp3: float = ur3.hp
	r3[0].hit(r3[1], ur3, 1.0) # đòn thứ 5 bị né (20%)
	check(is_equal_approx(ur3.hp, u_hp3) and r3[1].slow_t == 0.0, "Né thì không làm chậm kẻ đánh")

	print("== Yêu chết do Phần Thiên nổ lan cũng kích Ất Mộc")
	var r4 := arena([["the", {"hanh.moc": 3}, 3.0, 1.0]])
	r4[0].m["kill_burst"] = 100.0
	var u4 = r4[0].units[0]
	r4[0].kill_n = 3 # con sắp gục là con thứ 4: nổ
	u4.dmg = 0.0
	var e2 = add_dummy(r4[0], 3.5, 1.0)
	e2.hp = 50.0
	r4[1].hp = 0.0
	u4.hp = u4.max_hp * 0.5
	var h4: float = u4.hp
	r4[0].step()
	check(not r4[1].alive and not e2.alive, "Yêu thứ nhất chết, Phần Thiên nổ chết yêu thứ hai")
	check(is_equal_approx(u4.hp, h4 + u4.max_hp * 0.10), "Ất Mộc hồi 5%% cho mỗi yêu chết (2 yêu → 10%%)")

	print("== pulse_next sau hồi sinh không phát giáp liên tiếp")
	var r5 := arena([["dan", {"dan.bach_thao": 3}, 3.0, 1.0], ["kiem", {}, 3.0, 0.0]])
	var d5 = at(r5[0], "dan", 3.0, 1.0)
	var k5 = at(r5[0], "kiem", 3.0, 0.0)
	for i in 51:
		r5[0].step()
	check(is_equal_approx(k5.shield, 10.0), "Nhịp đầu giây 5 phát giáp")
	d5.alive = false
	for i in 120:
		r5[0].step()
	d5.alive = true
	var s5: float = k5.shield
	for i in 5:
		r5[0].step()
	check(is_equal_approx(k5.shield, s5 + 10.0), "Sống lại: chỉ phát đúng 1 lần giáp (%.1f → %.1f)" % [s5, k5.shield])


## Đan sư + 3 Kiếm tu không kĩ năng. Trả về [battle, yêu, đan sư, k1, k2, k3] (tìm theo vị trí vì units bị sắp lại).
func heal_arena(dan_skills: Dictionary) -> Array:
	var a := arena([["dan", dan_skills, 3.0, 1.0], ["kiem", {}, 2.5, 0.0], ["kiem", {}, 3.5, 0.0], ["kiem", {}, 2.5, 2.0]])
	var b = a[0]
	return [b, a[1], at(b, "dan", 3.0, 1.0), at(b, "kiem", 2.5, 0.0), at(b, "kiem", 3.5, 0.0), at(b, "kiem", 2.5, 2.0)]


func test_fx_heal() -> void:
	print("== Hồi máu: ưu tiên tỉ lệ máu thấp nhất")
	var a1 := heal_arena({"dan.a": 1})
	var k1 = a1[3]
	var k2 = a1[4]
	var k3 = a1[5]
	k1.max_hp = 100.0
	k1.hp = 50.0
	k2.max_hp = 100.0
	k2.hp = 30.0
	k3.max_hp = 100.0
	k3.hp = 90.0
	a1[0].step()
	check(k2.hp > 30.0 and k1.hp == 50.0 and k3.hp == 90.0, "Hồi 1 người: người có tỉ lệ máu thấp nhất (30%)")
	var a1b := heal_arena({"dan.a": 1})
	a1b[3].max_hp = 1000.0
	a1b[3].hp = 500.0 # mất 500 nhưng tỉ lệ 50%
	a1b[4].max_hp = 20.0
	a1b[4].hp = 8.0 # chỉ mất 12 nhưng tỉ lệ 40%
	a1b[5].max_hp = 100.0
	a1b[5].hp = 100.0
	a1b[0].step()
	check(a1b[4].hp > 8.0 and a1b[3].hp == 500.0, "Xếp theo tỉ lệ, không theo số máu thiếu tuyệt đối")

	print("== Hồi máu: số người mỗi nhịp (Hộ Tâm Đan)")
	for pair in [[1, 2], [2, 2], [3, 2], [4, 2], [5, 3]]: # heal_targets: số người nguyên, mở từ Lv1 bằng mức Lv3
		var ah := heal_arena({"dan.a": 1, "dan.b": pair[0]})
		for x in ah[0].units:
			if x.sect != "dan":
				x.max_hp = 100.0
				x.hp = 50.0
		ah[0].step()
		var healed := 0
		for x in ah[0].units:
			if x.sect != "dan" and x.hp > 50.01:
				healed += 1
		check(healed == pair[1], "Hộ Tâm Đan Lv%d: hồi %d người" % [pair[0], pair[1]])
	var ah2 := heal_arena({"dan.b": 3})
	var ord_hp := [60.0, 20.0, 40.0]
	for i in 3:
		ah2[3 + i].max_hp = 100.0
		ah2[3 + i].hp = ord_hp[i]
	ah2[0].step()
	check(ah2[4].hp > 20.0 and ah2[5].hp > 40.0 and ah2[3].hp == 60.0, "2 người: lấy lần lượt từ tỉ lệ thấp lên (20%, 40%), bỏ 60%")

	print("== Hồi máu: bạo kích (kiểu heal_crit, hiện không ô nào dùng; gắn thẳng hiệu ứng)")
	var ac := heal_arena({"dan.hoa_huong": 3}) # chỉ để có 6 hồi máu (2/cấp) → 6 × 70% = 4,2; hiệu ứng bị setup dưới ghi đè
	PassiveFx.setup(ac[2], [{"type": "heal_crit", "rate": 0.35, "mult": 2.0, "src": "t"}])
	var tg = ac[3]
	tg.max_hp = 1000.0
	tg.hp = 1.0
	var prev: float = tg.hp
	var deltas := []
	for i in int(round(20 * Battle.HEAL_CD)) + 1: # 3 nhịp hồi (t = 0, HEAL_CD, 2·HEAL_CD)
		ac[0].step()
		if tg.hp > prev + 0.001:
			deltas.append(tg.hp - prev)
			prev = tg.hp
	check(deltas.size() == 3 and is_equal_approx(deltas[0], 4.2) and is_equal_approx(deltas[1], 4.2) and is_equal_approx(deltas[2], 8.4), "Nhịp hồi thường 4,2, bạo kích ×2 là 8,4: %s" % str(deltas))

	print("== Hồi máu: nhịp nhanh hơn (Hồi Xuân Đan Lv5)")
	var af := heal_arena({"dan.a": 5})
	var tf = af[3]
	tf.max_hp = 10000.0
	tf.hp = 1.0
	var n_heals := 0
	var pf: float = tf.hp
	for i in int(round(100 * Battle.HEAL_CD)): # 10 × HEAL_CD giây
		af[0].step()
		if tf.hp > pf + 0.001:
			n_heals += 1
		pf = tf.hp
	check(n_heals >= 12 and n_heals <= 14, "Nhịp +30%%: ~13 lần hồi trong 10 hồi chiêu (thực tế %d)" % n_heals)
	var an := heal_arena({"dan.doc_dan": 1})
	var tn = an[3]
	tn.max_hp = 1000.0
	tn.hp = 1.0
	for i in 30:
		an[0].step()
	check(is_equal_approx(tn.hp, 1.0), "Đan không có chỉ số hồi máu: không hồi theo nhịp")

	print("== Hồi máu: hồi dần (Cam Lộ Ngọc Dịch) và giảm sát thương (kiểu heal_dr)")
	var ahot := heal_arena({"dan.bo_de": 3})
	var th = ahot[3]
	th.max_hp = 1000.0
	th.hp = 100.0
	ahot[0].step()
	check(is_equal_approx(th.hot, 1.4) and is_equal_approx(th.hot_t, 3.0), "Người được hồi có hồi dần +1,4/giây trong 3s")
	var adr := heal_arena({"dan.hoa_huong": 3}) # có chỉ số hồi máu để Đan hồi theo nhịp; hiệu ứng bị setup dưới ghi đè
	PassiveFx.setup(adr[2], [{"type": "heal_dr", "pct": 0.15, "dur": 3.0, "src": "t"}])
	var td = adr[3]
	td.max_hp = 1000.0
	td.hp = 100.0
	adr[0].step()
	var hp_before: float = td.hp
	adr[0].hit(adr[1], td, 10.0)
	check(is_equal_approx(hp_before - td.hp, 8.5), "Người được hồi giảm 15% sát thương nhận: 10 → 8,5")
	td.hp = td.max_hp # đầy máu: Đan sư không hồi nữa nên buff không được làm mới
	for i in 32:
		adr[0].step()
	adr[0].hit(adr[1], td, 10.0)
	check(is_equal_approx(td.max_hp - td.hp, 10.0), "Hết 3s: buff giảm sát thương mất, nhận đủ 10")

	print("== Đan sư: độc (Mộc Linh Độc Đan)")
	var ap := arena([["dan", {"dan.doc_dan": 3}, 3.0, 1.0]])
	var pd = at(ap[0], "dan", 3.0, 1.0)
	var pe = ap[1]
	var pe_hp0: float = pe.hp
	var p_in: Array = [pe]
	PassiveFx.after_attack(ap[0], pd, p_in, [])
	check(is_equal_approx(pe.psn, (VK.DAN_POISON_PS + 2.0) * pd.pm) and is_equal_approx(pe.psn_t, 3.0), "Lv3: độc bẩm sinh 1,5 + 2/giây trong 3s")
	for i in 30:
		PassiveFx.tick_poison(ap[0], 0.1)
	check(is_equal_approx(pe_hp0 - pe.hp, 3.0 * (VK.DAN_POISON_PS + 2.0) * pd.pm), "3s độc trừ 3 × 3,5 máu (thực tế %.2f)" % (pe_hp0 - pe.hp))
	check(pe.psn_t == 0.0, "Hết 3s thì hết độc")
	var p_hp1: float = pe.hp
	for i in 10:
		PassiveFx.tick_poison(ap[0], 0.1)
	check(pe.hp == p_hp1, "Hết độc không trừ thêm")
	var ap5 := arena([["dan", {"dan.doc_dan": 5}, 3.0, 1.0]])
	var pd5 = at(ap5[0], "dan", 3.0, 1.0)
	var pe5 = ap5[1]
	pe5.psn = 9.0
	pe5.psn_t = 1.0
	PassiveFx.after_attack(ap5[0], pd5, [pe5], [])
	check(is_equal_approx(pe5.psn, 9.0) and is_equal_approx(pe5.psn_t, 3.0), "Trúng lại: giữ mức độc mạnh hơn, làm mới thời gian")
	var apk := arena([["kiem", {"dan.doc_dan": 5}, 3.0, 1.0]])
	var pk = at(apk[0], "kiem", 3.0, 1.0)
	PassiveFx.after_attack(apk[0], pk, [apk[1]], [])
	check(float(apk[1].get("psn_t", 0.0)) > 0.0, "Kế thừa: Kiếm tu giữ Mộc Linh Độc Đan vẫn gây độc")

	print("== Đan sư: giảm sát thương yêu (Bách Hoa Mê Hương)")
	var aw := arena([["dan", {"dan.hoa_huong": 3}, 3.0, 1.0], ["kiem", {}, 3.0, 0.0]])
	var wk = at(aw[0], "kiem", 3.0, 0.0)
	wk.max_hp = 1000.0
	wk.hp = 1000.0
	var we = aw[1] # yêu ở (3,5; 1,0): cách Đan sư 0,5
	aw[0].hit(we, wk, 10.0)
	check(is_equal_approx(1000.0 - wk.hp, 9.0), "Lv3: yêu trong bán kính 2 gây ít hơn 10%: 10 → 9")
	var we_far = aw[0].spawn({"type": "quy", "row": 1.0}, 6.0)
	wk.hp = 1000.0
	aw[0].hit(we_far, wk, 10.0)
	check(is_equal_approx(1000.0 - wk.hp, 10.0), "Yêu ngoài bán kính 2 (cách 3): gây đủ 10")
	var aw2 := arena([["dan", {"dan.hoa_huong": 5}, 3.0, 1.0], ["dan", {"dan.hoa_huong": 3}, 3.5, 2.0], ["kiem", {}, 3.0, 0.0]])
	var wk2 = at(aw2[0], "kiem", 3.0, 0.0)
	wk2.max_hp = 1000.0
	wk2.hp = 1000.0
	aw2[0].hit(aw2[1], wk2, 10.0)
	check(is_equal_approx(1000.0 - wk2.hp, 8.0), "Hai Đan sư: lấy mức mạnh nhất 20%, không cộng dồn: 10 → 8")
	var aw3 := arena([["dan", {"dan.hoa_huong": 5}, 3.0, 1.0], ["kiem", {}, 3.0, 0.0]])
	var wk3 = at(aw3[0], "kiem", 3.0, 0.0)
	wk3.max_hp = 1000.0
	wk3.hp = 1000.0
	at(aw3[0], "dan", 3.0, 1.0).alive = false
	aw3[0].hit(aw3[1], wk3, 10.0)
	check(is_equal_approx(1000.0 - wk3.hp, 10.0), "Đan sư đã bị hạ: mê hương mất tác dụng")


func test_vfx_assets() -> void:
	print("== Hình ảnh: mọi vfx của bị động có sprite sheet")
	var kinds := {}
	for type in VK.FX_VFX:
		kinds[VK.FX_VFX[type]] = true
	check(kinds.size() == 14, "Có 14 kind vfx khác nhau (thorns, làm chậm, độc cố ý không có vfx)")
	for kind in kinds:
		for el in ["kim", "moc", "thuy", "hoa", "tho"]:
			var base := "res://assets/fx/skill_%s_%s" % [String(kind).trim_prefix("sk_"), el]
			check(FileAccess.file_exists(base + ".png") and FileAccess.file_exists(base + ".json"), "Có sprite sheet %s (%s)" % [kind, el])
	check(FileAccess.file_exists("res://assets/fx/LICENSE-pixelfx.txt"), "Kèm giấy phép MIT của pixelfx")
	# sự kiện vfx phát ra từ trận mang đủ thông tin cho lớp hiển thị
	var a := arena([["kiem", {"kiem.doc_co": 3}, 3.0, 1.0]])
	run_attacks(a[0], a[0].units[0], 5)
	var ev = a[0].vfx.filter(func(v): return v.kind == "sk_double_slash")
	check(ev.size() == 1 and ev[0].tone == VK.sect_tone("kiem") and ev[0].on_enemy == true, "vfx mang tone và on_enemy")
	var a2 := arena([["the", {"the.b": 3}, 3.0, 1.0]])
	a2[0].step()
	var ev2 = a2[0].vfx.filter(func(v): return v.kind == "sk_shield")
	check(ev2.size() == 1 and ev2[0].on_enemy == false, "vfx lên chính mình: on_enemy = false")
	var SkillVfx = load("res://scripts/skill_vfx.gd")
	var sh: Dictionary = SkillVfx.sheet("sk_double_slash", "do")
	check(not sh.is_empty() and sh.frames > 1 and sh.fw > 0 and sh.tex != null, "SkillVfx.sheet đọc được sprite sheet")
	check(SkillVfx.sheet("sk_khong_ton_tai", "do").is_empty(), "Kind không có sheet → rỗng (hiển thị bỏ qua lặng lẽ)")
	var sl: Dictionary = SkillVfx.sheet("sk_stun", "do")
	check(float(sl.frames) / (float(sl.fps) * float(sl.speed)) <= 1.2 + 1e-6, "Tốc độ theo sheet: sk_stun phát không quá 1,2 s")
	var worst := 0.0
	var min_speed := 99.0
	for kind in kinds:
		for tone in VK.TONE:
			var s: Dictionary = SkillVfx.sheet(kind, tone)
			worst = maxf(worst, float(s.frames) / (float(s.fps) * float(s.speed)))
			min_speed = minf(min_speed, float(s.speed))
	check(worst <= 1.2 + 1e-6, "Mọi sheet phát không quá 1,2 s (dài nhất %.2f s)" % worst)
	check(is_equal_approx(min_speed, 1.6), "Sheet ngắn nhất phát đúng 1,6×")
	check(is_equal_approx(float(SkillVfx.sheet("sk_exec_spark", "do").speed), 1.6), "sk_exec_spark ngắn: speed = 1,6")


func test_tree_unlock() -> void:
	print("== Cây v3: bị động mở bằng cây")
	var NEW := {"the.thiet_son": "cp.the_lk", "the.ho_phap": "cp.the_tc", "kiem.pha_giap": "cp.kiem_lk", "kiem.van_hoa": "cp.kiem_tc",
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
		check(VK.PASSIVES.has(VK.PASSIVES[id].icon_of), "%s có icon_of hợp lệ (icon tạm dùng cùng môn)" % id)
		check(Passives.icon(id) != null, "%s có icon (file rời trong assets/skills/passives/ hoặc icon cùng môn)" % id)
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
	check(Passives.offer(uu, gu.skill_rng, [], 1).size() == 4, "Bác Lãm: 3 môn + 1 công pháp chung")
	# Song Truyền
	var t := {"sect": "the", "skills": {"the.a": 1}}
	var d := {"sect": "kiem", "skills": {"kiem.a": 3, "kiem.b": 2}}
	var one: Dictionary = Game.merged_skills(t, d)
	var two: Dictionary = Game.merged_skills(t, d, true)
	check(one.has("kiem.a") and not one.has("kiem.b"), "Khác môn mặc định học 1 bị động")
	check(two.has("kiem.a") and two.has("kiem.b"), "Song Truyền: học 2 bị động")
	# Song Truyền chỉ còn ở hàm thuần: game không cho hợp khác môn kể cả khi có cờ (xem docs/TODO.md)
	var gs = Game.new(11, {"cross_merge_two": true})
	var ts: Dictionary = gs.recruit("the")
	var ds: Dictionary = gs.recruit("kiem")
	check(not gs.can_merge(ts.id, ds.id) and gs.merge_preview(ts.id, ds.id).is_empty(), "Có Song Truyền vẫn không hợp được khác môn")
	# Tái Ngộ
	var gr = Game.new(9, {"offer_reroll": true})
	var ur: Dictionary = gr.recruit("loi", 6)
	gr.breakthrough(ur) # tu vi 6 ≥ mốc Trúc Cơ → đột phá mở bảng chọn
	check(not ur.choice.is_empty() and gr.can_reroll_offer(ur.id), "Có bảng chọn → rút lại được")
	check(gr.reroll_offer(ur.id) and not ur.choice.is_empty(), "Rút lại ra bảng mới")
	check(not gr.can_reroll_offer(ur.id), "Mỗi ván 1 lần")
	var gn = Game.new(9)
	var un: Dictionary = gn.recruit("loi", 6)
	check(not gn.can_reroll_offer(un.id), "Không có nút: không rút lại")

func test_innate() -> void:
	print("== Bẩm sinh: Lôi bạo (nổ lan)")
	var a := arena([["loi", {}, 3.0, 1.0]])
	var b = a[0]
	var e1 = a[1] # mục tiêu ở (3,5; 1)
	var e2 = add_dummy(b, 4.0, 1.0)  # cách mục tiêu 0,5 → trúng lan
	var e3 = add_dummy(b, 3.5, 1.7)  # cách 0,7 → trúng lan
	var e4 = add_dummy(b, 4.5, 1.0)  # cách 1,0 → ngoài bán kính 0,8
	var u = b.units[0]
	b.step()
	var d: float = u.dmg
	check(absf((1e9 - e1.hp) - d) < 0.01, "Mục tiêu nhận đủ 1 đòn")
	check(absf((1e9 - e2.hp) - VK.LOI_SPLASH_PCT * d) < 0.01 and absf((1e9 - e3.hp) - VK.LOI_SPLASH_PCT * d) < 0.01, "Yêu trong 0,8 nhận 30%")
	check(e4.hp == 1e9, "Yêu ngoài 0,8 không trúng lan")
	check(e2.slow_t > 0.0 and is_equal_approx(e2.slow_amt, e1.slow_amt), "Yêu bị lan cũng bị chậm như mục tiêu")
	check(e4.slow_t == 0.0, "Yêu ngoài bán kính không bị chậm")
	check(vfx_count(b, "sk_thunder_blast") == 1, "Có lan thì phát 1 vfx sét")
	var a2 := arena([["loi", {}, 3.0, 1.0]])
	a2[0].step()
	check(vfx_count(a2[0], "sk_thunder_blast") == 0, "Không có yêu để lan thì không phát vfx")
	var as_ := arena([["loi", {}, 3.0, 1.0]])
	var s2 = add_dummy(as_[0], 4.0, 1.0)
	s2.slow_t = 2.0 # đang dính Lôi Võng: chậm 50% trong 2s
	s2.slow_amt = 0.5
	as_[0].step()
	check(is_equal_approx(s2.slow_amt, 0.5) and s2.slow_t > 1.5, "Nổ lan không hạ cấp chậm mạnh/lâu hơn đang có")
	check(float(as_[0].dmg_by.get(as_[0].units[0].u.id, 0.0)) > 1.0 * as_[0].units[0].dmg, "Sát thương lan được ghi công cho Lôi (thống kê)")
	var a3 := arena([["kiem", {}, 3.0, 1.0]])
	var k2 = add_dummy(a3[0], 4.0, 1.0)
	a3[0].step()
	check(k2.hp == 1e9, "Môn khác không có nổ lan")

	print("== Bẩm sinh: Độc đan")
	var ad := arena([["dan", {}, 3.0, 1.0]])
	var du = at(ad[0], "dan", 3.0, 1.0)
	PassiveFx.after_attack(ad[0], du, [ad[1]], [])
	check(is_equal_approx(ad[1].psn, VK.DAN_POISON_PS * du.pm) and is_equal_approx(ad[1].psn_t, VK.DAN_POISON_DUR), "Đan không bị động: đòn đánh gây độc 1,5/giây trong 3s")
	check(ad[1].psn_src == du, "Độc ghi công cho Đan sư")
	var ad5 := arena([["dan", {"dan.doc_dan": 5}, 3.0, 1.0]])
	var du5 = at(ad5[0], "dan", 3.0, 1.0)
	PassiveFx.after_attack(ad5[0], du5, [ad5[1]], [])
	check(is_equal_approx(ad5[1].psn, (VK.DAN_POISON_PS + 4.0) * du5.pm), "Có Mộc Linh Độc Đan Lv5: độc = 1,5 + 4")
	var ak := arena([["kiem", {"dan.doc_dan": 5}, 3.0, 1.0]])
	var ku = at(ak[0], "kiem", 3.0, 1.0)
	PassiveFx.after_attack(ak[0], ku, [ak[1]], [])
	check(is_equal_approx(ak[1].psn, 4.0 * ku.pm), "Kiếm kế thừa Mộc Linh Độc Đan: chỉ phần bị động (4), không có bẩm sinh")
	var ak0 := arena([["kiem", {}, 3.0, 1.0]])
	PassiveFx.after_attack(ak0[0], ak0[0].units[0], [ak0[1]], [])
	check(float(ak0[1].get("psn_t", 0.0)) == 0.0, "Kiếm không bị động: không gây độc")

	print("== Nổ lan cộng thêm (splash_up, gắn tay)")
	check(VK.passive_name("loi.ho_the") == "Chưởng Tâm Lôi", "loi.ho_the vẫn tên Chưởng Tâm Lôi")
	var ac := arena([["loi", {}, 3.0, 1.0]])
	inject(ac[0].units[0], [{"type": "splash_up", "r": 0.6, "pct": 0.30}])
	var cf = add_dummy(ac[0], 4.8, 1.0) # cách mục tiêu 1,3: ngoài 0,8 nhưng trong 0,8 + 0,6
	ac[0].step()
	check(absf((1e9 - cf.hp) - (VK.LOI_SPLASH_PCT + 0.30) * ac[0].units[0].dmg) < 0.01, "+0,6 ô, +30%: yêu cách 1,3 trúng lan 60%")
	check(Passives.fx_text({"type": "splash_up", "r": 0.6, "pct": 0.3}) != "", "splash_up có mô tả")
	check(Passives.icon("loi.ho_the") != null, "Chưởng Tâm Lôi có icon")

	print("== Lò đan (lo_power, gắn tay)")
	check(VK.passive_name("dan.kim_dan") == "Bạo Khí Đan Hương", "dan.kim_dan vẫn tên Bạo Khí Đan Hương")
	var al := arena([["dan", {}, 3.0, 1.0], ["kiem", {}, 3.0, 0.0], ["kiem", {}, 3.0 + VK.DAN_LO_RADIUS + 0.5, 1.0]])
	var ld = at(al[0], "dan", 3.0, 1.0)
	inject(ld, [{"type": "lo_power", "pct": 0.20}]) # kiểu cũ của Bạo Khí (nay là tk_ally_cdr): gắn tay
	Battle.TK_ON = true
	ld.tk = "dan.tu_linh" # lập Tụ Linh Trận ngay bước đầu (Bạo Khí đọc trận như lò)
	ld.tk_lv = 1
	ld.act_next = 0.0
	for o in al[0].units:
		if o != ld:
			o.act_next = 999.0 # đồng đội không dùng tuyệt kĩ trong bài này
	var kin = at(al[0], "kiem", 3.0, 0.0)
	var kout = at(al[0], "kiem", 3.0 + VK.DAN_LO_RADIUS + 0.5, 1.0)
	al[0].step() # lập lò ở bước này
	al[0].step() # tick đọc lò đang cháy
	check(is_equal_approx(kin.lo_pow, 0.20), "Lv5: đồng đội trong lò +20% công")
	check(is_equal_approx(kout.lo_pow, 0.0), "Ngoài bán kính lò không nhận")
	check(is_equal_approx(PassiveFx.strike(al[0], kin, al[1], 10.0)[0], 12.0), "Đòn đánh trong lò: 10 → 12")
	check(is_equal_approx(PassiveFx.power(kin), 1.0), "Lò đan chỉ cộng công, không cộng hồi máu (power không đổi)")
	ld.alive = false # người lập lò ngã: lò vẫn cháy hết hạn
	al[0].step()
	check(is_equal_approx(kin.lo_pow, 0.20), "Người lập lò ngã: lò vẫn buff tới hết hạn")
	ld.alive = true
	for i in int(float(VK.ACTIVES["dan.tu_linh"].dur) / 0.1) + 2: # ~5,2s: trận hết hạn, trận kế tiếp ở giây 9 (cd)
		al[0].step()
	check(is_equal_approx(kin.lo_pow, 0.0), "Hết lò thì mất buff")
	var al0 := arena([["dan", {}, 3.0, 1.0], ["kiem", {}, 3.0, 0.0]])
	var ld0 = at(al0[0], "dan", 3.0, 1.0)
	ld0.tk = "dan.tu_linh"
	ld0.act_next = 0.0
	at(al0[0], "kiem", 3.0, 0.0).act_next = 999.0
	al0[0].step()
	al0[0].step()
	check(is_equal_approx(at(al0[0], "kiem", 3.0, 0.0).lo_pow, 0.0), "Lò đan không có Bạo Khí Đan Hương: không buff công")
	Battle.TK_ON = false
	check(Passives.icon("dan.kim_dan") != null, "Bạo Khí Đan Hương có icon")

	print("== Bị động đổi vai: Lôi Hỏa, Lôi Ngục, Vạn Hoa")
	var lh: Array = Passives.fx_at("loi.loi_hoa", 5)
	check(lh[0].type == "bonus_vs_status" and is_equal_approx(lh[0].pct, 0.50), "Lôi Hỏa Phù Lv5: +50% lên yêu chậm/choáng")
	check(VK.PASSIVES["loi.loi_hoa"].stats == {"aspd_pct": 5}, "Lôi Hỏa Phù: +5% tốc mỗi cấp")
	var av := arena([["kiem", {}, 3.0, 1.0]])
	var vu = av[0].units[0]
	inject(vu, [{"type": "crit", "rate": 0.20, "mult": 2.5}])
	var tot := 0.0
	for i in 5:
		tot += PassiveFx.strike(av[0], vu, av[1], 10.0)[0]
	check(is_equal_approx(tot, 4 * 10.0 + 25.0), "5 đòn ở 20%: đúng 1 bạo kích ×2,5")
