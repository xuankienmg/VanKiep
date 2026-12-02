extends SceneTree
## Chạy: godot --headless --path godot -s res://tests/sim_test.gd

const VK = preload("res://scripts/data.gd")
const Game = preload("res://scripts/game.gd")
const Meta = preload("res://scripts/meta.gd")

var fails := 0


func check(cond: bool, name: String) -> void:
	if cond:
		print("  PASS ", name)
	else:
		fails += 1
		print("  FAIL ", name)


func _init() -> void:
	print("== Ngũ hành")
	check(is_equal_approx(VK.mult("Kim", "Mộc"), 1.3), "Kim đánh Mộc ×1,3")
	check(is_equal_approx(VK.mult("Mộc", "Kim"), 0.8), "Mộc đánh Kim ×0,8")
	check(is_equal_approx(VK.mult("Kim", "Thủy"), 1.0), "Kim đánh Thủy ×1")

	print("== Xếp quân tự do")
	var g = Game.new(7)
	var starter = g.units[0]
	check(is_equal_approx(starter.pos, 5.0), "Thể tu khởi đầu đứng ở giữa sân (5)")
	var k1 = g.make_unit("kiem")
	g.units.append(k1)
	check(g.place(k1.id, 2.37, 0.83) and is_equal_approx(k1.pos, 2.37) and is_equal_approx(k1.row, 0.83), "Đặt ở bất kỳ đâu (vị trí & độ sâu tự do)")
	g.place(k1.id, 9.0, 1.1)
	check(is_equal_approx(k1.pos, 5.0) and is_equal_approx(starter.pos, 2.37) and is_equal_approx(starter.row, 0.83), "Thả đè lên người khác thì đổi chỗ")
	g.place(k1.id, 0.0)
	check(is_equal_approx(k1.pos, 0.5), "Không ra ngoài khu vực chuẩn bị (0,5 → 5)")
	for i in 8:
		var x = g.make_unit("loi")
		g.units.append(x)
		g.place(x.id, 1.0 + (i % 4), 0 if i < 4 else 2)
	check(g.on_field().size() == 10, "Không giới hạn số đệ tử trên sân")

	print("== Chiêu mộ thẳng ra sân")
	var gr = Game.new(31)
	var n0: int = gr.units.size()
	var rc1 = gr.recruit("kiem")
	check(gr.units.size() == n0 + 1 and is_equal_approx(rc1.pos, 2.0) and is_equal_approx(rc1.row, 1.0), "Đệ tử mới ra sân ngay ở chỗ trống đầu tiên (2,0; độ sâu 1,0)")
	var rc2 = gr.recruit("loi")
	check(is_equal_approx(rc2.pos, 2.0) and is_equal_approx(rc2.row, 0.4), "Người kế tiếp đứng cạnh theo độ sâu (2,0; 0,4)")
	for i in 3:
		gr.recruit("dan")
	var rc6 = gr.recruit("the")
	check(is_equal_approx(rc6.pos, 1.5) and is_equal_approx(rc6.row, 1.0), "Hết 5 độ sâu ở 2,0 thì lùi về 1,5")
	check(gr.units.all(func(u): return u.pos >= 0.0), "Không còn ai ngoài sân (bỏ Tàng Kinh Các)")
	var gfull = Game.new(32)
	for i in 60:
		gfull.recruit("kiem")
	var last = gfull.units[gfull.units.size() - 1]
	check(gfull.units.size() == 61 and is_equal_approx(last.pos, 0.5) and is_equal_approx(last.row, 1.0), "Sân kín thì đứng tạm ở (0,5; 1,0), không mất người")
	var gs = Game.new(33)
	gs.stones = 99
	var found := false
	for i in 40:
		gs.spin()
		for st in gs.steps:
			if not st.recruits.is_empty():
				found = true
				check(st.recruit_ids.size() == st.recruits.size(), "Bước rơi ghi id đệ tử mới (cho hiệu ứng triệu hồi)")
				for id in st.recruit_ids:
					check(gs.get_unit(id) != null and gs.get_unit(id).pos >= 0.0, "Đệ tử từ khai quẻ đứng trên sân")
		if found:
			break
	check(found, "Trong 40 lần khai quẻ có ít nhất một lần trúng")
	var gp = Game.new(34)
	var a1 = gp.recruit("kiem")
	var nb = gp.make_unit("loi")
	gp.units.append(nb)
	var a1p: float = a1.pos
	var a1r: float = a1.row
	gp.place(nb.id, a1p, a1r)
	check(is_equal_approx(nb.pos, a1p) and is_equal_approx(nb.row, a1r) and is_equal_approx(a1.pos, 2.0) and is_equal_approx(a1.row, 0.4), "Thả người mới đè lên người cũ: người mới đứng đúng chỗ, người cũ dời sang chỗ trống (2,0; 0,4)")
	var gsw = Game.new(37)
	var sw1 = gsw.recruit("kiem")
	var sw2 = gsw.recruit("loi")
	var sw1p: Vector2 = Vector2(sw1.pos, sw1.row)
	var sw2p: Vector2 = Vector2(sw2.pos, sw2.row)
	gsw.place(sw1.id, sw2p.x, sw2p.y)
	check(Vector2(sw1.pos, sw1.row).is_equal_approx(sw2p) and Vector2(sw2.pos, sw2.row).is_equal_approx(sw1p), "Hai người trên sân thả đè nhau thì đổi chỗ")
	var gsu = Game.new(35, {"start_unit": 1})
	check(gsu.units.size() == 2 and gsu.units.all(func(u): return u.pos >= 0.0), "Song Tu: cả hai đệ tử đều trên sân")
	check(is_equal_approx(gsu.units[1].pos, 2.0) and is_equal_approx(gsu.units[1].row, 1.0), "Song Tu: đệ tử thêm đứng ở chỗ trống đầu tiên (2,0; 1,0)")
	var gv = Game.new(36, {"start_veins": 3, "cap_veins": 3})
	check(gv.veins <= gv.vein_max, "Linh mạch đầu ván không vượt mức tối đa khi có cả hai hiệu ứng")
	var tree_js = JSON.parse_string(FileAccess.get_file_as_string("res://data/skill_tree.json"))
	var types: Array = []
	for nd in tree_js.nodes:
		if nd.id == "moc.tang_kinh_mo_rong":
			for ef in nd.effects:
				types.append(ef.type)
	check(types.has("start.resource") and types.has("cap.resource"), "Nút Thanh Mộc Hộ Mạch vừa tăng linh mạch đầu ván vừa tăng mức tối đa")
	var tree_txt := FileAccess.get_file_as_string("res://data/skill_tree.json")
	check(not tree_txt.contains("roster.cap"), "Cây kĩ năng không còn hiệu ứng sức chứa Tàng Kinh Các")
	var mt0 = Meta.new("")
	check(not mt0.mods().has("roster_cap"), "Modifier không còn roster_cap")
	print("== Hiệu ứng triệu hồi")
	for k in ["kim", "moc", "thuy", "hoa", "tho"]:
		check(ResourceLoader.exists("res://assets/fx/summon_%s.png" % k) and FileAccess.file_exists("res://assets/fx/summon_%s.json" % k), "Có sprite sheet triệu hồi linh căn " + k)
	check(FileAccess.file_exists("res://assets/fx/LICENSE-pixelfx.txt"), "Kèm giấy phép MIT của pixelfx")
	var SummonFx = load("res://scripts/summon_fx.gd")
	var shq: Dictionary = SummonFx.sheet("Thủy")
	check(shq.get("frames", 0) == 118 and shq.get("cols", 0) == 12 and shq.get("fw", 0) == 200, "Đọc được khung hình sprite sheet pixelfx")
	var sfx_t = SummonFx.new()
	sfx_t.hide_unit(7)
	check(sfx_t.reveal(7) == 0.0 and sfx_t.reveal(8) == 1.0, "Đệ tử chờ triệu hồi bị ẩn, người khác hiện bình thường")
	sfx_t.spawn(7, "Kim", 2.0, 1.0, Vector2.ZERO)
	sfx_t.items[0].t = 0.2
	check(sfx_t.reveal(7) == 0.0, "Lúc đốm sáng còn bay: chưa hiện")
	sfx_t.items[0].t = 0.4 + 1.0
	check(is_equal_approx(sfx_t.reveal(7), 1.0), "Khi cột sáng lên đỉnh: hiện đủ")
	check(sfx_t.duration("Kim") > 2.0 and sfx_t.duration("Kim") < 2.6, "Hiệu ứng dài khoảng 2 giây (phát ×2)")
	sfx_t.free()
	var y1 = g.make_unit("dan")
	var y2 = g.make_unit("dan")
	g.units.append_array([y1, y2])
	g.place(y1.id, 3.0, 2)
	g.place(y2.id, 3.0, 1)
	check(y1.row == 2 and y2.row == 1 and y1.pos == y2.pos, "Hai hàng khác nhau đứng cùng vị trí được")
	var g7 = Game.new(31)
	var a7 = g7.make_unit("kiem")
	g7.units.append(a7)
	g7.place(a7.id, 4.0, 0)
	g7.wave = 2
	var b7 = g7.begin_battle()
	check(b7.q.any(func(e): return e.row == 0) and b7.q.any(func(e): return e.row == 2), "Yêu xuất hiện rải ở cả 3 hàng")
	var g8 = Game.new(32)
	g8.units[0].row = 0
	g8.units[0].pts = 4 # đủ trâu để đỡ cả đợt 1
	g8.wave = 1
	var b8 = g8.begin_battle()
	b8.run_to_end()
	check(b8.leaked == 0 and b8.over == "win", "Yêu ưu tiên người đứng trước, không đi thẳng theo hàng trống")
	check(b8.enemies.all(func(e): return e.row == 0), "Yêu chuyển sang hàng của người đứng trước để giao chiến")
	var g9 = Game.new(33)
	var front = g9.units[0]
	front.row = 2
	front.pos = 5.0
	var back = g9.make_unit("kiem")
	g9.units.append(back)
	g9.place(back.id, 2.0, 0)
	g9.wave = 1
	var b9 = g9.begin_battle()
	for i in 80:
		b9.step()
	var attacked_back := false
	for v in b9.vfx:
		if v.kind == "claw" and is_equal_approx(v.to, 2.0):
			attacked_back = true
	check(not attacked_back or not b9.units[0].alive, "Người phía sau chỉ bị đánh khi người đứng trước đã ngã")

	print("== Hợp thành & cảnh giới")
	var h = Game.new(11)
	var a = h.make_unit("kiem")
	var b = h.make_unit("kiem")
	var c = h.make_unit("the")
	h.units.append_array([a, b, c])
	var hx = Game.new(11)
	var xa = hx.make_unit("kiem")
	var xc = hx.make_unit("the")
	xa.skills = {"kiem.a": 1}
	xc.skills = {"the.b": 1}
	hx.units.append_array([xa, xc])
	check(hx.merge_preview(xa.id, xc.id).get("cross", false), "Xem trước: khác môn được đánh dấu")
	check(hx.merge(xa.id, xc.id) and xa.sect == "kiem" and xa.pts == 2 and xa.skills == {"kiem.a": 1, "the.b": 1} and hx.get_unit(xc.id) == null, "Khác môn hợp được: giữ môn, cộng tu vi, học 1 bị động của người bị hợp")
	var hp1: float = h.u_max_hp(a)
	check(h.merge(a.id, b.id) and a.pts == 2 and h.get_unit(b.id) == null, "Hợp thành: cộng tu vi, người kia biến mất")
	check(a.realm == 0 and Game.realm_name(a) == "Luyện Khí tầng 2", "Hợp 1 lần: vẫn Luyện Khí, lên tầng 2")
	check(h.u_max_hp(a) > hp1 * 1.2, "Chỉ số tăng theo tu vi")
	for i in 3:
		var x = h.make_unit("kiem")
		h.units.append(x)
		h.merge(a.id, x.id)
	check(a.pts == 5 and a.realm == 0, "Hợp 4 lần: vẫn Luyện Khí tầng 5")
	var x5 = h.make_unit("kiem")
	h.units.append(x5)
	h.merge(a.id, x5.id)
	check(a.pts == 6 and a.realm == 1 and a.skills.has("kiem.a") and a.skills.has("kiem.b"), "Hợp 5 lần → Trúc Cơ, tự nhận bị động mới (đủ 2 bị động)")
	var d = h.make_unit("kiem")
	d.pts = 5
	h.units.append(d)
	h.merge(a.id, d.id)
	check(a.pts == 11 and a.realm == 2, "Thêm 5 lần (tu vi 11) → Kết Đan")
	var lk1 = h.make_unit("loi")
	var lk2 = h.make_unit("loi")
	lk1.skills = {"loi.a": 1}
	lk2.skills = {"loi.b": 1}
	h.units.append_array([lk1, lk2])
	check(lk1.realm == 0 and lk1.skills.size() == 1, "Luyện Khí có sẵn 1 bị động")
	var gd = Game.new(15)
	var all_heal := true
	for i in 20:
		if gd.make_unit("dan").skills != {"dan.a": 1}:
			all_heal = false
	check(all_heal, "Đan sư luôn khởi đầu với bị động hồi máu Hồi Xuân Đan")
	h.merge(lk1.id, lk2.id)
	check(lk1.realm == 0 and lk1.skills.get("loi.a", 0) == 2 and lk1.skills.get("loi.b", 0) == 1, "Luyện Khí thừa kế bị động khi hợp thành (bị động cũ lên cấp)")

	print("== Xem trước hợp thành")
	var pv = Game.new(12)
	var p1 = pv.make_unit("kiem")
	var p2 = pv.make_unit("kiem")
	var p3 = pv.make_unit("the")
	p1.skills = {"kiem.a": 1}
	p2.skills = {"kiem.b": 1}
	p3.skills = {"the.a": 1}
	p2.pts = 4
	p2.pos = 3.0
	pv.units.append_array([p1, p2, p3])
	var pre_x: Dictionary = pv.merge_preview(p1.id, p3.id)
	check(not pre_x.is_empty() and pre_x.learned == [["the.a", 1]] and pre_x.leveled.is_empty() and pre_x.d_hp == 24, "Xem trước: khác môn → học Bất Hoại Thể Lv1 (+24 máu)")
	check(Game.merge_preview_lines(pre_x).has("Học Bất Hoại Thể Lv1 (+24 máu)"), "Xem trước khác môn: dòng 'Học … Lv1'")
	var pre: Dictionary = pv.merge_preview(p1.id, p2.id)
	check(pre.pts_from == 1 and pre.pts_to == 5 and pre.pct_to == 100 and pre.left == 1, "Xem trước: tu vi 1→5, +100%, còn 1 lần")
	check(pre.learned == [["kiem.b", 1]] and pre.leveled == [["kiem.a", 2]] and pre.d_atk == 6 and pre.move_to_field and pre.learn_active == "", "Xem trước: học 1 bị động, 1 bị động lên cấp, đứng vào chỗ trên sân")
	check(Game.merge_preview_lines(pre).has("Nhất Kiếm Phá → Lv2 (+4 công)"), "Xem trước: dòng 'Nhất Kiếm Phá → Lv2 (+4 công)'")
	check(not "\n".join(Game.merge_preview_lines(pre_x)).contains("không thừa kế"), "Không còn dòng 'không thừa kế bị động'")
	check(p1.pts == 1 and pv.get_unit(p2.id) != null and not pv.first_merge_used, "Xem trước không đổi trạng thái")
	pv.merge(p1.id, p2.id)
	check(p1.pts == pre.pts_to and p1.realm == pre.realm_to and is_equal_approx(p1.pos, 3.0), "Xem trước khớp kết quả hợp thật")
	var p4 = pv.make_unit("kiem")
	pv.units.append(p4)
	var pre2: Dictionary = pv.merge_preview(p1.id, p4.id)
	check(pre2.realm_to == 1 and pre2.learn_active != "" and Game.merge_preview_lines(pre2)[1].begins_with("Đột phá Trúc Cơ"), "Xem trước báo đột phá Trúc Cơ và chủ động mới")
	var g6 = Game.new(21)
	var tu = g6.units[0]
	tu.pts = 6
	tu.realm = 1
	g6.wave = 1
	var bt6 = g6.begin_battle()
	bt6.run_to_end()
	check(bt6.units[0].act and bt6.vfx.any(func(v): return v.kind == "act_the"), "Trúc Cơ thi triển kĩ năng chủ động trong trận")

	print("== Cấp kĩ năng")
	var gsk = Game.new(31)
	var one_passive := true
	for sk in VK.SECT_KEYS:
		for i in 8:
			var nu = gsk.make_unit(sk)
			if nu.skills.size() != 1 or int(nu.skills.values()[0]) != 1 or not String(nu.skills.keys()[0]).begins_with(sk + "."):
				one_passive = false
	check(one_passive, "Đệ tử mới: đúng 1 bị động môn mình, cấp 1")
	check(gsk.make_unit("dan").skills == {"dan.a": 1}, "Đan sư mới có Hồi Xuân Đan cấp 1")
	# cùng môn: mọi bị động người nhận +1 cấp, bị động chỉ người bị hợp có thì học ở cấp của người đó
	var sa = gsk.make_unit("the")
	var sb = gsk.make_unit("the")
	sa.skills = {"the.a": 2, "loi.a": 1}
	sb.skills = {"the.a": 1, "the.b": 3}
	gsk.units.append_array([sa, sb])
	gsk.merge(sa.id, sb.id)
	check(sa.skills == {"the.a": 3, "loi.a": 2, "the.b": 3}, "Cùng môn: bị động người nhận +1 cấp, học bị động người bị hợp ở cấp của họ")
	# khác môn: học bị động môn người bị hợp có cấp cao nhất (hòa → a), giữ môn
	var ca = gsk.make_unit("the")
	ca.skills = {"the.a": 1}
	var cd1 = gsk.make_unit("loi")
	cd1.skills = {"loi.a": 1, "loi.b": 1}
	gsk.units.append_array([ca, cd1])
	gsk.merge(ca.id, cd1.id)
	check(ca.sect == "the" and ca.skills == {"the.a": 1, "loi.a": 1}, "Khác môn: học Định Thân Phù Lv1 (hòa cấp → a), giữ môn Thể")
	var cd2 = gsk.make_unit("loi")
	cd2.skills = {"loi.a": 1}
	gsk.units.append(cd2)
	gsk.merge(ca.id, cd2.id)
	check(ca.skills.get("loi.a", 0) == 2 and ca.skills.get("the.a", 0) == 1, "Khác môn lần 2 cùng loại → Định Thân Phù Lv2")
	var cd3 = gsk.make_unit("kiem")
	cd3.skills = {"kiem.a": 1, "kiem.b": 2}
	gsk.units.append(cd3)
	gsk.merge(ca.id, cd3.id)
	check(ca.skills.get("kiem.b", 0) == 1 and not ca.skills.has("kiem.a"), "Khác môn: chọn bị động cấp cao nhất của người bị hợp")
	# công thức chỉ số
	var st_t = gsk.make_unit("the")
	st_t.skills = {"the.a": 2}
	st_t.pts = 3
	check(is_equal_approx(gsk.u_max_hp(st_t), (48.0 + 48.0) * gsk.pts_mult(st_t)), "Máu = (48 + 24×2) × hệ số tu vi")
	var st_k = gsk.make_unit("kiem")
	st_k.skills = {"kiem.a": 1}
	st_k.pts = 2
	check(is_equal_approx(gsk.u_dmg(st_k), (VK.SECT.kiem.dmg + 4.0) * gsk.pts_mult(st_k)), "Công = (công môn + 4) × hệ số tu vi")
	st_k.skills = {"kiem.a": 1, "the.b": 2, "loi.a": 1, "dan.b": 1}
	check(is_equal_approx(gsk.u_armor(st_k), 6.0) and is_equal_approx(gsk.u_dmg(st_k), (VK.SECT.kiem.dmg + 5.0) * gsk.pts_mult(st_k)), "Thủ cộng dồn (4+1+1), không nhân tu vi; bị động khác môn vẫn cộng công")
	var st_d = gsk.make_unit("dan")
	st_d.skills = {"dan.a": 2}
	check(is_equal_approx(gsk.u_heal(st_d), 14.0) and is_equal_approx(gsk.u_max_hp(st_d), 54.0), "Hồi Xuân Đan Lv2: hồi 6+4×2, máu +24")
	# bị động khác môn: chỉ cộng chỉ số, không có hiệu ứng riêng
	var ft = gsk.make_unit("the")
	ft.skills = {"loi.a": 1}
	check(not Game.has_skill(ft, "a") and Game.skill_level(ft, "loi.a") == 1 and is_equal_approx(gsk.u_armor(ft), 1.0), "Thể tu có Định Thân Phù (bản chung): có thủ, has_skill(a) không tính bị động Lôi")
	var fl = gsk.make_unit("loi")
	fl.skills = {"loi.b": 1, "the.a": 1}
	check(not Game.has_skill(fl, "a") and Game.has_skill(fl, "b"), "has_skill xét bị động môn mình")
	# trong trận: thủ trừ thẳng, tối thiểu 1
	var ga = Game.new(32)
	ga.units[0].skills = {"the.b": 1}
	var ba = ga.begin_battle()
	check(is_equal_approx(ba.units[0].armor, 2.0), "Đơn vị trong trận mang thủ")
	# Trúc Cơ: thêm bị động môn mình còn thiếu ở cấp 1
	var gt = Game.new(33)
	var tcu = gt.make_unit("kiem")
	tcu.skills = {"kiem.a": 3, "the.a": 1}
	tcu.pts = 5
	var tcd = gt.make_unit("loi")
	tcd.skills = {"loi.b": 1}
	gt.units.append_array([tcu, tcd])
	gt.merge(tcu.id, tcd.id)
	check(tcu.realm == 1 and tcu.skills == {"kiem.a": 3, "the.a": 1, "loi.b": 1, "kiem.b": 1}, "Trúc Cơ: nhận bị động môn mình còn thiếu ở cấp 1")

	print("== Tông Môn Chiêu Mộ")
	var g2 = Game.new(9)
	g2.stones = 1
	g2.spin()
	check(g2.stones == 1 and g2.grid.is_empty(), "Thiếu linh thạch không khai quẻ")
	var g5 = Game.new(13)
	var st5: int = g5.stones
	check(not g5.has_method("chuyen_linh_can"), "Không còn Chuyển linh căn")
	print("== Chỉ còn máu (không còn lá chắn)")
	var gk = Game.new(16)
	gk.units[0].skills = {"the.b": 1} # Kim Chung Tráo
	var bk = gk.begin_battle()
	check(not bk.units[0].has("sh") and not bk.units[0].has("dr") and is_equal_approx(bk.units[0].armor, 2.0), "Kim Chung Tráo Lv1: 2 thủ, không có lá chắn / giảm %")
	var hp_k: float = bk.units[0].hp
	bk.hit({"el": bk.units[0].el, "is_unit": false}, bk.units[0], 8.0)
	check(is_equal_approx(hp_k - bk.units[0].hp, 6.0), "Thể tu có Kim Chung Tráo (2 thủ) nhận 6 thay vì 8")
	hp_k = bk.units[0].hp
	bk.hit({"el": bk.units[0].el, "is_unit": false}, bk.units[0], 2.0)
	check(is_equal_approx(hp_k - bk.units[0].hp, 1.0), "Thủ 2, đòn 2 → vẫn mất tối thiểu 1")
	var gh = Game.new(17)
	var dn = gh.recruit("dan")
	dn.skills = {"dan.a": 1, "dan.b": 1}
	var k2 = gh.recruit("kiem")
	var bh = gh.begin_battle()
	for x in bh.units:
		if x.sect != "dan":
			x.hp = x.max_hp * 0.5
	bh.step()
	var healed := 0
	for x in bh.units:
		if x.sect != "dan" and x.hp > x.max_hp * 0.5 + 0.01:
			healed += 1
	check(healed == 2, "Hộ Tâm Đan: một lần hồi cho 2 người")
	check(not FileAccess.get_file_as_string("res://data/skill_tree.json").contains("shield"), "Cây kĩ năng không còn lá chắn")
	var gcc = Game.new(14, {"choose_starter_el": true})
	check(VK.KHAC[gcc.units[0].el] == VK.wave_els(1)[0], "Căn Cốt: Thể tu khởi đầu khắc yêu đợt 1")
	g5.veins = 10
	g5.boi_linh_mach()
	check(g5.veins == 12 and g5.stones == st5 - 2, "Bồi linh mạch tốn 2 linh thạch")
	check(g5.qi_need() == 2, "Khí vận cần 2 lần trượt")
	g5.relics.append("luyen")
	check(g5.qi_need() == 1, "Luyện Hư Đỉnh: Khí vận chỉ cần 1 lần trượt")
	var cascade_ok := true
	var cap_ok := true
	for sd in range(1, 301):
		var gc = Game.new(sd)
		gc.stones = 999
		for k in 12:
			gc.spin()
			if gc.steps.size() > 3:
				cap_ok = false
			for si in gc.steps.size() - 1:
				var st: Dictionary = gc.steps[si]
				var nx: Array = gc.steps[si + 1].grid
				# rơi theo từng cột: ô còn lại giữ thứ tự và dồn xuống đáy cột, ô mới ở trên
				for cc in 3:
					var surv := []
					for r in 3:
						if not st.cells.has(r * 3 + cc):
							surv.append(st.grid[r * 3 + cc])
					var nnew: int = 3 - surv.size()
					for j in surv.size():
						if nx[(nnew + j) * 3 + cc] != surv[j]:
							cascade_ok = false
	check(cascade_ok, "Rơi theo cột: ô còn lại dồn xuống đúng thứ tự, ô mới ở trên")
	check(cap_ok, "Tối đa 2 lần combo mỗi lần khai quẻ")
	# 8 đường: hàng, cột, chéo đều chiêu mộ; mỗi đường một đệ tử
	var gl = Game.new(5)
	check(gl.line_hits(["kiem", "the", "loi", "kiem", "dan", "the", "kiem", "loi", "dan"]) == [3], "Cột trái toàn Kiếm → trúng đường cột 0")
	check(gl.line_hits(["loi", "the", "kiem", "dan", "loi", "the", "kiem", "dan", "loi"]) == [6], "Chéo chính toàn Lôi → trúng đường chéo")
	check(gl.line_hits(["kiem", "kiem", "kiem", "kiem", "kiem", "kiem", "kiem", "kiem", "kiem"]).size() == 8, "Bàn toàn Kiếm → trúng cả 8 đường")
	check(gl.line_hits(["tap", "tap", "tap", "the", "kiem", "loi", "dan", "the", "kiem"]).is_empty(), "Tạp khí không bao giờ trúng")
	check(Game.line_cells([0, 3]) == [0, 1, 2, 3, 6], "Ô của hàng trên + cột trái (ô góc tính một lần)")
	gl.stones = 999
	var u0: int = gl.units.size()
	var multi_ok := true
	for k in 200:
		var before: int = gl.units.size()
		gl.stones = 99 # Tam Tài kẹp linh thạch về giới hạn → nạp lại mỗi lần để lần khai quẻ nào cũng chạy
		gl.spin()
		var n_rec := 0
		for st in gl.steps:
			n_rec += st.recruits.size()
			if st.recruits.size() != st.hits.size():
				multi_ok = false
		if gl.units.size() - before != n_rec:
			multi_ok = false
	check(multi_ok and gl.units.size() > u0, "Mỗi đường trúng chiêu mộ đúng một đệ tử")

	print("== Một sơn môn")
	var g3 = Game.new(3)
	g3.wave = 3
	var b3 = g3.begin_battle()
	check(b3.q.size() == 6, "Đợt 3 gộp 4 Phong hồ + 2 Thạch quy")
	check(b3.units.size() == 1 and is_equal_approx(b3.units[0].pos, 5.0) and b3.units[0].row == 1, "Trận dùng vị trí & hàng của đệ tử")

	print("== Cây kĩ năng")
	var mt = Meta.new("")
	mt.dao_van = 100
	check(not mt.can_unlock("kim.linh_kho"), "Chưa mở Tụ Bảo thì không mở Linh Khố")
	check(mt.unlock("kim.tu_bao") and mt.unlock("kim.linh_kho"), "Mở theo thứ tự")
	check(not mt.can_unlock("kim.dai_dien"), "Đại thành cần cả hai nút tầng 2")
	mt.unlock("tho.dia_mach")
	mt.unlock("moc.can_cot")
	mt.unlock("moc.ngo_tinh")
	var g4 = Game.new(5, mt.mods())
	check(g4.stones == 9 and g4.stone_cap == 14, "Tụ Bảo + Linh Khố: 9 linh thạch, giới hạn 14")
	check(g4.veins == 22 and g4.vein_max == 22, "Địa Mạch: linh mạch 22")
	var m1 = g4.make_unit("loi")
	var m2 = g4.make_unit("loi")
	g4.units.append_array([m1, m2])
	var mpre: Dictionary = g4.merge_preview(m1.id, m2.id)
	g4.merge(m1.id, m2.id)
	check(m1.pts == 3 and mpre.pts_to == 3, "Ngộ Tính: lần hợp thành đầu +1 tu vi (xem trước tính cả thưởng)")
	mt.reset_tree()
	check(mt.owned.size() == 1 and mt.dao_van == 100, "Tẩy Tủy hoàn đủ Đạo Vận")

	print("== Tái lập")
	var r1 = play(42, {})
	var r2 = play(42, {})
	check(JSON.stringify(r1.stats) == JSON.stringify(r2.stats) and r1.veins == r2.veins and r1.wave == r2.wave, "Cùng seed cùng kết quả")

	print("== Bot đơn giản trên 200 seed")
	var wins := 0
	var merges := 0
	var tc := 0
	for s in range(1, 201):
		var r = play(s, {})
		if r.result == "win":
			wins += 1
		merges += r.stats.merges
		if r.units.any(func(u): return u.realm >= 1):
			tc += 1
	print("  cây trống — tỷ lệ thắng: ", wins / 200.0, " · hợp thành TB/ván: ", merges / 200.0, " · ván có Trúc Cơ: ", tc / 200.0)
	var full = Meta.new("")
	full.dao_van = 999
	var changed := true
	while changed:
		changed = false
		for n in full.tree.nodes:
			if full.unlock(n.id):
				changed = true
	var wins2 := 0
	for s in range(1, 201):
		if play(s, full.mods()).result == "win":
			wins2 += 1
	print("  cây đầy (%d nút) — tỷ lệ thắng: %s" % [full.owned.size(), wins2 / 200.0])

	print("FAILS: ", fails)
	quit(1 if fails > 0 else 0)


## Bot đơn giản: khai quẻ hết linh thạch, hợp thành cùng môn, học công pháp, đệ tử tự ra sân.
func play(s: int, m: Dictionary):
	var G = Game.new(s, m)
	var guard := 0
	while G.phase != "end" and guard < 50:
		guard += 1
		if G.phase == "relic":
			for r in ["tu", "luyen", "bat"]:
				if not G.relics.has(r):
					G.pick_relic(r)
					break
			continue
		while G.stones >= G.spin_cost() and G.stones > 0:
			G.spin()
		var merged := true
		while merged:
			merged = false
			for u in G.units:
				for o in G.units:
					if u.id != o.id and G.can_merge(u.id, o.id) and u.pts >= o.pts:
						G.merge(u.id, o.id)
						merged = true
						break
				if merged:
					break
		# đệ tử tự ra sân khi chiêu mộ (không còn Tàng Kinh Các): bot giữ nguyên chỗ đứng
		var bt = G.begin_battle()
		bt.run_to_end()
		G.finish_wave(bt.over)
	return G
