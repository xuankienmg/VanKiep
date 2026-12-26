extends SceneTree
## Dùng đan (chọn đan → chọn đệ tử) và các bảng chọn bắt buộc (giữa màn và trong khung phải), bằng chuột thật.
## Chạy: godot --headless --path godot -s res://tests/aim_test.gd

const Game = preload("res://scripts/game.gd")
const Passives = preload("res://scripts/passives.gd")

var main
var G
var f := 0
var fails := 0
var cards: Array = []
var known := 0 # số bị động có sẵn trước khi đột phá


func check(cond: bool, name: String) -> void:
	if not cond:
		fails += 1
		print("  FAIL ", name)
	elif OS.get_environment("VK_VERBOSE") != "":
		print("  PASS ", name)


func _initialize() -> void:
	Game.STARTER_UNIT = true
	root.size = Vector2i(1440, 810)
	main = load("res://main.tscn").instantiate()
	main.meta = load("res://scripts/meta.gd").new("") # không đụng hồ sơ người chơi
	main.run_path = ""
	root.add_child(main)


func mouse(p: Vector2, press := true) -> void:
	var at: Vector2 = root.get_final_transform() * p
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	root.push_input(mv)
	if not press:
		return
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		root.push_input(ev)


func click(c: Control) -> void:
	mouse(c.get_global_rect().get_center())


func esc() -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.pressed = down
		root.push_input(ev)


## Điểm giữa thân đệ tử u trên màn.
func on_field(u) -> Vector2:
	return main.bview.get_global_transform() * main.bview.body_rect(u).get_center()


func btn_named(at: Node, text: String) -> Button:
	for b in at.find_children("*", "Button", true, false):
		if b.text == text:
			return b
	return null


## Nút của thẻ thứ i: bảng nâng cấp giữa màn, hoặc bảng trong khung phải.
func card(i: int) -> Button:
	if main.mid.visible:
		return main.mid_box.get_child(2).get_child(i).get_child(1)
	var list: Node = main.modal_box.find_children("*", "ScrollContainer", true, false)[0].get_child(0)
	return list.get_child(i).get_child(0)


func open_pane() -> String:
	for k in main.stage_panes:
		if main.stage_panes[k].visible:
			return k
	return ""


func bag(ids: Array) -> void:
	G.shop.bag = ids.map(func(id): return {"id": id})


## Mọi loại thẻ với mọi nội dung có trong dữ liệu, dựng đúng bề rộng cuộn lụa.
func build_all_cards() -> void:
	var holder := VBoxContainer.new()
	holder.size = Vector2(536, 10)
	main.add_child(holder)
	var none := func(): pass
	var u = G.make_unit("the")
	u.realm = 2
	for id in main.VK.PASSIVES:
		cards.append(main._mid_passive(u, none, id, "Môn"))
		cards.append(main._passive_card(u, none, id, main.Txt.t("ui.pick.owned_inherited"), "", 5))
	for tk in main.VK.ACTIVES:
		var h = G.make_unit(String(tk).get_slice(".", 0))
		h.tk = tk
		h.realm = 2
		h.tk_buffs = [{"id": "cd", "realm": 1}, {"id": "crit", "realm": 1}]
		cards.append(main._encounter_card(h, tk))
		h.choice = ["tkh", "tkb:pow", "tkb:area"]
		for c in h.choice:
			if c == "tkh" or main.Actives.buff_ok(tk, c.substr(4), 1):
				cards.append(main._boon_card(h, c, 2, none))
	for id in main.Shop.items():
		if main.Shop.item(id).get("kind", "") == "co_vat":
			cards.append(main._relic_card(id, none))
	for c in cards:
		if is_equal_approx(c.custom_minimum_size.x, main.MID_W):
			c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		holder.add_child(c)


func check_all_cards() -> void:
	var worst := ""
	var tall := 0.0
	var tall_mid := 0.0
	for c in cards:
		var r: Rect2 = c.get_global_rect()
		if is_equal_approx(c.custom_minimum_size.x, main.MID_W): # thẻ dọc giữa màn: 3 thẻ cạnh nhau, tự rộng đúng MID_W
			tall_mid = maxf(tall_mid, c.get_combined_minimum_size().y)
		else:
			tall = maxf(tall, r.size.y)
		if r.size.x > 536.5:
			worst = "thẻ rộng %d" % r.size.x
		for t in c.find_children("*", "", true, false):
			if t is RichTextLabel and (t.get_content_height() > t.size.y + 1.0 or not r.grow(1).encloses(t.get_global_rect())):
				worst = t.get_parsed_text()
			elif t is Label and t.get_visible_line_count() < t.get_line_count():
				worst = t.text
	check(cards.size() > 100 and worst == "", "Không thẻ nào cắt chữ: " + worst)
	check(tall <= 380.0, "Thẻ dài nhất vẫn nằm gọn trong cuộn lụa (%d)" % tall)
	check(tall_mid > 0.0 and tall_mid <= 640.0, "Thẻ nâng cấp dài nhất vừa màn 810 (%d)" % tall_mid)
	cards[0].get_parent().queue_free()


func _process(_d: float) -> bool:
	f += 1
	match f:
		5:
			main.start_run()
			G = main.G
			G.units.clear()
			for s in [["the", 5.0, 0.0], ["kiem", 3.0, 2.0], ["dan", 1.0, 1.0]]:
				var u = G.make_unit(s[0])
				u.pts = 3
				G.units.append(u)
				G.place(u.id, s[1], s[2])
			known = G.units[0].skills.size()
			G.set_pts(G.units[0], 5) # Viên Mãn, chờ Trúc Cơ Đan
			G.sel = -1
			G.stones = 99
			G.shop.slots = [{"id": "truc_co_dan", "sect": "", "sold": false, "free": false}]
			main._set_dock_tab("shop")
			main.render_play()
		10:
			click(main.shop_list.get_child(0).find_children("*", "Button", true, false).back())
		14:
			check(G.shop.bag.size() == 1 and open_pane() == "aim" and main.aim_pill == "truc_co_dan", "Mua đan đột phá có người dùng được: vào thẳng bước chọn người")
			check(main.bview.aim[G.units[0].id] == "" and main.bview.aim[G.units[1].id] != "", "Sân đánh dấu người dùng được và lý do")
			check(main.aim_hover == G.units[0].id, "Xem trước sẵn người dùng được")
			check(main.bview._get_drag_data(main.bview.body_rect(G.units[1]).get_center()) == null, "Đang chọn người thì không kéo được")
			mouse(on_field(G.units[1]), false)
		18:
			check(main.aim_hover == G.units[1].id and not main.aim_bad, "Rê chuột trên sân thì xem trước người đó")
			click(main.roster_row.get_child(2))
		22:
			check(G.shop.bag.size() == 1 and open_pane() == "aim" and main.aim_bad and int(G.units[2].realm) == 0, "Bấm người không hợp: không mất đan, vẫn ở bước chọn")
			mouse(on_field(G.units[1]))
		26:
			check(G.shop.bag.size() == 1 and main.aim_hover == G.units[1].id and G.sel == -1, "Bấm người không hợp trên sân cũng vậy")
			esc()
		30:
			check(open_pane() == "bag" and main.aim_pill == "" and G.shop.bag.size() == 1 and main.bview.aim.is_empty(), "Esc: về túi, giữ đan")
			click(btn_named(main.bag_item, main.Txt.t("ui.bag.aim")))
		34:
			check(open_pane() == "aim", "Nút Chọn người")
			click(main.stage_btns.recruit)
		38:
			check(open_pane() == "recruit" and main.aim_pill == "" and G.shop.bag.size() == 1, "Đổi mục thì hủy, giữ đan")
			main._open_breakthrough(G.units[0].id)
		42:
			check(open_pane() == "aim" and main.aim_hover == G.units[0].id, "Nhãn Đột phá mở bước chọn người đó")
			mouse(on_field(G.units[0]))
		46:
			check(int(G.units[0].realm) == 1 and G.shop.bag.is_empty() and main.overlay.visible, "Bấm người hợp lệ trên sân thì đột phá ngay, chặn thao tác khi diễn cảnh")
			main.realm_reveal.cancel()
			main.realm_reveal.finished.emit()
		50:
			check(main.mid.visible and not main.pick_open and main.mid_box.get_child(2).get_child_count() == 3, "Bảng nâng cấp: 3 thẻ giữa màn")
			var mid_r: Rect2 = main.mid_box.get_parent().get_global_rect() # cả khung lớn
			check(mid_r.size.y <= 810 and mid_r.get_center().distance_to(main.size / 2.0) < 2.0, "Bảng nâng cấp nằm giữa và gọn trong màn cao 810")
			check(main.mid_box.get_child(1).text.contains(main.Txt.t("ui.pick.step1", {"realm": main.VK.realm_name(1)})), "Đầu bảng ghi lượt 1 trên 2")
			check(main.btn_go.disabled, "Còn thẻ thì khoá Vào trận")
			main.start_battle()
			check(main.bview.battle == null, "Còn thẻ thì không vào trận được")
			click(main.roster_row.get_child(1)) # bảng giữa màn che hàng thẻ
		54:
			check(G.sel == G.units[0].id and main.mid.visible, "Bảng giữa màn chặn bấm xuyên xuống dưới")
			check(String(Game.boon_head(G.units[0]).kind) == "tk", "Lượt 1 là tuyệt kĩ")
			var c := card(0)
			click(c)
			c.pressed.emit() # nhấn kép
		58:
			check(main.mid.visible and String(Game.boon_head(G.units[0]).kind) == "pas" and G.units[0].skills.size() == known, "Nhấn kép chỉ tính một lần, sang lượt 2")
			click(card(1))
		62:
			check(G.units[0].skills.size() == known + 1 and open_pane() == "bag" and main.stage_btns.shop.visible, "Đủ hai lượt thì bảng đóng")
			check(not main.btn_go.disabled, "Chọn xong thì vào trận được")
			bag(["tay_tuy_dan", "hoi_linh_dan", "tay_tuy_dan"])
			G.veins = G.vein_max - 1
			main._aim_start("tay_tuy_dan")
			main.render_play()
		66:
			click(main.roster_row.get_child(1))
		70:
			check(int(G.units[1].pts) == 4 and open_pane() == "aim" and G.shop.bag.size() == 2, "Còn viên cùng loại thì ở lại bước chọn")
			click(main.roster_row.get_child(1))
		74:
			check(int(G.units[1].pts) == 5 and open_pane() == "bag" and main.aim_pill == "", "Hết viên thì về túi")
			click(btn_named(main.bag_item, main.Txt.t("ui.bag.use")))
		78:
			check(G.veins == G.vein_max and G.shop.bag.is_empty(), "Đan cả tông môn: bấm Dùng là có tác dụng ngay")
			bag(["ket_dan_dan"])
			main._open_bag()
			main.render_play()
			var b := btn_named(main.bag_item, main.Txt.t("ui.bag.aim"))
			check(b != null and b.disabled, "Không ai dùng được thì khoá nút")
			# đủ hai tăng lực: chọn thẻ rồi chọn cái cũ để thay
			var u = G.units[1]
			G.set_pts(u, 5)
			u.realm = 1
			u.tk_buffs = [{"id": "cd", "realm": 1}, {"id": "pow", "realm": 1}, {"id": "first_power", "realm": 2}]
			u.boons = [{"kind": "tk", "realm": 2}]
			u.choice = ["tkb:crit", "tkh"]
			main.render_play()
		82:
			click(card(0))
		86:
			check(main.pick_drop == "tkb:crit" and G.units[1].tk_buffs.size() == 3 and G.units[1].choice.size() == 2, "Đủ ba tăng lực: hỏi bỏ cái nào")
		90:
			click(btn_named(main.mid_box, main.Txt.t("ui.pick.back")))
		94:
			check(main.pick_drop == "" and main.mid.visible, "Quay lại bảng thẻ")
			click(card(0))
		98:
			click(card(1))
		102:
			check(G.units[1].tk_buffs.map(func(x): return x.id) == ["cd", "crit", "first_power"] and open_pane() == "bag", "Thay đúng tăng lực đã chọn")
			# giữ hoặc thay bị động
			var v = G.units[2]
			v.skills = {}
			for id in main.VK.PASSIVES.keys().filter(func(k): return String(k).begins_with("dan.")).slice(0, 5):
				v.skills[id] = 1
			v.swap = [["kiem.a", 1]]
			main.render_play()
		106:
			check(open_pane() == "pick" and G.sel == G.units[2].id, "Bảng giữ/thay bị động, dock chọn đúng người")
			var foot: Button = main.modal_box.get_child(main.modal_box.get_child_count() - 1)
			check(main.modal_box.get_global_rect().encloses(foot.get_global_rect()), "Nút Giữ như cũ luôn nằm trong cuộn lụa")
			for t in main.modal_box.get_children():
				check(not t is Label or t.get_visible_line_count() == t.get_line_count(), "Đầu bảng không bị cắt: " + str(t.get("text")))
			check(not main.stage_btns.shop.visible and main.btn_go.disabled and not main.overlay.visible, "Bảng khung phải: ẩn phướn, khoá Vào trận, không che màn")
			check(main.bview.no_merge and main.bview.merge_candidate(main.bview.body_rect(G.units[1]).get_center(), G.units[2].id) == null, "Còn lựa chọn thì không hợp thành")
			main._pick_unit(G.units[1].id)
			check(G.sel == G.units[1].id and open_pane() == "pick", "Vẫn xem được đệ tử khác khi đang chọn")
			main._toggle_side("char")
			check(open_pane() == "char" and main.char_body.get_child(0).get_child_count() == 3, "Hồ sơ lúc này chỉ xem, không có nút giải tán")
			main._toggle_side("char")
		108:
			click(main.modal_box.get_child(main.modal_box.get_child_count() - 1))
		110:
			check(G.units[2].swap.is_empty() and not G.units[2].skills.has("kiem.a") and open_pane() == "bag", "Giữ như cũ")
			G.shop.relic_offer = ["kiem_y_phu", "phong_hanh_ngoc", "tran_ky"].filter(func(id): return main.Shop.items().has(id))
			G.phase = "relic_pick"
			main.render_play()
		114:
			check(main.mid.visible and not main.pick_open and main.mid_box.get_child(2).get_child_count() == G.shop.relic_offer.size(), "Cổ vật sau boss: thẻ dọc giữa màn")
			var loot_r: Rect2 = main.mid_box.get_parent().get_global_rect()
			check(loot_r.size.y <= 810 and loot_r.get_center().distance_to(main.size / 2.0) < 2.0, "Bảng cổ vật nằm giữa và gọn trong màn cao 810")
			check(main.btn_go.disabled, "Chưa chọn cổ vật thì khoá Vào trận")
			click(card(0))
		118:
			check(G.shop.relics.has("kiem_y_phu") and G.phase == "prep" and not main.overlay.visible and open_pane() == "bag", "Nhận cổ vật")
			build_all_cards()
		124:
			check_all_cards()
			print("FAILS: ", fails)
			quit(1 if fails > 0 else 0)
			return true
	return false
