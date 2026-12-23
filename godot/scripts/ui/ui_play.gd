extends "res://scripts/ui/ui_board.gd"
## Màn hình game: thanh trên, sân, thanh đệ tử, Phường Thị, vào trận / hết đợt.
## Một tầng của giao diện main.gd (chuỗi kế thừa: ui_base → ui_home → ui_tree → ui_result → ui_board → ui_play → ui_admin → main).


# ================= MÀN HÌNH GAME =================
func _build_play() -> void:
	play = full(Control.new())
	add_child(play)
	# nền trang giấy nâu (UI thuỷ mặc) + viền vàng mảnh bao cả màn như hình mẫu
	if VK.tex(UI + "bg_page.png") != null:
		var page := full(TextureRect.new())
		page.texture = VK.tex(UI + "bg_page.png")
		page.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		page.stretch_mode = TextureRect.STRETCH_SCALE
		page.mouse_filter = MOUSE_FILTER_IGNORE
		play.add_child(page)
	var edge := full(Control.new())
	edge.mouse_filter = MOUSE_FILTER_IGNORE
	edge.z_index = 5
	edge.draw.connect(func(): edge.draw_rect(Rect2(Vector2(3, 3), edge.size - Vector2(6, 6)), Color(C_GOLD, 0.45), false, 1.0))
	var root := full(VBoxContainer.new())
	root.add_theme_constant_override("separation", 0)
	play.add_child(root)

	# ---- thanh trên (kiểu thuỷ mặc): logo + ấn | linh thạch, linh mạch | (giữa) CHƯƠNG + dải 5 đợt | CHUẨN BỊ | ⚙
	var hp := PanelContainer.new()
	var hsb := box(Color(0.055, 0.047, 0.035), C_LINE, 0, 0, 4)
	hsb.border_width_bottom = 1
	hsb.border_color = Color(C_GOLD, 0.35)
	hsb.content_margin_left = 18
	hsb.content_margin_right = 18
	hp.add_theme_stylebox_override("panel", hsb)
	root.add_child(hp)
	var hline: Texture2D = VK.tex(UI + "header_line.png")
	if hline != null:
		hsb.border_width_bottom = 0
		hsb.bg_color = Color(0, 0, 0, 0) # nền trang (bg_page) lộ ra như hình mẫu
		var hl := StyleBoxTexture.new()
		hl.texture = hline
		hl.texture_margin_left = 64
		hl.texture_margin_right = 64
		hp.draw.connect(func(): hl.draw(hp.get_canvas_item(), Rect2(4, hp.size.y - 14, hp.size.x - 8, 24)))
	var mtn: Texture2D = VK.tex(UI + "deco_mountains.png")
	if mtn != null:
		hp.draw.connect(func():
			var w := minf(760.0, hp.size.x * 0.45)
			hp.draw_texture_rect(mtn, Rect2((hp.size.x - w) / 2.0, 0, w, hp.size.y), false, Color(1, 1, 1, 0.5)))
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 16)
	hp.add_child(hdr)
	var logo := HBoxContainer.new()
	logo.add_theme_constant_override("separation", 10)
	logo.size_flags_vertical = SIZE_SHRINK_CENTER
	hdr.add_child(logo)
	var lt := heading(Txt.t("ui.play.title"), 36)
	lt.add_theme_font_override("font", logo_font)
	lt.add_theme_color_override("font_color", Color(0.95, 0.9, 0.8))
	lt.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	lt.add_theme_constant_override("outline_size", 6)
	logo.add_child(lt)
	if VK.tex(UI + "seal_sword.png") != null:
		var sl := texrect(UI + "seal_sword.png", 44)
		sl.size_flags_vertical = SIZE_SHRINK_CENTER
		logo.add_child(sl)
	else:
		var seal := PanelContainer.new()
		seal.add_theme_stylebox_override("panel", box(C_RED, C_RED, 0, 8, 6))
		seal.add_child(label("劫", 26, Color(0.96, 0.9, 0.81)))
		seal.size_flags_vertical = SIZE_SHRINK_CENTER
		logo.add_child(seal)
	hdr.add_child(_vline())
	var res := HBoxContainer.new()
	res.add_theme_constant_override("separation", 14)
	res.size_flags_vertical = SIZE_SHRINK_CENTER
	hdr.add_child(res)
	var cs := _res_chip(res, "res://assets/icons/resources/linh_thach.png", Txt.t("ui.play.stones"))
	p_stones = label("", 26)
	p_stones.tooltip_text = Txt.t("ui.play.stones_tip")
	p_stones.mouse_filter = MOUSE_FILTER_STOP
	cs.add_child(p_stones)
	res.add_child(_vline())
	var cv := _res_chip(res, "res://assets/icons/resources/linh_mach.png", Txt.t("ui.play.veins"))
	var vrow := HBoxContainer.new()
	vrow.add_theme_constant_override("separation", 8)
	cv.add_child(vrow)
	p_veins = label("", 26)
	p_veins.pivot_offset = Vector2(12, 12)
	vrow.add_child(p_veins)
	p_vein_bar = ProgressBar.new()
	p_vein_bar.show_percentage = false
	p_vein_bar.custom_minimum_size = Vector2(110, 8)
	p_vein_bar.size_flags_vertical = SIZE_SHRINK_CENTER
	p_vein_bar.add_theme_stylebox_override("background", box(Color(0.23, 0.12, 0.1), Color(0, 0, 0, 0), 0, 5, 0))
	p_vein_bar.add_theme_stylebox_override("fill", box(Color(0.86, 0.32, 0.25), Color(0, 0, 0, 0), 0, 5, 0))
	vrow.add_child(p_vein_bar)
	var sp1 := Control.new()
	sp1.size_flags_horizontal = SIZE_EXPAND_FILL
	hdr.add_child(sp1)
	p_phase = label("", 16, C_GOLD)
	p_phase.size_flags_vertical = SIZE_SHRINK_CENTER
	p_phase.custom_minimum_size.x = 280 # rộng cố định: đồng hồ trận đổi số không làm header rung ngang
	p_phase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p_phase.add_theme_font_override("font", caps_font)
	hdr.add_child(p_phase)
	hdr.add_child(_vline())
	gear = MenuButton.new()
	gear.text = "⚙"
	if VK.tex(UI + "icon_gear.png") != null:
		gear.text = ""
		gear.icon = VK.tex(UI + "icon_gear.png")
		gear.add_theme_constant_override("icon_max_width", 34)
	gear.add_theme_font_size_override("font_size", 24)
	gear.add_theme_color_override("font_color", C_GOLD)
	gear.size_flags_vertical = SIZE_SHRINK_CENTER
	var pm := gear.get_popup()
	pm.add_item(_mute_text(), 0)
	pm.add_item(Txt.t("ui.options.title"), 2)
	pm.add_item(Txt.t("ui.play.quit_run"), 1)
	pm.id_pressed.connect(func(id):
		if id == 0:
			_toggle_mute()
		elif id == 2:
			presentation_options()
		elif id == 1:
			_abandon_run())
	hdr.add_child(gear)
	# giữa header (chồng lên hàng trên, căn giữa cả bề ngang): CHƯƠNG I + dải 5 đợt quanh đợt hiện tại
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", -4)
	mid.size_flags_horizontal = SIZE_SHRINK_CENTER
	mid.mouse_filter = MOUSE_FILTER_IGNORE
	hp.add_child(mid)
	p_wave = heading("", 22)
	p_wave.add_theme_font_override("font", caps_font)
	p_wave.add_theme_color_override("font_color", Color(0.93, 0.87, 0.74))
	p_wave.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p_wave.mouse_filter = MOUSE_FILTER_STOP
	mid.add_child(p_wave)
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 18)
	trow.alignment = BoxContainer.ALIGNMENT_CENTER
	trow.mouse_filter = MOUSE_FILTER_IGNORE
	mid.add_child(trow)
	if VK.tex(UI + "cloud_l.png") != null:
		var cl := texrect(UI + "cloud_l.png", 0)
		cl.custom_minimum_size = Vector2(64, 20)
		cl.size_flags_vertical = SIZE_SHRINK_CENTER
		trow.add_child(cl)
	p_track = HBoxContainer.new()
	p_track.add_theme_constant_override("separation", 26)
	p_track.mouse_filter = MOUSE_FILTER_IGNORE
	trow.add_child(p_track)
	if VK.tex(UI + "cloud_r.png") != null:
		var cr := texrect(UI + "cloud_r.png", 0)
		cr.custom_minimum_size = Vector2(64, 20)
		cr.size_flags_vertical = SIZE_SHRINK_CENTER
		trow.add_child(cr)

	# ---- thân: bàn quay (trái) | dải dự báo + sân (giữa)
	var bm := MarginContainer.new()
	bm.size_flags_vertical = SIZE_EXPAND_FILL
	for s in ["left", "right", "top", "bottom"]:
		bm.add_theme_constant_override("margin_" + s, 12)
	root.add_child(bm)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	bm.add_child(body)

	var left_wrap := Control.new()
	left_wrap.custom_minimum_size.x = 336
	body.add_child(left_wrap)
	var bpc := full(PanelContainer.new())
	bpc.add_theme_stylebox_override("panel", skin("panel_frame", 48, 14, box(C_PANEL, C_LINE, 1, 12, 14)))
	left_wrap.add_child(bpc)
	# nền vũ trụ như mockup design/demo-quay-bat-quai.html (lòng tối ở giữa cho vòng Bát Quái)
	var bq_bg := TextureRect.new()
	bq_bg.texture = VK.tex("res://assets/board/bat_quai/bg_vu_tru.png")
	bq_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bq_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bq_bg.mouse_filter = MOUSE_FILTER_IGNORE
	var sky := ShaderMaterial.new()
	sky.shader = preload("res://assets/fx/shader/dial_sky.gdshader") # thiên hà xoáy, mây trôi, sao lấp lánh
	bq_bg.material = sky
	bpc.add_child(bq_bg)
	# dải tối trên/dưới để tiêu đề, nút xoay lại và nút Chiêu mộ dễ đọc trên nền sáng
	var shade := TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	gr.colors = PackedColorArray([Color(0.04, 0.03, 0.05, 0.85), Color(0.04, 0.03, 0.05, 0.0), Color(0.04, 0.03, 0.05, 0.0), Color(0.04, 0.03, 0.05, 0.6)])
	gt.gradient = gr
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	bpc.add_child(shade)
	var bp := VBoxContainer.new()
	bp.add_theme_constant_override("separation", 8)
	bpc.add_child(bp)
	# không có tiêu đề: nút "!" (tỉ lệ chiêu mộ) ở góc trên phải
	odds_lbl = label("!", 12, C_GOLD)
	odds_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	odds_lbl.custom_minimum_size = Vector2(22, 0)
	odds_lbl.add_theme_stylebox_override("normal", box(C_PANEL2, C_GOLD, 1, 11, 2))
	odds_lbl.size_flags_vertical = SIZE_SHRINK_CENTER
	clickable(odds_lbl, func(): odds_box.visible = not odds_box.visible)
	odds_box = rich("", 11)
	odds_box.visible = false
	bp.add_child(odds_box)
	# hàng trên: nút Cải vận (rút lại cung đang chọn) (miễn phí, 1 lần mỗi đợt) + nút "!" tỉ lệ
	var arrows := HBoxContainer.new()
	bp.add_child(arrows)
	reroll_btn = btn(Txt.t("ui.board.reroll"), do_reroll)
	reroll_btn.custom_minimum_size = Vector2(120, 28)
	reroll_btn.add_theme_font_size_override("font_size", 14)
	reroll_btn.add_theme_color_override("font_color", C_GOLD)
	if VK.tex(UI + "icon_taiji.png") != null:
		reroll_btn.icon = VK.tex(UI + "icon_taiji.png")
		reroll_btn.add_theme_constant_override("icon_max_width", 16)
	reroll_btn.add_theme_stylebox_override("normal", skin("card_frame", 24, 4, box(C_PANEL2, C_LINE, 1, 6, 4)))
	reroll_btn.add_theme_stylebox_override("disabled", skin("card_frame", 24, 4, box(C_PANEL2, C_LINE, 1, 6, 4)))
	reroll_btn.add_theme_color_override("font_disabled_color", Color(0.85, 0.78, 0.64, 0.55))
	reroll_btn.focus_mode = Control.FOCUS_NONE
	arrows.add_child(reroll_btn)
	fate_btn = btn(Txt.t("ui.board.fate"), do_reroll.bind(true))
	fate_btn.add_theme_font_size_override("font_size", 14)
	fate_btn.add_theme_color_override("font_color", Color("64ffde"))
	fate_btn.add_theme_color_override("font_disabled_color", Color("70cbbf"))
	fate_btn.add_theme_stylebox_override("normal", box(Color("103535"), Color("52dbbd"), 1, 6, 4))
	fate_btn.hide()
	arrows.add_child(fate_btn)
	var asp := Control.new()
	asp.size_flags_horizontal = SIZE_EXPAND_FILL
	arrows.add_child(asp)
	speed_btn = btn("×3" if sfx.quick_spin else "×1", _toggle_spin_speed)
	speed_btn.custom_minimum_size = Vector2(38, 28)
	speed_btn.add_theme_font_size_override("font_size", 14)
	speed_btn.add_theme_color_override("font_color", C_GOLD)
	speed_btn.tooltip_text = Txt.t("ui.board.speed_tip")
	speed_btn.focus_mode = Control.FOCUS_NONE
	arrows.add_child(speed_btn)
	# ◇ Tiên Tri: trung cung của lần chiêu mộ kế, cạnh nút "!" cho bàn không cao thêm
	preview_lbl = label("", 12, C_GOLD)
	preview_lbl.tooltip_text = Txt.t("ui.board.preview_tip")
	preview_lbl.mouse_filter = MOUSE_FILTER_STOP
	preview_lbl.size_flags_vertical = SIZE_SHRINK_CENTER
	arrows.add_child(preview_lbl)
	arrows.add_child(odds_lbl)
	# vòng Bát Quái: 9 cung (bàn 3×3 xếp theo Lạc Thư) — 8 cung trên vòng vàng + trung cung
	dial = preload("res://scripts/ui/bat_quai_dial.gd").new()
	dial.size_flags_horizontal = SIZE_SHRINK_CENTER
	board_grid = dial
	bp.add_child(dial)
	for i in 9:
		var sz: float = dial.cell_size(i)
		var pc := PanelContainer.new()
		pc.custom_minimum_size = Vector2(sz, sz)
		pc.size = Vector2(sz, sz)
		pc.position = dial.cell_center(i) - Vector2(sz, sz) / 2.0
		pc.mouse_filter = MOUSE_FILTER_IGNORE
		var glow := TextureRect.new()
		glow.texture = VK.tex("res://assets/board/cell_hit_glow.png")
		glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		glow.modulate = Color(1, 1, 1, 0)
		glow.mouse_filter = MOUSE_FILTER_IGNORE
		pc.add_child(glow)
		var holder := Control.new()
		holder.mouse_filter = MOUSE_FILTER_IGNORE
		pc.add_child(holder)
		var ssz: float = round(sz * 0.6)
		var tr := texrect(VK.BQ_TEX["kiem"], ssz)
		tr.texture = null
		tr.anchor_left = 0.5
		tr.anchor_right = 0.5
		tr.offset_left = -ssz / 2.0
		tr.offset_right = ssz / 2.0
		tr.offset_top = (sz - ssz) / 2.0 # biểu tượng giữa cung (hành xem qua màu viền, khớp vòng ngũ hành ở giữa)
		tr.offset_bottom = (sz + ssz) / 2.0
		tr.pivot_offset = Vector2(ssz / 2.0, ssz / 2.0)
		holder.add_child(tr)
		# Tạp khí (ký hiệu khói) hoặc "?" khi bàn còn trống
		var tapl := label("?", int(sz * 0.4), Color(0.78, 0.8, 0.86))
		tapl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tapl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tapl.anchor_right = 1.0
		tapl.anchor_bottom = 1.0
		holder.add_child(tapl)
		# tên môn dưới cung
		var l := label("", 9, Color(0.95, 0.9, 0.82))
		l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.03, 0.95))
		l.add_theme_constant_override("outline_size", 4)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.anchor_left = 0.5
		l.anchor_right = 0.5
		l.offset_left = -40
		l.offset_right = 40
		if i <= 2: # 3 cung phía trên: tên đặt ra phía ngoài (trên cung) để không đè vòng ngũ hành
			l.anchor_top = 0.0
			l.anchor_bottom = 0.0
			l.offset_top = -14
			l.offset_bottom = -1
		else:
			l.anchor_top = 1.0
			l.anchor_bottom = 1.0
			l.offset_top = 1
		holder.add_child(l)
		dial.add_child(pc)
		clickable(pc, _select_cell.bind(i)) # chọn cung để rút lại
		cells.append({"pc": pc, "tr": tr, "lbl": l, "glow": glow, "tapl": tapl, "sz": sz, "holder": holder})
	# nút ◇ của cây dưới vòng, gộp một hàng cho cột trái không cao thêm (ẩn khi chưa mở nút, xem _render_board_choices)
	tree_row = HBoxContainer.new()
	tree_row.add_theme_constant_override("separation", 4)
	bp.add_child(tree_row)
	# tên trên màn chơi mô tả việc nút làm; tên cây kĩ năng (Định Quẻ, Chủ Môn) chỉ nhắc trong tooltip
	hold_btn = _small_btn("", func(): act(func(): G.toggle_hold_center())) # ◇ Định Quẻ
	tree_row.add_child(hold_btn)
	favored_box = HBoxContainer.new() # Chủ Môn
	favored_box.add_theme_constant_override("separation", 2)
	favored_box.size_flags_horizontal = SIZE_EXPAND_FILL
	tree_row.add_child(favored_box)
	favored_lbl = label(Txt.t("ui.board.favored"), 10, Color(0.66, 0.6, 0.54))
	favored_lbl.size_flags_vertical = SIZE_SHRINK_CENTER
	favored_lbl.mouse_filter = MOUSE_FILTER_STOP
	favored_box.add_child(favored_lbl)
	favored_pick = OptionButton.new()
	favored_pick.add_theme_font_size_override("font_size", 12)
	favored_pick.size_flags_horizontal = SIZE_EXPAND_FILL
	favored_pick.item_selected.connect(func(i: int):
		if i > 0:
			var key: String = G.sects[i - 1]
			act(func(): G.set_favored(key))
	)
	favored_box.add_child(favored_pick)
	var bsp := Control.new()
	bsp.size_flags_vertical = SIZE_EXPAND_FILL
	bp.add_child(bsp)
	spin_btn = primary(btn("", do_spin), Color(0.6, 0.19, 0.14), Color(0.98, 0.93, 0.85))
	skin_button(spin_btn, "btn_red", Color(0.99, 0.93, 0.8))
	spin_btn.custom_minimum_size.y = 60
	spin_btn.add_theme_font_size_override("font_size", 24 if VK.tex(UI + "btn_red.png") != null else 18)
	bp.add_child(spin_btn)
	# "Chiêu mộ · 10" + biểu tượng linh thạch liền sau số, canh giữa nút
	var sh := HBoxContainer.new()
	sh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sh.alignment = BoxContainer.ALIGNMENT_CENTER
	sh.add_theme_constant_override("separation", 6)
	sh.mouse_filter = MOUSE_FILTER_IGNORE
	spin_btn.add_child(sh)
	sh.offset_bottom = -15
	var meter := HBoxContainer.new()
	spin_btn.add_child(meter)
	meter.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	meter.offset_top = -25
	meter.offset_bottom = -6
	meter.mouse_filter = MOUSE_FILTER_IGNORE
	meter.alignment = BoxContainer.ALIGNMENT_CENTER
	spirit_lbl = label("", 12, Color("fff1be"))
	spirit_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	meter.add_child(spirit_lbl)
	spirit_segments.clear()
	for i in Game.SPIRIT_MAX:
		var segment := ColorRect.new()
		segment.mouse_filter = MOUSE_FILTER_IGNORE
		segment.custom_minimum_size = Vector2(24, 5)
		segment.size_flags_vertical = SIZE_SHRINK_CENTER
		meter.add_child(segment)
		spirit_segments.append(segment)
	spin_lbl = Label.new()
	spin_lbl.add_theme_font_override("font", spin_btn.get_theme_font("font"))
	spin_lbl.add_theme_font_size_override("font_size", spin_btn.get_theme_font_size("font_size"))
	spin_lbl.add_theme_color_override("font_color", spin_btn.get_theme_color("font_color"))
	spin_lbl.size_flags_vertical = SIZE_SHRINK_CENTER
	sh.add_child(spin_lbl)
	spin_ico = TextureRect.new()
	spin_ico.texture = VK.tex("res://assets/icons/resources/linh_thach.png")
	spin_ico.custom_minimum_size = Vector2(28, 28)
	spin_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spin_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	spin_ico.size_flags_vertical = SIZE_SHRINK_CENTER
	spin_ico.mouse_filter = MOUSE_FILTER_IGNORE
	sh.add_child(spin_ico)
	left_lock =full(PanelContainer.new())
	left_lock.add_theme_stylebox_override("panel", box(Color(0.067, 0.055, 0.047, 0.72), Color(0, 0, 0, 0), 0, 12, 20))
	left_lock.mouse_filter = MOUSE_FILTER_STOP
	var ll := label(Txt.t("ui.board.locked"), 14, Color(0.94, 0.79, 0.42))
	ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ll.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	left_lock.add_child(ll)
	left_wrap.add_child(left_lock)

	board_banner = label("", 26, Color(0.94, 0.79, 0.42))
	board_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board_banner.add_theme_constant_override("outline_size", 10)
	board_banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	board_banner.size = Vector2(320, 40)
	board_banner.modulate = Color(1, 1, 1, 0)
	board_banner.mouse_filter = MOUSE_FILTER_IGNORE
	board_banner.z_index = 10
	play.add_child(board_banner)

	var center := VBoxContainer.new()
	center.size_flags_horizontal = SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation", 10)
	body.add_child(center)
	# dải dự báo: yêu đợt này · đợt sau · boss sắp tới
	# dải yêu triều nằm trong khung cắt: nhiều nhóm yêu thì thẻ cuối bị cắt, không đẩy cả màn trượt ra ngoài
	var wsc := ScrollContainer.new()
	wsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	wsc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	center.add_child(wsc)
	wave_strip = HBoxContainer.new()
	wave_strip.add_theme_constant_override("separation", 8)
	wave_strip.custom_minimum_size.y = 54
	wave_strip.size_flags_horizontal = SIZE_EXPAND_FILL
	wsc.add_child(wave_strip)
	# sân: bview giữ toạ độ 900×380, phóng bằng Control.scale cho vừa field_wrap (xem _fit_field)
	field_wrap = Control.new()
	field_wrap.size_flags_horizontal = SIZE_EXPAND_FILL
	field_wrap.mouse_filter = MOUSE_FILTER_IGNORE
	field_wrap.resized.connect(_fit_field)
	get_viewport().size_changed.connect(_fit_field) # chiều cao màn đổi mà cột giữa không đổi rộng
	center.add_child(field_wrap)
	bview = FieldView.new()
	bview.finished.connect(_on_battle_finished)
	bview.unit_clicked.connect(func(id): act(func(): G.toggle_select(id)))
	bview.realm_badge_clicked.connect(_open_breakthrough)
	bview.unit_placed.connect(_on_place)
	bview.unit_merged.connect(_on_merge)
	field_wrap.add_child(bview)
	# nút nổi ở góc dưới phải sân: Vào trận (chuẩn bị) / tốc độ (giao chiến); hết đợt tự chuyển
	field_btns = HBoxContainer.new()
	field_btns.add_theme_constant_override("separation", 6)
	field_btns.mouse_filter = MOUSE_FILTER_IGNORE
	field_wrap.add_child(field_btns)
	# thanh cổ vật: nổi ở góc trên trái của sân (đặt chỗ trong _fit_field); hover xem chi tiết
	p_relics = GridContainer.new()
	p_relics.columns = 12
	p_relics.mouse_filter = MOUSE_FILTER_IGNORE
	p_relics.add_theme_constant_override("h_separation", 4)
	p_relics.add_theme_constant_override("v_separation", 4)
	p_relics.custom_minimum_size.y = RELIC_ICON
	field_wrap.add_child(p_relics)
	btn_go = primary(btn(Txt.t("ui.go"), start_battle), Color(0.9, 0.7, 0.32))
	if VK.tex(UI + "btn_gold.png") != null:
		skin_button(btn_go, "btn_gold", Color(0.14, 0.09, 0.04))
		btn_go.text = Txt.t("ui.go")
		if VK.tex(UI + "icon_swords.png") != null:
			btn_go.icon = VK.tex(UI + "icon_swords.png")
			btn_go.add_theme_constant_override("icon_max_width", 34)
	btn_go.custom_minimum_size = Vector2(196, 60)
	btn_go.add_theme_font_size_override("font_size", 26 if VK.tex(UI + "btn_gold.png") != null else 20)
	btn_go.tooltip_text = Txt.t("ui.go")
	btn_go.focus_mode = FOCUS_NONE # không cho Enter/Space bấm nhầm khi đang kéo
	field_btns.add_child(btn_go)
	speed_box = HBoxContainer.new()
	speed_box.add_theme_constant_override("separation", 6)
	field_btns.add_child(speed_box)
	for sp in [1.0, 2.0, 4.0]:
		var spd: float = sp
		var sb := btn("%d×" % int(sp), func():
			bview.speed = spd
			_sync_speed())
		sb.custom_minimum_size = Vector2(52, 42)
		sb.focus_mode = FOCUS_NONE
		speed_box.add_child(sb)
		speed_btns.append([spd, sb])
	var skb := btn(Txt.t("ui.play.skip"), func(): bview.skip())
	skb.custom_minimum_size = Vector2(0, 42)
	skb.focus_mode = FOCUS_NONE
	speed_box.add_child(skb)

	# ---- dock dưới: Nhân vật (trái) | 4 tab Đội hình · Phường Thị · Túi đan · Thống kê (phải)
	var dm := MarginContainer.new()
	for s in ["left", "right", "bottom"]:
		dm.add_theme_constant_override("margin_" + s, 12)
	root.add_child(dm)
	var dh := HBoxContainer.new()
	dh.custom_minimum_size.y = DOCK_H
	dh.add_theme_constant_override("separation", 12)
	dm.add_child(dh)
	# panel Nhân vật
	var cpanel := PanelContainer.new()
	cpanel.add_theme_stylebox_override("panel", _dock_frame())
	cpanel.size_flags_horizontal = SIZE_EXPAND_FILL
	cpanel.size_flags_stretch_ratio = 0.42
	deco(cpanel, "deco_bamboo", 170.0, 0.3)
	dh.add_child(cpanel)
	var csec := VBoxContainer.new()
	csec.add_theme_constant_override("separation", 6)
	cpanel.add_child(csec)
	var chead := HBoxContainer.new()
	chead.add_theme_constant_override("separation", 10)
	csec.add_child(chead)
	chead.add_child(heading(Txt.t("ui.char.title"), 26))
	var csp := Control.new()
	csp.size_flags_horizontal = SIZE_EXPAND_FILL
	chead.add_child(csp)
	char_discard = btn("", _discard_sel)
	char_discard.focus_mode = FOCUS_NONE
	char_discard.size_flags_vertical = SIZE_SHRINK_CENTER
	char_discard.add_theme_color_override("font_color", Color(0.96, 0.56, 0.5))
	chead.add_child(char_discard)
	char_box = VBoxContainer.new()
	char_box.size_flags_vertical = SIZE_EXPAND_FILL
	csec.add_child(char_box)
	# panel tab
	var tpanel := PanelContainer.new()
	tpanel.add_theme_stylebox_override("panel", _dock_frame())
	tpanel.size_flags_horizontal = SIZE_EXPAND_FILL
	tpanel.size_flags_stretch_ratio = 0.58
	dh.add_child(tpanel)
	var tsec := VBoxContainer.new()
	tsec.add_theme_constant_override("separation", 6)
	tpanel.add_child(tsec)
	var thead := HBoxContainer.new()
	thead.add_theme_constant_override("separation", 6)
	tsec.add_child(thead)
	for k in DOCK_TABS:
		var kk: String = k
		var tb := Button.new()
		tb.flat = false # nút flat không vẽ stylebox → mất gạch chân vàng
		tb.focus_mode = FOCUS_NONE
		tb.add_theme_font_override("font", caps_font)
		tb.add_theme_font_size_override("font_size", 15)
		tb.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		tb.icon = VK.tex(UI + "tab_%s.png" % kk) # icon ngà một màu, tô theo trạng thái ở _sync_dock_tabs
		tb.custom_minimum_size = Vector2(0, 40)
		tb.add_theme_constant_override("icon_max_width", 24)
		tb.add_theme_constant_override("h_separation", 5)
		tb.tooltip_text = Txt.t("ui.dock." + kk)
		tb.pressed.connect(func():
			sfx.play("click")
			_set_dock_tab(kk))
		thead.add_child(tb)
		tab_btns[kk] = tb
	var tsp := Control.new()
	tsp.size_flags_horizontal = SIZE_EXPAND_FILL
	thead.add_child(tsp)
	for k in DOCK_TABS:
		var ex := HBoxContainer.new()
		ex.add_theme_constant_override("separation", 8)
		ex.size_flags_vertical = SIZE_SHRINK_CENTER
		thead.add_child(ex)
		tab_extra[k] = ex
	var tbody := VBoxContainer.new()
	tbody.size_flags_vertical = SIZE_EXPAND_FILL
	tbody.custom_minimum_size.y = 168 # = chiều cao thẻ Đội hình: dock giữ nguyên cao khi đổi tab / vào trận
	tsec.add_child(tbody)
	# tab Đội hình
	roster_hint = label("", 12, Color(0.66, 0.6, 0.54))
	roster_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	roster_hint.custom_minimum_size.x = 215
	tab_extra["roster"].add_child(roster_hint)
	formation_picker = OptionButton.new()
	formation_picker.fit_to_longest_item = false
	formation_picker.custom_minimum_size.x = 165
	formation_picker.item_selected.connect(func(index):
		if G.phase == "prep":
			G.formation_focus = formation_picker.get_item_metadata(index)
			render_play())
	tab_extra["roster"].add_child(formation_picker)
	roster_fit = btn(Txt.t("ui.roster.fit"), func(): act(func(): G.fit_cap())) # G đổi mỗi ván: đọc lúc bấm
	roster_fit.focus_mode = FOCUS_NONE
	roster_fit.visible = false
	tab_extra["roster"].add_child(roster_fit)
	var rsc := ScrollContainer.new()
	rsc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rsc.size_flags_vertical = SIZE_EXPAND_FILL
	tbody.add_child(rsc)
	tab_panes["roster"] = rsc
	roster_row = HBoxContainer.new()
	roster_row.add_theme_constant_override("separation", 8)
	rsc.add_child(roster_row)
	# tab Phường Thị: 4 lá phù bày ngang
	pill_hint = label("", 12, Color("ffdb82"))
	pill_hint.size_flags_vertical = SIZE_SHRINK_CENTER
	pill_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	pill_hint.custom_minimum_size.x = 142
	pill_hint.mouse_filter = MOUSE_FILTER_STOP
	tab_extra["shop"].add_child(pill_hint)
	merch_note = btn("", func():
		merch_seen = "" # mở lại bảng Thương Nhân giữa màn
		render_play())
	merch_note.add_theme_font_size_override("font_size", 12)
	merch_note.size_flags_vertical = SIZE_SHRINK_CENTER
	merch_note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	merch_note.custom_minimum_size.x = 200
	merch_note.focus_mode = FOCUS_NONE
	tab_extra["shop"].add_child(merch_note)
	shop_refresh = btn("", func(): act(func(): G.shop.refresh(G)))
	shop_refresh.focus_mode = FOCUS_NONE
	tab_extra["shop"].add_child(shop_refresh)
	# một hàng ngang: quầy đan (+ vạch vàng + kệ Thương Nhân khi có)
	shop_list = HBoxContainer.new()
	shop_list.add_theme_constant_override("separation", 8)
	shop_list.size_flags_vertical = SIZE_EXPAND_FILL
	tbody.add_child(shop_list)
	tab_panes["shop"] = shop_list
	# tab Túi đan
	var bag_box := VBoxContainer.new()
	bag_box.add_theme_constant_override("separation", 6)
	bag_box.size_flags_vertical = SIZE_EXPAND_FILL
	tbody.add_child(bag_box)
	tab_panes["bag"] = bag_box
	var bsc := ScrollContainer.new()
	bsc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bsc.size_flags_vertical = SIZE_EXPAND_FILL
	bag_box.add_child(bsc)
	bag_list = HBoxContainer.new()
	bag_list.add_theme_constant_override("separation", 8)
	bag_list.size_flags_vertical = SIZE_EXPAND_FILL
	bsc.add_child(bag_list)
	bag_active = rich("", 12)
	bag_box.add_child(bag_active)
	# tab Thống kê
	stats_total = label("", 13, Color(0.75, 0.69, 0.6))
	stats_total.size_flags_vertical = SIZE_SHRINK_CENTER
	tab_extra["stats"].add_child(stats_total)
	for sc_key in ["wave", "run"]:
		var sk: String = sc_key
		var sbtn := btn(Txt.t("ui.stats." + sk), func():
			stats_scope = sk
			_render_stats())
		sbtn.toggle_mode = true
		sbtn.focus_mode = FOCUS_NONE
		tab_extra["stats"].add_child(sbtn)
		stats_scope_btns[sk] = sbtn
	var ssc := ScrollContainer.new()
	ssc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER # cắt dòng dài; DISABLED lấy bề rộng con làm tối thiểu → dock tràn màn
	ssc.size_flags_vertical = SIZE_EXPAND_FILL
	tbody.add_child(ssc)
	tab_panes["stats"] = ssc
	stats_list = VBoxContainer.new()
	stats_list.add_theme_constant_override("separation", 4)
	stats_list.size_flags_horizontal = SIZE_EXPAND_FILL
	ssc.add_child(stats_list)
	play.add_child(edge)


## Ô tài nguyên trên thanh trên: biểu tượng lớn + chú thích nhỏ; trả về cột chữ để gắn giá trị.
func _res_chip(parent: Control, icon_path: String, caption: String) -> VBoxContainer:
	# kiểu thuỷ mặc: không khung, phân cách bằng vạch vàng mảnh (_vline)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	parent.add_child(h)
	var ic := texrect(icon_path, 34)
	ic.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(ic)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	h.add_child(v)
	v.add_child(label(caption, 14, Color(0.78, 0.72, 0.62)))
	return v


## Khung panel dock (Đội hình / Phường Thị): lề trên/dưới gọn để dock vừa màn 1080.
func _dock_frame() -> StyleBox:
	var sb: StyleBox = skin("panel_frame", 48, 14, box(C_PANEL, C_LINE, 1, 12, 12))
	sb.content_margin_top = 4
	sb.content_margin_bottom = 8
	sb.content_margin_left = 22 # tránh hoa văn góc khung
	return sb


## Gạch chân vàng dưới tab đang mở; tab khác trong suốt.
func _tab_style(on: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = C_GOLD if on else Color(0, 0, 0, 0)
	sb.border_width_bottom = 2
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_bottom = 2
	return sb


func _open_breakthrough(uid: int) -> void:
	if G == null or rolling or bview.battle != null or overlay.visible:
		return
	var u = G.get_unit(uid)
	if u == null:
		return
	var state := PlayUI.realm_badge(G, u)
	if state != PlayUI.BREAK_BUY and state != PlayUI.BREAK_READY:
		return
	G.sel = uid
	if not G.trial("pills"):
		dock_tab = "bag" if state == PlayUI.BREAK_READY else "shop"
	sfx.play("click")
	render_play()
	if dock_tab == "bag" and not G.trial("pills"):
		var pid := Game.break_pill(u)
		for i in G.shop.bag.size():
			if G.shop.bag[i].id == pid:
				_reveal_bag_card(i)
				break


func _reveal_bag_card(index: int) -> void:
	var scroll := bag_list.get_parent() as ScrollContainer
	scroll.ensure_control_visible.call_deferred(bag_list.get_child(index))


func _buy_shop_item(index: int, shelf_name := "counter", card: Control = null) -> void:
	if rolling or not G.shop.buy(G, index, shelf_name):
		return
	var bought_id: String = G.shop.shelf(shelf_name)[index].id
	var origin := card.get_global_rect().get_center() if card != null else get_global_mouse_position()
	var breakthrough := shelf_name == "counter" and Game.BREAK_PILL.has(G.shop.slots[index].id)
	if breakthrough:
		dock_tab = "bag"
	render_play()
	_fly_relic(bought_id, origin)
	if breakthrough:
		_reveal_bag_card(G.shop.bag.size() - 1)


func _set_dock_tab(k: String) -> void:
	dock_tab = k
	_sync_dock_tabs()
	if k == "stats":
		_render_stats()


var pill_hint: Label


## Ưu tiên dùng đan trong túi trước khi nhắc mua tiếp cùng loại.
func _breakthrough_hints() -> Dictionary:
	var hints := {"shop": {}, "bag": {}}
	if G == null or G.phase != "prep" or G.trial("pills"):
		return hints
	for u in G.units:
		var pid := Game.break_pill(u)
		if pid.is_empty() or Game.has_pending(u):
			continue
		var dest: Dictionary = hints.bag if G.shop.bag.any(func(p): return p.id == pid) else hints.shop
		if not dest.has(pid) or u.id == G.sel:
			dest[pid] = VK.sect_name(u.sect) + " · " + VK.el_name(u.el)
	return hints


func _pill_frame(owned: bool) -> StyleBoxFlat:
	var edge := Color("46ebbd") if owned else Color("ffbf32")
	var frame := box(Color("cbf6df") if owned else Color("ffe29b"), edge, 3, 10, 9)
	frame.shadow_color = Color(edge, 0.48)
	frame.shadow_size = 4
	return frame


## Phường Thị luôn có viền riêng, gạch chân đánh dấu tab đang mở.
func _sync_dock_tabs() -> void:
	var hints := _breakthrough_hints()
	for k in DOCK_TABS:
		var on: bool = k == dock_tab
		tab_panes[k].visible = on
		tab_extra[k].visible = on
		var tb: Button = tab_btns[k]
		var n: int = G.shop.bag.size() if k == "bag" and G != null else 0
		tb.text = Txt.t("ui.dock." + k) + (" (%d)" % n if n > 0 else "")
		tb.tooltip_text = Txt.t("ui.dock." + k) + (" (%d)" % n if n > 0 else "")
		var col: Color = Color("ffda81") if on else Color("d0bfa5")
		if k == "shop":
			col = Color("fff0b6")
		var needed: Dictionary = hints.get(k, {})
		if not needed.is_empty():
			col = Color("aaffdf") if k == "bag" else Color("fff2b8")
			tb.text = "✦ " + tb.text
			for pid in needed:
				tb.tooltip_text += "\n" + Txt.t("ui.dock.use_pill" if k == "bag" else "ui.dock.buy_pill", {"pill": Shop.item_name(pid), "unit": needed[pid]})
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color",
				"icon_normal_color", "icon_pressed_color", "icon_focus_color"]:
			tb.add_theme_color_override(c, col)
		tb.add_theme_color_override("icon_hover_color", col.lightened(0.2))
		tb.add_theme_color_override("font_hover_color", col.lightened(0.2))
		for st in ["normal", "hover", "pressed", "focus"]:
			var style := _tab_style(on)
			if k == "shop":
				style = box(Color("913c1b") if on or st == "hover" else Color("572812"), Color("dfac51"), 1, 7, 7)
				style.border_width_bottom = 3 if on else 1
			if not needed.is_empty():
				var bg := Color("105644") if k == "bag" else Color("983b11")
				var edge := Color("51edbc") if k == "bag" else Color("ffcb46")
				style = box(bg.lightened(0.08) if on or st == "hover" else bg, edge, 2, 7, 6)
				style.border_width_bottom = 4 if on else 2
				style.shadow_color = Color(edge, 0.45)
				style.shadow_size = 4
			tb.add_theme_stylebox_override(st, style)


## Vạch dọc vàng mảnh ngăn các cụm trên header.
func _vline() -> Control:
	var c := ColorRect.new()
	c.color = Color(C_GOLD, 0.35)
	c.custom_minimum_size = Vector2(1, 40)
	c.size_flags_vertical = SIZE_SHRINK_CENTER
	c.mouse_filter = MOUSE_FILTER_IGNORE
	return c


## Tô sáng nút tốc độ đang chọn.
func _sync_speed() -> void:
	for p in speed_btns:
		var b: Button = p[1]
		if is_equal_approx(float(p[0]), bview.speed):
			primary(b)
		else:
			for k in ["normal", "hover", "pressed"]:
				b.remove_theme_stylebox_override(k)
			for k in ["font_color", "font_hover_color", "font_pressed_color"]:
				b.remove_theme_color_override(k)


## Nút nhỏ (chữ 11, cao 22) cho các điều khiển ◇ quanh bàn chiêu mộ.
func _small_btn(text: String, cb: Callable) -> Button:
	var b := btn(text, cb)
	b.custom_minimum_size.y = 22
	b.add_theme_font_size_override("font_size", 11)
	b.focus_mode = Control.FOCUS_NONE
	return b


## Phóng sân cho vừa chiều rộng cột giữa (giới hạn chiều cao để thanh dưới luôn lọt màn), căn giữa ngang,
## rồi đặt cụm nút vào góc dưới phải của sân.
func _fit_field() -> void:
	if field_wrap == null or bview == null:
		return
	var max_h := get_viewport_rect().size.y - FIELD_RESERVED_H
	var k := PlayUI.field_scale(Vector2(field_wrap.size.x, max_h))
	# phủ kín bề ngang như hình mẫu: được phóng thêm tới 25%; phần thừa cắt 60% ở trên (trời), 40% ở dưới (đất trống dưới hàng gần nhất)
	var kw := minf(field_wrap.size.x / PlayUI.FIELD_W, k * 1.25)
	var crop := 0.0
	if kw > k:
		crop = PlayUI.FIELD_H * kw - max_h
		k = kw
	field_wrap.clip_contents = crop > 0.0
	bview.scale = Vector2(k, k)
	bview.position = Vector2(floorf((field_wrap.size.x - PlayUI.FIELD_W * k) / 2.0), -floorf(maxf(0.0, crop) * 0.6))
	var want := ceilf(PlayUI.FIELD_H * k - maxf(0.0, crop))
	if absf(field_wrap.custom_minimum_size.y - want) > 0.5:
		field_wrap.custom_minimum_size.y = want
	field_btns.reset_size()
	var fs := field_btns.get_combined_minimum_size()
	field_btns.position = Vector2(bview.position.x + PlayUI.FIELD_W * k - fs.x - 14, want - fs.y - 14) # góc dưới phải phần sân nhìn thấy
	p_relics.position = Vector2(maxf(0.0, bview.position.x) + 12, 12) # góc trên trái phần sân nhìn thấy


## Hiện đúng nút theo pha: chuẩn bị → Vào trận; giao chiến → tốc độ; hết đợt → không nút (tự chuyển).
func _sync_field_buttons() -> void:
	var b = bview.battle
	btn_go.visible = b == null
	speed_box.visible = b != null and b.over == ""
	_sync_speed()
	_fit_field()


## Viên màu hành (chữ tối trên nền màu ngũ hành).
func el_pill(el: String, fs := 11) -> Label:
	var l := label(VK.el_name(el), fs, Color(0.07, 0.06, 0.05))
	var sb := box(VK.EL_COLOR[el], VK.EL_COLOR[el], 0, 5, 0)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	l.add_theme_stylebox_override("normal", sb)
	l.size_flags_vertical = SIZE_SHRINK_CENTER # không kéo giãn theo hàng
	return l


## Dải yêu triều trên sân: mỗi nhóm yêu một thẻ; khi chọn đệ tử, nhóm bị khắc viền xanh, nhóm khắc lại viền đỏ;
## lúc giao chiến hiện còn/tổng và làm mờ nhóm đã diệt hết.
## Chỉ dựng lại khi dữ liệu hiển thị đổi (đợt, người đang chọn, số yêu còn) — dựng lại liên tục sẽ làm mất tooltip.
func _render_wave_strip() -> void:
	if G == null:
		return
	var b = bview.battle
	var su = G.get_unit(G.sel) if G.sel >= 0 and b == null else null
	var groups: Array = PlayUI.wave_groups(G.wave, b, G.surge)
	var key := "%d|%s|%s|%s|%.2f" % [G.wave, b != null, su.el if su != null else "", str(groups.map(func(x): return x.alive)), G.surge]
	if key == strip_key:
		return
	strip_key = key
	clear(wave_strip)
	for grp in groups:
		var d = VK.ENEMY[grp.type]
		var mark: int = 0 if su == null else PlayUI.khac_mark(su.el, grp.el)
		var border := C_LINE
		if grp.boss:
			border = C_RED
		if mark == 1:
			border = Color(0.5, 0.86, 0.6)
		elif mark == -1:
			border = Color(0.96, 0.56, 0.5)
		var st: Vector2 = Battle.enemy_stats(grp.type, G.wave, G.surge)
		var cnt: String = "%d×" % grp.count if b == null else Txt.t("ui.wave.alive", {"n": grp.alive, "max": grp.count})
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.add_child(label("%s %s" % [cnt, grp.name], 15))
		row.add_child(el_pill(grp.el, 12))
		var pc := _strip_card(grp.type, Txt.t("ui.wave.boss_now") if grp.boss else (Txt.t("ui.wave.follow") if grp.phase == 1 else ""), row, border, 2 if (mark != 0 or grp.boss) else 1)
		pc.tooltip_text = Txt.t("ui.wave.enemy_tip", {"enemy": grp.name, "hp": int(st.x), "sp": "%.1f" % float(d.sp), "dmg": int(st.y)}) + "\n" + Txt.t_or("enemy." + String(grp.type), "enemy.default") + ("\n" + Txt.t("ui.wave.follow_tip") if grp.phase == 1 else "")
		if b != null and grp.alive == 0:
			pc.modulate.a = 0.4
	# yêu triều cảm ứng: chỉ hiện khi lệch khỏi ×1
	if not is_equal_approx(G.surge, 1.0):
		var up: bool = G.surge > 1.0
		var sl := label(Txt.t("ui.wave.surge", {"mult": ("%.2f" % G.surge).replace(".", Txt.t("fmt.decimal"))}), 15, Color(1.0, 0.6, 0.5) if up else Color(0.5, 0.86, 0.6))
		sl.tooltip_text = Txt.t("ui.wave.surge_tip", {"mult": "%.2f" % G.surge, "pct": roundi(Game.SURGE_EASY * 100), "min": "%.2f" % Game.SURGE_MIN, "max": "%.2f" % Game.SURGE_MAX})
		sl.mouse_filter = MOUSE_FILTER_PASS
		sl.size_flags_vertical = SIZE_SHRINK_CENTER
		wave_strip.add_child(sl)
	# đợt sau (chỉ lúc chuẩn bị) và boss sắp tới (căn phải)
	var nx: Dictionary = PlayUI.wave_brief(G.wave + 1, G.surge)
	if b == null and not nx.is_empty() and groups.size() < 3: # đợt nhiều nhóm yêu: bỏ thẻ đợt sau cho đỡ chật
		var r2 := HBoxContainer.new()
		r2.add_theme_constant_override("separation", 6)
		r2.add_child(label(nx.text, 15))
		r2.add_child(el_pill(nx.el, 12))
		_strip_card(nx.type, Txt.t("ui.wave.next"), r2, C_LINE, 1).modulate.a = 0.85
	var bw: int = PlayUI.next_boss_wave(G.wave + 1)
	if bw > 0 and not groups.any(func(x): return x.boss):
		var sp := Control.new()
		sp.size_flags_horizontal = SIZE_EXPAND_FILL
		wave_strip.add_child(sp)
		var bg: Dictionary = PlayUI.wave_groups(bw).filter(func(x): return x.boss)[0]
		var r3 := label(Txt.t("ui.wave.boss_in", {"enemy": bg.name, "n": int(bw - G.wave)}), 15, Color(1.0, 0.72, 0.64))
		_strip_card(bg.type, Txt.t("ui.wave.boss_at", {"n": bw}), r3, Color(C_RED, 0.7), 1)


## Một thẻ trong dải dự báo: ảnh yêu + dòng chú thích nhỏ (rỗng = bỏ) + nội dung.
func _strip_card(enemy_type: String, caption: String, content: Control, border: Color, bw: int) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := box(Color(0.09, 0.075, 0.058), border, bw, 10, 4)
	sb.content_margin_left = 6
	sb.content_margin_right = 14
	var sk: StyleBox = sb
	if border == C_LINE:
		sk = skin("card_frame", 24, 6, sb)
	elif border.r > border.g * 2.0 and border.r > 0.6: # đỏ: thẻ boss
		sk = skin("card_frame_red", 24, 6, sb)
	if sk != sb:
		sk.content_margin_left = 8
		sk.content_margin_right = 16
	pc.add_theme_stylebox_override("panel", sk)
	pc.mouse_filter = MOUSE_FILTER_STOP
	wave_strip.add_child(pc)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	pc.add_child(h)
	var icon := texrect(VK.enemy_tex(enemy_type), 42)
	h.add_child(icon)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	if caption != "": # nhóm yêu thường của đợt này: bỏ chú thích cho gọn, chỉ một dòng
		v.add_child(label(caption, 15, Color(0.8, 0.74, 0.64)))
	v.add_child(content)
	return pc


## Dock dưới: panel Nhân vật + nội dung 4 tab (chỉ tab đang mở hiện).
func _render_bar() -> void:
	_sync_dock_tabs()
	_render_char()
	_render_roster()
	_render_bag()
	_render_stats()


## Tab Túi đan: mỗi đan một lá phù (biểu tượng, tên, mô tả, nút Dùng) + dòng món đang hiệu lực.
func _render_bag() -> void:
	if bag_list == null or G == null:
		return
	clear(bag_list)
	var sh = G.shop
	var ready: Dictionary = _breakthrough_hints().bag
	if sh.bag.is_empty():
		bag_list.add_child(label(Txt.t("ui.bag.empty"), 13, Color(0.5, 0.45, 0.4)))
	for i in sh.bag.size():
		var pit: Dictionary = Shop.item(sh.bag[i].id)
		var bi: int = i
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(170, 0)
		card.add_theme_stylebox_override("panel", skin("card_paper", 28, 12, box(C_PAPER, Color(0.72, 0.6, 0.37), 1, 10, 10)))
		card.tooltip_text = Shop.desc(pit.id)
		if ready.has(pit.id):
			card.add_theme_stylebox_override("panel", _pill_frame(true))
			card.tooltip_text += "\n" + Txt.t("ui.bag.break_for", {"unit": ready[pit.id]})
		bag_list.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		card.add_child(v)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 6)
		v.add_child(top)
		var art := TextureRect.new()
		art.texture = _shop_item_icon(pit.id)
		art.custom_minimum_size = Vector2(32, 32)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.mouse_filter = MOUSE_FILTER_IGNORE
		top.add_child(art)
		var nm := label(Shop.item_name(pit.id), 15, C_INK)
		nm.add_theme_font_override("font", get_theme_font("bold_font", "RichTextLabel"))
		nm.size_flags_vertical = SIZE_SHRINK_CENTER
		top.add_child(nm)
		var desc := rich("[color=#3a2c1a]%s[/color]" % Shop.desc(pit.id), 14)
		desc.size_flags_vertical = SIZE_EXPAND_FILL
		desc.clip_contents = true
		v.add_child(desc)
		var ub := btn(Txt.t("ui.bag.use"), func(): _use_pill(bi))
		primary(ub, Color(0.17, 0.12, 0.07), Color(0.95, 0.8, 0.48))
		ub.focus_mode = FOCUS_NONE
		var tgt = G.get_unit(G.sel)
		ub.tooltip_text = Shop.desc(pit.id) + ("\n" + Txt.t("ui.bag.need_target") if sh.pill_needs_target(i) else "")
		if sh.pill_needs_target(i) and tgt != null and not sh.pill_fits(G, i, tgt):
			ub.tooltip_text += "\n" + Txt.t("ui.bag.cannot_use", {"sect": VK.sect_name(tgt.sect), "realm": Game.realm_name(tgt)})
		if sh.pill_blocked(G, i):
			ub.tooltip_text += "\n" + Txt.t("ui.bag.block_trial" if G.trial("pills") else ("ui.bag.block_war" if G.way == "war" else "ui.bag.block_full"))
		ub.disabled = G.phase != "prep" or rolling or sh.pill_blocked(G, i) or (sh.pill_needs_target(i) and not sh.pill_fits(G, i, tgt))
		if ready.has(pit.id):
			var prompt := Txt.t("ui.bag.pick_unit" if tgt == null or not sh.pill_fits(G, i, tgt) else "ui.bag.break")
			desc.text = "[color=#104b39]%s\n%s[/color]" % [prompt, ready[pit.id]]
			if not ub.disabled and not Game.has_pending(tgt):
				ub.text = Txt.t("ui.bag.break")
				ub.tooltip_text = "%s · %s → %s" % [VK.sect_name(tgt.sect), VK.realm_name(tgt.realm), VK.realm_name(tgt.realm + 1)]
				ub.mouse_default_cursor_shape = CURSOR_POINTING_HAND
				ub.add_theme_font_override("font", caps_font)
				ub.add_theme_font_size_override("font_size", 15)
				primary(ub, Color("086049"), Color("fff6c9"))
				for state in ["normal", "hover", "pressed"]:
					var glow := box(Color("086049") if state == "normal" else Color("008161"), Color("ffcf53"), 2, 8, 7)
					glow.shadow_color = Color("0dbc89bb")
					glow.shadow_size = 5
					ub.add_theme_stylebox_override(state, glow)
		if not G.mods.get("sell_pill", false):
			v.add_child(ub)
			continue
		# ◇ Đan Thương: nút Bán nửa giá cạnh nút Dùng
		var br := HBoxContainer.new()
		br.add_theme_constant_override("separation", 4)
		ub.size_flags_horizontal = SIZE_EXPAND_FILL
		br.add_child(ub)
		var sb := btn(Txt.t("ui.bag.sell", {"n": int(pit.price) / 2}), func(): act(func(): G.shop.sell_pill(G, bi)))
		sb.focus_mode = FOCUS_NONE
		sb.add_theme_font_size_override("font_size", 12)
		sb.tooltip_text = Txt.t("ui.bag.sell_tip", {"pill": Shop.item_name(pit.id)})
		sb.disabled = G.phase != "prep" or rolling
		br.add_child(sb)
		v.add_child(br)
	var names: Array = _effect_labels()
	bag_active.text = "[color=%s]%s[/color] %s" % [MUTED, Txt.t("ui.bag.active"), "—" if names.is_empty() else " · ".join(names)]


## Nhãn cổ vật đang có + phù/món đang hiệu lực (túi đan và thanh đầu màn dùng chung).
const RELIC_ICON := 40 # cỡ ô biểu tượng trên thanh cổ vật
var relic_nodes := {}


## Thanh cổ vật (góc trên trái, dưới linh mạch): cổ vật viền màu phẩm, rồi bùa đang hiệu lực viền xám; hover xem chi tiết.
func _render_relic_bar() -> void:
	clear(p_relics)
	relic_nodes.clear()
	var items: Array = []
	for id in G.shop.relics.owned:
		var it: Dictionary = Shop.item(id)
		var tier: Dictionary = VK.RELIC_TIER[int(it.tier)]
		items.append({"id": id, "col": tier.color, "tip": PlayUI.relic_tip(G.shop.relics, id, meta.relic_pairs_seen)})
	for a in G.shop.active:
		items.append({"id": a.id, "col": Color(0.6, 0.58, 0.52), "tip": "%s\n%s" % [_active_label(a), Shop.desc(a.id)]})
	p_relics.visible = not items.is_empty()
	for item in items:
		var icon := _relic_icon(item.id, item.col, item.tip, RELIC_ICON)
		p_relics.add_child(icon)
		if G.shop.relics.has(item.id):
			relic_nodes[item.id] = icon
			icon.mouse_entered.connect(_highlight_pair.bind(item.id, true))
			icon.mouse_exited.connect(_highlight_pair.bind(item.id, false))
	p_relics.reset_size()


func _highlight_pair(id: String, enabled: bool) -> void:
	for pair in Shop.Relics.pairs_of(id):
		var other: String = pair.b if pair.a == id else pair.a
		if relic_nodes.has(other):
			relic_nodes[other].modulate = Color(1.55, 1.4, 1.1) if enabled else Color.WHITE


func _fly_relic(id: String, origin: Vector2) -> void:
	if not relic_nodes.has(id):
		return
	var target: Control = relic_nodes[id]
	await get_tree().process_frame
	if not is_instance_valid(target) or not target.is_inside_tree():
		return
	var ghost := TextureRect.new()
	ghost.texture = _shop_item_icon(id)
	ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ghost.mouse_filter = MOUSE_FILTER_IGNORE
	ghost.size = Vector2.ONE * RELIC_ICON
	ghost.z_index = 100
	add_child(ghost)
	ghost.global_position = origin - ghost.size * 0.5
	var flight := ghost.create_tween()
	flight.tween_property(ghost, "global_position", target.global_position, 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	flight.tween_callback(ghost.queue_free)
	flight.tween_callback(func():
		if not is_instance_valid(target) or not target.is_inside_tree():
			return
		_highlight_pair(id, true)
		target.modulate = Color(1.8, 1.6, 1.3)
		var flash := target.create_tween()
		flash.tween_property(target, "modulate", Color.WHITE, 0.35)
		flash.tween_callback(_highlight_pair.bind(id, false)))


## Ô biểu tượng cổ vật: nền tối, viền màu phẩm, ảnh món (thiếu ảnh thì chữ glyph), tooltip chi tiết.
func _relic_icon(id: String, col: Color, tip: String, size_px: int) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color(0.1, 0.08, 0.06), col, 2 if size_px < 40 else 3, 5, 1))
	p.custom_minimum_size = Vector2(size_px, size_px)
	p.tooltip_text = tip
	p.mouse_filter = MOUSE_FILTER_STOP
	var tex := _shop_item_icon(id)
	if tex != null:
		var tier := int(Shop.item(id).get("tier", 0))
		if tier > 0:
			var frame := ColorRect.new()
			frame.mouse_filter = MOUSE_FILTER_IGNORE
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://assets/fx/shader/relic_frame.gdshader")
			mat.set_shader_parameter("tier", tier)
			mat.set_shader_parameter("tint", col)
			frame.material = mat
			p.add_child(frame)
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = MOUSE_FILTER_IGNORE
		p.add_child(tr)
	else:
		var gl := label(String(Shop.item(id).get("glyph", "◆")), int(size_px * 0.55), col.lightened(0.3))
		gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		gl.mouse_filter = MOUSE_FILTER_IGNORE
		p.add_child(gl)
	if Shop.item(id).kind == "co_vat" and G.shop.relics.matches_owned(id):
		var star := label("✦", 14, Color("ffdc64"))
		star.add_theme_color_override("font_outline_color", Color("382007"))
		star.add_theme_constant_override("outline_size", 4)
		star.size_flags_horizontal = SIZE_SHRINK_END
		star.size_flags_vertical = SIZE_SHRINK_BEGIN
		star.mouse_filter = MOUSE_FILTER_IGNORE
		p.add_child(star)
	return p


## Bảng chọn cổ vật thưởng boss (giữa màn): bấm một thẻ để nhận; không có nút bỏ qua.
func _render_relic_pick() -> bool:
	var offer: Array = G.shop.relic_offer
	var version: int = G.shop.offer_ver
	if offer.is_empty():
		return false
	var title := heading(Txt.t("ui.loot.title"), 26)
	title.add_theme_font_override("font", caps_font)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modal_box.add_child(title)
	var sub := label(Txt.t("ui.loot.sub", {"n": int(G.wave - 1)}), 15, Color("ffdb82"))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modal_box.add_child(sub)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	modal_box.add_child(row)
	var run_g = G
	for id in offer:
		var rid: String = id
		var it: Dictionary = Shop.item(rid)
		var tier: Dictionary = VK.RELIC_TIER[int(it.tier)]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", box(C_PAPER, tier.color, 3, 12, 12))
		card.custom_minimum_size = Vector2(210, 250)
		row.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		card.add_child(v)
		var ic := _relic_icon(rid, tier.color, PlayUI.relic_tip(G.shop.relics, rid, meta.relic_pairs_seen), 64)
		ic.size_flags_horizontal = SIZE_SHRINK_CENTER
		v.add_child(ic)
		var nm := label(Shop.item_name(it.id), 17, C_INK)
		nm.add_theme_font_override("font", get_theme_font("bold_font", "RichTextLabel"))
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(nm)
		var tl := label(VK.tier_name(int(it.tier)), 12, tier.color.darkened(0.35))
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(tl)
		var d := rich("[center][color=#3a2c1a]%s[/color][/center]" % Shop.desc(it.id), 13)
		d.size_flags_vertical = SIZE_EXPAND_FILL
		v.add_child(d)
		var b := btn(Txt.t("ui.loot.pick"), func():
			if G == run_g and G.choose_relic(rid, version):
				sfx.play("unlock")
				var origin := ic.get_global_rect().get_center()
				render_play()
				_fly_relic(rid, origin)
				bview.show_banner(Txt.t("ui.loot.got", {"item": Shop.item_name(it.id)}), tier.color, 1.4))
		primary(b)
		b.focus_mode = FOCUS_NONE
		v.add_child(b)
	return true


func _effect_labels() -> Array:
	return G.shop.relics.owned.map(func(id): return Shop.item_name(id)) + G.shop.active.map(func(a): return _active_label(a))


## Tab Thống kê: sát thương mỗi đệ tử (thanh màu hành, dài theo người cao nhất), Đợt này / Cả ván.
## Trong trận: Đợt này = trận đang đánh; Cả ván = dmg_run + trận đang đánh (chưa finish_wave).
func _render_stats() -> void:
	if stats_list == null or G == null:
		return
	for k in stats_scope_btns:
		stats_scope_btns[k].set_pressed_no_signal(k == stats_scope)
	clear(stats_list)
	var b = bview.battle
	var live: Dictionary = b.dmg_by if b != null else {}
	var src: Dictionary
	if stats_scope == "wave":
		src = live if b != null else G.dmg_wave
	else:
		src = PlayUI.dmg_merge(G.dmg_run, live)
	var rows: Array = PlayUI.dmg_rows(G.units, src)
	var total := 0.0
	for r in rows:
		total += float(r.dmg)
	stats_total.text = Txt.t("ui.stats.total", {"n": Battle.dmg_text(total)}) if total > 0.0 else ""
	if total <= 0.0:
		stats_list.add_child(label(Txt.t("ui.stats.empty"), 13, Color(0.66, 0.6, 0.54)))
		return
	var top: float = rows[0].dmg
	for r in rows:
		var u = G.get_unit(r.id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		stats_list.add_child(row)
		row.add_child(portrait(u, 26))
		var nm := label(VK.sect_name(u.sect), 13)
		nm.custom_minimum_size.x = 80
		nm.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(nm)
		var pill := el_pill(u.el, 10)
		pill.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(pill)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size.y = 10
		bar.max_value = 1.0
		bar.step = 0.0
		bar.value = float(r.dmg) / top if top > 0.0 else 0.0
		bar.size_flags_horizontal = SIZE_EXPAND_FILL
		bar.size_flags_vertical = SIZE_SHRINK_CENTER
		bar.mouse_filter = MOUSE_FILTER_IGNORE
		bar.add_theme_stylebox_override("background", box(Color(1, 1, 1, 0.08), Color(0, 0, 0, 0), 0, 4, 0))
		bar.add_theme_stylebox_override("fill", box(VK.EL_COLOR[u.el], Color(0, 0, 0, 0), 0, 4, 0))
		row.add_child(bar)
		var num := label("%s · %d%%" % [Battle.dmg_text(float(r.dmg)), roundi(float(r.pct) * 100.0)], 13)
		num.custom_minimum_size.x = 100
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		num.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(num)


## Dòng chú thích cạnh "Đội hình" lúc giao chiến: hết đợt thì báo kết quả và linh thạch nhận được.
func _battle_hint(b) -> String:
	if b.over == "":
		return Txt.t("ui.roster.in_battle")
	var lose: bool = b.over == "lose"
	var msg := ""
	if not lose:
		msg = Txt.t("ui.over.win", {"wave": G.wave})
	elif G.veins <= 0:
		msg = Txt.t("ui.over.dead")
	else:
		msg = Txt.t("ui.over.lose", {"n": b.veins_lost, "wave": G.wave})
	var gain: int = G.wave_end_reward(b.over)
	if gain <= 0:
		return msg
	var bonus: int = G.loss_streak_bonus(G.loss_streak + 1) if lose else 0
	return msg + "  " + Txt.t("ui.over.gain_bonus" if bonus > 0 else "ui.over.gain", {"n": gain, "bonus": bonus})


## Thẻ chân dung đội hình ở dock dưới. Lúc giao chiến lấy máu từ bản ghi trong trận; bấm thẻ để chọn (chuẩn bị).
var formation_picker: OptionButton


func _render_roster() -> void:
	clear(roster_row)
	var b = bview.battle
	roster_hint.text = PlayUI.team_summary(G) if b == null else _battle_hint(b)
	var over: int = G.over_cap() if b == null else 0
	roster_hint.add_theme_color_override("font_color", Color(0.95, 0.42, 0.36) if over > 0 else Color(0.66, 0.6, 0.54))
	formation_picker.visible = b == null and G.mods.get("line",false)
	if formation_picker.visible:
		var groups := preload("res://scripts/formations.gd").detect(G.on_field(),G.mods)
		formation_picker.clear()
		formation_picker.add_item(Txt.t("ui.roster.formations", {"n": groups.size()}))
		formation_picker.set_item_metadata(0,"")
		var names := PackedStringArray()
		for key in groups:
			var title: String = preload("res://scripts/formations.gd").title(key)
			names.append(title)
			formation_picker.add_item(title)
			var index := formation_picker.item_count - 1
			formation_picker.set_item_metadata(index,key)
			formation_picker.set_item_disabled(index,not G.mods.get("bagua",false))
			if key == G.formation_focus:
				formation_picker.select(index)
		var hint := Txt.t("ui.roster.formation_bagua" if G.mods.get("bagua",false) else "ui.roster.formation_tip")
		formation_picker.tooltip_text = hint + "\n" + "\n".join(names)
	roster_fit.visible = over > 0
	roster_hint.visible = not formation_picker.visible and over == 0
	roster_fit.text = Txt.t("ui.roster.fit_over", {"n": over})
	if over > 0:
		roster_fit.tooltip_text = Txt.t("ui.roster.fit_tip", {"n": over}) + "\n• " + "\n• ".join(G.fit_cap_lines(G.fit_cap_plan()))
	for u in G.units:
		var f = null
		if b != null:
			for x in b.units:
				if x.u.id == u.id:
					f = x
		roster_row.add_child(_roster_card(u, f, G.sel == u.id))
	if G.units.is_empty() and b == null:
		_empty_roster_shop()


func _empty_roster_shop() -> void:
	var intro := VBoxContainer.new()
	intro.size_flags_vertical = SIZE_SHRINK_CENTER
	intro.add_theme_constant_override("separation", 8)
	roster_row.add_child(intro)
	intro.add_child(heading(Txt.t("ui.roster.empty"), 23))
	intro.add_child(label(Txt.t("ui.roster.empty_tip"), 13))
	var visit := btn(Txt.t("ui.roster.go_shop"), _set_dock_tab.bind("shop"))
	visit.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	visit.custom_minimum_size.y = 38
	skin_button(visit, "btn_red", Color("fff1c9"))
	intro.add_child(visit)
	for slot in G.shop.slots:
		if slot.sold:
			continue
		var item := Shop.item(slot.id)
		var offer := btn(Shop.item_name(item.id), _set_dock_tab.bind("shop"))
		offer.icon = _shop_item_icon(slot.id)
		if item.kind == "co_vat" and offer.icon == null:
			offer.text = "%s\n%s" % [item.get("glyph", "◆"), Shop.item_name(item.id)]
		offer.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		offer.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		offer.add_theme_constant_override("icon_max_width", 52)
		offer.add_theme_font_size_override("font_size", 14)
		offer.add_theme_color_override("font_color", Color("f7d695"))
		offer.add_theme_stylebox_override("normal", box(Color("362516"), Color("896532"), 1, 8, 8))
		offer.add_theme_stylebox_override("hover", box(Color("51331c"), C_GOLD, 1, 8, 8))
		offer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		offer.custom_minimum_size = Vector2(102, 120)
		offer.size_flags_vertical = SIZE_SHRINK_CENTER
		offer.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		offer.tooltip_text = "%s\n%s\n%s" % [Shop.item_name(item.id), Shop.desc(item.id), Txt.t("ui.roster.see_shop")]
		roster_row.add_child(offer)


func _roster_card(u, f, selected: bool) -> PanelContainer:
	var uid: int = u.id
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(118, 168)
	pc.clip_contents = true
	var uq := int(u.get("q", 0))
	var qcol: Color = VK.QUALITY[uq].color
	# viền theo bậc đệ tử (Nội môn trở lên); đang chọn thì viền vàng dày hơn
	var extra: bool = f == null and G.over_cap_ids().has(uid) # người vượt giới hạn đệ tử (vào sau cùng)
	var border: Color = C_GOLD if selected else (Color(0.95, 0.42, 0.36) if extra else (qcol if uq > 0 else C_LINE))
	pc.add_theme_stylebox_override("panel", box(C_PANEL2, border, 3 if selected else (2 if uq > 0 or extra else 1), 10, 0))
	if bview.battle == null and G.sel >= 0 and G.can_merge(G.sel, uid):
		pc.add_theme_stylebox_override("panel", box(C_PANEL2, Color("#68edc4"), 3, 10, 0))
		pc.tooltip_text = Txt.t("ui.roster.merge_tip") + "\n" + "\n".join(Game.merge_preview_lines(G.merge_preview(G.sel, uid)))
	elif extra:
		pc.tooltip_text = Txt.t("ui.roster.extra_tip", {"n": int(G.unit_cap())})
	var t := TextureRect.new()
	t.texture = VK.tex(VK.SECT[u.sect].portrait)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = MOUSE_FILTER_IGNORE
	pc.add_child(t)
	var shade := TextureRect.new()
	var gt := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(0.07, 0.055, 0.04, 0.0))
	gr.set_color(1, Color(0.07, 0.055, 0.04, 0.96))
	gt.gradient = gr
	gt.fill_from = Vector2(0, 0.3)
	gt.fill_to = Vector2(0, 0.78)
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	pc.add_child(shade)
	var m := MarginContainer.new()
	for s in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 6)
	m.mouse_filter = MOUSE_FILTER_IGNORE
	pc.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	m.add_child(v)
	var top := HBoxContainer.new()
	top.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_child(top)
	top.add_child(el_pill(u.el, 11))
	var sp := Control.new()
	sp.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(sp)
	var rk := label(VK.realm_name(int(u.realm)), 10, Color(0.94, 0.79, 0.42))
	rk.add_theme_stylebox_override("normal", box(Color(0, 0, 0, 0.6), Color(0, 0, 0, 0), 0, 6, 2))
	top.add_child(rk)
	var fill := Control.new()
	fill.size_flags_vertical = SIZE_EXPAND_FILL
	fill.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_child(fill)
	var badge_color := PlayUI.realm_badge(G, u) if f == null else Color.TRANSPARENT
	if badge_color != Color.TRANSPARENT:
		var badge := label(Txt.t("ui.full_badge"), 11, badge_color)
		badge.add_theme_font_override("font", PlayUI.BADGE_FONT)
		badge.add_theme_stylebox_override("normal", PlayUI.badge_style(badge_color))
		badge.size_flags_horizontal = SIZE_SHRINK_CENTER
		badge.mouse_filter = MOUSE_FILTER_IGNORE
		if badge_color != PlayUI.BREAK_CAP:
			clickable(badge, _open_breakthrough.bind(uid))
			badge.tooltip_text = Txt.t("ui.roster.badge_free" if G.trial("pills") else ("ui.roster.badge_bag" if badge_color == PlayUI.BREAK_READY else "ui.roster.badge_shop"))
		v.add_child(badge)
	# icon bị động: bị động cùng môn / ngũ hành trước, bị động kế thừa từ môn khác sau; tối đa Game.MAX_PASSIVES
	var ids: Array = u.skills.keys()
	ids.sort_custom(func(x, y): return int(Passives.stat_active(u, x)) > int(Passives.stat_active(u, y)))
	if not ids.is_empty():
		var ir := HBoxContainer.new()
		ir.add_theme_constant_override("separation", 2)
		ir.mouse_filter = MOUSE_FILTER_IGNORE
		v.add_child(ir)
		for id in ids.slice(0, Game.MAX_PASSIVES):
			var ic: Texture2D = Passives.icon(id)
			if ic == null:
				continue
			var tr := TextureRect.new()
			tr.texture = ic
			tr.custom_minimum_size = Vector2(18, 18)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.mouse_filter = MOUSE_FILTER_IGNORE
			ir.add_child(tr)
	var nm := label(VK.sect_name(u.sect), 13)
	nm.add_theme_font_override("font", get_theme_font("bold_font", "RichTextLabel"))
	v.add_child(nm)
	if uq > 0:
		v.add_child(label(VK.quality_name(uq), 11, qcol))
	var hp := ProgressBar.new()
	hp.show_percentage = false
	hp.custom_minimum_size.y = 6
	hp.max_value = 1.0
	hp.step = 0.0
	hp.value = 1.0 if f == null else clampf(f.hp / f.max_hp, 0.0, 1.0)
	hp.mouse_filter = MOUSE_FILTER_IGNORE
	hp.add_theme_stylebox_override("background", box(Color(1, 1, 1, 0.12), Color(0, 0, 0, 0), 0, 3, 0))
	hp.add_theme_stylebox_override("fill", box(Color(0.35, 0.83, 0.48), Color(0, 0, 0, 0), 0, 3, 0))
	v.add_child(hp)
	if f != null and not f.alive:
		pc.modulate = Color(0.45, 0.45, 0.45)
	if f == null:
		pc.tooltip_text = "\n".join(PlayUI.unit_tip(G, u))
		clickable(pc, func(): act(func(): G.toggle_select(uid)))
	return pc


## "Bích Tiêu Kiếm", "Cuồng Phong Phù (2 trận)", "Nhất Môn Phù · Kiếm (3 lần quay)".
func _active_label(a: Dictionary) -> String:
	var it: Dictionary = Shop.item(a.id)
	var t := Shop.item_name(it.id)
	if a.sect != "":
		t += " · " + VK.sect_short(a.sect)
	if a.dur == "waves":
		t += " " + Txt.t("ui.bag.left_waves", {"n": int(a.left)})
	elif a.dur == "spins":
		t += " " + Txt.t("ui.bag.left_spins", {"n": int(a.left)})
	return t


## Thanh tiến độ tu vi tới cảnh giới kế.
func _realm_bar(u) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.min_value = Game.realm_floor(int(u.realm)) + (1 if u.get("arts",false) and u.realm > 0 else 0) # tu vi 1 hiện 1/5, không trống
	pb.max_value = Game.unit_threshold(u)
	pb.value = u.pts
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(160, 6)
	var fill := StyleBoxFlat.new()
	fill.bg_color = C_GOLD
	fill.set_corner_radius_all(3)
	var bgsb := StyleBoxFlat.new()
	bgsb.bg_color = Color(0.2, 0.16, 0.13)
	bgsb.set_corner_radius_all(3)
	pb.add_theme_stylebox_override("fill", fill)
	pb.add_theme_stylebox_override("background", bgsb)
	return pb


## Phế bỏ đệ tử đang chọn (nút ở tiêu đề panel Nhân vật; chỉ lúc chuẩn bị).
func _discard_sel() -> void:
	var u = G.get_unit(G.sel) if G != null else null
	if u == null or bview.battle != null:
		return
	var uid: int = u.id
	bview.summon_fx.show_unit(uid)
	act(func(): G.tan_cong(uid))


## Panel Nhân vật: đệ tử đang chọn (chân dung, cảnh giới, chỉ số | kĩ năng cuộn được). Trong trận chỉ đọc.
func _render_char() -> void:
	clear(char_box)
	var in_battle: bool = bview.battle != null
	var u = G.get_unit(G.sel) if G.sel >= 0 else null
	char_discard.visible = u != null and not in_battle
	if u == null:
		var step := "ready"
		if in_battle:
			step = "battle"
		elif G.units.is_empty():
			step = "first"
		elif G.over_cap() > 0:
			step = "over"
		elif G.on_field().is_empty():
			step = "place"
		var guide := VBoxContainer.new()
		guide.size_flags_vertical = SIZE_SHRINK_CENTER
		guide.add_theme_constant_override("separation", 10)
		char_box.add_child(guide)
		guide.add_child(label(Txt.t("ui.guide." + step), 19, Color("#f3cd86")))
		var hint := label(Txt.t("ui.guide.%s_tip" % step), 16, Color("#ecdfc7"))
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		guide.add_child(hint)
		return
	char_discard.text = Txt.t("ui.char.discard", {"n": int(G.discard_gain(u))})
	var s = VK.SECT[u.sect]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.size_flags_vertical = SIZE_EXPAND_FILL
	char_box.add_child(row)
	var por := portrait(u, 72)
	por.size_flags_vertical = SIZE_SHRINK_BEGIN
	row.add_child(por)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 2)
	lv.custom_minimum_size.x = 210
	row.add_child(lv)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	lv.add_child(name_row)
	var nm := label(VK.sect_name(u.sect), 15)
	nm.add_theme_font_override("font", get_theme_font("bold_font", "RichTextLabel")) # tên in đậm
	name_row.add_child(nm)
	name_row.add_child(el_pill(u.el, 11))
	var uq := int(u.get("q", 0)) # luôn ghi phẩm chất, kể cả Ngoại môn (thấp nhất)
	var qn := _quality_label(uq, 12)
	qn.size_flags_vertical = SIZE_SHRINK_CENTER
	if uq > 0:
		qn.tooltip_text = PlayUI.quality_bonus_text(uq)
		qn.mouse_filter = MOUSE_FILTER_STOP
	name_row.add_child(qn)
	var pts_txt: String = "" if int(u.pts) <= 1 else " · " + Txt.t("ui.unit.pts", {"n": int(u.pts)}) # tu vi 1 (mặc định) không hiện
	lv.add_child(rich("[color=%s]%s%s[/color]" % [MUTED, Game.realm_name(u), pts_txt], 12))
	lv.add_child(_realm_bar(u))
	lv.add_child(rich("[color=%s]%s[/color]" % [MUTED, PlayUI.next_realm_text(u)], 11))
	# icon tô màu riêng từng chỉ số; chỉ dùng ký tự có trong font (⚔ ⚡ không có glyph → hiện chỗ trống)
	var stat := "%s %s · %s %s\n%s %s · %s %s" % [
		_stat_icon("hp"), Txt.t("ui.unit.hp", {"n": ceili(G.u_max_hp(u))}), _stat_icon("atk"), Txt.t("ui.unit.atk", {"n": "%.1f" % G.u_dmg(u)}),
		_stat_icon("aspd"), Txt.t("ui.unit.aspd", {"n": "%.1f" % G.u_aspd(u)}), _stat_icon("range"), Txt.t("ui.unit.range", {"n": "%.1f" % G.u_range(u)})]
	if u.sect == "dan" and G.u_heal(u) > 0.0:
		stat += " · %s %s" % [_stat_icon("heal"), Txt.t("ui.unit.heal", {"n": "%.1f" % G.u_heal(u)})]
	lv.add_child(rich(stat, 12))
	row.add_child(VSeparator.new())
	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = SIZE_EXPAND_FILL
	sc.size_flags_vertical = SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER # cắt dòng dài; DISABLED lấy bề rộng con làm tối thiểu → dock tràn màn
	row.add_child(sc)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 2)
	sc.add_child(body)
	if not in_battle and G.phase == "prep":
		_char_tree_actions(body, u)
	_tab_skill(body, u)


## Icon chỉ số trong panel Nhân vật: [ký tự, màu] — sáng, đọc rõ trên nền giấy tối.
const STAT_ICON := {
	"hp": ["♥", "#ff6b6b"], # máu: đỏ
	"atk": ["†", "#ffb347"], # công: cam (kiếm)
	"aspd": ["»", "#6cc4ff"], # tốc đánh: lam
	"range": ["➶", "#4fd6c0"], # tầm: ngọc
	"heal": ["✚", "#7ee07e"], # hồi máu: lục
}


const QUALITY_FX = preload("res://scripts/ui/quality_fx.gd")
const QUALITY_SPARKLE = preload("res://scripts/ui/quality_sparkle.gd")
# Tham số [qfx] theo phẩm (chữ đứng yên, chỉ đổi màu/sáng): Nội môn vệt sáng lướt nhẹ; Chân truyền
# vệt sáng + lấp lánh + viền tím phát sáng thở; Thiên kiêu thêm màu trôi vàng ↔ cam, chữ đậm,
# và lớp `quality_sparkle.gd` (đốm linh khí bay lên, tia sao loé).
const QUALITY_FX_ARGS := [
	"",
	"sweep=0.45 speed=5",
	"sweep=0.65 speed=6 spark=0.45 glow=0.8",
	"sweep=0.6 speed=6 spark=0.4 glow=0.6 hue=-0.025",
]


# Nhãn tên phẩm chất có hiệu ứng chữ (RichTextLabel đã cài hiệu ứng `qfx`).
func _quality_label(q: int, fs := 12) -> RichTextLabel:
	var r := rich(_quality_bb(q), fs)
	r.install_effect(QUALITY_FX.new())
	if q >= 3:
		r.clip_contents = false # đốm/sao được tràn ra ngoài khung chữ
		var sp: Control = QUALITY_SPARKLE.new()
		sp.col = VK.QUALITY[q].color
		r.add_child(sp)
	return r


func _quality_bb(q: int) -> String:
	var col: Color = VK.QUALITY[q].color
	var c := col.to_html(false)
	var nm: String = VK.quality_name(q)
	if q <= 0:
		return "[color=#%s]%s[/color]" % [c, nm]
	if q >= 3:
		nm = "[b]%s[/b]" % nm
	var txt := "[qfx %s len=%d][color=#%s]%s[/color][/qfx]" % [QUALITY_FX_ARGS[q], VK.quality_name(q).length(), c, nm]
	if q >= 2: # viền sáng màu phẩm, độ đục do `glow` trong qfx làm thở
		txt = "[outline_size=%d][outline_color=#%s]%s[/outline_color][/outline_size]" % [4 if q >= 3 else 3, col.lightened(0.15).to_html(false), txt]
	return txt


func _stat_icon(key: String) -> String:
	var ic: Array = STAT_ICON[key]
	return "[b][color=%s]%s[/color][/b]" % [ic[1], ic[0]]


## Hành động ◇ của cây cho đệ tử đang chọn (đầu cột kĩ năng): Truyền Công, Tẩy Linh Căn — chỉ hiện khi đã mở nút.
func _char_tree_actions(body: VBoxContainer, u) -> void:
	var uid: int = u.id
	if G.trial("pills") and Game.break_pill(u) != "" and not Game.has_pending(u):
		body.add_child(_small_btn(Txt.t("ui.unit.free_break"), func():
			if not rolling and G.phase == "prep" and G.breakthrough(u):
				_celebrate_breakthrough(u)))
	if G.mods.get("evolve",false) and u.realm >= 1:
		if u.get("evolved","") != "":
			body.add_child(label(Txt.t("ui.char.evolved", {"skill": Game.skill_name(u.evolved)}),11,C_GOLD))
		else:
			for key in u.skills:
				var upgrade := _small_btn(Txt.t("ui.char.evolve", {"skill": Game.skill_name(key)}),func(): act(func(): G.evolve_passive(uid,key)))
				upgrade.tooltip_text = Txt.t("ui.char.evolve_tip." + u.sect)
				body.add_child(upgrade)
	if G.mods.get("heir",false) and G.phase == "prep":
		var choose := _small_btn(Txt.t("ui.char.heir_off" if G.heir_id == uid else "ui.char.heir_on"), func(): act(func(): G.choose_heir(uid)))
		choose.tooltip_text = Txt.t("ui.char.heir_tip")
		body.add_child(choose)
	if G.can_truyen_cong(uid): # ◇ Truyền Công: phế bỏ, đồng môn mạnh nhất nhận tu vi
		var tcb := _small_btn(Txt.t("ui.char.transfer"), func():
			bview.summon_fx.show_unit(uid)
			act(func(): G.tan_cong(uid, true)))
		tcb.size_flags_horizontal = SIZE_SHRINK_BEGIN
		tcb.tooltip_text = Txt.t("ui.char.transfer_tip", {"n": int(u.pts) / 3})
		body.add_child(tcb)
	if G.can_change_element(uid): # ◇ Tẩy Linh Căn: 1 lần mỗi đợt, chỉ Luyện Khí
		var er := HBoxContainer.new()
		er.add_theme_constant_override("separation", 2)
		er.add_child(label(Txt.t("ui.char.change_el"), 11, Color(0.66, 0.6, 0.54)))
		for el in VK.ELS:
			if el != u.el:
				var e2: String = el
				var eb := _small_btn(VK.el_name(e2), func(): act(func(): G.change_element(uid, e2)))
				eb.tooltip_text = Txt.t("ui.char.change_el_tip", {"el": VK.el_name(e2)})
				er.add_child(eb)
		body.add_child(er)


const MINI_IDS := [
	"thu.thu_hong", "thu.linh_khe", "thu.ho_anh", "thu.an_hon", "thu.hop_nhat", "thu.phe_linh", "tran.phong_an", "tran.cam_lo", "tran.huyen_mon",
	"khoi.thien_ti", "khoi.lien_no", "khoi.co_quan", "khoi.khien_hon", "khoi.the_menh", "khoi.bao_liet", "the.su_tu_hong", "the.minh_vuong", "the.khang_long",
	"kiem.luu_tinh", "kiem.dai_canh", "kiem.luc_mach", "loi.tich_ta", "loi.loi_tran", "loi.ngu_loi", "dan.dai_hoan", "dan.tu_linh", "dan.nhuyen_can",
	"thu.linh_tuc", "thu.liep_nha", "thu.doc_trao", "thu.huyet_khe", "thu.bay_dan", "thu.thu_tinh", "tran.ho_phu", "tran.dinh_an", "tran.lien_hoan",
	"tran.sinh_khi", "tran.tran_nhan", "tran.phuc_hy", "khoi.phi_luan", "khoi.thiet_xuyen", "khoi.gai_dong", "khoi.lien_kich", "khoi.hoa_duoc", "khoi.xao_thu",
	"the.a", "the.b", "the.thiet_bo", "the.long_tuong", "the.dich_can", "the.phuc_ma", "kiem.a", "kiem.b", "kiem.doc_co",
	"kiem.thanh_lien", "kiem.lang_ba", "kiem.tru_tien", "loi.a", "loi.b", "loi.tu_tieu", "loi.oanh_dinh", "loi.dan_loi", "loi.ho_the",
	"dan.a", "dan.doc_dan", "dan.bo_de", "dan.b", "dan.hoa_huong", "dan.bach_thao", "hanh.kim", "hanh.moc", "hanh.thuy",
	"hanh.hoa", "hanh.tho", "the.thiet_son", "the.ho_phap", "kiem.pha_giap", "kiem.van_hoa", "loi.loi_hoa", "loi.loi_nguc", "dan.dieu_dan",
	"dan.kim_dan",
]


func _mini_icon(id: String) -> AtlasTexture:
	var index := MINI_IDS.find(id)
	if index < 0:
		return null
	var tile := AtlasTexture.new()
	tile.atlas = preload("res://assets/skills/skill_mini.svg")
	tile.region = Rect2(index % 9 * 128, floori(index / 9.0) * 76, 128, 76)
	tile.filter_clip = true
	return tile


## Một kĩ năng trong panel Nhân vật: dòng tên (đậm) + dòng mô tả tự xuống dòng (không cắt chữ); tooltip = mô tả đủ.
func _skill_line(parent: Control, title: String, desc: String, tip: String, icon: Texture2D = null, skill_name := "", tag := "", sub := "", illustration := true, accent := C_GOLD, mini_id := "") -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = MOUSE_FILTER_PASS
	parent.add_child(row)
	if icon != null:
		var picture := Control.new()
		picture.custom_minimum_size = Vector2(64, 38)
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		picture.size_flags_vertical = SIZE_SHRINK_BEGIN
		picture.clip_contents = true
		picture.mouse_filter = MOUSE_FILTER_IGNORE
		row.add_child(picture)
		var mini := _mini_icon(mini_id)
		if mini != null:
			_draw_skill_art(picture, mini, accent, false, true)
		else:
			_draw_skill_art(picture, icon, accent, false, illustration)
		row.accessibility_description = _stat_tags.sub(tip, "", true)
		row.mouse_entered.connect(func():
			if row.has_node("SkillPreview"):
				return
			var layer := CanvasLayer.new()
			layer.name = "SkillPreview"
			layer.layer = 10
			row.add_child(layer)
			var bounds := MarginContainer.new()
			bounds.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
			layer.add_child(full(bounds))
			bounds.offset_left = char_box.get_global_rect().end.x + 20
			bounds.offset_bottom = -18
			var card := _choice_card(null, skill_name, tag, accent, icon, sub, tip, "", 484, false, illustration, 214)
			card.size_flags_horizontal = SIZE_SHRINK_BEGIN
			card.size_flags_vertical = SIZE_SHRINK_END
			bounds.add_child(card))
		row.mouse_exited.connect(func():
			var layer := row.get_node_or_null("SkillPreview")
			if layer:
				row.remove_child(layer)
				layer.queue_free())
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.size_flags_horizontal = SIZE_EXPAND_FILL
	col.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(col)
	var t := rich(title, 12)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(t)
	if desc != "":
		var d := rich("[color=%s]%s[/color]" % [MUTED, _skill_values(desc)], 11)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(d)


func _tab_skill(body: Control, u) -> void:
	var ult: String = Game.unit_ult(u)
	var ult_wait: bool = String(u.get("ult", "")) == "" and u.get("boons", []).any(func(e): return String(e.kind) == "pas" and int(e.realm) >= 2)
	if ult_wait: # còn lượt chọn thần thông: chưa hiện thần thông mặc định
		_skill_line(body, "[color=#f0c96a]◆ %s[/color] [i]%s[/i]" % [Txt.t("ui.skill.ult_head"), Txt.t("ui.skill.ult_none")], Txt.t("ui.skill.ult_wait"), "")
	elif ult != "": # thần thông lên đầu: quan trọng nhất với đệ tử Kết Đan
		var ult_title := VK.ult_name(ult)
		_skill_line(body, "[color=#f0c96a]◆ %s[/color] [b]%s[/b]" % [Txt.t("ui.skill.ult_head"), ult_title], VK.ult_desc(ult), _skill_values(VK.ult_desc(ult)), _skill_art(ult), ult_title, Txt.t("ui.skill.ult"), VK.sect_name(u.sect))
	var tk: String = Actives.unit_tk(u)
	var tk_lv: int = Actives.unit_lv(u)
	var hoa := Actives.is_hoa(u)
	var current_tk := Actives.unit_preview(u, tk_lv)
	var cooldown := _skill_values(current_tk.cd)
	var tk_details := _skill_values(current_tk.detail)
	# thẻ kĩ năng chỉ hiện số ở cảnh giới hiện tại (không so với cảnh giới kế tiếp)
	var realm := int(u.realm)
	var tk_header := Txt.t("ui.skill.level_cd", {"level": VK.realm_name(realm), "cd": cooldown})
	_skill_line(body, "[color=#f0c96a]◆ %s[/color] [b]%s[/b]%s · %s" % [Txt.t("ui.skill.active_head"), Actives.unit_tk_name(u), " [color=#e3a8ff]◈[/color]" if hoa else "", Txt.t("ui.skill.cd", {"cd": cooldown})],
		current_tk.detail, tk_details,
		_cast_image(u, tk), Actives.unit_tk_name(u), Txt.t("ui.skill.active_hoa" if hoa else "ui.skill.active"),
		tk_header, false, Color("d7a4ff" if hoa else "88d5ff"), tk)
	for b in Actives.unit_buffs(u): # buff thẻ đột phá
		var preview := _buff_comparison(u, b, "", false)
		_skill_line(body, "[color=#f0c96a]✦ %s[/color]" % preview.title, preview.summary,
			preview.detail, _skill_art(b), preview.title, preview.badge, preview.sub)
	# chỉ bị động đã có: bị động cùng môn / ngũ hành trước, rồi bị động kế thừa từ môn khác (chỉ hiệu ứng, không cộng chỉ số)
	var order: Array = VK.PASSIVES.keys()
	var ids: Array = u.skills.keys()
	ids.sort_custom(func(x, y):
		var ox: bool = Passives.stat_active(u, x)
		var oy: bool = Passives.stat_active(u, y)
		return ox if ox != oy else order.find(x) < order.find(y))
	for id in ids:
		var lvl: int = Passives.eff_lv(u, id)
		var own: bool = Passives.stat_active(u, id)
		var evolved: bool = u.get("evolved", "") == id
		var summary := Passives.summary(id, lvl, own, evolved)
		var details := _skill_values(summary)
		var level_text: String = VK.realm_name(realm)
		_skill_line(body, "[b]%s[/b]%s" % [Game.skill_name(id), " [color=#f0c96a]%s[/color]" % Txt.t("ui.skill.evolved") if evolved else ""],

			summary, details,
			_skill_art(id), Game.skill_name(id), Txt.t("ui.skill.passive" if own else "ui.skill.passive_inherited"),
			level_text + (" · " + Txt.t("ui.skill.evolved") if evolved else ""), true, Color("8ce0c2"), id)


func _toggle_spin_speed() -> void:
	if rolling:
		return
	sfx.quick_spin = not sfx.quick_spin
	sfx.save_options()
	speed_btn.text = "×3" if sfx.quick_spin else "×1"


func start_run() -> void:
	if realm_reveal != null:
		realm_reveal.cancel()
	if eclipse != null:
		eclipse.hide()
	var m: Dictionary = meta.run_mods()
	if m.get("choose_starter_sect", false): # ◇ Truyền Nhân: môn chọn ở màn chính
		m["starter_sect"] = starter_sect if starter_sect != "" else "the"
	G = Game.new(randi() % 1000000, m)
	G.shop.relics.pair_activated.connect(meta.discover_pair)
	for pair in G.shop.relics.active_pairs():
		meta.discover_pair(pair.id)
	bview.game = G
	bview.battle = null
	bview.banner_t = 0.0
	bview.summon_fx.clear_all() # id đệ tử ván mới trùng ván cũ: bỏ trạng thái triệu hồi dở
	strip_key = ""
	track_key = ""
	last_stones = -1
	last_veins = -1
	hdr_style_key = ""
	dock_tab = "roster"
	stats_scope = "wave"
	show_screen("play")


func start_battle() -> void:
	if G == null or rolling or not G.encounter.is_empty() or not G.can_begin_battle():
		return # còn bảng chọn Trúc Cơ chưa chọn / vượt giới hạn đệ tử: chưa được vào trận
	var b = G.begin_battle()
	dock_tab_prev = dock_tab # giữ đệ tử đang chọn để panel Nhân vật vẫn xem được trong trận
	dock_tab = "stats"
	stats_scope = "wave"
	bview.speed = 1.0
	bview.start(b)
	render_play()


## Hết đợt: chờ banner thắng/thua (~2 giây) rồi tự về pha chuẩn bị / màn tổng kết, không cần bấm Tiếp tục.
const AUTO_CONTINUE_S := 2.0


func _on_battle_finished() -> void:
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
	dock_tab = dock_tab_prev
	if G.phase == "end":
		meta.add_dao_van(G.dao_van_earned)
		show_screen("result")
	else:
		render_play()
		_render_overlay()


## Thanh tiến độ 30 đợt: đợt đã qua vàng, đợt hiện tại sáng, ô boss tròn (đỏ, vàng khi đã hạ); chỉ dựng lại khi đổi đợt.
func _render_track() -> void:
	var key := "%d|%s" % [G.wave, str(G.stats.bosses)]
	if key == track_key:
		return
	track_key = key
	clear(p_track)
	# dải 5 đợt quanh đợt hiện tại (kiểu thuỷ mặc): đợt hiện tại to, vàng, có hoa văn gạch dưới; đợt boss màu đỏ son
	var all: Array = PlayUI.wave_track(G.wave, G.stats.bosses)
	var first: int = clampi(G.wave - 2, 1, maxi(1, Game.WAVE_COUNT - 4))
	for t in all:
		if t.w < first or t.w > first + 4:
			continue
		var cur: bool = t.state == "cur"
		var col := Color(0.88, 0.82, 0.7)
		if t.state == "done":
			col = Color(0.8, 0.7, 0.48)
		if t.boss:
			col = C_GOLD if t.slain else Color(0.9, 0.38, 0.3)
		if cur:
			col = C_GOLD
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -10)
		v.mouse_filter = MOUSE_FILTER_STOP
		v.tooltip_text = Txt.t("ui.wave.track" if not t.boss else ("ui.wave.track_slain" if t.slain else "ui.wave.track_boss"), {"n": t.w, "max": Game.WAVE_COUNT})
		var n := heading("%02d" % t.w, 34 if cur else 22)
		n.add_theme_font_override("font", caps_italic)
		n.add_theme_color_override("font_color", col)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.mouse_filter = MOUSE_FILTER_IGNORE
		v.add_child(n)
		if cur and VK.tex(UI + "flourish.png") != null:
			var fl := texrect(UI + "flourish.png", 0)
			fl.custom_minimum_size = Vector2(56, 12)
			v.add_child(fl)
		if not cur:
			var gap := Control.new()
			gap.custom_minimum_size.y = 12 # cùng chiều cao với hoa văn dưới số hiện tại → mọi số chung đường chân
			v.add_child(gap)
		v.size_flags_vertical = SIZE_SHRINK_END
		p_track.add_child(v)


func _render_header() -> void:
	p_wave.text = Txt.t("ui.wave.chapter", {"n": ["I", "II", "III"][mini(2, (G.wave - 1) / 10)]})
	p_wave.tooltip_text = Txt.t("ui.wave.track", {"n": G.wave, "max": Game.WAVE_COUNT})
	_render_track()
	var b = bview.battle
	if b == null:
		p_phase.text = Txt.t("ui.play.phase_prep")
	elif b.over != "":
		p_phase.text = Txt.t("ui.play.phase_over", {"t": "%.1f" % b.t})
	else:
		p_phase.text = Txt.t("ui.play.phase_battle", {"t": "%.1f" % b.t})
	p_stones.text = "%d" % G.stones
	var v: int = maxi(0, G.veins)
	p_veins.text = "%d" % v
	p_vein_bar.max_value = G.vein_max
	p_vein_bar.value = v
	p_vein_bar.tooltip_text = Txt.t("ui.play.veins_tip", {"n": int(v), "max": int(G.vein_max)})
	var low := PlayUI.low_veins(v, G.vein_max)
	# màu/khung chỉ đặt lại khi đổi trạng thái (hàm này chạy mỗi khung lúc giao chiến)
	var style_key := "%s|%s" % [b != null, low]
	if style_key != hdr_style_key:
		hdr_style_key = style_key
		var pcol: Color = Color(0.91, 0.34, 0.29) if b != null else C_GOLD
		var psb: StyleBox = box(Color(C_RED, 0.16) if b != null else Color(C_GOLD, 0.08), C_RED if b != null else C_GOLD, 1, 16, 7)
		var rib: Texture2D = VK.tex(UI + "ribbon_gold.png")
		if rib != null:
			# dải lụa vàng (NinePatch ngang); giao chiến thì nhuộm đỏ son
			var rs := StyleBoxTexture.new()
			rs.texture = rib
			rs.texture_margin_left = 64
			rs.texture_margin_right = 64
			rs.content_margin_left = 40
			rs.content_margin_right = 40
			rs.content_margin_top = 8
			rs.content_margin_bottom = 10
			rs.modulate_color = Color(1.0, 0.62, 0.55) if b != null else Color.WHITE
			psb = rs
			pcol = Color(0.2, 0.1, 0.05)
		p_phase.add_theme_color_override("font_color", pcol)
		p_phase.add_theme_stylebox_override("normal", psb)
		p_veins.add_theme_color_override("font_color", Color(0.96, 0.56, 0.5) if low else C_TEXT)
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


## Txt.t("ui.play.quit_run"): dừng hẳn trận đang chạy (bview._process vẫn chạy khi màn bị ẩn) và bỏ ván.
func _abandon_run() -> void:
	bview.battle = null
	bview.speed = 1.0
	bview.game = null
	G = null
	rolling = false
	bview.summon_fx.clear_all()
	show_screen("home")


const SHOP_ART = preload("res://assets/shop/items.png")
const BREAK_PILL_ART := {
	"truc_co_dan": preload("res://assets/shop/truc_co_dan.svg"),
	"ket_dan_dan": preload("res://assets/shop/ket_dan_dan.svg"),
}


# Ô ảnh theo mã vật phẩm, đọc từ trái sang phải trên atlas.
const SHOP_ART_IDS := [
	"tu_linh_tran", "luyen_hu_dinh", "bat_quai_la_ban", "huyen_thiet_lenh", "thanh_moc_tam",
	"kiem_y_phu", "kim_cang_phu", "loi_an", "dan_huong_phu", "cuong_phong_phu",
	"huyet_chien_phu", "tu_khi_phu", "nhat_mon_phu", "hoi_linh_dan", "tay_tuy_dan",
	"cuong_bao_dan", "ho_the_dan", "de_tu_luyen_khi", "de_tu_tu_vi_3",
]


const SHOP_ART_X := [0, 300, 565, 835, 1120, 1402]


const SHOP_ART_Y := [0, 285, 565, 829, 1122]





const RELIC_ART = preload("res://assets/shop/relics.png")
const RELIC_ART_2 = preload("res://assets/shop/relics_2.png")
const RELIC_ART_3 = preload("res://assets/shop/relics_3.png")
const RELIC_ICONS := {
	"kiem_y_phu": [RELIC_ART, Rect2(10, 2, 418, 433)],
	"kim_cang_phu": [RELIC_ART, Rect2(431, 0, 400, 435)],
	"loi_an": [RELIC_ART, Rect2(840, 0, 410, 429)],
	"dan_huong_phu": [RELIC_ART, Rect2(3, 440, 412, 374)],
	"tu_linh_tran": [RELIC_ART, Rect2(418, 440, 412, 370)],
	"luyen_hu_dinh": [RELIC_ART, Rect2(843, 430, 400, 382)],
	"huyen_thiet_lenh": [RELIC_ART, Rect2(22, 814, 400, 440)],
	"thanh_moc_tam": [RELIC_ART, Rect2(405, 812, 410, 442)],
	"bat_quai_la_ban": [RELIC_ART, Rect2(826, 815, 428, 439)],
	"linh_thu_phu": [RELIC_ART_2, Rect2(0, 0, 362, 357)],
	"tran_ky": [RELIC_ART_2, Rect2(362, 0, 362, 357)],
	"co_quan_phu": [RELIC_ART_2, Rect2(724, 0, 362, 357)],
	"ngu_de_tien": [RELIC_ART_2, Rect2(1086, 0, 362, 357)],
	"thiet_giap_phien": [RELIC_ART_2, Rect2(0, 357, 362, 356)],
	"phong_hanh_ngoc": [RELIC_ART_2, Rect2(362, 357, 362, 356)],
	"ngu_hanh_chau": [RELIC_ART_2, Rect2(724, 357, 362, 356)],
	"tinh_tam_huong": [RELIC_ART_2, Rect2(1086, 357, 362, 356)],
	"ho_son_dai_tran": [RELIC_ART_2, Rect2(0, 713, 362, 373)],
	"tu_bao_bon": [RELIC_ART_2, Rect2(362, 713, 362, 373)],
	"ngoc_tinh_binh": [RELIC_ART_2, Rect2(724, 713, 362, 373)],
	"chieu_hien_lenh": [RELIC_ART_2, Rect2(1086, 713, 362, 373)],
	"ket_dan_bao_luc": [RELIC_ART_3, Rect2(10, 0, 350, 353)],
	"huyet_ngoc_boi": [RELIC_ART_3, Rect2(376, 0, 348, 356)],
	"thien_loi_chung": [RELIC_ART_3, Rect2(723, 0, 344, 338)],
	"van_ly_phu_do": [RELIC_ART_3, Rect2(1070, 0, 378, 335)],
	"thiet_ky_lan": [RELIC_ART_3, Rect2(10, 353, 350, 343)],
	"thai_cuc_do": [RELIC_ART_3, Rect2(364, 356, 356, 348)],
	"pha_quan_kiem": [RELIC_ART_3, Rect2(727, 337, 344, 362)],
	"kim_dan_lo": [RELIC_ART_3, Rect2(1080, 335, 368, 373)],
	"cuu_thien_thap": [RELIC_ART_3, Rect2(0, 696, 364, 390)],
	"hon_don_chung": [RELIC_ART_3, Rect2(362, 705, 363, 381)],
	"ban_co_phu": [RELIC_ART_3, Rect2(728, 700, 370, 386)],
}


func _shop_item_icon(id: String) -> Texture2D:
	if Shop.item(id).kind == "co_vat":
		if not RELIC_ICONS.has(id):
			return null
		var relic := AtlasTexture.new()
		relic.atlas = RELIC_ICONS[id][0]
		relic.region = RELIC_ICONS[id][1]
		relic.filter_clip = true
		return relic
	if BREAK_PILL_ART.has(id):
		return BREAK_PILL_ART[id]
	var index := SHOP_ART_IDS.find(id)
	if index < 0:
		return null
	var col := index % 5
	var row := floori(index / 5.0)
	var art := AtlasTexture.new()
	art.atlas = SHOP_ART
	art.region = Rect2(
		SHOP_ART_X[col], SHOP_ART_Y[row],
		SHOP_ART_X[col + 1] - SHOP_ART_X[col], SHOP_ART_Y[row + 1] - SHOP_ART_Y[row]
	)
	art.filter_clip = true
	return art


func _render_shop() -> void:
	if shop_list == null:
		return
	clear(shop_list)
	var sh = G.shop
	var needed: Dictionary = _breakthrough_hints().shop
	var missing := PackedStringArray()
	for pid in needed:
		if not sh.slots.any(func(slot): return slot.id == pid and not slot.sold):
			missing.append(Shop.item_name(pid))
	pill_hint.visible = not missing.is_empty()
	pill_hint.text = Txt.t("ui.shop.find", {"list": Txt.list(missing)})
	pill_hint.tooltip_text = Txt.t("ui.shop.find_tip", {"list": Txt.list(missing)})
	shop_refresh.text = Txt.t("ui.shop.refresh", {"n": int(sh.refresh_cost())})
	shop_refresh.tooltip_text = pill_hint.tooltip_text if pill_hint.visible else ""
	shop_refresh.disabled = G.stones < sh.refresh_cost() or G.phase != "prep" or rolling
	for i in sh.slots.size():
		_shop_card(shop_list, "counter", i, needed)
	if sh.merch.is_empty():
		var nw: int = G.wave
		while not Shop.is_merchant_wave(nw) and nw <= Game.WAVE_COUNT:
			nw += 1
		merch_note.visible = nw <= Game.WAVE_COUNT
		merch_note.text = Txt.t("ui.shop.merchant_next", {"n": nw})
		merch_note.disabled = true
		merch_note.flat = true
		merch_note.add_theme_color_override("font_disabled_color", Color(0.62, 0.58, 0.5))
	else:
		merch_note.visible = true
		merch_note.text = Txt.t("ui.shop.merchant_open")
		merch_note.tooltip_text = Txt.t("ui.shop.merchant_open_tip")
		merch_note.disabled = G.phase != "prep" or rolling or bview.battle != null
		merch_note.flat = false
		merch_note.add_theme_color_override("font_color", Color("ffdb82"))


## Bảng Thương Nhân Thần Bí giữa màn: hiện khi thương nhân ghé (đợt chia hết `Shop.MERCHANT_EVERY`), mua ngay
## trên bảng; Bỏ qua thì đóng tới lần ghé sau (hàng vẫn ở tab Phường Thị tới hết đợt). Trả true nếu đã dựng bảng.
func _render_merchant() -> bool:
	var sh = G.shop
	var key := "%d:%d" % [G.get_instance_id(), G.wave]
	if sh.merch.is_empty() or merch_seen == key:
		return false
	var title := heading(Txt.t("ui.shop.merchant_title"), 26)
	title.add_theme_font_override("font", caps_font)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modal_box.add_child(title)
	var nw: int = G.wave + Shop.MERCHANT_EVERY
	var sub := label(Txt.t("ui.shop.merchant_sub" if nw <= Game.WAVE_COUNT else "ui.shop.merchant_sub_last", {"wave": G.wave, "next": nw, "n": G.stones}), 15, Color("ffdb82"))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modal_box.add_child(sub)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.custom_minimum_size = Vector2(820, 190)
	modal_box.add_child(row)
	var needed: Dictionary = _breakthrough_hints().shop
	for i in sh.merch.size():
		_shop_card(row, "merch", i, needed)
	var bought: bool = sh.merch.any(func(slot): return slot.sold)
	var note := label(Txt.t("ui.shop.merchant_note"), 12, Color(0.62, 0.58, 0.5))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modal_box.add_child(note)
	var skip := btn(Txt.t("ui.shop.done" if bought else "ui.shop.skip"), func():
		merch_seen = key
		render_play())
	primary(skip)
	skip.custom_minimum_size = Vector2(180, 40)
	skip.size_flags_horizontal = SIZE_SHRINK_CENTER
	modal_box.add_child(skip)
	return true


# Một lá hàng của Phường Thị (quầy đan hoặc kệ Thương Nhân)
func _shop_card(parent: Control, shelf_name: String, i: int, needed: Dictionary) -> void:
	var sh = G.shop
	var arr: Array = sh.shelf(shelf_name)
	var compact := false # tab chỉ còn Quầy Đan, bảng Thương Nhân giữa màn: thẻ luôn in đủ mô tả
	var s: Dictionary = arr[i]
	var it: Dictionary = Shop.item(s.id)
	# lá phù: nền giấy, chữ mực, giá ở góc dưới
	var card := PanelContainer.new()
	card.size_flags_horizontal = SIZE_EXPAND_FILL
	card.size_flags_stretch_ratio = 1.0
	card.custom_minimum_size.x = 96 if compact else 120
	card.add_theme_stylebox_override("panel", skin("shop_ink_paper", 22, 9, box(C_PAPER, Color(0.72, 0.6, 0.37), 1, 10, 9)))
	card.tooltip_text = PlayUI.relic_tip(sh.relics, it.id, meta.relic_pairs_seen) if it.kind == "co_vat" else Shop.desc(it.id)
	var highlight: bool = needed.has(it.id) and not s.sold
	if highlight:
		card.add_theme_stylebox_override("panel", _pill_frame(false))
		card.tooltip_text += "\n" + Txt.t("ui.bag.break_for", {"unit": needed[it.id]})
	parent.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	card.add_child(v)
	var nm := label(Shop.item_name(it.id), 12 if compact else 14, C_INK)
	nm.add_theme_font_override("font", get_theme_font("bold_font", "RichTextLabel"))
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.size_flags_horizontal = SIZE_EXPAND_FILL
	nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var details := HBoxContainer.new()
	details.add_theme_constant_override("separation", 6)
	details.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_child(details)
	if it.kind == "co_vat":
		var rart := _relic_icon(it.id, VK.RELIC_TIER[int(it.tier)].color, card.tooltip_text, 28 if compact else 40)
		rart.mouse_filter = MOUSE_FILTER_IGNORE
		rart.size_flags_vertical = SIZE_SHRINK_CENTER
		details.add_child(rart)
	else:
		var art := TextureRect.new()
		art.texture = _shop_item_icon(it.id)
		art.custom_minimum_size = Vector2(26, 26) if compact else Vector2(38, 38)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.size_flags_vertical = SIZE_SHRINK_CENTER
		art.mouse_filter = MOUSE_FILTER_IGNORE
		details.add_child(art)
	details.add_child(nm)
	var desc := rich("[color=#3a2c1a]%s[/color]" % Shop.desc(it.id), 10 if compact else (11 if arr.size() > 5 else 12))
	if highlight:
		desc.text = "[color=#8a290c][b]✦ %s[/b]\n%s[/color]" % [Txt.t("ui.bag.break"), needed[it.id]]
	desc.fit_content = false
	desc.size_flags_vertical = SIZE_EXPAND_FILL
	if compact:
		desc.free() # thẻ gọn không in mô tả (đã có ở tooltip)
		var gap := Control.new() # đẩy dòng chân thẻ xuống đáy
		gap.size_flags_vertical = SIZE_EXPAND_FILL
		gap.mouse_filter = MOUSE_FILTER_IGNORE
		v.add_child(gap)
	else:
		v.add_child(desc)
	var foot := HBoxContainer.new()
	var tag := ""
	if s.sect != "":
		tag = VK.sect_name(s.sect)
	if s.el != "":
		tag += ("" if tag == "" else " · ") + s.el
	var tl := label(tag, 11, Color(0.42, 0.34, 0.21))
	tl.size_flags_horizontal = SIZE_EXPAND_FILL
	tl.size_flags_vertical = SIZE_SHRINK_CENTER
	tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tl.tooltip_text = tag
	if compact:
		foot.alignment = BoxContainer.ALIGNMENT_END
		tl.add_theme_font_size_override("font_size", 10)
		v.add_child(tl)
		v.add_child(foot)
	else:
		v.add_child(foot)
		foot.add_child(tl)
	if it.kind == "co_vat":
		card.add_theme_stylebox_override("panel", box(C_PAPER, VK.RELIC_TIER[int(it.tier)].color, 2, 10, 9))
		tl.text = VK.tier_name(int(it.tier))
	var idx: int = i
	if shelf_name == "merch" and G.mods.get("shop_hold", false) and not s.sold: # ◇ Ký Gửi: ghim món sang đợt sau
		var pin := btn(Txt.t("ui.shop.pinned" if sh.held == idx else "ui.shop.pin"), func(): act(func(): G.shop.toggle_hold(idx)))
		pin.add_theme_font_size_override("font_size", 11)
		pin.tooltip_text = Txt.t("ui.shop.pin_tip")
		pin.focus_mode = FOCUS_NONE
		pin.disabled = G.phase != "prep" or rolling
		_gold_text(pin, sh.held == idx)
		foot.add_child(pin)
	var pr: int = sh.price(i, shelf_name)
	var b := btn(Txt.t("ui.shop.sold") if s.sold else (Txt.t("ui.shop.free") if pr == 0 else "%d ◆" % pr), _buy_shop_item.bind(idx, shelf_name, card))
	primary(b, Color("923109") if highlight else Color(0.15, 0.24, 0.17), Color(1.0, 0.96, 0.84))
	b.add_theme_font_override("font", text_bold)
	b.add_theme_font_size_override("font_size", 15 if compact else 18)
	b.custom_minimum_size = Vector2(62, 26) if compact else Vector2(62, 34)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var price_style := b.get_theme_stylebox(state).duplicate() as StyleBox
		price_style.content_margin_top = 4
		price_style.content_margin_bottom = 4
		b.add_theme_stylebox_override(state, price_style)
	b.focus_mode = FOCUS_NONE
	b.disabled = s.sold or not sh.can_buy(G, i, shelf_name) or rolling
	foot.add_child(b)
	if s.sold:
		card.modulate = Color(1, 1, 1, 0.45)


## Điều khiển ◇ quanh bàn chiêu mộ: chỉ hiện khi nút cây tương ứng đã mở.
func _render_board_choices(in_battle: bool) -> void:
	var busy: bool = rolling or in_battle or G.phase != "prep"
	hold_btn.visible = G.mods.get("hold_col", false)
	hold_btn.disabled = busy or G.grid.size() != 9 or (not G.held_center and G.grid[Game.CENTER] == "tap") # không giữ Tạp khí
	hold_btn.text = Txt.t("ui.board.holding" if G.held_center else "ui.board.hold", {"n": Game.HOLD_COST})
	if G.held_center:
		hold_btn.tooltip_text = Txt.t("ui.board.holding_tip", {"sect": VK.sym_name(G.grid[Game.CENTER]), "n": Game.HOLD_COST})
	elif G.grid.size() == 9 and G.grid[Game.CENTER] == "tap":
		hold_btn.tooltip_text = Txt.t("ui.board.hold_tap_tip")
	else:
		hold_btn.tooltip_text = Txt.t("ui.board.hold_tip", {"n": Game.HOLD_COST})
	_gold_text(hold_btn, G.held_center)
	favored_box.visible = G.mods.get("favored_sect", false)
	tree_row.visible = hold_btn.visible or favored_box.visible
	var fav_locked: bool = G.wave_spins > 0
	favored_lbl.text = Txt.t("ui.board.favored_locked" if fav_locked else "ui.board.favored")
	favored_lbl.tooltip_text = Txt.t("ui.board.favored_locked_tip" if fav_locked else "ui.board.favored_tip")
	if favored_box.visible:
		if favored_pick.get_meta("sects", []) != G.sects:
			favored_pick.clear()
			favored_pick.add_item(Txt.t("ui.board.pick_sect"))
			favored_pick.set_item_disabled(0, true)
			for key in G.sects:
				favored_pick.add_item(VK.sect_name(key))
			favored_pick.set_meta("sects", G.sects.duplicate())
		favored_pick.select(G.sects.find(G.favored) + 1)
		favored_pick.disabled = busy or fav_locked
		favored_pick.tooltip_text = favored_lbl.tooltip_text
	preview_lbl.visible = G.mods.get("preview_col", false)
	if preview_lbl.visible and not rolling:
		preview_lbl.text = VK.sym_name(G.preview_center()) if fate_btn.visible else Txt.t("ui.board.center", {"sect": VK.sym_name(G.preview_center())})


## Id cung theo hướng Lạc Thư của ô 0–8 (khớp bat_quai_dial.CELL_ANGLE); tên ở ui.board.cell.<id>.
const CUNG_ID := ["nw", "n", "ne", "w", "c", "e", "sw", "s", "se"]


## Bấm vào một cung: chọn/bỏ chọn nó để rút lại (chỉ khi còn lượt và bàn đang yên).
func _select_cell(i: int) -> void:
	if G == null or rolling or bview.battle != null or not (G.can_reroll(i) or G.can_change_fate(i)):
		return
	reroll_sel = -1 if reroll_sel == i else i
	sfx.play("tick", 1.1)
	render_play()


## Nút Txt.t("ui.board.reroll") + vòng chọn trên vòng Bát Quái.
func _render_reroll(in_battle: bool) -> void:
	dial.fate_cells = G.near_cells() if G.fate_power > 0 and not rolling and not in_battle else {}
	fate_btn.visible = not dial.fate_cells.is_empty()
	fate_btn.disabled = not dial.fate_cells.has(reroll_sel)
	fate_btn.tooltip_text = Txt.t("ui.board.fate_tip")
	if fate_btn.visible and preview_lbl.visible:
		preview_lbl.text = VK.sym_name(G.preview_center())
	if not fate_btn.disabled:
		var targets := PackedStringArray()
		for sect in dial.fate_cells[reroll_sel]:
			targets.append(VK.sect_name(sect))
		fate_btn.tooltip_text += "\n" + Txt.t("ui.board.fate_targets", {"list": Txt.t("fmt.or").join(targets)})
	if (not G.can_reroll() and fate_btn.disabled) or in_battle:
		reroll_sel = -1
	dial.sel_cell = reroll_sel
	var left: int = maxi(0, G.reroll_max() - G.rerolls_used)
	reroll_btn.disabled = rolling or in_battle or reroll_sel < 0 or not G.can_reroll(reroll_sel)
	var txt := Txt.t("ui.board.reroll_pick" if reroll_sel < 0 and G.can_reroll() else ("ui.board.reroll_this" if reroll_sel >= 0 else "ui.board.reroll_one"))
	reroll_btn.text = txt if G.reroll_max() <= 1 else "%s (%d)" % [txt, left]
	if fate_btn.visible:
		reroll_btn.text = Txt.t("ui.board.reroll_left", {"n": left})
		fate_btn.text = Txt.t("ui.board.fate_pick" if fate_btn.disabled else "ui.board.fate")
	var tip := Txt.t("ui.board.reroll_sel_tip", {"cell": Txt.t("ui.board.cell." + CUNG_ID[reroll_sel]), "n": G.reroll_max()}) if reroll_sel >= 0 else Txt.t("ui.board.reroll_tip", {"n": G.reroll_max()})
	reroll_btn.tooltip_text = tip + "\n" + Txt.t("ui.board.reroll_el" if G.mods.get("respin_row", false) else "ui.board.reroll_keep_el")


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


## Chữ vàng cho nút đang bật (giữ trung cung / môn ưu tiên), kể cả khi nút bị tắt.
func _gold_text(b: Button, on: bool) -> void:
	if on:
		b.add_theme_color_override("font_color", C_GOLD)
		b.add_theme_color_override("font_disabled_color", C_GOLD.darkened(0.25))
	else:
		b.remove_theme_color_override("font_color")
		b.remove_theme_color_override("font_disabled_color")


func render_play() -> void:
	if G == null:
		return
	var in_battle: bool = bview.battle != null
	_render_header()
	_sync_field_buttons()
	_render_wave_strip()
	left_lock.visible = in_battle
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
	odds_lbl.tooltip_text = Txt.t("ui.board.odds_tip", {"odds": "\n  ".join(parts), "pct": hit_pct}) + "\n\n" + help
	odds_box.text = "[color=%s][font_size=11]%s\n%s[/font_size][/color]" % [MUTED, Txt.t("ui.board.odds", {"odds": " · ".join(parts), "pct": hit_pct}), help]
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
		if G.spirit_ready() and G.held_center:
			spin_lbl.text = Txt.t("ui.board.spin_hold", {"cost": cost})
	spin_ico.visible = cost > 0
	spin_btn.tooltip_text = Txt.t("ui.board.spin_tip_free" if cost == 0 else "ui.board.spin_tip", {"cost": cost}) + "\n\n" + Txt.t("ui.board.qi_tip", {"n": G.qi_need()})
	spin_btn.disabled = G.stones < cost or in_battle or rolling
	if has_spirit:
		spin_btn.tooltip_text += "\n" + Txt.t("ui.board.spirit_tip", {"n": Game.SPIRIT_MAX})
	if G.mods.get("max_combo_add", 0) > 0:
		spin_btn.tooltip_text += "\n" + Txt.t("ui.board.chain_tip")
	if G.mods.get("thien_co", false):
		spin_btn.tooltip_text += "\n" + Txt.t("ui.board.omen_tip", {"pct": roundi(Game.OMEN_RATE * 100)})
	if G.mods.get("co_duyen", false):
		spin_btn.tooltip_text += "\n" + Txt.t("ui.board.encounter_tip", {"pct": roundi(Game.ENCOUNTER_RATE * 100)})
	spin_lbl.get_parent().modulate.a = 0.45 if spin_btn.disabled else 1.0
	var over: int = G.over_cap()
	btn_go.disabled = rolling or over > 0 # đang quay/rơi: chờ triệu hồi xong; vượt giới hạn đệ tử: xử lý trước
	btn_go.tooltip_text = Txt.t("ui.go_over" if over > 0 else "ui.go", {"n": G.units.size(), "max": G.unit_cap(), "over": over})

	_render_shop()
	_render_bar()
	_render_overlay() # điểm chung mọi đường (hợp thành, kéo thả, đan dược, cửa hàng): đột phá Trúc Cơ mở bảng chọn


## Dùng đan trong túi cho đệ tử đang chọn; đan đột phá lên cảnh giới thì hiện băng rôn + âm đột phá.
func _use_pill(bi: int) -> void:
	var u = G.get_unit(G.sel)
	var r0: int = int(u.realm) if u != null else -1
	if rolling or not G.shop.use_pill(G, bi, G.sel):
		return
	if u != null and int(u.realm) > r0:
		_celebrate_breakthrough(u)
	else:
		render_play()
