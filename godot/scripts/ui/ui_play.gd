extends "res://scripts/ui/ui_board.gd"
## Màn hình game: thanh trên, sân, thanh đệ tử, Phường Thị, vào trận / hết đợt.
## Một tầng của giao diện main.gd (chuỗi kế thừa: ui_base → ui_home → ui_tree → ui_result → ui_board → ui_play → main).

# ================= MÀN HÌNH GAME =================
func _build_play() -> void:
	play = full(Control.new())
	add_child(play)
	var root := full(VBoxContainer.new())
	root.add_theme_constant_override("separation", 0)
	play.add_child(root)

	# header
	var hp := PanelContainer.new()
	hp.add_theme_stylebox_override("panel", box(Color(0.086, 0.07, 0.059), C_LINE, 0, 0, 10))
	root.add_child(hp)
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 14)
	hp.add_child(hdr)
	var seal := PanelContainer.new()
	seal.add_theme_stylebox_override("panel", box(C_RED, C_RED, 0, 6, 4))
	seal.add_child(label("劫", 22, Color(0.96, 0.9, 0.81)))
	hdr.add_child(seal)
	p_wave = label("", 16, C_GOLD)
	p_wave.size_flags_vertical = SIZE_SHRINK_CENTER
	hdr.add_child(p_wave)
	p_phase = label("", 12, C_GOLD)
	p_phase.size_flags_vertical = SIZE_SHRINK_CENTER
	p_phase.custom_minimum_size.x = 150 # rộng cố định: đồng hồ trận đổi số không làm cụm tài nguyên rung ngang
	p_phase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_child(p_phase)
	var sp1 := Control.new()
	sp1.size_flags_horizontal = SIZE_EXPAND_FILL
	hdr.add_child(sp1)
	var res := HBoxContainer.new()
	res.add_theme_constant_override("separation", 10)
	res.size_flags_vertical = SIZE_SHRINK_CENTER
	hdr.add_child(res)
	p_stones = label("", 18)
	p_stones.tooltip_text = "Linh thạch: tiền duy nhất trong ván"
	p_stones.mouse_filter = MOUSE_FILTER_STOP
	res.add_child(p_stones)
	res.add_child(label("   ♥", 16, Color(0.94, 0.48, 0.42)))
	p_veins = label("", 18)
	p_veins.pivot_offset = Vector2(12, 12)
	res.add_child(p_veins)
	p_relics = label("", 12, C_GOLD)
	res.add_child(p_relics)
	var sp2 := Control.new()
	sp2.size_flags_horizontal = SIZE_EXPAND_FILL
	hdr.add_child(sp2)
	gear = MenuButton.new()
	gear.text = "⚙"
	gear.add_theme_font_size_override("font_size", 18)
	var pm := gear.get_popup()
	pm.add_item(_mute_text(), 0)
	pm.add_item("Về màn chính (bỏ ván)", 1)
	pm.id_pressed.connect(func(id):
		if id == 0:
			_toggle_mute()
		elif id == 1:
			_abandon_run())
	hdr.add_child(gear)

	# body
	var bm := MarginContainer.new()
	bm.size_flags_vertical = SIZE_EXPAND_FILL
	for s in ["left", "right", "top", "bottom"]:
		bm.add_theme_constant_override("margin_" + s, 14)
	root.add_child(bm)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	bm.add_child(body)

	var left_wrap := Control.new()
	left_wrap.custom_minimum_size.x = 300
	body.add_child(left_wrap)
	var left := full(VBoxContainer.new())
	left.add_theme_constant_override("separation", 12)
	left_wrap.add_child(left)
	var bp := panel(left, "")
	# tiêu đề + nút "!" nhỏ ở góc phải: bấm (hoặc rê chuột) để xem tỉ lệ khai quẻ
	var bhead := HBoxContainer.new()
	bp.add_child(bhead)
	var bt := heading("Tông Môn Chiêu Mộ")
	bt.size_flags_horizontal = SIZE_EXPAND_FILL
	bhead.add_child(bt)
	odds_lbl = label("!", 12, C_GOLD)
	odds_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	odds_lbl.custom_minimum_size = Vector2(22, 0)
	odds_lbl.add_theme_stylebox_override("normal", box(C_PANEL2, C_GOLD, 1, 11, 2))
	odds_lbl.size_flags_vertical = SIZE_SHRINK_CENTER
	clickable(odds_lbl, func(): odds_box.visible = not odds_box.visible)
	bhead.add_child(odds_lbl)
	odds_box = rich("", 11)
	odds_box.visible = false
	bp.add_child(odds_box)
	# 3 mũi tên ▼ trên đầu 3 cột: xoay lại cột đó (miễn phí, 1 lần mỗi đợt)
	var arrows := HBoxContainer.new()
	arrows.add_theme_constant_override("separation", 6)
	bp.add_child(arrows)
	for c in 3:
		var ab := btn("▼", do_respin.bind(c))
		ab.custom_minimum_size = Vector2(86, 22)
		ab.focus_mode = Control.FOCUS_NONE
		ab.tooltip_text = "Xoay lại cột này (miễn phí, 1 lần mỗi đợt)"
		arrows.add_child(ab)
		respin_btns.append(ab)
	board_grid = GridContainer.new()
	board_grid.columns = 3
	board_grid.add_theme_constant_override("h_separation", 6)
	board_grid.add_theme_constant_override("v_separation", 6)
	bp.add_child(board_grid)
	for i in 9:
		var pc := PanelContainer.new()
		pc.custom_minimum_size = Vector2(86, 72)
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
		var tr := texrect(VK.SYM_TEX["tap"], 42)
		tr.anchor_left = 0.5
		tr.anchor_right = 0.5
		tr.offset_left = -21
		tr.offset_right = 21
		tr.offset_top = REST_Y
		tr.offset_bottom = REST_Y + 42
		tr.pivot_offset = Vector2(21, 21)
		holder.add_child(tr)
		var l := label("", 10, Color(0.66, 0.6, 0.54))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.anchor_right = 1.0
		l.anchor_top = 1.0
		l.anchor_bottom = 1.0
		l.offset_top = -16
		holder.add_child(l)
		board_grid.add_child(pc)
		cells.append({"pc": pc, "tr": tr, "lbl": l, "glow": glow})
	# nút ◇ của cây (ẩn khi chưa mở nút, xem render_play)
	hold_box = HBoxContainer.new() # Định Quẻ: dưới mỗi cột
	hold_box.add_theme_constant_override("separation", 6)
	bp.add_child(hold_box)
	for c in 3:
		var col: int = c
		var hb := _small_btn("Giữ cột %d" % (c + 1), func(): act(func(): G.toggle_hold(col)))
		hb.custom_minimum_size.x = 86
		hb.tooltip_text = "Định Quẻ: cột này giữ nguyên ở lần khai quẻ kế (+%d linh thạch)" % Game.HOLD_COST
		hold_box.add_child(hb)
	respin_row_box = HBoxContainer.new() # Hoành Chuyển
	respin_row_box.add_theme_constant_override("separation", 6)
	bp.add_child(respin_row_box)
	for r in 3:
		var rb := _small_btn("↻ Hàng %d" % (r + 1), do_respin_row.bind(r))
		rb.custom_minimum_size.x = 86
		rb.tooltip_text = "Hoành Chuyển: xoay lại hàng này (dùng chung lượt xoay lại cột)"
		respin_row_box.add_child(rb)
	favored_box = HBoxContainer.new() # Chủ Môn
	favored_box.add_theme_constant_override("separation", 4)
	bp.add_child(favored_box)
	var fl := label("Chủ Môn:", 11, Color(0.66, 0.6, 0.54))
	fl.size_flags_vertical = SIZE_SHRINK_CENTER
	fl.tooltip_text = "Môn ưu tiên của đợt (chọn trước lần khai quẻ đầu)"
	fl.mouse_filter = MOUSE_FILTER_STOP
	favored_box.add_child(fl)
	for k in VK.SECT_KEYS:
		var key: String = k
		var fb := _small_btn(VK.SECT[key].short, func(): act(func(): G.set_favored(key)))
		fb.size_flags_horizontal = SIZE_EXPAND_FILL
		fb.tooltip_text = "Chủ Môn: ưu tiên ký hiệu %s trong đợt này (khoá sau lần khai quẻ đầu)" % VK.SYM[key]
		favored_box.add_child(fb)
	preview_lbl = label("", 11, C_GOLD)
	preview_lbl.tooltip_text = "Tiên Tri: 3 ký hiệu cột trái của lần khai quẻ kế (trên xuống)"
	preview_lbl.mouse_filter = MOUSE_FILTER_STOP
	preview_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bp.add_child(preview_lbl)
	spin_btn = primary(btn("", do_spin), Color(0.56, 0.18, 0.13), Color(0.96, 0.9, 0.81))
	spin_btn.custom_minimum_size.y = 44
	bp.add_child(spin_btn)
	# Phường Thị: dưới bàn quay, cuộn được khi cột trái thấp
	var shop_scroll := ScrollContainer.new()
	shop_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	shop_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(shop_scroll)
	var spp := panel(shop_scroll, "")
	spp.get_parent().size_flags_horizontal = SIZE_EXPAND_FILL
	var shead := HBoxContainer.new()
	spp.add_child(shead)
	var sh_t := heading("Phường Thị")
	sh_t.size_flags_horizontal = SIZE_EXPAND_FILL
	shead.add_child(sh_t)
	shop_refresh = btn("", func(): act(func(): G.shop.refresh(G)))
	shead.add_child(shop_refresh)
	shop_list = VBoxContainer.new()
	shop_list.add_theme_constant_override("separation", 4)
	spp.add_child(shop_list)
	spp.add_child(label("Túi đan", 12, Color(0.66, 0.6, 0.54)))
	bag_row = HFlowContainer.new()
	bag_row.add_theme_constant_override("h_separation", 4)
	bag_row.add_theme_constant_override("v_separation", 4)
	spp.add_child(bag_row)
	left_lock = full(PanelContainer.new())
	left_lock.add_theme_stylebox_override("panel", box(Color(0.067, 0.055, 0.047, 0.72), Color(0, 0, 0, 0), 0, 10, 20))
	left_lock.mouse_filter = MOUSE_FILTER_STOP
	var ll := label("Đang giao chiến\nChiêu mộ mở lại khi hết đợt.", 13, Color(0.94, 0.79, 0.42))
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
	center.add_theme_constant_override("separation", 12)
	body.add_child(center)
	# sân: bview giữ toạ độ 900×380, phóng bằng Control.scale cho vừa field_wrap (xem _fit_field)
	wave_strip = HBoxContainer.new()
	wave_strip.add_theme_constant_override("separation", 8)
	wave_strip.custom_minimum_size.y = 32
	center.add_child(wave_strip)
	field_wrap = Control.new()
	field_wrap.size_flags_horizontal = SIZE_EXPAND_FILL
	field_wrap.mouse_filter = MOUSE_FILTER_IGNORE
	field_wrap.resized.connect(_fit_field)
	get_viewport().size_changed.connect(_fit_field) # chiều cao màn đổi mà cột giữa không đổi rộng
	center.add_child(field_wrap)
	bview = FieldView.new()
	bview.finished.connect(_on_battle_finished)
	bview.unit_clicked.connect(func(id): act(func(): G.toggle_select(id)))
	bview.unit_placed.connect(_on_place)
	bview.unit_merged.connect(_on_merge)
	field_wrap.add_child(bview)
	# nút nổi ở góc dưới phải sân: Vào trận (chuẩn bị) / tốc độ (giao chiến); hết đợt tự chuyển
	field_btns = HBoxContainer.new()
	field_btns.add_theme_constant_override("separation", 6)
	field_btns.mouse_filter = MOUSE_FILTER_IGNORE
	field_wrap.add_child(field_btns)
	btn_go = primary(btn("⚔", start_battle))
	btn_go.custom_minimum_size = Vector2(52, 52)
	btn_go.add_theme_font_size_override("font_size", 22)
	btn_go.tooltip_text = "Vào trận"
	btn_go.focus_mode = FOCUS_NONE # không cho Enter/Space bấm nhầm khi đang kéo
	field_btns.add_child(btn_go)
	speed_box = HBoxContainer.new()
	speed_box.add_theme_constant_override("separation", 4)
	field_btns.add_child(speed_box)
	for sp in [1.0, 2.0, 4.0]:
		var spd: float = sp
		speed_box.add_child(btn("%d×" % int(sp), func(): bview.speed = spd))
	speed_box.add_child(btn("Bỏ qua", func(): bview.skip()))
	var bar := PanelContainer.new()
	bar.custom_minimum_size.y = 124 # bằng chiều cao lúc chọn đệ tử (hàng tab + vùng tab) để thanh không nhảy
	bar.size_flags_vertical = SIZE_EXPAND_FILL # lấp phần còn lại tới đáy màn hình, không chừa khoảng trống
	bar.add_theme_stylebox_override("panel", box(C_PANEL, C_LINE, 1, 10, 10))
	center.add_child(bar)
	bar_box = HBoxContainer.new()
	bar_box.add_theme_constant_override("separation", 14)
	bar.add_child(bar_box)


## Nút nhỏ (chữ 11, cao 22) cho các điều khiển ◇ quanh bàn khai quẻ.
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
	bview.scale = Vector2(k, k)
	bview.position = Vector2(floorf((field_wrap.size.x - PlayUI.FIELD_W * k) / 2.0), 0.0)
	var want := ceilf(PlayUI.FIELD_H * k)
	if absf(field_wrap.custom_minimum_size.y - want) > 0.5:
		field_wrap.custom_minimum_size.y = want
	field_btns.reset_size()
	var fs := field_btns.get_combined_minimum_size()
	field_btns.position = bview.position + Vector2(PlayUI.FIELD_W, PlayUI.FIELD_H) * k - fs - Vector2(14, 14)


## Hiện đúng nút theo pha: chuẩn bị → Vào trận; giao chiến → tốc độ; hết đợt → không nút (tự chuyển).
func _sync_field_buttons() -> void:
	var b = bview.battle
	btn_go.visible = b == null
	speed_box.visible = b != null and b.over == ""
	_fit_field()


## Viên màu hành (chữ tối trên nền màu ngũ hành).
func el_pill(el: String, fs := 11) -> Label:
	var l := label(el, fs, Color(0.07, 0.06, 0.05))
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
	var groups: Array = PlayUI.wave_groups(G.wave, b)
	var key := "%d|%s|%s|%s" % [G.wave, b != null, su.el if su != null else "", str(groups.map(func(x): return x.alive))]
	if key == strip_key:
		return
	strip_key = key
	clear(wave_strip)
	wave_strip.add_child(label("YÊU TRIỀU", 12, C_GOLD))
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
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", box(C_PANEL2, border, 2 if (mark != 0 or grp.boss) else 1, 6, 4))
		var ws: Vector2 = VK.wave_scale(G.wave)
		pc.tooltip_text = "%s · HP %d · tốc độ %.1f · sát thương %d\n%s" % [d.n, int(d.hp * ws.x), float(d.sp), int(d.dmg * ws.y), d.get("desc", "Yêu rải khắp sân, nhắm người đứng trước nhất.")]
		pc.mouse_filter = MOUSE_FILTER_STOP
		if b != null and grp.alive == 0:
			pc.modulate.a = 0.4
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		h.mouse_filter = MOUSE_FILTER_IGNORE
		pc.add_child(h)
		if grp.boss:
			h.add_child(label("☠ BOSS", 11, Color(0.96, 0.56, 0.5)))
		h.add_child(texrect(VK.enemy_tex(grp.type), 22))
		var cnt: String = "%d×" % grp.count if b == null else "%d/%d" % [grp.alive, grp.count]
		h.add_child(label("%s %s" % [cnt, d.n], 12))
		h.add_child(el_pill(grp.el))
		h.add_child(label("khắc chế", 11, Color(0.75, 0.69, 0.6)))
		h.add_child(el_pill(VK.counter_of(grp.el)))
		wave_strip.add_child(pc)


func _render_bar() -> void:
	if bview.battle != null:
		_render_bar_battle(bview.battle)
		return
	var u = G.get_unit(G.sel) if G.sel >= 0 else null
	if u == null:
		_render_bar_none()
	else:
		_render_bar_unit(u)


## "Kiếm Ý Phù", "Cuồng Phong Phù (2 trận)", "Nhất Môn Phù · Kiếm (3 lần quay)".
func _active_label(a: Dictionary) -> String:
	var it: Dictionary = Shop.item(a.id)
	var t: String = it.name
	if a.sect != "":
		t += " · " + VK.SECT[a.sect].short
	if a.dur == "waves":
		t += " (%d trận)" % a.left
	elif a.dur == "spins":
		t += " (%d lần quay)" % a.left
	return t


func _battle_status_text(b) -> String:
	var alive_u := 0
	for u in b.units:
		if u.alive:
			alive_u += 1
	var alive_e: int = b.q.size()
	for e in b.enemies:
		if e.alive:
			alive_e += 1
	var txt := "Đệ tử còn: [b]%d[/b] · Yêu còn: [b]%d[/b]" % [alive_u, alive_e]
	if b.over == "lose":
		txt += "\nMáu mất: [color=%s][b]−%d[/b][/color]" % [BAD if b.veins_lost > 0 else MUTED, b.veins_lost]
	return txt


func _render_bar_none() -> void:
	clear(bar_box)
	bar_log = null
	bar_status = null
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	bar_box.add_child(v)
	v.add_child(label(PlayUI.team_summary(G), 15))
	v.add_child(label("Bấm một đệ tử để xem chi tiết. Kéo ra chỗ trống để xếp chỗ, thả lên người khác để hợp thành.", 12, Color(0.66, 0.6, 0.54)))


func _render_bar_battle(b) -> void:
	clear(bar_box)
	var l := VBoxContainer.new()
	l.custom_minimum_size.x = 330
	l.alignment = BoxContainer.ALIGNMENT_CENTER
	bar_box.add_child(l)
	bar_status = rich(_battle_status_text(b), 14)
	l.add_child(bar_status)
	if b.over != "":
		var lose: bool = b.over == "lose"
		var msg: String = ("Thất thủ!" if G.veins <= 0 or G.wave == Game.WAVE_COUNT else "Đội hình gục ngã, −%d máu." % b.veins_lost) if lose else "Đợt %d đã bị đẩy lùi!" % G.wave
		l.add_child(rich("[color=%s][b]%s[/b][/color]" % [BAD if lose else GOOD, msg], 15))
		var gain: int = G.wave_end_reward(b.over)
		if gain > 0:
			var extra := ""
			if lose and G.loss_streak_bonus(G.loss_streak + 1) > 0:
				extra = " (gồm +%d gỡ thế)" % G.loss_streak_bonus(G.loss_streak + 1)
			l.add_child(rich("[color=%s]+%d linh thạch%s[/color]" % [GOLD, gain, extra], 13))
	bar_box.add_child(VSeparator.new())
	bar_log = rich("\n".join(b.log_lines.slice(0, 3)), 12)
	bar_log.size_flags_vertical = SIZE_SHRINK_CENTER
	bar_box.add_child(bar_log)
	var info := label("ⓘ", 20, C_GOLD)
	info.mouse_filter = MOUSE_FILTER_STOP
	info.tooltip_text = "Số xanh: đòn khắc ×1,3\nSố đỏ: bị khắc ×0,8\nÁnh lam: bị làm chậm · ánh vàng: choáng\nVệt màu dưới chân = hành"
	info.size_flags_vertical = SIZE_SHRINK_CENTER
	bar_box.add_child(info)


## Thanh tiến độ tu vi tới cảnh giới kế.
func _realm_bar(u) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.min_value = 0 if u.realm == 0 else Game.TRUC_CO_PTS # tu vi 1 hiện 1/6, không trống
	pb.max_value = Game.TRUC_CO_PTS if u.realm == 0 else Game.KET_DAN_PTS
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


## Người hợp được với u: cùng môn lên trước.
func _merge_mates(u) -> Array:
	var mates: Array = G.units.filter(func(d): return d.id != u.id and G.can_merge(u.id, d.id))
	mates.sort_custom(func(a, b): return int(a.sect == u.sect) > int(b.sect == u.sect))
	return mates


func _render_bar_unit(u) -> void:
	clear(bar_box)
	bar_log = null
	bar_status = null
	var uid: int = u.id
	var s = VK.SECT[u.sect]
	# khối trái: luôn hiện
	var left := HBoxContainer.new()
	left.custom_minimum_size.x = 330
	left.add_theme_constant_override("separation", 10)
	bar_box.add_child(left)
	left.add_child(portrait(u, 72))
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 2)
	lv.size_flags_horizontal = SIZE_EXPAND_FILL
	left.add_child(lv)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	lv.add_child(name_row)
	var nm := label(s.name, 15)
	nm.add_theme_font_override("font", get_theme_font("bold_font", "RichTextLabel")) # tên in đậm
	name_row.add_child(nm)
	name_row.add_child(el_pill(u.el, 11))
	var where := "" if u.pos < 0.0 else " · vị trí %.2f" % u.pos
	lv.add_child(rich("[color=%s]%s · tu vi %d%s[/color]" % [MUTED, Game.realm_name(u), u.pts, where], 12))
	if u.realm < 2:
		lv.add_child(_realm_bar(u))
	lv.add_child(rich("[color=%s]%s[/color]" % [MUTED, PlayUI.next_realm_text(u)], 11))
	var stat := "♥ Máu %d · ⚔ Công %.1f · ⚡ Tốc đánh %.1f/s · ➶ Tầm %.1f" % [ceili(G.u_max_hp(u)), G.u_dmg(u), G.u_aspd(u), G.u_range(u)]
	if u.sect == "dan":
		stat += " · ✚ Hồi %.1f" % G.u_heal(u)
	lv.add_child(rich(stat, 12))
	bar_box.add_child(VSeparator.new())
	# khối giữa: 3 tab
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 6)
	bar_box.add_child(mid)
	var mates := _merge_mates(u)
	var breaks: bool = mates.any(func(d):
		var p: Dictionary = G.merge_preview(uid, d.id)
		return p.realm_to > p.realm_from)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	mid.add_child(tabs)
	for t in [["skill", "Kĩ năng"], ["merge", "Hợp thành (%d)" % mates.size()]]:
		var key: String = t[0]
		var tb := btn(t[1], func():
			sel_tab = key
			_render_bar())
		if key == sel_tab:
			primary(tb)
		elif key == "merge" and breaks:
			tb.add_theme_color_override("font_color", Color(1, 0.85, 0.45))
		tabs.add_child(tb)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size.y = 58
	sc.size_flags_vertical = SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mid.add_child(sc)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 2)
	sc.add_child(body)
	match sel_tab:
		"skill":
			_tab_skill(body, u)
		"merge":
			_tab_merge(body, u, mates)
	bar_box.add_child(VSeparator.new())
	# khối phải: hành động
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 170
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 6)
	bar_box.add_child(right)
	var tc := btn("Phế bỏ +%d ◆" % G.discard_gain(u), func():
		bview.summon_fx.show_unit(uid)
		act(func(): G.tan_cong(uid)))
	tc.add_theme_color_override("font_color", Color(0.96, 0.56, 0.5))
	right.add_child(tc)
	if G.phase != "prep" or bview.battle != null:
		return
	if G.can_truyen_cong(uid): # ◇ Truyền Công: phế bỏ, đồng môn mạnh nhất nhận tu vi
		var tcb := btn("Truyền Công → đồng môn", func():
			bview.summon_fx.show_unit(uid)
			act(func(): G.tan_cong(uid, true)))
		tcb.tooltip_text = "Phế bỏ đệ tử này; đồng môn tu vi cao nhất nhận +%d tu vi (thay vì linh thạch)" % (int(u.pts) / 3)
		right.add_child(tcb)
	if G.can_change_element(uid): # ◇ Tẩy Linh Căn: 1 lần mỗi đợt, chỉ Luyện Khí
		right.add_child(label("Tẩy Linh Căn (1 lần/đợt):", 11, Color(0.66, 0.6, 0.54)))
		var er := HBoxContainer.new()
		er.add_theme_constant_override("separation", 2)
		for el in VK.ELS:
			if el != u.el:
				var e2: String = el
				var eb := _small_btn(e2, func(): act(func(): G.change_element(uid, e2)))
				eb.size_flags_horizontal = SIZE_EXPAND_FILL
				eb.tooltip_text = "Đổi linh căn sang %s" % e2
				er.add_child(eb)
		right.add_child(er)


## Một dòng kĩ năng: tên + mô tả ngắn (cắt), rê chuột xem đủ.
func _skill_line(parent: Control, text: String, tip: String) -> void:
	var r := rich(text, 12)
	r.autowrap_mode = TextServer.AUTOWRAP_OFF # một dòng, dài thì cắt; mô tả đủ nằm trong tooltip
	r.clip_contents = true
	r.mouse_filter = MOUSE_FILTER_PASS
	r.tooltip_text = tip
	parent.add_child(r)


func _tab_skill(body: Control, u) -> void:
	var s = VK.SECT[u.sect]
	var a: Dictionary = s.active
	if u.realm == 2: # thần thông lên đầu: quan trọng nhất với đệ tử Kết Đan
		_skill_line(body, "[color=#f0c96a]◆ Thần thông:[/color] [b]%s[/b]" % s.ult[0], s.ult[1])
	if u.realm >= 1:
		_skill_line(body, "[color=#f0c96a]◆ Chủ động:[/color] [b]%s[/b]" % a.name, a.desc)
	# chỉ bị động đã có: bị động có hiệu ứng (cùng môn / ngũ hành) trước, rồi bị động khác môn (bản chung: chỉ cộng chỉ số)
	var order: Array = VK.PASSIVES.keys()
	var ids: Array = u.skills.keys()
	ids.sort_custom(func(x, y):
		var ox: bool = Passives.effect_active(u, x)
		var oy: bool = Passives.effect_active(u, y)
		return ox if ox != oy else order.find(x) < order.find(y))
	for id in ids:
		var lvl: int = mini(VK.MAX_LV, int(u.skills[id]))
		var active: bool = Passives.effect_active(u, id)
		var extra := "" if active else " (bản chung, chỉ cộng chỉ số)"
		var marks := ""
		if active:
			marks = " · Lv3 %s · Lv5 %s" % ["✓" if lvl >= 3 else "—", "✓" if lvl >= 5 else "—"]
		_skill_line(body, "[color=#f0c96a]◆[/color] [b]%s Lv%d/%d[/b] [color=%s]— %s%s%s[/color]" % [Game.skill_name(id), lvl, VK.MAX_LV, MUTED, Game.passive_stat_text(id, lvl), marks, extra], Passives.tooltip(id, lvl))


func _tab_merge(body: Control, u, mates: Array) -> void:
	var uid: int = u.id
	if mates.is_empty():
		body.add_child(label("Chưa có ai hợp được. Khai quẻ thêm đệ tử.", 12, Color(0.66, 0.6, 0.54)))
		return
	var fl := HFlowContainer.new()
	fl.add_theme_constant_override("h_separation", 6)
	fl.add_theme_constant_override("v_separation", 4)
	body.add_child(fl)
	for d in mates:
		var did: int = d.id
		var pre: Dictionary = G.merge_preview(uid, did)
		var outcome := "Máu %d · Công %.1f" % [pre.hp_to, pre.atk_to]
		if pre.realm_to > pre.realm_from:
			outcome = "Đột phá %s" % pre.name_to
		var tag := "" if d.sect == u.sect else " · khác môn"
		var b := btn("+ %s %s (tu vi %d) → %s%s" % [VK.SECT[d.sect].name, d.el, d.pts, outcome, tag], func(): _on_merge(uid, did))
		b.tooltip_text = "\n".join(Game.merge_preview_lines(pre))
		if pre.realm_to > pre.realm_from:
			b.add_theme_color_override("font_color", Color(1, 0.85, 0.45))
		fl.add_child(b)
	body.add_child(label("Hoặc kéo đệ tử khác thả lên người này (viền sáng: vàng cùng môn, lam khác môn).", 11, Color(0.66, 0.6, 0.54)))


func start_run() -> void:
	var m: Dictionary = meta.mods()
	if m.get("choose_starter_sect", false): # ◇ Truyền Nhân: môn chọn ở màn chính
		m["starter_sect"] = starter_sect if starter_sect != "" else "the"
	G = Game.new(randi() % 1000000, m)
	bview.game = G
	bview.battle = null
	bview.summon_fx.clear_all() # id đệ tử ván mới trùng ván cũ: bỏ trạng thái triệu hồi dở
	strip_key = ""
	last_stones = -1
	last_veins = -1
	hdr_style_key = ""
	show_screen("play")


func start_battle() -> void:
	if G == null or G.phase != "prep" or rolling or not G.pending_choice_ids().is_empty():
		return # còn bảng chọn Trúc Cơ chưa chọn: chưa được vào trận
	var b = G.begin_battle()
	G.sel = -1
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
	var b = bview.battle
	if G == null or b == null:
		return # đã tự chuyển rồi
	G.finish_wave(b.over)
	bview.battle = null
	if G.phase == "end":
		meta.add_dao_van(G.dao_van_earned)
		show_screen("result")
	else:
		render_play()
		_render_overlay()


func _render_header() -> void:
	p_wave.text = PlayUI.wave_label(G.wave, G.stats.bosses)
	var b = bview.battle
	if b == null:
		p_phase.text = "CHUẨN BỊ"
	elif b.over != "":
		p_phase.text = "HẾT ĐỢT · %.1fs" % b.t
	else:
		p_phase.text = "GIAO CHIẾN · %.1fs" % b.t
	p_stones.text = "◆ %d" % G.stones
	var v: int = maxi(0, G.veins)
	p_veins.text = "%d" % v
	var low := PlayUI.low_veins(v, G.vein_max)
	# màu/khung chỉ đặt lại khi đổi trạng thái (hàm này chạy mỗi khung lúc giao chiến)
	var style_key := "%s|%s" % [b != null, low]
	if style_key != hdr_style_key:
		hdr_style_key = style_key
		var pcol: Color = Color(0.91, 0.34, 0.29) if b != null else C_GOLD
		p_phase.add_theme_color_override("font_color", pcol)
		p_phase.add_theme_stylebox_override("normal", box(Color(0, 0, 0, 0), C_RED if b != null else C_GOLD, 1, 4, 3))
		p_veins.add_theme_color_override("font_color", Color(0.96, 0.56, 0.5) if low else C_TEXT)
	p_relics.text = " · ".join(G.shop.active.map(func(a): return _active_label(a)))
	# nháy khi tài nguyên đổi; rung thanh linh mạch khi mất linh mạch
	if last_stones >= 0 and G.stones != last_stones:
		p_stones.modulate = Color(0.5, 1.0, 0.6) if G.stones > last_stones else Color(1.0, 0.5, 0.45)
		create_tween().tween_property(p_stones, "modulate", Color.WHITE, 0.5)
	if last_veins >= 0 and v < last_veins:
		var tw := create_tween()
		for a in [-3.0, 3.0, -2.0, 0.0]:
			tw.tween_property(p_veins, "rotation_degrees", a, 0.05)
	last_stones = G.stones
	last_veins = v


## "Về màn chính (bỏ ván)": dừng hẳn trận đang chạy (bview._process vẫn chạy khi màn bị ẩn) và bỏ ván.
func _abandon_run() -> void:
	bview.battle = null
	bview.speed = 1.0
	bview.game = null
	G = null
	rolling = false
	bview.summon_fx.clear_all()
	show_screen("home")


func _render_shop() -> void:
	if shop_list == null:
		return
	clear(shop_list)
	clear(bag_row)
	var sh = G.shop
	shop_refresh.text = "Làm mới · %d◆" % sh.refresh_cost()
	shop_refresh.disabled = G.stones < sh.refresh_cost() or G.phase != "prep" or rolling
	for i in sh.slots.size():
		var s: Dictionary = sh.slots[i]
		var it: Dictionary = Shop.item(s.id)
		var row := HBoxContainer.new()
		shop_list.add_child(row)
		var title: String = it.name
		if s.sect != "":
			title += " · " + VK.SECT[s.sect].name
		if s.el != "":
			title += " · " + s.el
		var info := rich("[b]%s[/b]
[color=%s][font_size=11]%s[/font_size][/color]" % [title, MUTED, it.desc], 12)
		info.size_flags_horizontal = SIZE_EXPAND_FILL
		info.fit_content = true
		row.add_child(info)
		var idx: int = i
		if G.mods.get("shop_hold", false) and not s.sold: # ◇ Ký Gửi: ghim món sang đợt sau
			var pin := btn("✓ Ghim" if sh.held == idx else "Ghim", func(): act(func(): G.shop.toggle_hold(idx)))
			pin.add_theme_font_size_override("font_size", 11)
			pin.tooltip_text = "Ký Gửi: giữ món này sang đợt sau"
			pin.disabled = G.phase != "prep" or rolling
			_gold_text(pin, sh.held == idx)
			row.add_child(pin)
		var pr: int = sh.price(i)
		var b := btn("Đã mua" if s.sold else ("Tặng" if pr == 0 else "%d◆" % pr), func(): act(func(): G.shop.buy(G, idx)))
		b.custom_minimum_size.x = 64
		b.disabled = s.sold or not sh.can_buy(G, i) or rolling
		row.add_child(b)
	if sh.bag.is_empty():
		bag_row.add_child(label("(trống)", 11, Color(0.5, 0.45, 0.4)))
	for i in sh.bag.size():
		var pit: Dictionary = Shop.item(sh.bag[i].id)
		var bi: int = i
		var pb := btn(pit.name, func(): act(func(): G.shop.use_pill(G, bi, G.sel)))
		pb.tooltip_text = pit.desc + ("
Chọn một đệ tử trước khi dùng." if sh.pill_needs_target(i) else "")
		if sh.pill_blocked(G, i):
			pb.tooltip_text += "\nMáu tông môn đã đầy."
		pb.disabled = G.phase != "prep" or rolling or sh.pill_blocked(G, i) or (sh.pill_needs_target(i) and G.get_unit(G.sel) == null)
		if not G.mods.get("sell_pill", false):
			bag_row.add_child(pb)
			continue
		# ◇ Đan Thương: nút Bán dính liền viên đan (không bị tách khi xuống dòng)
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override("separation", 2)
		pair.add_child(pb)
		var sb := btn("Bán +%d◆" % (int(pit.price) / 2), func(): act(func(): G.shop.sell_pill(G, bi)))
		sb.add_theme_font_size_override("font_size", 11)
		sb.tooltip_text = "Đan Thương: bán %s lấy nửa giá" % pit.name
		sb.disabled = G.phase != "prep" or rolling
		pair.add_child(sb)
		bag_row.add_child(pair)


## Điều khiển ◇ quanh bàn khai quẻ: chỉ hiện khi nút cây tương ứng đã mở.
func _render_board_choices(in_battle: bool) -> void:
	var busy: bool = rolling or in_battle or G.phase != "prep"
	respin_row_box.visible = G.mods.get("respin_row", false)
	for rb in respin_row_box.get_children():
		rb.disabled = busy or not G.can_respin()
	hold_box.visible = G.mods.get("hold_col", false)
	for c in 3:
		var hb: Button = hold_box.get_child(c)
		hb.disabled = busy or G.grid.size() != 9
		hb.text = ("✓ Giữ cột %d" if G.held_col == c else "Giữ cột %d") % (c + 1)
		_gold_text(hb, G.held_col == c)
	favored_box.visible = G.mods.get("favored_sect", false)
	for i in VK.SECT_KEYS.size():
		var key: String = VK.SECT_KEYS[i]
		var fb: Button = favored_box.get_child(i + 1) # con 0 là nhãn "Chủ Môn:"
		fb.disabled = busy or G.wave_spins > 0
		fb.text = ("★ " if G.favored == key else "") + VK.SECT[key].short
		_gold_text(fb, G.favored == key)
	preview_lbl.visible = G.mods.get("preview_col", false)
	if preview_lbl.visible and not rolling:
		preview_lbl.text = "Tiên Tri · cột trái kế: " + " / ".join(G.preview_col().map(func(s): return VK.SYM[s]))


## Chữ vàng cho nút đang bật (giữ cột / môn ưu tiên), kể cả khi nút bị tắt.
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

	# Tông Môn Chiêu Mộ
	if not rolling:
		_update_cells()
	var odds: Dictionary = PlayUI.roll_odds(G.sym_weights())
	var parts := []
	for k in VK.SECT_KEYS + ["tap"]:
		parts.append("%s %d%%" % [VK.SYM[k], roundi(float(odds[k]) * 100.0)])
	var hit_pct := roundi(PlayUI.hit_chance(G.sym_weights()) * 100.0)
	odds_lbl.tooltip_text = "Tỉ lệ mỗi ô:\n  %s\n\nTrúng ≥1 đường mỗi lần khai quẻ: ~%d%%\n(chưa tính combo, Khí vận)" % ["\n  ".join(parts), hit_pct]
	odds_box.text = "[color=%s][font_size=11]Tỉ lệ mỗi ô: %s\nTrúng ≥1 đường: ~%d%% (chưa tính combo, Khí vận)[/font_size][/color]" % [MUTED, " · ".join(parts), hit_pct]
	for rb in respin_btns:
		rb.disabled = rolling or in_battle or not G.can_respin()
	_render_board_choices(in_battle)
	var cost: int = G.spin_cost()
	spin_btn.text = "Khai quẻ · %s" % ("miễn phí" if cost == 0 else "%d linh thạch" % cost)
	spin_btn.disabled = G.stones < cost or in_battle or rolling
	btn_go.disabled = rolling # đang quay/rơi: chờ triệu hồi xong mới vào trận

	_render_shop()
	_render_bar()
	_render_overlay() # điểm chung mọi đường (hợp thành, kéo thả, đan dược, cửa hàng): đột phá Trúc Cơ mở bảng chọn
