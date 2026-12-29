extends SceneTree
## Bảng chọn đường bằng chuột thật: hiện 2 thẻ, thu lại xem đội (vẫn khoá mọi thao tác), mở lại, chọn; mở lại ván lưu; Admin nhảy đợt.
## Chạy: godot --headless --path godot -s res://tests/route_ui_test.gd

const Meta = preload("res://scripts/meta.gd")
const Game = preload("res://scripts/game.gd")
const RunSave = preload("res://scripts/run_save.gd")
const PATH := "user://test_route_run.dat"
const TIMEOUT_F := 6000 # lỗi giữa chừng thì chuỗi await dừng hẳn: tự thoát

var main
var f := 0
var fails := 0


func check(cond: bool, name: String) -> void:
	if not cond:
		fails += 1
		print("  FAIL ", name)
	elif OS.has_environment("VK_VERBOSE"):
		print("  PASS ", name)


func new_main() -> void:
	main = load("res://main.tscn").instantiate()
	main.meta = Meta.new("") # không đọc/ghi hồ sơ thật
	main.run_path = PATH
	root.add_child(main)


func _initialize() -> void:
	Game.STARTER_UNIT = true
	preload("res://scripts/shop.gd").MERCHANT_SKIP = 0.0 # thương nhân chắc chắn ghé ở đợt 3, 6
	RunSave.erase(PATH)
	new_main()
	_run()


func _process(_d: float) -> bool:
	f += 1
	if f == TIMEOUT_F:
		print("FAILS: bài dừng giữa chừng")
		quit(1)
	return false


## Chờ n khung và cho khung phải trượt xong.
func settle(n := 4) -> void:
	for i in n:
		await process_frame
		if main.stage_tween != null and main.stage_tween.is_valid():
			main.stage_tween.custom_step(2.0)


func mouse(at: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	ev.pressed = pressed
	ev.position = at
	ev.global_position = ev.position
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func click_at(at: Vector2) -> void:
	mouse(at, true)
	mouse(at, false)


func click(c: Control) -> void:
	click_at(c.get_global_rect().get_center())


## Kéo từ a tới b (toạ độ sân) bằng chuột thật; mỗi khung một nhịp, vì đích thả được tính theo khung.
func drag(a: Vector2, b: Vector2) -> void:
	var tf: Transform2D = main.bview.get_global_transform()
	mouse(tf * a, true)
	var last := tf * a
	for i in range(1, 7):
		var at := (tf * a).lerp(tf * b, i / 6.0)
		var ev := InputEventMouseMotion.new()
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT
		ev.position = at
		ev.global_position = ev.position
		ev.relative = at - last
		last = at
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await process_frame
	mouse(tf * b, false)


func key(code: Key) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.pressed = pressed
		root.push_input(ev, true)


func body(u) -> Vector2:
	return main.bview.body_rect(u).get_center()


func cards() -> Array:
	return main.mid_box.find_children("duong_*", "Button", true, false)


## Bảng thẻ đường đang hiện giữa màn.
func shown() -> bool:
	return main.overlay.visible and main.mid.visible and cards().size() == 2


## Hai thẻ bằng cỡ, cân giữa màn, không tràn ra ngoài.
func check_layout(name: String) -> void:
	var a: Rect2 = cards()[0].get_global_rect()
	var b: Rect2 = cards()[1].get_global_rect()
	var view: Rect2 = main.get_global_rect()
	check(absf((a.position.x + b.end.x) / 2.0 - view.get_center().x) < 2.0 and a.size.is_equal_approx(b.size), name + ": hai thẻ cân giữa màn (%s, %s)" % [a, b])
	check(view.encloses(main.mid_box.get_parent().get_global_rect()), name + ": bảng nằm gọn trong màn (%s)" % main.mid_box.get_parent().get_global_rect())


func btn_named(at: Node, text: String) -> Button:
	for b in at.find_children("*", "Button", true, false):
		if b.text == text:
			return b
	return null


## Ba Thể tu đứng xa nhau (hợp được với nhau).
func team() -> void:
	var G = main.G
	G.units.clear()
	for i in 3:
		var u = G.make_unit("the")
		G.units.append(u)
		G.place(u.id, 1.0 + 1.5 * i, 1.0)
		main.bview.summon_fx.show_unit(u.id)
	G.sel = -1
	main.render_play()


## Trạng thái đội và túi tiền: thao tác bị khoá thì không được đổi.
func snapshot() -> String:
	var G = main.G
	return str([G.units.map(func(u): return [u.id, u.pos, u.row, u.pts]), G.stones, G.shop.bag, G.shop.slots, G.shop.relics.owned, G.wave_spins])


func _run() -> void:
	await settle(1)
	root.size = Vector2i(1440, 810) # đặt trong _initialize thì bị cửa sổ headless trả về 64×64: kéo-thả sai toạ độ
	await settle()
	main.start_run()
	team()
	main.G.stones = 500
	main._toggle_fold()
	await settle(30)
	await _test_controls()
	main.stage_folded = false
	main.G.wave = 2
	main.G.finish_wave("win")
	main.render_play()
	await settle(8)
	await _test_locked()
	await _test_reload()
	await _test_pick()
	await _test_admin()
	await _test_reward_chain()
	RunSave.erase(PATH)
	print("FAILS: ", fails)
	quit(1 if fails > 0 else 0)


## Đối chứng: cùng thao tác chuột ở pha chuẩn bị thì có tác dụng.
func _test_controls() -> void:
	var G = main.G
	var u = G.units[0]
	var x: float = u.pos
	await drag(body(u), body(u) + Vector2(45, 0))
	await settle(30)
	check(u.pos != x, "Đối chứng: pha chuẩn bị kéo được chỗ đứng")
	await drag(body(G.units[2]), body(G.units[1]))
	await settle(30)
	check(G.units.size() == 2, "Đối chứng: pha chuẩn bị kéo hợp thành được")
	G.sel = G.units[1].id
	main.render_play()
	main._toggle_side("char")
	await settle()
	var drop := btn_named(main.char_body, main.Txt.t("ui.char.discard", {"n": int(G.discard_gain(G.units[1]))}))
	check(drop != null, "Đối chứng: pha chuẩn bị có nút tán công")
	if drop != null:
		click(drop) # lần đầu chỉ hỏi lại
		await settle()
		check(G.units.size() == 2, "Đối chứng: bấm tán công lần đầu chỉ hỏi lại")
		click(drop)
	await settle()
	check(G.units.size() == 1, "Đối chứng: pha chuẩn bị tán công được")
	main.side = ""
	team()
	await settle(30)


func _test_locked() -> void:
	var G = main.G
	check(G.phase == "route_pick" and main.pick_open and cards().size() == 2, "Ngã rẽ hiện 2 thẻ")
	check(shown() and not main.stage.visible and not main.fold_btn.disabled, "Thẻ hiện giữa màn, khung phải ẩn, thu lại được")
	check(main.stage_btns.values().all(func(b): return not b.visible), "Ẩn phướn chiêu mộ, Phường Thị, túi")
	check_layout("Đợt 3")
	key(KEY_H)
	await settle(30)
	check(main.stage_folded and not main.overlay.visible and not main.stage.visible and main.pick_open and main.bview.no_merge, "Thu bảng: vẫn khoá hợp thành")
	key(KEY_H)
	await settle()
	check(not main.stage_folded and shown(), "Phím H mở lại bảng")
	click(btn_named(main.mid_box, main.Txt.t("ui.route.view_team")))
	await settle(30)
	check(main.stage_folded and not main.overlay.visible, "Nút Xem đội thu bảng")

	var was := snapshot()
	await drag(body(G.units[0]), body(G.units[0]) + Vector2(45, 0))
	await settle()
	check(snapshot() == was, "Thu bảng: không kéo đổi chỗ được")
	await drag(body(G.units[2]), body(G.units[1]))
	await settle()
	check(snapshot() == was, "Thu bảng: không kéo hợp thành được")
	click(main.roster_row.get_child(0))
	await settle()
	check(G.sel == G.units[0].id and main.stage_folded, "Thu bảng: vẫn chọn được đệ tử để xem")
	click(main.roster_row.get_child(1))
	await settle()
	check(snapshot() == was, "Bấm thẻ thứ hai chỉ đổi người đang xem")
	click(btn_named(main.char_box, main.Txt.t("ui.char.profile")))
	await settle()
	check(main.side == "char" and main.stage_panes["char"].visible, "Xem được Hồ sơ")
	check(btn_named(main.char_body, main.Txt.t("ui.char.discard", {"n": int(G.discard_gain(G.get_unit(G.sel)))})) == null, "Hồ sơ không có nút tán công")
	main._discard_sel()
	check(snapshot() == was, "Không tán công được")
	key(KEY_ESCAPE)
	await settle(30)
	check(main.side == "" and main.stage_folded, "Esc đóng Hồ sơ, bảng vẫn thu")
	var u = G.units[0] # có sẵn đan và người Viên Mãn: ở pha chuẩn bị thì cả ba lệnh dưới đều có tác dụng
	G.set_pts(u, Game.TRUC_CO_PTS)
	G.shop.bag.append({"id": "truc_co_dan"})
	check(G.bottleneck(u) and int(u.realm) == 0, "Có người Viên Mãn chờ đột phá")
	was = snapshot()
	main.do_spin()
	main._open_breakthrough(u.id)
	main._use_pill(0, u.id)
	await settle()
	check(snapshot() == was and int(u.realm) == 0 and not main.overlay.visible and not main.rolling and main.stage_folded, "Không chiêu mộ, đột phá, dùng đan được")
	G.shop.bag.clear()
	G.set_pts(u, 1)
	check(main.foe_note.visible and not main.foe_box.visible and main.foe_note.text == main.Txt.t("ui.route.unknown"), "Chưa chọn đường thì khung yêu chưa báo yêu")
	check(not main.btn_go.disabled and main.btn_go.text == main.Txt.t("ui.route.open"), "Nút Vào trận thành nút Chọn đường")
	click(main.btn_go)
	await settle(8)
	check(not main.stage_folded and shown() and main.bview.battle == null, "Bấm thì mở lại bảng, không vào trận")
	main._toggle_side("stats")
	await settle()
	check(not main.overlay.visible and main.stage.visible and main.stage_panes.stats.visible, "Mở Thống kê thì thẻ đường nhường chỗ")
	click(main.btn_go)
	await settle(8)
	check(main.side == "" and shown(), "Đang xem Thống kê, bấm Chọn đường thì về bảng")


## Tắt game ở ngã rẽ rồi mở lại: bảng hiện ngay.
func _test_reload() -> void:
	main.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	main.free()
	new_main()
	await settle()
	check(main.G != null and main.G.phase == "route_pick", "Ván lưu ở ngã rẽ mở lại đúng pha")
	main.resume_run()
	await settle(8)
	check(main.pick_open and shown(), "Mở lại ván: bảng hiện ngay")


func _test_pick() -> void:
	var G = main.G
	await past_guard()
	var was := snapshot()
	var at: Vector2 = cards()[0].get_global_rect().get_center()
	click_at(at)
	click_at(at) # nhấn đúp ngay trong khung
	await settle(2)
	click_at(at) # và ngay sau khi bảng đổi
	await settle(8)
	check(G.routes_taken == {0: "phong_lam"} and G.phase == "prep", "Bấm thẻ thì chọn đường, nhấn đúp không chọn hai lần")
	check(snapshot() == was, "Nhấn đúp không bấm lọt xuống kệ hàng")
	check(not main.pick_open and not main.overlay.visible and main.stage.visible, "Chọn xong thì đóng bảng, khung phải trở lại") # đợt 3 có thương nhân nên có thể mở Phường Thị
	check(main.foe_box.visible and foe_text().contains("7 " + main.VK.enemy_name("ho")), "Khung yêu theo đường đã chọn (%s)" % foe_text()) # đợt gốc: 6 con
	check(main.p_track.next_tip.contains(main.VK.enemy_name("nha")), "Đợt sau theo đường đã chọn") # đợt 4 gốc không có Hắc Nha
	check(main.bview.banner_text == main.Txt.t("ui.shop.merchant_here") and main.stage_tab == "shop", "Thương nhân ghé cùng đợt: băng báo không bị băng tên đường che")
	check(RunSave.read(PATH).routes_taken == {0: "phong_lam"}, "Chọn xong thì lưu ván")
	main.start_battle()
	check(main.bview.battle != null, "Vào trận được")


## Thắng đợt cuối chặng: cổ vật → ngã rẽ → chuẩn bị. Nhấn đúp thẻ cổ vật không được chọn luôn đường hiện ra dưới con trỏ.
func _test_reward_chain() -> void:
	main.start_run()
	await settle(8)
	var G = main.G
	G.wave = 3
	G.offer_route()
	G.phase = G.next_phase()
	check(G.pick_route("thach_coc"), "Đi Thạch Cốc")
	G.wave = 5
	G.finish_wave("win")
	main.render_play()
	await settle(8)
	check(G.phase == "relic_pick" and main.mid.visible, "Hết chặng 1: bảng cổ vật giữa màn")
	var at: Vector2 = main.mid_box.find_children("*", "Button", true, false)[0].get_global_rect().get_center()
	click_at(at)
	await settle(6)
	check(G.phase == "route_pick" and shown(), "Nhận cổ vật xong thì hiện ngã rẽ")
	at = cards()[0].get_global_rect().get_center()
	click_at(at)
	await settle(6)
	check(G.phase == "route_pick" and not G.routes_taken.has(1), "Bảng ngã rẽ vừa hiện thì chưa nhận bấm")
	await past_guard()
	click_at(at)
	await settle(8)
	check(G.phase == "prep" and G.routes_taken.get(1, "") == "hac_nha_linh" and not main.pick_open, "Bấm lại sau đó thì chọn được")


## Bảng ngã rẽ vừa hiện thì chưa nhận bấm (ui_pick.ROUTE_GUARD_MS).
func past_guard() -> void:
	await create_timer(0.5, true, false, true).timeout


func foe_text() -> String:
	var out := ""
	for l in main.foe_box.find_children("*", "", true, false):
		if "text" in l:
			out += str(l.text) + " "
	return out


func _test_admin() -> void:
	main.start_run()
	await settle(8)
	for step in [[3, 0, "thach_coc"], [6, 1, "u_minh_dam"]]:
		var w: int = step[0]
		main._adm_do(main._adm_jump.bind(w))
		await settle(8)
		check(main.G.wave == w and main.pick_open and shown(), "Admin nhảy tới đợt %d: bảng hiện" % w)
		main._toggle_fold()
		main._adm_do(main._adm_jump.bind(w + 1))
		await settle(8)
		check(not main.stage_folded and main.stage.visible, "Nhảy khỏi ngã rẽ đang thu bảng: khung phải hiện lại")
		check(main.G.wave == w + 1 and main.G.phase == "prep" and not main.pick_open and not main.overlay.visible and cards().is_empty(), "Nhảy khỏi đợt %d: bảng biến mất" % w)
		main._adm_do(main._adm_jump.bind(w))
		await settle(8)
		if cards().size() == 2:
			check_layout("Đợt %d" % w)
			await past_guard()
			click(cards()[1])
		await settle(8)
		check(main.G.routes_taken.get(step[1], "") == step[2] and main.G.phase == "prep" and not main.pick_open, "Admin đợt %d: chọn được đường" % w)
