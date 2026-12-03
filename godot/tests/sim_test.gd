extends SceneTree
## Chạy: godot --headless --path godot -s res://tests/sim_test.gd

const VK = preload("res://scripts/data.gd")
const Game = preload("res://scripts/game.gd")
const Battle = preload("res://scripts/battle.gd")
const Meta = preload("res://scripts/meta.gd")
const Passives = preload("res://scripts/passives.gd")
const Bot = preload("res://tests/bot.gd")

var fails := 0


func check(cond: bool, name: String) -> void:
	if cond:
		print("  PASS ", name)
	else:
		fails += 1
		print("  FAIL ", name)


func _init() -> void:
	print("== Khởi đầu")
	var g0 = Game.new(1)
	check(g0.units.is_empty() and g0.stones == 50 and g0.veins == 10, "Ván mới: không đệ tử, 50 linh thạch, 10 máu")
	check(g0.spin_cost() == 10, "Khai quẻ lần đầu tốn 10")
	g0.spin()
	check(g0.stones == 40 and g0.spin_cost() == 15, "Mỗi lần khai quẻ giá +5")
	Game.STARTER_UNIT = true # các test dưới dùng Thể tu khởi đầu (units[0])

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
	check(gsu.units.size() == 2 and gsu.units.all(func(u): return u.pos >= 0.0), "Mod start_unit: cả hai đệ tử đều trên sân")
	check(is_equal_approx(gsu.units[1].pos, 2.0) and is_equal_approx(gsu.units[1].row, 1.0), "Mod start_unit: đệ tử thêm đứng ở chỗ trống đầu tiên (2,0; 1,0)")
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
	print("== Autobattle: hai bên lao vào nhau")
	var g8 = Game.new(32)
	g8.units[0].pts = 4 # đủ trâu để đỡ cả đợt 1
	g8.units[0].pos = 1.0
	g8.wave = 1
	var b8 = g8.begin_battle()
	var start_pos: float = b8.units[0].pos
	for i in 10:
		b8.step()
	check(b8.units[0].pos > start_pos + 0.5, "Đệ tử tự chạy về phía yêu")
	b8.run_to_end()
	check(b8.over == "win" and g8.veins == 10, "Thắng trận không mất máu")
	var hp_mult_saved: float = Battle.ENEMY_HP_MULT
	Battle.ENEMY_HP_MULT = 1.0 # kiểm tra hành vi di chuyển, không phụ thuộc núm cân bằng
	var g9 = Game.new(33)
	g9.units[0].pos = 1.0
	var k9 = g9.make_unit("kiem")
	g9.units.append(k9)
	g9.place(k9.id, 0.5, 1.0)
	var b9 = g9.begin_battle()
	var u_k = b9.units.filter(func(x): return x.sect == "kiem")[0]
	var u_t = b9.units.filter(func(x): return x.sect == "the")[0]
	for i in 60:
		b9.step()
	var e9 = b9.nearest(u_k, b9.enemies)
	check(e9 == null or b9.dist(u_k, e9) >= u_k.range - 0.2, "Kiếm tu đánh xa: dừng lại ở tầm đánh, không lao sát")
	Battle.ENEMY_HP_MULT = hp_mult_saved
	check(u_t.pos > u_k.pos, "Thể tu cận chiến xông lên trước Kiếm tu")
	var gl0 = Game.new(34)
	gl0.wave = 2
	gl0.units.clear() # trận không có đệ tử
	var bl0 = gl0.begin_battle()
	bl0.run_to_end()
	check(bl0.over == "lose" and bl0.veins_lost == 6 and gl0.veins == 4, "Không có đệ tử: thua ngay, −1 máu mỗi yêu (6)")
	var st0: int = gl0.stones
	var rw0: int = gl0.wave_reward()
	gl0.finish_wave("lose")
	check(gl0.phase != "end" and gl0.wave == 3, "Thua trận còn máu thì sang đợt kế")
	check(rw0 > 0 and gl0.stones == st0 + rw0, "Thua trận còn máu vẫn nhận thưởng linh thạch như thắng")
	var gl1 = Game.new(35)
	gl1.wave = 6
	gl1.units.clear() # trận không có đệ tử
	var bl1 = gl1.begin_battle()
	bl1.run_to_end()
	check(bl1.veins_lost == 5 + 5, "Ma Quân tính 5 máu")
	gl1.finish_wave("lose")
	check(gl1.phase == "end" and gl1.result == "lose", "Thua đợt Ma Quân hoặc hết máu là thua ván")
	var gl2 = Game.new(36, {"block_first_leak": true})
	gl2.units.clear() # trận không có đệ tử
	var bl2 = gl2.begin_battle()
	bl2.run_to_end()
	var gl2n = Game.new(36)
	gl2n.units.clear()
	var bl2n = gl2n.begin_battle()
	bl2n.run_to_end()
	var full_loss: int = bl2n.veins_lost
	check(full_loss > 1 and bl2.veins_lost == ceili(full_loss / 2.0) and gl2.veins == 10 - ceili(full_loss / 2.0), "Hộ Sơn Trận: lần thua đầu chỉ mất nửa máu (làm tròn lên)")
	var bl2b = gl2.begin_battle()
	bl2b.run_to_end()
	check(bl2b.veins_lost == full_loss, "Hộ Sơn Trận: chỉ áp dụng lần thua đầu")
	var ga9 = Game.new(37)
	ga9.units[0].pos = 1.0
	var ba9 = ga9.begin_battle()
	var cds: Array = []
	for i in 200:
		var before_cd: float = ba9.units[0].cd
		ba9.step()
		if ba9.units[0].cd > before_cd + 0.5:
			cds.append(ba9.t)
	check(cds.size() >= 2 and is_equal_approx(cds[1] - cds[0], 1.0 / VK.SECT.the.aspd), "Tốc đánh quyết định khoảng cách giữa hai đòn")

	var gd0 = Game.new(38)
	gd0.units.clear()
	var dd = gd0.make_unit("dan")
	gd0.units.append(dd)
	gd0.place(dd.id, 2.0, 1.0)
	var bd0 = gd0.begin_battle()
	var e_hp_hit := false
	for i in 150:
		bd0.step()
		if bd0.enemies.any(func(e): return e.hp < e.max_hp):
			e_hp_hit = true
			break
	check(VK.SECT.dan.dmg > 0.0 and e_hp_hit, "Đan sư cũng có công và tự đánh yêu")

	print("== Kinh tế")
	var ge = Game.new(50)
	ge.wave = 1
	var s0: int = ge.stones
	ge.finish_wave("win")
	check(ge.stones == s0 + Game.WAVE_REWARD_BASE + Game.WAVE_REWARD_PER * 1, "Thắng đợt 1: + thưởng cơ bản + 1 × thưởng mỗi đợt")
	ge.wave = 5
	s0 = ge.stones
	ge.finish_wave("win")
	check(ge.stones == s0 + Game.WAVE_REWARD_BASE + Game.WAVE_REWARD_PER * 5, "Thắng đợt 5: + thưởng cơ bản + 5 × thưởng mỗi đợt")
	var gw = Game.new(52)
	var rws: Array = []
	for w in range(1, 6):
		gw.wave = w
		rws.append(gw.wave_reward())
	var rising := true
	for i in range(1, rws.size()):
		rising = rising and rws[i] > rws[i - 1]
	check(rising, "Thưởng đợt tăng ngặt theo đợt: %s" % str(rws))
	check(rws[0] >= 10, "Thưởng đợt 1 ≥ 10 (đủ một lần khai quẻ)")
	check(float(rws[4]) >= 2.5 * float(rws[0]), "Thưởng đợt 5 ≥ 2,5 × đợt 1")
	# chuỗi thua gỡ thế
	var gls = Game.new(53)
	gls.veins = 99 # đủ máu để thua nhiều lần
	gls.wave = 1
	var b0: int = gls.stones
	var lt1: int = gls.wave_reward()
	check(gls.wave_end_reward("lose") == lt1, "Thua lần 1: wave_end_reward = thưởng đợt")
	gls.finish_wave("lose")
	check(gls.loss_streak == 1 and gls.stones == b0 + lt1, "Thua lần 1: +thưởng đợt, chuỗi thua 1")
	b0 = gls.stones
	var lt2: int = gls.wave_reward() + Game.LOSS_STREAK_BONUS[1]
	check(gls.wave_end_reward("lose") == lt2, "Thua lần 2: wave_end_reward có phụ thu")
	gls.finish_wave("lose")
	check(gls.loss_streak == 2 and gls.stones == b0 + lt2, "Thua lần 2 liên tiếp: + phụ thu LOSS_STREAK_BONUS[1]")
	b0 = gls.stones
	var lt3: int = gls.wave_reward() + Game.LOSS_STREAK_BONUS[2]
	gls.finish_wave("lose")
	b0 = gls.stones - b0
	check(b0 == lt3, "Thua lần 3: + LOSS_STREAK_BONUS[2]")
	check(gls.loss_streak_bonus(7) == Game.LOSS_STREAK_BONUS[-1] and gls.loss_streak_bonus(0) == 0, "Chuỗi vượt bảng dùng phần tử cuối; chuỗi 0 không phụ thu")
	b0 = gls.stones
	var rw: int = gls.wave_reward()
	check(gls.wave_end_reward("win") == rw, "Thắng: wave_end_reward = thưởng đợt")
	gls.finish_wave("win")
	check(gls.loss_streak == 0 and gls.stones == b0 + rw, "Thắng: chuỗi thua về 0, chỉ nhận thưởng đợt")
	check(gls.stats.lost_waves == 3, "Đếm số đợt thua còn máu")
	# ván kết thúc: không thưởng
	var gend = Game.new(54)
	gend.wave = 6
	var be: int = gend.stones
	check(gend.wave_end_reward("lose") == 0 and gend.wave_end_reward("win") == 0, "Đợt cuối: wave_end_reward = 0")
	gend.finish_wave("lose")
	check(gend.phase == "end" and gend.stones == be, "Thua Ma Quân: hết ván, không cộng linh thạch")
	var gdead = Game.new(55)
	gdead.wave = 2
	gdead.veins = 0
	be = gdead.stones
	gdead.finish_wave("lose")
	check(gdead.phase == "end" and gdead.stones == be, "Hết máu: hết ván, không cộng linh thạch")
	# reset giá khai quẻ mỗi đợt
	for res in ["win", "lose"]:
		var gsr = Game.new(56)
		gsr.veins = 99
		gsr.stones = 999
		gsr.spin()
		gsr.spin()
		check(gsr.spin_cost() > Game.SPIN_BASE, "(%s) đã quay thì giá tăng" % res)
		gsr.finish_wave(res)
		check(gsr.paid_spins == 0 and gsr.spin_cost() == Game.SPIN_BASE, "(%s) hết đợt: giá khai quẻ về %d" % [res, Game.SPIN_BASE])
	var gd2 = Game.new(51)
	var dz = gd2.recruit("kiem")
	dz.pts = 3
	s0 = gd2.stones
	gd2.tan_cong(dz.id)
	check(gd2.stones == s0 + 6, "Phế bỏ: +2 × tu vi")
	var tam_ok := true
	var tam_seen := false
	for sd in range(1, 400):
		var gt3 = Game.new(sd)
		gt3.stones = 999
		var before: int = gt3.stones
		var cost: int = gt3.spin_cost()
		gt3.spin()
		var n_tam := 0
		for st in gt3.steps:
			if st.hits.size() >= Game.TAM_TAI_LINES:
				n_tam += 1
		if n_tam > 0:
			tam_seen = true
			if gt3.stones != before - cost + Game.TAM_TAI_STONES * n_tam:
				tam_ok = false
	check(tam_seen and tam_ok, "Tam Tài: +5 mỗi bước rơi trúng ≥3 đường")

	print("== Phường Thị")
	var Shop = load("res://scripts/shop.gd")
	check(Shop.items().size() == 19 and Shop.item("kiem_y_phu").price == 7, "Nạp items.json")
	var shp_a = Shop.new(77)
	shp_a.restock()
	var shp_b = Shop.new(77)
	shp_b.restock()
	check(shp_a.slots.size() == Shop.SLOTS and JSON.stringify(shp_a.slots) == JSON.stringify(shp_b.slots), "Cùng seed cùng hàng, đủ 4 ô")
	check(shp_a.slots.all(func(x): return Shop.item(x.id).kind != "de_tu" or (x.sect != "" and x.el != "")), "Hàng đệ tử có sẵn môn và linh căn")
	var gs1 = Game.new(70)
	gs1.units.clear()
	var sh = Shop.new(70)
	sh.slots = [{"id": "kiem_y_phu", "sect": "", "el": "", "sold": false}, {"id": "hoi_linh_dan", "sect": "", "el": "", "sold": false}, {"id": "de_tu_tu_vi_3", "sect": "loi", "el": "Thủy", "sold": false}, {"id": "cuong_phong_phu", "sect": "", "el": "", "sold": false}]
	gs1.stones = 20
	check(sh.buy(gs1, 0) and gs1.stones == 13 and sh.slots[0].sold, "Mua trừ đúng linh thạch, ô đánh dấu đã bán")
	check(not sh.buy(gs1, 0), "Ô đã bán không mua lại được")
	check(not sh.buy(gs1, 2), "Thiếu linh thạch không mua được")
	check(is_equal_approx(sh.eff("aspd_pct", "kiem"), 20.0) and is_equal_approx(sh.eff("aspd_pct", "the"), 0.0), "Bùa theo môn chỉ cộng cho môn đó")
	gs1.stones = 100
	check(sh.buy(gs1, 2) and gs1.units.size() == 1 and gs1.units[0].sect == "loi" and gs1.units[0].el == "Thủy" and int(gs1.units[0].pts) == 3, "Mua đệ tử: đúng môn, linh căn, tu vi, ra sân")
	check(sh.buy(gs1, 1) and sh.bag.size() == 1, "Đan dược vào túi")
	sh.bag = [{"id": "hoi_linh_dan"}, {"id": "hoi_linh_dan"}, {"id": "hoi_linh_dan"}]
	sh.slots[1].sold = false
	check(not sh.buy(gs1, 1), "Túi đan tối đa 3")
	gs1.veins = 5
	check(sh.use_pill(gs1, 0) and gs1.veins == 7 and sh.bag.size() == 2, "Hồi Linh Đan +2 máu tông môn")
	gs1.veins = gs1.vein_max
	check(sh.pill_blocked(gs1, 0) and not sh.use_pill(gs1, 0) and sh.bag.size() == 2, "Máu đầy: không dùng được Hồi Linh Đan, đan còn trong túi")
	gs1.veins = 7
	check(sh.buy(gs1, 3) and is_equal_approx(sh.eff("aspd_pct", "the"), 25.0), "Bùa cả đội cộng cho mọi môn")
	sh.on_wave_end()
	check(sh.has_active("cuong_phong_phu"), "Bùa 2 trận: còn sau trận 1")
	sh.on_wave_end()
	check(not sh.has_active("cuong_phong_phu") and sh.has_active("kiem_y_phu"), "Bùa 2 trận hết sau trận 2; bùa vĩnh viễn còn")
	sh.grant("tu_khi_phu")
	for i in 2:
		sh.on_spin()
	check(sh.has_active("tu_khi_phu"), "Bùa 3 lần quay: còn sau 2 lần")
	sh.on_spin()
	check(not sh.has_active("tu_khi_phu"), "Bùa 3 lần quay: hết sau lần 3")
	sh.bag = [{"id": "tay_tuy_dan"}, {"id": "cuong_bao_dan"}]
	check(not sh.use_pill(gs1, 0, -1) and sh.bag.size() == 2, "Tẩy Tủy Đan cần đệ tử, không có thì không mất đan")
	check(sh.use_pill(gs1, 0, gs1.units[0].id) and int(gs1.units[0].pts) == 4, "Tẩy Tủy Đan +1 tu vi")
	check(sh.use_pill(gs1, 0) and is_equal_approx(sh.eff("atk_pct"), 30.0), "Cuồng Bạo Đan: +30% công")
	sh.on_wave_end()
	check(is_equal_approx(sh.eff("atk_pct"), 0.0), "Cuồng Bạo Đan chỉ có hiệu lực 1 trận")
	var sr = Shop.new(5)
	sr.restock()
	var gr2 = Game.new(5)
	gr2.stones = 100
	var c1: int = sr.refresh_cost()
	sr.refresh(gr2)
	var c2: int = sr.refresh_cost()
	sr.refresh(gr2)
	check(c1 == 3 and c2 == 5 and sr.refresh_cost() == 7 and gr2.stones == 92, "Làm mới 3 → 5 → 7")
	sr.restock()
	check(sr.refresh_cost() == 3, "Sang đợt mới giá làm mới về 3")
	var sx = Shop.new(9)
	sx.grant("kiem_y_phu")
	var never := true
	for i in 60:
		sx.restock()
		if sx.slots.any(func(x): return x.id == "kiem_y_phu"):
			never = false
	check(never, "Bùa vĩnh viễn đã có không bày bán lại")
	var gw2 = Game.new(80)
	gw2.units.clear()
	var ku = gw2.recruit("kiem")
	var base_dmg: float = gw2.u_dmg(ku)
	var base_hp: float = gw2.u_max_hp(ku)
	var base_as: float = gw2.u_aspd(ku)
	var base_rg: float = gw2.u_range(ku)
	gw2.shop.grant("huyen_thiet_lenh")
	gw2.shop.grant("thanh_moc_tam")
	gw2.shop.grant("kiem_y_phu")
	check(is_equal_approx(gw2.u_dmg(ku), base_dmg * 1.1) and is_equal_approx(gw2.u_max_hp(ku), base_hp * 1.15) and is_equal_approx(gw2.u_aspd(ku), base_as * 1.2), "Item cộng vào công / máu / tốc đánh")
	var lu = gw2.recruit("loi")
	var lr: float = gw2.u_range(lu)
	gw2.shop.grant("loi_an")
	check(is_equal_approx(gw2.u_range(lu), lr + 1.0) and is_equal_approx(gw2.u_range(ku), base_rg), "Lôi Ấn chỉ cộng tầm cho Lôi phù sư")
	var gsp = Game.new(81)
	var c0: int = gsp.spin_cost()
	gsp.shop.grant("bat_quai_la_ban")
	check(c0 == 10 and gsp.spin_cost() == 7, "Bát Quái La Bàn: −30% giá quay (10 → 7)")
	check(gsp.qi_need() == 2, "Khí vận mặc định 2")
	gsp.shop.grant("luyen_hu_dinh")
	check(gsp.qi_need() == 1, "Luyện Hư Đỉnh: khí vận 1")
	var w0: Dictionary = gsp.sym_weights()
	gsp.shop.active.append({"id": "nhat_mon_phu", "sect": "kiem", "dur": "spins", "left": 3})
	gsp.shop.grant("tu_khi_phu")
	var w1: Dictionary = gsp.sym_weights()
	check(w1.kiem == w0.kiem * 2 and w1.the == w0.the and w1.tap == w0.tap / 2, "Nhất Môn Phù ×2 môn đó, Tụ Khí Phù −50% Tạp khí")
	gsp.stones = 999
	gsp.spin()
	check(gsp.shop.active.filter(func(a): return a.id == "tu_khi_phu")[0].left == 2, "Khai quẻ trừ lượt bùa bàn quay")
	var gtr = Game.new(82)
	gtr.shop.grant("tu_linh_tran")
	gtr.wave = 1
	var st_tr: int = gtr.stones
	gtr.finish_wave("win")
	check(gtr.stones == st_tr + Game.WAVE_REWARD_BASE + Game.WAVE_REWARD_PER * 1 + 3 and gtr.phase == "prep", "Tụ Linh Trận +3 thưởng đợt; không còn màn chọn cổ vật")
	var gsb = Game.new(83, {"start_relic": 1})
	check(gsb.shop.active.size() == 1 and Shop.item(gsb.shop.active[0].id).kind == "co_vat", "Trấn Sơn Chi Bảo: vào ván có 1 cổ vật")
	var ghp = Game.new(84)
	ghp.wave = 2
	var slots_before := JSON.stringify(ghp.shop.slots)
	ghp.finish_wave("win")
	check(JSON.stringify(ghp.shop.slots) != slots_before, "Sang đợt mới cửa hàng đổi hàng")
	var gna = Game.new(5)
	var gnb = Game.new(5)
	gnb.stones = 999
	gnb.shop.slots = [{"id": "de_tu_luyen_khi", "sect": "kiem", "el": "Hỏa", "sold": false}]
	gnb.shop.buy(gnb, 0)
	gna.stones = 999
	gna.spin()
	gnb.spin()
	check(JSON.stringify(gna.steps[0].grid) == JSON.stringify(gnb.steps[0].grid), "Mua đệ tử ở cửa hàng không làm lệch bàn quay")
	var gbt = Game.new(86)
	gbt.stones = 50
	gbt.begin_battle()
	check(not gbt.shop.refresh(gbt) and gbt.stones == 50, "Không làm mới hàng ngoài pha chuẩn bị")
	var snm = Shop.new(87)
	for k in VK.SECT_KEYS:
		if k != "loi":
			snm.active.append({"id": "nhat_mon_phu", "sect": k, "dur": "spins", "left": 3})
	var nm_ok := true
	for i in 80:
		snm.restock()
		for x in snm.slots:
			if x.id == "nhat_mon_phu" and x.sect != "loi":
				nm_ok = false
	snm.active.append({"id": "nhat_mon_phu", "sect": "loi", "dur": "spins", "left": 3})
	for i in 80:
		snm.restock()
		if snm.slots.any(func(x): return x.id == "nhat_mon_phu"):
			nm_ok = false
	check(nm_ok, "Nhất Môn Phù không bày bán lại cho môn đang hiệu lực")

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
	check(a.pts == 6 and a.realm == 1 and a.choice.size() == 3, "Hợp 5 lần → Trúc Cơ, có bảng chọn 3 bị động đang chờ (không tự nhận)")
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
	var seen_dan := {}
	for i in 60:
		for k in gd.make_unit("dan").skills:
			seen_dan[k] = true
	check(seen_dan.size() == 3 and seen_dan.has("dan.a") and seen_dan.has("dan.thanh_tam") and seen_dan.has("dan.bo_de"), "Đan sư mới rút 1 trong 3 bị động Luyện Khí (không còn cố định Hồi Xuân Đan)")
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
	check(pre.pts_from == 1 and pre.pts_to == 5 and pre.pct_to == int(round(Game.PTS_BONUS * 4 * 100)) and pre.left == 1, "Xem trước: tu vi 1→5, +4 × PTS_BONUS, còn 1 lần")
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
	check(VK.pool("dan", "luyen_khi").has(gsk.make_unit("dan").skills.keys()[0]), "Đan sư mới có 1 bị động Luyện Khí của Đan")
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
	check(is_equal_approx(gsk.u_max_hp(st_k), (VK.SECT.kiem.hp + 32.0 + 8.0 + 20.0) * gsk.pts_mult(st_k)) and is_equal_approx(gsk.u_dmg(st_k), (VK.SECT.kiem.dmg + 5.0) * gsk.pts_mult(st_k)), "Không còn thủ: bị động cũ cộng máu; bị động khác môn vẫn cộng công")
	check(is_equal_approx(gsk.u_aspd(st_k), VK.SECT.kiem.aspd) and is_equal_approx(gsk.u_range(st_k), VK.SECT.kiem.range), "Có tốc đánh và tầm đánh")
	var st_d = gsk.make_unit("dan")
	st_d.skills = {"dan.a": 2}
	check(is_equal_approx(gsk.u_heal(st_d), 14.0) and is_equal_approx(gsk.u_max_hp(st_d), 54.0), "Hồi Xuân Đan Lv2: hồi 6+4×2, máu +24")
	# bị động khác môn: chỉ cộng chỉ số, không có hiệu ứng riêng
	var ft = gsk.make_unit("the")
	ft.skills = {"loi.a": 3}
	check(Passives.effects(ft).is_empty() and Game.skill_level(ft, "loi.a") == 3, "Thể tu có Định Thân Phù Lv3 (bản chung): không có hiệu ứng riêng")
	var fl = gsk.make_unit("loi")
	fl.skills = {"loi.a": 3, "the.a": 3}
	check(Passives.effects(fl).size() == 1 and Passives.effects(fl)[0].type == "slow_override", "Lôi phù sư có hiệu ứng bị động môn mình (bản chung Thể tu thì không)")
	# Trúc Cơ: thêm bị động môn mình còn thiếu ở cấp 1
	var gt = Game.new(33)
	var tcu = gt.make_unit("kiem")
	tcu.skills = {"kiem.a": 3, "the.a": 1}
	tcu.pts = 5
	var tcd = gt.make_unit("loi")
	tcd.skills = {"loi.b": 1}
	gt.units.append_array([tcu, tcd])
	gt.merge(tcu.id, tcd.id)
	check(tcu.realm == 1 and tcu.skills == {"kiem.a": 3, "the.a": 1, "loi.b": 1} and tcu.choice.size() == 3, "Trúc Cơ: không tự nhận bị động, có bảng chọn 3 skill")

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
	check(not bk.units[0].has("sh") and not bk.units[0].has("dr") and not bk.units[0].has("armor"), "Không lá chắn, không giảm %, không thủ")
	var hp_k: float = bk.units[0].hp
	bk.hit({"el": bk.units[0].el, "is_unit": false}, bk.units[0], 8.0)
	check(is_equal_approx(hp_k - bk.units[0].hp, 8.0), "Nhận đủ sát thương (không còn thủ)")
	var gh = Game.new(17)
	var dn = gh.recruit("dan")
	dn.skills = {"dan.a": 1, "dan.b": 3}
	var k2 = gh.recruit("kiem")
	var k3 = gh.recruit("kiem")
	var k4 = gh.recruit("kiem")
	for kk in [k2, k3, k4]:
		kk.skills = {}
	var bh = gh.begin_battle()
	for x in bh.units:
		if x.sect != "dan":
			x.hp = x.max_hp * 0.5
	bh.step()
	var healed := 0
	for x in bh.units:
		if x.sect != "dan" and x.hp > x.max_hp * 0.5 + 0.01:
			healed += 1
	check(healed == 2, "Hộ Tâm Đan Lv3: một lần hồi cho 2 người")
	check(not FileAccess.get_file_as_string("res://data/skill_tree.json").contains("shield"), "Cây kĩ năng không còn lá chắn")
	var gcc = Game.new(14, {"choose_starter_el": true})
	check(VK.KHAC[gcc.units[0].el] == VK.wave_els(1)[0], "Căn Cốt: Thể tu khởi đầu khắc yêu đợt 1")
	check(not g5.has_method("boi_linh_mach") and g5.stones == st5, "Không còn Bồi linh mạch")
	check(Game.new(18).veins == 10, "Máu khởi đầu 10")
	check(g5.qi_need() == 2, "Khí vận cần 2 lần trượt")
	g5.shop.grant("luyen_hu_dinh")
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
	print("== Jackpot")
	check(Game.jackpot_pts(1) == 1 and Game.jackpot_pts(2) == 3 and Game.jackpot_pts(3) == Game.TRUC_CO_PTS and Game.jackpot_pts(4) == Game.TRUC_CO_PTS and Game.jackpot_pts(5) == Game.KET_DAN_PTS and Game.jackpot_pts(8) == Game.KET_DAN_PTS, "Bảng jackpot: 1/2/3/4/5+ đường → tu vi 1/3/6/6/11")
	check(Game.jackpot_pts(1, true) == Game.KET_DAN_PTS, "Cả bàn cùng môn → Kết Đan")
	var gj = Game.new(60)
	var uj = gj.recruit("kiem", Game.TRUC_CO_PTS)
	check(uj.realm == 1 and uj.choice.size() == 3 and uj.skills.size() == 1, "Đệ tử Trúc Cơ từ jackpot: có bảng chọn 3 bị động, không tự cấp thêm skill")
	var uk = gj.recruit("loi", Game.KET_DAN_PTS)
	check(uk.realm == 2 and gj.stats.ket_dan.size() == 1, "Đệ tử Kết Đan từ jackpot tính vào thống kê Kết Đan")
	var jp_ok := true
	var multi_seen := false
	for k in 300:
		var gm = Game.new(1000 + k)
		gm.units.clear()
		gm.stones = 999
		var before: int = gm.units.size()
		gm.spin()
		var count := {}
		var full := {}
		var n_rec := 0
		for st in gm.steps:
			if st.recruits.size() != st.recruit_ids.size():
				jp_ok = false
			n_rec += st.recruits.size()
			for li in st.hits:
				var s: String = st.grid[Game.LINES[li][0]]
				count[s] = int(count.get(s, 0)) + 1
			if st.hits.size() == 8:
				full[st.grid[0]] = true
		if gm.units.size() - before != count.size() or n_rec != count.size():
			jp_ok = false
		for s in count:
			if int(count[s]) >= 2:
				multi_seen = true
			var nu = gm.units.filter(func(x): return x.sect == s)
			if nu.size() != 1 or int(nu[0].pts) != Game.jackpot_pts(int(count[s]), full.has(s)):
				jp_ok = false
	check(jp_ok, "Mỗi môn trúng ra đúng 1 đệ tử, tu vi theo tổng số đường (tính combo)")
	check(multi_seen, "Trong 300 lần quay có môn trúng ≥2 đường")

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
	check(g4.stones == 51 and g4.stone_cap == 14, "Tụ Bảo + Linh Khố: 51 linh thạch, giới hạn 14")
	check(g4.veins == 11 and g4.vein_max == 11, "Địa Mạch: linh mạch 11")
	var m1 = g4.make_unit("loi")
	var m2 = g4.make_unit("loi")
	g4.units.append_array([m1, m2])
	var mpre: Dictionary = g4.merge_preview(m1.id, m2.id)
	g4.merge(m1.id, m2.id)
	check(m1.pts == 3 and mpre.pts_to == 3, "Ngộ Tính: lần hợp thành đầu +1 tu vi (xem trước tính cả thưởng)")
	mt.reset_tree()
	check(mt.owned.size() == 1 and mt.dao_van == 100, "Tẩy Tủy hoàn đủ Đạo Vận")

	print("== Cây kĩ năng: nút tài nguyên đã giảm")
	var mm = Meta.new("")
	mm.dao_van = 100
	for id in ["moc.can_cot", "moc.ngo_tinh", "moc.tang_kinh_mo_rong", "moc.song_tu"]:
		mm.unlock(id)
	var gm = Game.new(6, mm.mods())
	check(gm.veins == 11 and gm.vein_max == 11, "Thanh Mộc Hộ Mạch: linh mạch 11")
	check(gm.units.size() == (1 if Game.STARTER_UNIT else 0), "Song Tu: không còn đệ tử khởi đầu thêm")
	check(gm.shop.bag.size() == 1 and gm.shop.bag[0].id == "tay_tuy_dan", "Song Tu: túi đan có sẵn 1 Tẩy Tủy Đan")
	var mk = Meta.new("")
	mk.dao_van = 100
	for id in ["kim.tu_bao", "kim.linh_kho", "kim.thien_co", "kim.dai_dien"]:
		mk.unlock(id)
	var gdd = Game.new(7, mk.mods())
	check(gdd.spin_cost() == 8, "Đại Diễn: lần khai quẻ đầu mỗi đợt −20% (10 → 8)")
	gdd.spin()
	check(gdd.spin_cost() == Game.SPIN_BASE + Game.SPIN_STEP, "Đại Diễn: lần quay sau trong đợt giá đủ")
	gdd.veins = 99
	gdd.finish_wave("lose")
	check(gdd.spin_cost() == 8, "Đại Diễn: sang đợt mới lại được giảm")

	print("== Vfx đòn đánh")
	var gvx = Game.new(91)
	gvx.units.clear()
	var dvx: Dictionary = gvx.recruit("dan", 1, "Thủy")
	dvx.pos = 4.5
	var bvx = gvx.begin_battle()
	var vx_seen_dan := false
	var vx_seen_claw := false
	var vx_dan_ok := true
	var vx_claw_ok := true
	for i in 400:
		bvx.step()
		for v in bvx.vfx:
			if v.kind == "dan":
				vx_seen_dan = true
				vx_dan_ok = vx_dan_ok and v.get("el", "") == "Thủy"
			if v.kind == "claw":
				vx_seen_claw = true
				vx_claw_ok = vx_claw_ok and v.get("el", "") == "Mộc" # đợt 1: yêu lang Mộc
		if bvx.over != "":
			break
	check(vx_seen_dan and vx_dan_ok, "Đan sư đánh thường phát vfx 'dan' mang hành của Đan sư")
	check(vx_seen_claw and vx_claw_ok, "Yêu cào phát vfx 'claw' mang hành của yêu")

	print("== Tái lập")
	var r1 = Bot.play(42, {})
	var r2 = Bot.play(42, {})
	check(JSON.stringify(r1.stats) == JSON.stringify(r2.stats) and r1.veins == r2.veins and r1.wave == r2.wave, "Cùng seed cùng kết quả")

	print("== Bot đơn giản trên 200 seed")
	var wins := 0
	var merges := 0
	var tc := 0
	for s in range(1, 201):
		var r = Bot.play(s, {})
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
		if Bot.play(s, full.mods()).result == "win":
			wins2 += 1
	print("  cây đầy (%d nút) — tỷ lệ thắng: %s" % [full.owned.size(), wins2 / 200.0])

	print("FAILS: ", fails)
	quit(1 if fails > 0 else 0)
