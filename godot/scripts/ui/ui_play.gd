extends "res://scripts/ui/ui_dock.gd"
## Màn hình game: thanh trên, sân, đặt chỗ khung phải và dock, vòng đời ván và trận.
## Một tầng của giao diện main.gd (chuỗi kế thừa: ui_base → ui_home → ui_tree → ui_result → ui_board → ui_stage → ui_dock → ui_play → ui_admin → main).


# ================= MÀN HÌNH GAME =================
func _build_play() -> void:
	play = full(Control.new())
	add_child(play)
	var page := full(ColorRect.new()) # màn cao hơn 16:9: phần dư phía trên sân
	page.color = Da.INK
	page.mouse_filter = MOUSE_FILTER_IGNORE
	play.add_child(page)
	_build_field()
	_build_hill()
	_build_hud()

	_build_stage()

	board_banner = label("", 26, Color(0.94, 0.79, 0.42))
	board_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board_banner.add_theme_constant_override("outline_size", 10)
	board_banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	board_banner.size = Vector2(320, 40)
	board_banner.modulate = Color(1, 1, 1, 0)
	board_banner.mouse_filter = MOUSE_FILTER_IGNORE
	board_banner.z_index = 16 # như lớp băng chữ: trên mọi khung
	var back := StyleBoxFlat.new() # nền tối: chữ đọc được trên vòng Bát Quái
	back.bg_color = Color(0.06, 0.035, 0.025, 0.8)
	back.set_corner_radius_all(10)
	back.content_margin_left = 18
	back.content_margin_right = 18
	back.content_margin_top = 6
	back.content_margin_bottom = 6
	board_banner.add_theme_stylebox_override("normal", back)
	play.add_child(board_banner)

	_build_dock()
	var tip := full(Control.new()) # tooltip đệ tử trên sân: trên khung phải và dock, dưới lớp phủ (overlay)
	tip.mouse_filter = MOUSE_FILTER_IGNORE
	play.add_child(tip)
	bview.tip_layer = tip
	tip.draw.connect(bview.draw_hover_tip)
	var note := full(Control.new()) # băng chữ: trên mọi khung, dock và ảnh bay của màn chơi
	note.mouse_filter = MOUSE_FILTER_IGNORE
	note.z_index = 15
	play.add_child(note)
	bview.note_layer = note
	note.draw.connect(bview.draw_notices)
	_fit_field.call_deferred() # cỡ màn có thể đã chốt trước khi dựng xong: không còn tín hiệu resized nào


## Sân: bview giữ toạ độ 900×380, phóng bằng Control.scale cho phủ hết bề ngang (xem _fit_field).
func _build_field() -> void:
	field_wrap = full(Control.new())
	field_wrap.mouse_filter = MOUSE_FILTER_IGNORE
	field_wrap.clip_contents = true
	field_wrap.resized.connect(_fit_field)
	play.add_child(field_wrap)
	bview = FieldView.new()
	bview.finished.connect(_on_battle_finished)
	bview.unit_clicked.connect(_pick_unit)
	bview.realm_badge_clicked.connect(_open_breakthrough)
	bview.unit_hovered.connect(_aim_show)
	bview.unit_placed.connect(_on_place)
	bview.unit_merged.connect(_on_merge)
	field_wrap.add_child(bview)


## Dải núi thanh lục làm nền dock, che mép dưới sân.
func _build_hill() -> void:
	top_shade = TextureRect.new() # tối dần lên trên cho chữ đầu màn dễ đọc
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.01, 0.5, 1.0]) # mốc thứ hai theo mép trên tranh, đặt trong _fit_field
	grad.colors = PackedColorArray([Da.INK, Da.INK, Color(Da.INK, 0.8), Color(Da.INK, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_to = Vector2(0, 1)
	gt.height = 256
	top_shade.texture = gt
	top_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	top_shade.mouse_filter = MOUSE_FILTER_IGNORE
	play.add_child(top_shade)
	top_shade.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	var hill := TextureRect.new()
	hill.texture = Da.tex("nui_dock")
	hill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hill.stretch_mode = TextureRect.STRETCH_SCALE
	hill.mouse_filter = MOUSE_FILTER_IGNORE
	play.add_child(hill)
	hill.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	hill.offset_top = -246


## Đầu màn: linh mạch, linh thạch | lộ trình 30 đợt | cài đặt. Cổ vật ở hàng dưới bên trái.
func _build_hud() -> void:
	var left := HBoxContainer.new()
	left.position = Vector2(24, 13)
	left.add_theme_constant_override("separation", 12)
	left.custom_minimum_size.y = 42
	left.mouse_filter = MOUSE_FILTER_IGNORE
	play.add_child(left)
	p_veins = _res_pill(left, "res://assets/icons/resources/linh_mach.png")
	p_stones = _res_pill(left, "res://assets/icons/resources/linh_thach.png")
	p_stones.tooltip_text = Txt.t("ui.play.stones_tip")

	var road := Control.new()
	road.mouse_filter = MOUSE_FILTER_IGNORE
	play.add_child(road)
	road.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	road.offset_left = -190
	road.offset_right = 330
	road.offset_top = 13
	road.offset_bottom = 79
	p_wave = heading("", 21)
	p_wave.add_theme_color_override("font_color", Color.WHITE)
	road.add_child(p_wave)
	p_wave.position = Vector2(0, -6)
	p_phase = label("", 14, Da.SILK2) # chuẩn bị: còn mấy đợt tới boss; giao chiến: đồng hồ trận
	p_phase.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	road.add_child(p_phase)
	p_phase.position = Vector2(140, -3)
	p_phase.size.x = 380
	p_track = preload("res://scripts/ui/wave_road.gd").new()
	road.add_child(p_track)
	p_track.position = Vector2(0, 24)

	gear = Button.new()
	gear.focus_mode = FOCUS_NONE
	gear.tooltip_text = Txt.t("ui.options.title")
	gear.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	gear.pressed.connect(presentation_options)
	gear.icon = VK.tex(UI + "icon_gear.png")
	gear.add_theme_constant_override("icon_max_width", 25)
	for st in ["normal", "hover", "pressed"]:
		gear.add_theme_stylebox_override(st, Da.nang(21, 7.0))
	play.add_child(gear)
	gear.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	gear.offset_left = -64
	gear.offset_right = -22
	gear.offset_top = 13
	gear.offset_bottom = 55
	stats_btn = Button.new()
	stats_btn.icon = VK.tex(UI + "tab_stats.png")
	stats_btn.focus_mode = FOCUS_NONE
	stats_btn.tooltip_text = Txt.t("ui.dock.stats")
	stats_btn.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	stats_btn.add_theme_constant_override("icon_max_width", 25)
	for st in ["normal", "hover", "pressed"]:
		stats_btn.add_theme_stylebox_override(st, Da.nang(21, 7.0))
	stats_btn.pressed.connect(_toggle_side.bind("stats"))
	play.add_child(stats_btn)
	stats_btn.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	stats_btn.offset_left = -114
	stats_btn.offset_right = -72
	stats_btn.offset_top = 13
	stats_btn.offset_bottom = 55
	forms_btn = Button.new() # chú thích các thế trận
	forms_btn.icon = VK.tex(UI + "icon_taiji.png")
	forms_btn.focus_mode = FOCUS_NONE
	forms_btn.tooltip_text = Txt.t("ui.forms.title")
	forms_btn.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	forms_btn.add_theme_constant_override("icon_max_width", 25)
	for st in ["normal", "hover", "pressed"]:
		forms_btn.add_theme_stylebox_override(st, Da.nang(21, 7.0))
	forms_btn.pressed.connect(_toggle_side.bind("forms"))
	play.add_child(forms_btn)
	forms_btn.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	forms_btn.offset_left = -214
	forms_btn.offset_right = -172
	forms_btn.offset_top = 13
	forms_btn.offset_bottom = 55
	fold_btn = Button.new() # ẩn / hiện khung phải lúc chuẩn bị
	fold_btn.focus_mode = FOCUS_NONE
	fold_btn.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for st in ["normal", "hover", "pressed", "disabled"]:
		fold_btn.add_theme_stylebox_override(st, Da.nang(21, 7.0))
	fold_btn.draw.connect(_draw_fold)
	fold_btn.pressed.connect(_toggle_fold)
	var fold_key := InputEventKey.new()
	fold_key.keycode = KEY_H
	fold_btn.shortcut = Shortcut.new()
	fold_btn.shortcut.events = [fold_key]
	fold_btn.shortcut_in_tooltip = false
	play.add_child(fold_btn)
	fold_btn.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	fold_btn.offset_left = -164
	fold_btn.offset_right = -122
	fold_btn.offset_top = 13
	fold_btn.offset_bottom = 55
	var fold_dot := _dot() # khung đang ẩn mà có việc cần làm trong đó
	fold_dot.position = Vector2(29, -2)
	fold_btn.add_child(fold_dot)

	p_relics = GridContainer.new()
	p_relics.columns = 11 # vừa khoảng trống bên trái lộ trình ở màn 1440
	p_relics.position = Vector2(24, 64)
	p_relics.mouse_filter = MOUSE_FILTER_IGNORE
	p_relics.add_theme_constant_override("h_separation", 6)
	p_relics.add_theme_constant_override("v_separation", 4)
	play.add_child(p_relics)


## Viên nang tài nguyên: biểu tượng + số; trả về nhãn số.
func _res_pill(parent: Control, icon_path: String) -> Label:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", Da.nang(19))
	pc.size_flags_vertical = SIZE_SHRINK_CENTER
	pc.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(pc)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	pc.add_child(h)
	h.add_child(texrect(icon_path, 26))
	var num := heading("", 24)
	num.add_theme_color_override("font_color", Color.WHITE)
	num.mouse_filter = MOUSE_FILTER_STOP
	num.pivot_offset = Vector2(12, 12)
	h.add_child(num)
	return num


## Đặt sân phủ hết bề ngang, rồi đặt khung phải và dải yêu theo cỡ màn và chiều cao dock.
func _fit_field() -> void:
	if field_wrap == null or bview == null or dock_wrap == null:
		return
	var view := field_wrap.size
	if view.x <= 0.0:
		return
	var fit := PlayUI.field_fit(view)
	bview.scale = Vector2.ONE * float(fit.k)
	bview.position = fit.pos
	var sky := maxf(0.0, fit.pos.y) # màn cao hơn 16:9: phần trống phía trên tranh
	top_shade.offset_bottom = sky + 150.0
	var h := sky + 150.0
	top_shade.texture.gradient.offsets = PackedFloat32Array([0.0, (sky + 6.0) / h if sky > 0.0 else 0.0, (sky + 75.0) / h, 1.0])
	var bottom := view.y - DOCK_H - 4.0
	# khung phải: đáy sát dock, màn quá lùn thì thu nhỏ
	var k := minf(1.0, (bottom - STAGE_Y) / STAGE_SIZE.y)
	stage.scale = Vector2.ONE * k
	stage_home = Vector2(view.x - 16.0 - STAGE_SIZE.x * k, bottom - STAGE_SIZE.y * k)
	_place_stage()
	_place_dock()


const RunSave = preload("res://scripts/run_save.gd")


func start_run() -> void:
	if realm_reveal != null:
		realm_reveal.cancel()
	if eclipse != null:
		eclipse.hide()
	var m: Dictionary = meta.run_mods()
	if m.get("choose_starter_sect", false): # ◇ Truyền Nhân: môn chọn ở màn chính
		m["starter_sect"] = starter_sect if starter_sect != "" else "the"
	G = Game.new(randi() % 1000000, m)
	_bind_run()
	_save_run()
	show_screen("play")


## Gắn ván G (mới tạo hoặc nạp từ file lưu) vào giao diện, xoá trạng thái hiển thị của ván trước.
func _bind_run() -> void:
	_cancel_roll()
	G.shop.relics.pair_activated.connect(meta.discover_pair)
	for pair in G.shop.relics.active_pairs():
		meta.discover_pair(pair.id)
	bview.game = G
	bview.battle = null
	bview.banner_t = 0.0
	bview._forms_told.clear()
	bview.skill_vfx.clear_all()
	bview.summon_fx.clear_all() # id đệ tử ván mới trùng ván cũ: bỏ trạng thái triệu hồi dở
	strip_key = ""
	track_key = ""
	last_stones = -1
	last_veins = -1
	hdr_style_key = ""
	side = ""
	side_last = ""
	aim_pill = ""
	pick_open = false
	pick_key = ""
	pick_drop = ""
	stage_tab = "recruit"
	stage_folded = false
	shop_view = "counter"
	bag_filter = "all"
	bag_sel = ""
	stats_scope = "wave"


## Lưu ván đang dở. Đang giao chiến thì giữ bản lưu lúc vào trận; hết ván thì xoá.
func _save_run() -> void:
	if run_path == "" or (bview != null and bview.battle != null):
		return
	if G == null or G.phase == "end":
		RunSave.erase(run_path)
	else:
		RunSave.write(run_path, G)


## Về màn chính, giữ ván: trận đang đánh tạm dừng (show_screen dừng bview), bấm Tiếp tục thì đánh tiếp.
func _to_menu() -> void:
	if G == null or rolling:
		return
	if bview.battle != null and bview.battle.over != "":
		_continue_after_battle() # đang chờ banner thắng/thua: chốt đợt luôn
		if G.phase == "end":
			return # hết ván: đã sang màn tổng kết
	_save_run()
	show_screen("home")


func resume_run() -> void:
	if G != null:
		show_screen("play")


## Đóng cửa sổ: lưu ván (trận vừa xong thì chốt đợt trước để không phải đánh lại).
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_CLOSE_REQUEST or G == null or bview == null:
		return
	if bview.battle != null and bview.battle.over != "":
		_continue_after_battle()
	_save_run()


## Hỏi lại trước khi bỏ ván đang dở (mất hẳn, không nhận Đạo Vận).
func _confirm_drop_run(cb: Callable) -> void:
	var dlg := ConfirmationDialog.new()
	dlg.title = Txt.t("ui.drop.title")
	dlg.dialog_text = Txt.t("ui.drop.text", {"n": int(G.wave)})
	dlg.ok_button_text = Txt.t("ui.drop.new")
	dlg.cancel_button_text = Txt.t("ui.drop.cancel")
	dlg.confirmed.connect(cb)
	dlg.confirmed.connect(dlg.queue_free)
	dlg.canceled.connect(dlg.queue_free)
	add_child(dlg)
	dlg.popup_centered()


func start_battle() -> void:
	if G != null and G.phase == "route_pick" and not rolling: # nút đang là "Chọn đường": mở lại bảng
		stage_folded = false
		side = ""
		_sync_stage()
		return
	if G == null or rolling or not G.encounter.is_empty() or not G.can_begin_battle():
		return # còn bảng chọn Trúc Cơ chưa chọn / vượt giới hạn đệ tử: chưa được vào trận
	_save_run() # tắt game giữa trận thì mở lại ở đây
	var b = G.begin_battle()
	side = ""
	side_last = ""
	stage_folded = false # đợt sau cần chiêu mộ, mua hàng: khung hiện lại
	aim_pill = ""
	stats_scope = "wave"
	bview.speed = 1.0
	bview.start(b)
	render_play()


## Hết đợt: chờ banner thắng/thua (~2 giây) rồi tự về pha chuẩn bị / màn tổng kết, không cần bấm Tiếp tục.
const AUTO_CONTINUE_S := 2.0


func _on_battle_finished() -> void:
	side = "" # không che băng kết quả
	render_play()
	var b = bview.battle
	await get_tree().create_timer(AUTO_CONTINUE_S).timeout
	if G != null and b != null and bview.battle == b:
		_continue_after_battle()


func _continue_after_battle() -> void:
	bview.banner_t = 0.0
	var b = bview.battle
	if G == null or b == null:
		return # đã tự chuyển rồi
	G.finish_wave(b.over)
	bview.battle = null
	side = ""
	side_last = ""
	if G.phase == "end":
		meta.add_dao_van(G.dao_van_earned)
		_save_run()
		show_screen("result")
		sfx.play("run_win" if G.result == "win" else "run_lose")
	else:
		_save_run()
		render_play()
		_render_overlay()


## Lộ trình 30 đợt; chỉ vẽ lại khi đổi đợt hoặc hạ thêm boss.
func _render_track() -> void:
	var key := "%d|%s" % [G.wave, str(G.stats.bosses)]
	if key == track_key:
		return
	track_key = key
	p_track.set_track(PlayUI.wave_track(G.wave, G.stats.bosses))


func _render_header() -> void:
	p_wave.text = Txt.t("ui.wave.now", {"n": int(G.wave)})
	_render_track()
	var b = bview.battle
	if b == null:
		p_phase.text = PlayUI.road_note(G.wave)
	else:
		p_phase.text = Txt.t("ui.play.phase_over" if b.over != "" else "ui.play.phase_battle", {"t": ("%.1f" % b.t).replace(".", Txt.t("fmt.decimal"))})
	p_stones.text = "%d" % G.stones
	var v: int = maxi(0, G.veins)
	p_veins.text = "%d/%d" % [v, int(G.vein_max)]
	p_veins.tooltip_text = Txt.t("ui.play.veins_tip", {"n": v, "max": int(G.vein_max)})
	# màu chỉ đặt lại khi đổi trạng thái (hàm này chạy mỗi khung lúc giao chiến)
	var style_key := str(PlayUI.low_veins(v, G.vein_max))
	if style_key != hdr_style_key:
		hdr_style_key = style_key
		p_veins.add_theme_color_override("font_color", Color("ff9d8c") if style_key == "true" else Color.WHITE)
	_render_relic_bar()
	# nháy khi tài nguyên đổi; rung thanh linh mạch khi mất linh mạch
	if last_stones >= 0 and G.stones != last_stones:
		p_stones.modulate = Color(0.5, 1.0, 0.6) if G.stones > last_stones else Color(1.0, 0.5, 0.45)
		create_tween().tween_property(p_stones, "modulate", Color.WHITE, 0.5)
		_stone_pop(G.stones - last_stones)
	if last_veins >= 0 and v < last_veins:
		var tw := create_tween()
		for a in [-3.0, 3.0, -2.0, 0.0]:
			tw.tween_property(p_veins, "rotation_degrees", a, 0.05)
	last_stones = G.stones
	last_veins = v


## Mỗi lần linh thạch đổi: một dòng "+N" (xanh) / "−N" (đỏ) ngay dưới số linh thạch, giữ ~1,6 s rồi mờ dần.
## Nhiều lần đổi liền nhau thì xếp chồng (mới nhất sát số, cũ đẩy xuống), tối đa 3 dòng.
## Dòng là con của p_stones (Label không xếp con) nên thanh trên không cao thêm.
const STONE_POP_LINE := 20.0
const STONE_POP_MAX := 3


func _stone_pop(delta: int) -> void:
	if delta == 0 or p_stones == null:
		return
	stone_pops = stone_pops.filter(func(l): return is_instance_valid(l))
	while stone_pops.size() >= STONE_POP_MAX:
		stone_pops.pop_back().queue_free()
	var l := label(("+%d" % delta) if delta > 0 else ("−%d" % -delta), 18, Color(0.5, 1.0, 0.6) if delta > 0 else Color(1.0, 0.45, 0.4))
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.z_index = 20
	p_stones.add_child(l)
	stone_pops.push_front(l)
	var y0: float = p_stones.size.y - 8.0
	l.position = Vector2(2.0, y0 - 6.0)
	for i in stone_pops.size(): # đẩy các dòng cũ xuống dưới
		var o: Label = stone_pops[i]
		create_tween().tween_property(o, "position:y", y0 + i * STONE_POP_LINE, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var tw := l.create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)


func render_play() -> void:
	if G == null:
		return
	var in_battle: bool = bview.battle != null
	_render_header()
	_sync_aim()
	_slide_stage(_stage_open())
	_greet_merchant()
	dial.paused = in_battle # bàn bị phủ mờ: khỏi vẽ lại mỗi khung

	# Tông Môn Chiêu Mộ
	if not rolling:
		_update_cells()
	var odds: Dictionary = PlayUI.roll_odds(G.sym_weights())
	var parts := []
	for k in G.sects + ["tap"]:
		parts.append("%s %d%%" % [VK.sym_name(k), roundi(float(odds[k]) * 100.0)])
	var hit_pct := roundi(PlayUI.hit_chance(G.sym_weights()) * 100.0)
	var help := Txt.t("ui.board.help", {"n": Game.TAM_TAI_LINES})
	TipCard.put(odds_lbl, {"title": Txt.t("ui.board.odds_head"), "lines": [" · ".join(parts)], "bands": [{"text": Txt.t("ui.board.odds_hit", {"pct": hit_pct}), "col": Da.DONG}], "note": help})
	_render_reroll(in_battle)
	_render_board_choices(in_battle)
	var cost: int = G.spin_cost()
	speed_btn.disabled = rolling or in_battle
	var has_spirit: bool = G.mods.get("tu_linh", false)
	spirit_lbl.get_parent().visible = has_spirit
	spin_lbl.get_parent().offset_bottom = -15 if has_spirit else 0
	var price := Txt.t("ui.board.free") if cost == 0 else str(cost)
	spin_lbl.text = Txt.t("ui.board.spin", {"cost": price})
	if not rolling:
		dial.omen_cell = -1 if in_battle else G.omen_cell
		dial.spirit_ready = G.spirit_ready() and not in_battle
		dial.soft_light = sfx.low_flash
		spirit_lbl.text = Txt.t("ui.board.spirit_ready" if G.spirit_ready() else "ui.board.spirit", {"n": G.spirit, "max": Game.SPIRIT_MAX})
		for i in spirit_segments.size():
			spirit_segments[i].color = (Color("ffe487") if G.spirit_ready() else Color("71ffdd")) if i < G.spirit else Color("60221b")
		if dial.omen_cell >= 0:
			spin_lbl.text = Txt.t("ui.board.spin_omen", {"cost": price})
	spin_ico.visible = cost > 0
	spin_btn.disabled = G.stones < cost or in_battle or rolling
	spin_lbl.get_parent().modulate.a = 0.45 if spin_btn.disabled else 1.0
	_render_shop() # gọi luôn _sync_stage
	_render_bag()
	_render_dock()
	_render_overlay() # điểm chung mọi đường (hợp thành, kéo thả, đan dược, cửa hàng): đột phá Trúc Cơ mở bảng chọn
