extends SceneTree
## Dock bằng chuột thật: chọn thẻ, Hồ sơ, Thống kê, Tự sắp xếp, xem hồ sơ trong trận.
## Chạy: godot --headless --path godot -s res://tests/dock_test.gd

const Game = preload("res://scripts/game.gd")

var main
var f := 0
var fails := 0
var cap := Game.MAX_UNITS_BASE


func check(cond: bool, name: String) -> void:
	if not cond:
		fails += 1
		print("  FAIL ", name)
	elif OS.has_environment("VK_VERBOSE"):
		print("  PASS ", name)


func _initialize() -> void:
	Game.STARTER_UNIT = true
	root.size = Vector2i(1440, 810)
	main = load("res://main.tscn").instantiate()
	main.meta = load("res://scripts/meta.gd").new("") # không đọc/ghi hồ sơ thật
	main.run_path = ""
	root.add_child(main)


func click(c: Control) -> void:
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = root.get_final_transform() * c.get_global_rect().get_center()
		ev.global_position = ev.position
		root.push_input(ev)


func esc() -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.pressed = pressed
		root.push_input(ev)


func btn_named(at: Node, text: String) -> Button:
	for b in at.find_children("*", "Button", true, false):
		if b.text == text:
			return b
	return null


func team(n: int) -> void:
	main.G.units.clear()
	for i in n:
		var u = main.G.make_unit(["the", "kiem", "loi", "dan"][i % 4])
		main.G.units.append(u)
		main.G.place(u.id, 1.0 + i % 5, i % 3)
	main.G.sel = -1
	main.render_play()


## Thẻ nằm gọn trong dock và không chờm lên khung yêu.
func cards_fit() -> bool:
	var area: Rect2 = main.dock_wrap.get_global_rect()
	return main.roster_row.get_children().all(func(c):
		var r: Rect2 = c.get_global_rect()
		return r.end.x <= area.end.x - main.END_W + 1.0 and r.position.y >= area.position.y and r.end.y <= area.end.y)


func _process(_d: float) -> bool:
	f += 1
	var G = main.G
	match f:
		5:
			main.start_run()
			team(5)
		10:
			check(main.roster_row.get_child_count() == 6, "5 thẻ và ô Còn 2 chỗ")
			check(cards_fit(), "5 thẻ vừa dock")
			check(main.bview.scale.x > 1.0, "Sân được phóng ngay lần dựng đầu")
			click(main.roster_row.get_child(1))
		14:
			check(G.sel == G.units[1].id, "Bấm thẻ thì chọn đệ tử")
			click(btn_named(main.char_box, main.Txt.t("ui.char.profile")))
		18:
			check(main.side == "char" and main.stage_panes["char"].visible and not main.stage_panes.recruit.visible, "Hồ sơ mở trong khung phải")
			click(main.roster_row.get_child(1))
		22:
			check(G.sel == -1 and main.side == "" and main.stage_panes.recruit.visible, "Bỏ chọn thì đóng Hồ sơ, về mục trước")
			click(main.stats_btn)
		26:
			check(main.side == "stats" and main.stage_panes.stats.visible, "Nút Thống kê mở cuộn thống kê")
			main._toggle_side("forms")
			check(main.side == "forms" and main.stage_panes.forms.visible and main.forms_list.get_child_count() == 7, "Cuộn Thế trận chú thích đủ 7 thế")
			click(main.stage_btns.shop)
		30:
			check(main.side == "" and main.stage_tab == "shop" and main.stage_panes.shop.visible, "Bấm phướn thì rời Thống kê")
			main._set_dock_tab("recruit")
			team(3)
			G.sel = G.units[0].id
			main.render_play()
			var gone: int = G.sel
			var had: int = G.stones
			var gain: int = G.discard_gain(G.units[0])
			click(btn_named(main.char_box, main.Txt.t("ui.char.discard", {"n": gain})))
			check(G.get_unit(gone) != null, "Bấm Giải tán lần đầu chỉ hỏi lại")
			click(btn_named(main.char_box, main.Txt.t("ui.char.discard_ask", {"n": gain})))
			check(G.get_unit(gone) == null and G.units.size() == 2 and G.stones == had + gain, "Nút Giải tán ở dock: bỏ đệ tử, nhận linh thạch")
			Game.MAX_UNITS_BASE = 10
			team(10)
		34:
			check(main.roster_row.columns == 5 and main.roster_row.get_child_count() == 10 and cards_fit(), "10 thẻ hai hàng, vừa dock")
			Game.MAX_UNITS_BASE = cap
			main.render_play()
		38:
			check(main.btn_go.disabled and main.roster_fit.visible, "Vượt giới hạn: khoá Vào trận, có nút Tự sắp xếp")
			click(main.roster_fit)
		42:
			check(G.over_cap() == 0 and not main.roster_fit.visible, "Tự sắp xếp đưa đội về giới hạn")
			team(4)
			main.btn_go.pressed.emit()
			check(main.bview.battle != null, "Vào trận")
		60:
			main.dock_tween.custom_step(2.0)
			main.stage_tween.custom_step(2.0)
			main.bview.battle.units[1].hp = 5.0
			main._tick_roster()
			check(not main.char_box.visible and main.roster_scroll.position.x < 30.0, "Giao chiến: hàng thẻ giãn hết bề ngang")
			click(main.roster_row.get_child(2))
		64:
			check(G.sel == G.units[2].id and main.side == "char" and not main.stage_btns.shop.visible, "Trong trận bấm thẻ thì xem Hồ sơ")
			check(btn_named(main.char_body, main.Txt.t("ui.char.discard", {"n": int(G.discard_gain(G.units[2]))})) == null, "Trong trận Hồ sơ chỉ đọc")
			esc()
		68:
			check(main.side == "", "Esc đóng Hồ sơ")
			main.stage_tween.custom_step(2.0)
			check(not main.stage.visible, "Đóng xong khung phải trượt ra")
			main._toggle_side("stats")
			main.bview.skip()
	if f > 68 and f < 5000 and main.bview.battle != null and main.bview.battle.over != "":
		f = 5000
	if f == 5005:
		check(main.side == "", "Hết trận thì đóng cuộn đang mở")
		check(main.foe_note.visible and main.foe_note.text != "", "Khung yêu ghi kết quả đợt")
		print("FAILS: ", fails)
		quit(1 if fails > 0 else 0)
		return true
	if f == 4999:
		print("FAILS: trận không kết thúc")
		quit(1)
		return true
	return false
