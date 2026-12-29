extends SceneTree
## Chạy: godot --headless --path godot -s res://tests/stage_test.gd
## Khung phải bằng chuột thật: ba phướn, mua đan rồi đột phá, thương nhân tự mở một lần, khoá khi quay, trượt khi vào trận.

const Meta = preload("res://scripts/meta.gd")

var main
var f := 0
var fails := 0


func check(cond: bool, name: String) -> void:
	if not cond:
		fails += 1
		print("  FAIL ", name)
	elif OS.get_environment("VK_VERBOSE") != "":
		print("  PASS ", name)


func _initialize() -> void:
	preload("res://scripts/game.gd").STARTER_UNIT = true
	preload("res://scripts/shop.gd").MERCHANT_SKIP = 0.0 # thương nhân chắc chắn ghé
	main = load("res://main.tscn").instantiate()
	main.meta = Meta.new("") # không đụng hồ sơ người chơi
	root.add_child(main)


func click_at(p: Vector2) -> void:
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = root.get_final_transform() * p
		ev.global_position = ev.position
		root.push_input(ev)


func click(c: Control) -> void:
	click_at(c.get_global_rect().get_center())


## Nút giá của hàng thứ i trên kệ đang mở.
func price_btn(i: int) -> Button:
	return main.shop_list.get_child(i).find_children("*", "Button", true, false).back()


func slot(id: String) -> Dictionary:
	return {"id": id, "sect": "", "sold": false, "free": false}


var swapped := false
var n_units := 0


func _process(_d: float) -> bool:
	f += 1
	var G = main.G
	match f:
		5:
			main.start_run()
			G = main.G
			G.stones = 99
			G.set_pts(G.units[0], 5) # Viên Mãn, chờ Trúc Cơ Đan
			G.sel = G.units[0].id
			G.shop.slots = [slot("truc_co_dan"), slot("hoi_linh_dan")]
			main.render_play()
		10:
			check(main.stage_tab == "recruit" and main.stage_btns.shop.get_node("cham").visible, "Phường Thị có chấm đỏ khi đang cần đan đột phá")
			click(main.stage_btns.shop)
		14:
			check(main.stage_panes.shop.visible and not main.stage_panes.recruit.visible, "Bấm phướn thì mở Phường Thị")
			click(price_btn(0))
		18:
			check(main.get_node_or_null("bay_vao_tui") != null, "Mua đan thì ảnh món bay về phướn Túi")
			check(G.shop.bag.size() == 1 and main.stage_tab == "bag" and main.stage_panes.aim.visible, "Mua đan đột phá thì sang bước chọn người")
			check(main.stage_btns.bag.get_node("cham").visible, "Túi có chấm đỏ khi đan đột phá dùng được ngay")
			click(main.roster_row.get_child(0))
		22:
			check(int(G.units[0].realm) == 1 and G.shop.bag.is_empty(), "Bấm người dùng được thì lên Trúc Cơ")
			main.realm_reveal.cancel()
			G.units[0].choice = []
			G.units[0].boons = []
			G.units[0].swap = []
			G.wave = 3
			G.shop.wave = 3
			G.shop.restock()
			main._set_dock_tab("recruit")
			main.render_play()
		26:
			check(main.stage_tab == "shop" and main.shop_view == "merch", "Thương nhân ghé thì tự mở kệ")
			check(main.bview.banner_t > 0.0 and main.bview.banner_text == main.Txt.t("ui.shop.merchant_here"), "Thương nhân ghé thì có băng chữ trên sân")
			check(main.shop_list.get_child_count() == G.shop.merch.size(), "Kệ thương nhân đủ hàng")
			check(not main.overlay.visible, "Thương nhân không còn là bảng che màn")
			click(main.shop_head.get_child(main.shop_head.get_child_count() - 1))
		30:
			check(main.stage_tab == "recruit", "Bỏ qua thì về Chiêu mộ")
			main.render_play()
			check(main.stage_tab == "recruit", "Cùng đợt không tự mở lại")
			click(main.fold_btn)
			check(main.stage_folded and not main.stage_shown, "Bấm nút ẩn thì khung phải trượt ra")
			main._place_stage(0.0)
			check(not main.stage.visible and main.fold_btn.visible and main.bview.prep_right == main.bview.W, "Ẩn xong thì thấy trọn sân, nút vẫn còn")
			main.render_play()
			check(not main.stage_shown, "Vẽ lại màn không tự mở khung đã ẩn")
			var h := InputEventKey.new()
			h.keycode = KEY_H
			h.pressed = true
			root.push_input(h)
			check(not main.stage_folded and main.stage_shown, "Phím H hiện lại khung")
			click(main.fold_btn)
			main._set_dock_tab("recruit")
			check(not main.stage_folded and main.stage_shown, "Mở một mục thì khung hiện lại")
			main._place_stage(1.0)
			main.do_spin()
			check(main.fold_btn.disabled, "Đang quay thì khoá nút ẩn")
			check(main.rolling and main.stage_btns.shop.disabled and main.btn_go.disabled, "Đang quay thì khoá phướn và Vào trận")
			click(main.stage_btns.shop)
		34:
			check(main.stage_tab == "recruit", "Đang quay bấm phướn không đổi mục")
			main.start_run()
			check(not main.rolling and not main.spin_btn.disabled and not main.dial.spinning, "Mở ván mới giữa lúc quay thì bàn mở khoá")
			main.G.stones = 99
			main.do_spin()
			check(main.rolling, "Ván mới quay được ngay")
			main.sfx.quick_spin = true
	if f > 34 and f < 5000 and not main.rolling and main.overlay != null and not swapped: # Hoán Cung bằng chuột
		swapped = true
		f = 35
		G.encounter = {}
		G.mods.swap_cell = true
		G.rerolls_used = G.reroll_max() # hết Cải vận vẫn chọn được cung để đổi
		G.grid = ["the", "the", "kiem", "loi", "dan", "the", "tap", "kiem", "loi"]
		G.hits = []
		main.render_play()
		n_units = G.units.size()
		click(main.swap_btn)
		check(main.swap_on, "Bấm Hoán Cung thì vào lượt chọn hai ô")
		click(main.cells[2].pc)
		check(main.dial.sel_cell == 2 and main.dial.swap_cells == [1, 4, 5], "Chọn ô thứ nhất thì sáng các ô liền nhau đổi được")
		click(main.cells[5].pc)
		check(main.rolling and G.swap_used and G.units.size() > n_units and not main.swap_on, "Bấm ô thứ hai thì đổi chỗ, thành hàng nhận đệ tử")
		check(main.swap_btn.disabled, "Dùng rồi thì khoá nút tới đợt sau")
	elif f > 34 and f < 5000 and not main.rolling and main.overlay != null:
		f = 5000 # quay xong (thời gian tuỳ kết quả)
		check(not main.stage_btns.shop.disabled, "Quay xong thì mở khoá phướn")
		G.units = G.units.slice(0, 1)
		G.encounter = {}
		main.render_play()
		main.start_battle()
		check(main.bview.battle != null, "Vào trận được")
	if f == 4999:
		check(false, "Quay chiêu mộ chạy hết hoạt cảnh")
		f = 6000
	if f > 5000 and f < 6000 and not main.stage.visible:
		f = 6000
		main.bview.battle = null
		main.render_play()
	if f == 5999:
		check(false, "Vào trận thì khung phải trượt ra ngoài")
	if f > 6000 and (is_equal_approx(main.stage_k, 1.0) or f == 7000):
		check(main.stage.visible and main.stage.position.is_equal_approx(main.stage_home), "Hết trận khung phải trở lại đúng chỗ")
		print("FAILS: ", fails)
		quit(1 if fails > 0 else 0)
		return true
	return false
