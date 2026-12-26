extends SceneTree
## Ngã rẽ lộ trình: dữ liệu đường, chọn đường, thưởng, lưu ván, bot.
## Chạy: godot --headless --path godot -s res://tests/route_test.gd

const VK = preload("res://scripts/data.gd")
const Game = preload("res://scripts/game.gd")
const Routes = preload("res://scripts/routes.gd")
const Relics = preload("res://scripts/relics.gd")
const Shop = preload("res://scripts/shop.gd")
const RunSave = preload("res://scripts/run_save.gd")
const Bot = preload("res://tests/bot.gd")
const PlayUI = preload("res://scripts/play_ui.gd")

var fails := 0


func check(cond: bool, name: String) -> void:
	if not cond:
		fails += 1
		print("  FAIL ", name)
	elif OS.get_environment("VK_VERBOSE") != "":
		print("  PASS ", name)


func _init() -> void:
	TranslationServer.set_locale("vi")
	test_data()
	test_pick()
	test_reward()
	test_save()
	test_bot()
	test_ui_data()
	print("FAILS: ", fails)
	quit(1 if fails > 0 else 0)


func test_data() -> void:
	print("== Dữ liệu đường")
	check(Routes.legs().size() == 2, "Hai chặng")
	check(Routes.leg_at(3) == 0 and Routes.leg_at(6) == 1 and Routes.leg_at(4) == -1, "Chặng bắt đầu ở đợt 3 và 6")
	check(Routes.leg_ending(5) == 0 and Routes.leg_ending(9) == 1 and Routes.leg_ending(10) == -1, "Chặng kết thúc ở đợt 5 và 9")
	check(Routes.options(0) == ["phong_lam", "thach_coc"] and Routes.options(1) == ["hac_nha_linh", "u_minh_dam"], "Bốn đường")
	check(Routes.options(-1).is_empty() and not Routes.has("khong_co"), "Không có chặng / đường lạ")
	var base: Array = VK.WAVES.duplicate(true)
	for leg in 2:
		var from := int(Routes.legs()[leg].from)
		var to := int(Routes.legs()[leg].to)
		for id in Routes.options(leg):
			check(Routes.route(id).waves.size() == to - from + 1, "%s đủ đợt" % id)
			var ws := Routes.with_route(VK.WAVES, id)
			for w in range(1, VK.WAVES.size() + 1):
				if w < from or w > to:
					check(ws[w - 1] == VK.WAVES[w - 1], "%s không đụng đợt %d" % [id, w])
					continue
				var seen := {}
				var n := 0
				var hp := 0.0
				for g in ws[w - 1]:
					check(VK.ENEMY.has(g[0]) and VK.ENEMY_ROLE.has(g[0]) and not VK.is_boss(g[0]), "%s đợt %d: loài hợp lệ" % [id, w])
					var key := "%s/%d" % [g[0], VK.group_phase(g)]
					check(not seen.has(key), "%s đợt %d: trùng nhóm %s" % [id, w, key])
					seen[key] = true
					n += VK.group_count(g, w)
					hp += VK.group_count(g, w) * float(VK.ENEMY[g[0]].hp)
				check(n <= 22, "%s đợt %d: %d con, tối đa 22" % [id, w, n])
				var old := 0.0
				for g in VK.WAVES[w - 1]:
					old += VK.group_count(g, w) * float(VK.ENEMY[g[0]].hp)
				check(absf(hp / old - 1.0) <= 0.1, "%s đợt %d: máu %d so với %d, lệch quá 10%%" % [id, w, hp, old])
	check(VK.WAVES == base, "VK.WAVES không bị sửa")


## Ván đứng ở ngã rẽ trước đợt w (3 hoặc 6).
func at_fork(w: int, mods := {}, s := 7):
	var g = Game.new(s, mods)
	g.wave = w - 1
	g.finish_wave("win")
	return g


func test_pick() -> void:
	print("== Chọn đường")
	var g = Game.new(7)
	check(g.waves == VK.WAVES and g.phase == "prep", "Đầu ván: đợt gốc, không có ngã rẽ")
	g = at_fork(3)
	check(g.wave == 3 and g.phase == "route_pick" and g.route_offer == ["phong_lam", "thach_coc"], "Thắng đợt 2 thì tới ngã rẽ")
	var stones: int = g.stones
	check(not g.can_begin_battle(), "Chưa chọn thì không vào trận")
	g.spin()
	check(g.stones == stones and g.units.is_empty(), "Chưa chọn thì không chiêu mộ")
	g.shop.slots = [{"id": "hoi_linh_dan", "sect": "", "sold": false, "free": false}]
	check(not g.shop.can_buy(g, 0), "Chưa chọn thì không mua")
	check(not g.pick_route("khong_co") and not g.pick_route("u_minh_dam"), "Từ chối đường lạ và đường của chặng khác")
	check(g.pick_route("thach_coc") and g.phase == "prep" and g.can_begin_battle(), "Chọn xong về pha chuẩn bị")
	check(not g.pick_route("phong_lam") and g.routes_taken == {0: "thach_coc"}, "Nhấn kép không đổi đường")
	check(g.waves[2] == [["quy", 2], ["lang", 1, 1]] and g.waves[5] == VK.WAVES[5], "Chỉ thay đợt của chặng")
	check(Game.new(8).waves == VK.WAVES, "Ván khác vẫn là đợt gốc")
	g.recruit("the")
	var b = g.begin_battle()
	check(b.q.size() == 4 and b.q.filter(func(s): return s.type == "quy").size() == 3, "Trận ra đúng yêu của đường")
	var h = at_fork(3)
	h.pick_route("thach_coc")
	check(h.begin_battle().q == b.q, "Cùng seed, cùng đường: cùng hàng đợi yêu")
	g.veins = 9
	g.finish_wave("lose")
	check(g.wave == 3 and g.phase == "prep" and g.waves[2][0][0] == "quy", "Thua: đánh lại, giữ đường")
	Game.ROUTES_ON = false
	check(at_fork(3).phase == "prep", "Tắt núm thì không có ngã rẽ")
	Game.ROUTES_ON = true


## Ván đã chọn đường id, vừa thắng đợt cuối của chặng.
func after_leg(id: String, setup := Callable()):
	var leg := Routes.leg_of(id)
	var g = at_fork(int(Routes.legs()[leg].from))
	g.pick_route(id)
	if setup.is_valid():
		setup.call(g)
	g.wave = int(Routes.legs()[leg].to)
	g.finish_wave("win")
	return g


func bag_ids(g) -> Array:
	return g.shop.bag.map(func(s): return s.id)


func test_reward() -> void:
	print("== Thưởng cuối chặng")
	var plain = Game.new(7) # cùng seed, không có đường: linh thạch nền để so
	plain.wave = 5
	plain.finish_wave("win")
	var base: int = plain.stones - Game.new(7).stones

	var g = after_leg("phong_lam")
	check(bag_ids(g) == ["truc_co_dan"] and g.phase == "route_pick", "Phong Lâm: 1 Trúc Cơ Đan rồi tới ngã rẽ hai")
	g.pick_route("u_minh_dam")
	g.wave = 5
	g.finish_wave("win")
	check(bag_ids(g) == ["truc_co_dan"], "Mỗi chặng trả thưởng một lần")

	g = after_leg("thach_coc")
	var offer: Array = g.shop.relic_offer.duplicate()
	check(g.phase == "relic_pick" and offer.size() == 2 and offer.all(func(id): return Relics.tier_of(id) == 0), "Thạch Cốc: 2 cổ vật Phàm khí")
	check(not g.pick_route("hac_nha_linh"), "Chưa nhận thưởng thì chưa chọn đường")
	check(g.choose_relic(offer[0]) and g.phase == "route_pick", "Nhận cổ vật xong mới tới ngã rẽ hai")

	g = after_leg("hac_nha_linh")
	check(g.shop.relic_offer.size() == 3 and g.shop.relic_offer.all(func(id): return Relics.tier_of(id) == 1), "Hắc Nha Lĩnh: 3 cổ vật Linh khí")
	g.choose_relic(g.shop.relic_offer[0])
	check(g.phase == "prep" and g.wave == 10, "Hết chặng hai thì tới boss, không còn ngã rẽ")
	check(g.shop.relic_src == "route", "Nguồn thưởng: đường")
	g.finish_wave("win")
	check(g.phase == "relic_pick" and g.shop.relic_src == "boss", "Thắng boss sau thưởng đường: nguồn thưởng là boss")
	check(bag_ids(after_leg("u_minh_dam")) == ["tay_tuy_dan", "tay_tuy_dan"], "U Minh Đàm: 2 Tẩy Tủy Đan")

	var lost = at_fork(3)
	lost.pick_route("phong_lam")
	lost.wave = 5
	lost.veins = 9
	lost.finish_wave("lose")
	check(lost.shop.bag.is_empty(), "Thua đợt cuối chặng thì chưa có thưởng")

	var before := [0]
	var price := int(Shop.item("truc_co_dan").price)
	g = after_leg("phong_lam", func(x):
		for i in x.shop.bag_max():
			x.shop.bag.append({"id": "hoi_linh_dan"})
		before[0] = x.stones)
	check(not bag_ids(g).has("truc_co_dan") and g.stones - before[0] == base + price, "Túi đầy: đổi đan ra linh thạch")
	g = after_leg("phong_lam", func(x):
		x.trials = {"kn.pills": true}
		before[0] = x.stones)
	check(g.shop.bag.is_empty() and g.stones - before[0] == base + price, "Vô Đan Kiếp: đổi đan ra linh thạch")
	g = after_leg("thach_coc", func(x):
		for id in Relics.ids_of_tier(0):
			x.shop.relics.add(id)
		before[0] = x.stones)
	check(g.shop.relic_offer.is_empty() and g.stones - before[0] >= Game.ROUTE_NO_RELIC and g.phase == "route_pick", "Hết cổ vật đúng bậc: nhận linh thạch")
	check(g.log_lines.has("Thưởng chặng: nhận %d linh thạch." % Game.ROUTE_NO_RELIC), "Hết cổ vật đúng bậc: nhật ký ghi đúng số linh thạch")


func test_save() -> void:
	print("== Lưu ở ngã rẽ")
	var g = after_leg("phong_lam")
	var r = RunSave.unpack(RunSave.pack(g))
	check(r != null and r.phase == "route_pick" and r.route_offer == g.route_offer and r.waves == g.waves, "Mở lại đúng bảng chọn")
	for x in [g, r]:
		x.pick_route("u_minh_dam")
	check(RunSave.pack(g) == RunSave.pack(r), "Chọn tiếp cho cùng kết quả")
	var d: Dictionary = bytes_to_var(RunSave.pack(g))
	d.game.routes_taken = {0: "duong_da_xoa"}
	check(RunSave.unpack(var_to_bytes(d)) == null, "Đường không còn trong game thì bỏ bản lưu")


func test_bot() -> void:
	print("== Bot đi từng đường")
	for pick in [[0, 0], [1, 1]]:
		Bot.ROUTE_PICK = pick
		var deepest := 0
		for s in 4:
			var g = Bot.play(s + 1, {"start_stones": 300})
			check(g.phase == "end", "Bot chơi hết ván, không kẹt ở ngã rẽ (seed %d)" % (s + 1))
			for leg in g.routes_taken:
				check(g.routes_taken[leg] == Routes.options(leg)[pick[leg]], "Bot đi đúng đường được đặt")
			deepest = maxi(deepest, g.routes_taken.size())
		check(deepest > 0, "Có ván tới ngã rẽ")
	Bot.ROUTE_PICK = [0, 0]


func test_ui_data() -> void:
	print("== Dữ liệu bảng chọn")
	var g = at_fork(3)
	var info := PlayUI.route_info(g, "thach_coc")
	check(info.waves.size() == 3 and info.waves[0].wave == 3 and info.waves[0].groups[0].type == "quy" and info.waves[0].groups[0].count == 3, "Số yêu thật từng đợt")
	check(info.loss == 7, "Mất tối đa = số yêu của đợt đông nhất: %d" % info.loss)
	g.surge = 1.3
	check(PlayUI.route_info(g, "thach_coc").loss > 7, "Tính theo yêu triều")
	g.surge = 1.0
	check(PlayUI.must_pick(g) and PlayUI.go_state(g, false).enabled, "Nút Vào trận thành nút mở bảng chọn đường")
	var pill := String(PlayUI.route_info(g, "phong_lam").reward)
	g.trials = {"kn.pills": true}
	var cash := String(PlayUI.route_info(g, "phong_lam").reward)
	check(cash != pill and cash.contains(str(int(Shop.item("truc_co_dan").price))), "Vô Đan Kiếp: thẻ ghi linh thạch")
	g.pick_route("thach_coc")
	check(PlayUI.wave_groups(3, null, 1.0, g.waves)[0].type == "quy", "Khung yêu đọc đợt của ván")
	check(PlayUI.wave_groups(3, g.begin_battle())[0].type == "quy", "Trong trận đọc đợt của ván")
