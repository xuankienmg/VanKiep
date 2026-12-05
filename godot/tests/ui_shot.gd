extends SceneTree
## Chụp các trạng thái màn chơi: godot --path godot --resolution 1920x1080 -s res://tests/ui_shot.gd
## Ảnh ghi vào user://ui_<tên>.png (%APPDATA%\Godot\app_userdata\Vận Kiếp Demo\).

var main
var f := 0
var k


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
			main._set_dock_tab("roster")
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
			return true
	return false
