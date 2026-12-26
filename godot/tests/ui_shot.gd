extends SceneTree
## Chụp các trạng thái màn chơi: godot --path godot --resolution 1920x1080 -s res://tests/ui_shot.gd
## Cuối cùng là bảng `scenes`: đội 1–12 người, dùng đan, Hồ sơ, từng bảng chọn, giao chiến 10 người. Đổi --resolution để xem tỉ lệ màn khác.
## Ảnh ghi vào user://ui_<tên>.png (%APPDATA%\Godot\app_userdata\Vận Kiếp Demo\).

var main
var f := 0
var k
var scenes: Array = [] # [tên ảnh, hàm dựng cảnh]; mỗi cảnh đợi SCENE_WAIT khung rồi chụp
var scene_i := -1
const SCENE_WAIT := 6


func _initialize() -> void:
	preload("res://scripts/game.gd").STARTER_UNIT = true # cảnh chụp dùng Thể tu khởi đầu
	main = load("res://main.tscn").instantiate()
	root.add_child(main)


func snap(name: String) -> void:
	root.get_texture().get_image().save_png("user://ui_%s.png" % name)


func _process(_d: float) -> bool:
	f += 1
	match f:
		10:
			main.start_run()
			var G = main.G
			k = G.make_unit("kiem")
			G.units.append(k)
			G.place(k.id, 2.0, 0.5)
			G.sel = -1
			main.render_play()
		16:
			snap("prep_none")
			main.G.sel = main.G.units[0].id
			main.render_play()
		22:
			snap("prep_unit_skill")
			main._set_dock_tab("shop")
		24:
			snap("tab_shop")
			main._set_dock_tab("bag")
		26:
			snap("tab_bag")
			main._set_dock_tab("recruit")
			main.G.sel = -1
			main.render_play()
			# giả lập đang kéo Kiếm tu lên thân Thể tu (viền sáng = sẽ hợp thành)
			var bv = main.bview
			var data := {"unit": k.id, "from_field": true}
			bv.force_drag(data, null)
			bv._can_drop_data(bv.body_rect(main.G.units[0]).get_center(), data)
		30, 31, 32, 33:
			# Godot gọi lại _can_drop_data theo chuột thật; ép lại điểm thả mỗi khung cho tới lúc chụp
			var bv = main.bview
			bv._can_drop_data(bv.body_rect(main.G.units[0]).get_center(), {"unit": k.id, "from_field": true})
		34:
			snap("dragging_merge")
			main.bview.get_viewport().gui_cancel_drag()
		36:
			# giả lập đang kéo Thể tu ra chỗ trống
			var bv = main.bview
			var data := {"unit": main.G.units[0].id, "from_field": true}
			bv.force_drag(data, null)
			bv._can_drop_data(Vector2(bv.xp(1.5), bv.gy(1.5) - 20), data)
		40:
			snap("dragging")
			main.bview.get_viewport().gui_cancel_drag()
		44:
			main.start_battle()
		110:
			snap("battle")
			main.bview.skip()
		116:
			snap("battle_end")
		124:
			snap("after_battle_stats") # đã về chuẩn bị? nếu chưa thì vẫn là màn hết trận
			main.stats_scope = "run"
			main._render_stats()
		126:
			snap("stats_run")
			# ván mới: chiêu mộ 1 lần rồi chọn cung Đông Bắc để rút lại (vòng vàng quanh cung + nút "Cải vận")
			main.start_run()
			main.G.stones = 99
			main.G.spin()
			main.G.steps = [] # bỏ hoạt cảnh quay: hiện ngay bàn cuối
			main.render_play()
			main._select_cell(2)
		134:
			snap("reroll_select")
			main.do_reroll()
		140:
			snap("reroll_rolling") # chỉ cung được chọn đang nhảy hình
			main.start_run()
			_list_scenes()
	if f > 140 and (f - 141) % SCENE_WAIT == 0:
		if scene_i >= 0:
			snap(scenes[scene_i][0])
		scene_i += 1
		if scene_i >= scenes.size():
			return true
		scenes[scene_i][1].call()
		main.render_play()
	return false


## Đội n người đủ môn, phẩm và tu vi khác nhau.
func team(n: int) -> void:
	var G = main.G
	G.units.clear()
	for i in n:
		var u = G.make_unit(["the", "kiem", "loi", "dan"][i % 4])
		u.q = i % 4
		u.pts = 1 + i % 4
		G.units.append(u)
		G.place(u.id, 5.0 - i % 5, float(i % 3))
	G.sel = -1


func bag(ids: Array) -> void:
	main.G.shop.bag = ids.map(func(id): return {"id": id})


## Đệ tử thứ hai (Kiếm tu) với lượt thẻ đột phá cho sẵn.
func boon(realm: int, kind: String, choice: Array) -> void:
	team(5)
	var u = main.G.units[1]
	u.realm = realm
	u.boons = [{"kind": kind, "realm": realm}]
	u.tk = "kiem.dai_canh"
	u.tk_buffs = [{"id": "cd", "realm": 1}, {"id": "pow", "realm": 1}, {"id": "first_power", "realm": 2}].slice(0, [0, 0, 1, 3][realm])
	u.choice = choice


## Chạy sau khi render_play dựng xong (thanh cuộn cần một khung để biết chiều dài).
func _late(cb: Callable) -> void:
	await process_frame
	await process_frame
	cb.call()


func _list_scenes() -> void:
	var VK = main.VK
	for n in [1, 5, 7, 8, 10, 12]:
		scenes.append(["team_%d" % n, team.bind(n)])
	scenes.append_array([
		["realms", func(): # bốn cảnh giới, mỗi cảnh giới thêm một người Viên Mãn (đủ 7 nấc hoa sen)
			team(8)
			for i in 8:
				var r := i / 2
				var u = main.G.units[i]
				u.realm = r
				u.pts = main.Game.realm_cap(r) if i % 2 == 1 else maxi(1, main.Game.realm_floor(r))
			main.G.sel = main.G.units[7].id],
		["aim", func():
			team(10)
			main.G.set_pts(main.G.units[1], 5)
			bag(["truc_co_dan", "tay_tuy_dan"])
			main._aim_start("truc_co_dan")],
		["profile", func():
			team(5)
			var u = main.G.units[1]
			u.realm = 1
			u.tk_buffs = [{"id": "cd", "realm": 1}]
			u.skills = {}
			for id in VK.PASSIVES.keys().filter(func(id): return String(id).begins_with("kiem.")).slice(0, 4) + ["loi.a"]:
				u.skills[id] = 1
			main.G.sel = u.id
			main.side = "char"],
		["profile_scroll", func(): _late(func(): main.char_scroll.scroll_vertical = 9999)],
		["pick_tk", func():
			main.side = ""
			boon(1, "tk", ["tkh", "tkb:crit", "tks:kiem.luu_tinh"])],
		["pick_passive", boon.bind(1, "pas", ["kiem.lang_ba", "kiem.thanh_lien", "kiem.tru_tien"])],
		["pick_buff_replace", func():
			boon(3, "tk", ["tkh", "tkb:crit"])
			main.render_play()
			main.pick_drop = "tkb:crit"],
		["pick_swap", func():
			team(5)
			var u = main.G.units[1]
			u.skills = {}
			for id in VK.PASSIVES.keys().filter(func(id): return String(id).begins_with("kiem.")).slice(0, 5):
				u.skills[id] = 1
			u.swap = [["dan.a", 1]]],
		["pick_encounter", func():
			team(5)
			main.G.encounter = {"uid": main.G.units[1].id, "options": ["kiem.dai_canh", "kiem.luc_mach"]}],
		["pick_relic", func():
			main.G.encounter = {}
			main.G.wave = 11
			main.G.shop.relic_offer = main.Shop.items().keys().filter(func(id): return main.Shop.item(id).get("kind", "") == "co_vat").slice(0, 4)
			main.G.phase = "relic_pick"],
		["nga_re", func():
			main.G.shop.relic_offer = []
			main.G.wave = 6
			main.G.offer_route()
			main.G.phase = main.G.next_phase()],
		["nga_re_thu", func(): main._toggle_fold()],
		["battle_10", func():
			main.G.route_offer = []
			main.G.shop.relic_offer = []
			main.G.phase = "prep"
			team(10)
			preload("res://scripts/game.gd").MAX_UNITS_BASE = 10
			main.start_battle()
			_late(func(): # khung phải và dock vào chỗ ngay, khỏi chụp lúc đang trượt
				for i in 40:
					main.bview.battle.step()
				main._slide_stage(false, true)
				main.dock_tween.kill()
				main._place_dock(1.0))],
		["battle_10_profile", func():
			main._pick_unit(main.G.units[1].id)
			_late(func(): main._slide_stage(true, true))],
	])
