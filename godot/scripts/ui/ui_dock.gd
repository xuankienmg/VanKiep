extends "res://scripts/ui/ui_pick.gd"
## Dock dưới màn chơi: đệ tử đang chọn, thẻ đội, khung yêu và nút Vào trận / tốc độ;
## kèm ba cuộn mở trong khung phải: Hồ sơ đệ tử, Thống kê và chú thích Thế trận (`side`).
## Một tầng của giao diện main.gd (ui_stage → ui_dock → ui_play).

const WHO_W := 496.0 # vùng đệ tử đang chọn
const INFO := Rect2(212, 0, 282, 196) # phần chữ bên phải chân dung
const CHAR_W := 536.0 # bề ngang nội dung trong cuộn Hồ sơ
const TEAM_X := 512.0 # mép trái hàng thẻ lúc chuẩn bị (giao chiến: 24)
const END_W := 238.0 # vùng khung yêu bên phải
const CARD_H := 180.0
const CARD_MAX_W := 150.0
const CARD_GAP := 7.0
const STRIP_GAP := 6.0
const KIND_COLOR := {"own": Color("c79d50"), "inherit": Color("8fa79d")}

var dock_k := 0.0 # 0 = chuẩn bị, 1 = giao chiến (hàng thẻ giãn hết bề ngang)
var dock_battle := false
var dock_tween: Tween
var roster_cols := 1 # số thẻ chia đều một hàng
var roster_live := {} # uid -> {pc, hp, cd, dmg, more}: thẻ đang hiện, để cập nhật tại chỗ trong trận
var roster_battle = null # trận mà các thẻ đang hiện thuộc về
var foe_box: VBoxContainer
var foe_title: Label
var foe_note: Label # kết quả đợt, hiện thay nút tốc độ khi trận xong
var char_body: VBoxContainer
var char_scroll: ScrollContainer
var stats_btn: Button
var forms_btn: Button
var forms_list: VBoxContainer
var stats_chips: HBoxContainer


# ================= DỰNG =================
func _build_dock() -> void:
	dock_wrap = Control.new()
	dock_wrap.mouse_filter = MOUSE_FILTER_IGNORE
	play.add_child(dock_wrap)
	dock_wrap.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	dock_wrap.offset_top = -DOCK_H
	dock_wrap.resized.connect(_fit_field)
	char_box = Control.new()
	char_box.size = Vector2(WHO_W, DOCK_H)
	char_box.mouse_filter = MOUSE_FILTER_IGNORE
	dock_wrap.add_child(char_box)
	roster_scroll = ScrollContainer.new()
	roster_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dock_wrap.add_child(roster_scroll)
	var m := MarginContainer.new() # chừa chỗ cho viền sáng của thẻ đang chọn
	for s in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 4)
	roster_scroll.add_child(m)
	roster_row = GridContainer.new()
	roster_row.add_theme_constant_override("h_separation", int(CARD_GAP))
	roster_row.add_theme_constant_override("v_separation", int(CARD_GAP))
	m.add_child(roster_row)
	_build_end()
	_build_side()


## Khung bên phải dock: yêu đợt này, nút Vào trận (chuẩn bị) hoặc tốc độ (giao chiến).
func _build_end() -> void:
	var end := Panel.new()
	end.add_theme_stylebox_override("panel", Da.khung(Color(Da.INK, 0.66), 22.0, 0.0))
	dock_wrap.add_child(end)
	end.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
	end.offset_left = -END_W + 8.0
	end.offset_right = -6
	end.offset_top = 1
	end.offset_bottom = -6
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	end.add_child(v)
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	v.offset_left = 12
	v.offset_right = -12
	v.offset_top = 6
	v.offset_bottom = -9
	foe_title = _ink("", 18, Color.WHITE, true, true)
	foe_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foe_title.mouse_filter = MOUSE_FILTER_PASS
	foe_title.custom_minimum_size.y = 24
	v.add_child(foe_title)
	foe_box = VBoxContainer.new()
	foe_box.add_theme_constant_override("separation", 0)
	foe_box.size_flags_vertical = SIZE_EXPAND_FILL
	foe_box.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_child(foe_box)
	foe_note = _para("", 15, 4, Da.SILK)
	foe_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foe_note.size_flags_vertical = SIZE_EXPAND_FILL
	foe_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	v.add_child(foe_note)
	field_btns = VBoxContainer.new()
	field_btns.add_theme_constant_override("separation", 4)
	v.add_child(field_btns)
	roster_fit = _silk_btn(Txt.t("ui.roster.fit"), func(): act(func(): G.fit_cap()), false, 16) # G đổi mỗi ván: đọc lúc bấm
	field_btns.add_child(roster_fit)
	btn_go = primary(btn(Txt.t("ui.go"), start_battle), Da.SON, Color.WHITE)
	skin_button(btn_go, "btn_red", Color("fff1d8"))
	btn_go.icon = VK.tex(UI + "icon_swords.png")
	btn_go.focus_mode = FOCUS_NONE # không cho Enter/Space bấm nhầm khi đang kéo
	field_btns.add_child(btn_go)
	speed_box = VBoxContainer.new()
	speed_box.add_theme_constant_override("separation", 4)
	field_btns.add_child(speed_box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	speed_box.add_child(row)
	for sp in [1.0, 2.0, 4.0]:
		var spd: float = sp
		var sb := btn("%d×" % int(sp), func():
			bview.speed = spd
			_sync_speed())
		sb.custom_minimum_size.y = 32
		sb.size_flags_horizontal = SIZE_EXPAND_FILL
		sb.focus_mode = FOCUS_NONE
		row.add_child(sb)
		speed_btns.append([spd, sb])
	var skb := btn(Txt.t("ui.play.skip"), func(): bview.skip())
	skb.custom_minimum_size.y = 32
	_speed_style(skb, false)
	skb.focus_mode = FOCUS_NONE
	speed_box.add_child(skb)


## Ba cuộn thêm trong khung phải: Hồ sơ đệ tử, Thống kê, Thế trận.
func _build_side() -> void:
	for k in ["char", "stats", "forms"]:
		var pane := Control.new()
		pane.size = Vector2(PANE_W, STAGE_SIZE.y)
		pane.mouse_filter = MOUSE_FILTER_IGNORE
		pane.visible = false
		stage.add_child(pane)
		stage_panes[k] = pane
	char_body = _sheet(stage_panes["char"])
	char_body.add_theme_constant_override("separation", 8)
	# Thống kê
	var v := _sheet(stage_panes["stats"], Txt.t("ui.dock.stats"))
	var head: HBoxContainer = v.get_child(0)
	stats_total = _ink("", 17, MUC2, true)
	stats_total.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(stats_total)
	head.add_child(_silk_btn(Txt.t("ui.stage.close"), _toggle_side.bind("stats"), false, 16))
	stats_chips = HBoxContainer.new()
	stats_chips.add_theme_constant_override("separation", 8)
	v.add_child(stats_chips)
	var ssc := ScrollContainer.new()
	ssc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ssc.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(ssc)
	stats_list = VBoxContainer.new()
	stats_list.add_theme_constant_override("separation", 3)
	stats_list.size_flags_horizontal = SIZE_EXPAND_FILL
	ssc.add_child(stats_list)
	# Thế trận
	var fv := _sheet(stage_panes["forms"], Txt.t("ui.forms.title"))
	var fh: HBoxContainer = fv.get_child(0)
	var gap := Control.new()
	gap.size_flags_horizontal = SIZE_EXPAND_FILL
	fh.add_child(gap)
	fh.add_child(_silk_btn(Txt.t("ui.stage.close"), _toggle_side.bind("forms"), false, 16))
	var fsc := ScrollContainer.new()
	fsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	fsc.size_flags_vertical = SIZE_EXPAND_FILL
	fv.add_child(fsc)
	forms_list = VBoxContainer.new()
	forms_list.add_theme_constant_override("separation", 10)
	forms_list.size_flags_horizontal = SIZE_EXPAND_FILL
	var fm := MarginContainer.new() # chừa chỗ cho thanh cuộn
	fm.add_theme_constant_override("margin_right", 14)
	fm.size_flags_horizontal = SIZE_EXPAND_FILL
	fsc.add_child(fm)
	fm.add_child(forms_list)


# ================= ĐẶT CHỖ =================
## Hàng thẻ nằm giữa vùng đệ tử đang chọn và khung yêu; giao chiến thì giãn sang trái.
func _place_dock(k := dock_k) -> void:
	dock_k = k
	var x := lerpf(TEAM_X, 24.0, k)
	var w := dock_wrap.size.x - x - END_W
	roster_scroll.position = Vector2(x - 4.0, 2.0)
	roster_scroll.size = Vector2(w + 8.0, DOCK_H - 4.0)
	char_box.modulate.a = 1.0 - k
	char_box.visible = k < 0.99
	var cw := minf(CARD_MAX_W, floorf((w - CARD_GAP * (roster_cols - 1)) / roster_cols))
	var n := roster_row.get_child_count()
	var rows := ceili(n / float(maxi(roster_row.columns, 1)))
	var full_h := CARD_H - (10.0 if roster_row.columns > roster_cols else 0.0) # chừa thanh cuộn ngang
	var ch := floorf((full_h - CARD_GAP * (rows - 1)) / maxi(rows, 1))
	for c in roster_row.get_children():
		c.custom_minimum_size = Vector2(cw, ch) if c is Panel else Vector2(w, ch)


func _slide_dock(in_battle: bool) -> void:
	if in_battle == dock_battle:
		return
	dock_battle = in_battle
	if dock_tween != null:
		dock_tween.kill()
	dock_tween = create_tween()
	dock_tween.tween_method(_place_dock, dock_k, 1.0 if in_battle else 0.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _render_dock() -> void:
	var in_battle: bool = bview.battle != null
	if side == "char" and G.get_unit(G.sel) == null:
		side = ""
		_sync_stage()
	_render_char()
	_render_roster()
	_render_foes()
	_sync_go()
	_slide_dock(in_battle)
	if side == "char":
		_render_profile()
	if side == "stats":
		_render_stats()
	if side == "forms":
		_render_forms()


# ================= HỒ SƠ / THỐNG KÊ TRONG KHUNG PHẢI =================
## Mở hoặc đóng một cuộn thêm ("char" | "stats" | "forms"). Trong trận khung phải trượt vào để xem rồi trượt ra.
func _toggle_side(k: String) -> void:
	if G == null or rolling:
		return
	sfx.play("click")
	side = "" if side == k else k
	if aim_pill != "": # mở cuộn khác = hủy bước chọn người
		aim_pill = ""
		render_play()
		return
	_sync_side()


func _sync_side() -> void:
	if side != "":
		side_last = side
	_sync_stage()
	if side == "char":
		_render_profile()
	elif side == "stats":
		_render_stats()
	elif side == "forms":
		_render_forms()


## Bấm thẻ hoặc người trên sân: chuẩn bị thì chọn / bỏ chọn; trong trận thì mở Hồ sơ (chỉ đọc).
func _pick_unit(uid: int) -> void:
	if _aiming():
		_aim_pick(uid)
		return
	if bview.battle == null:
		act(func(): G.toggle_select(uid))
		return
	var again: bool = side == "char" and G.sel == uid
	G.sel = uid
	side = "" if again else "char"
	_sync_side()


## Mở Hồ sơ của đệ tử đang chọn, cuộn tới kĩ năng id.
func _open_profile(id := "") -> void:
	if side != "char":
		_toggle_side("char")
	if id == "" or side != "char":
		return
	for c in char_scroll.get_child(0).get_children():
		if c.get_meta("skill", "") == id:
			_scroll_to.call_deferred(c)


func _scroll_to(c: Control) -> void:
	await get_tree().process_frame # hàng mới dựng chưa có chỗ
	if is_instance_valid(c) and c.is_inside_tree():
		char_scroll.scroll_vertical = int(c.position.y)


func _unhandled_key_input(ev: InputEvent) -> void:
	if screen != "play" or not ev.is_action_pressed("ui_cancel") or (side == "" and not _aiming()):
		return
	if side != "":
		side = ""
		_sync_side()
	else:
		_aim_cancel()
	get_viewport().set_input_as_handled()


# ================= ĐỆ TỬ ĐANG CHỌN =================
func _render_char() -> void:
	clear(char_box)
	var u = G.get_unit(G.sel) if G.sel >= 0 else null
	if bview.battle != null and dock_k >= 0.99:
		return
	if u == null:
		_render_guide()
		return
	_medallion(u)
	_dismiss_btn(u)
	var x := INFO.position.x
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.position = Vector2(x, 0)
	head.size = Vector2(INFO.size.x, 34)
	head.mouse_filter = MOUSE_FILTER_IGNORE
	char_box.add_child(head)
	var uq := int(u.get("q", 0))
	var who := _ink(("✦ " if u.get("shiny", false) else "") + VK.sect_name(u.sect), 23, Color.WHITE, true, true)
	head.add_child(who)
	var qn := _quality_label(uq, 13, VK.unit_quality(u))
	qn.size_flags_vertical = SIZE_SHRINK_CENTER
	qn.autowrap_mode = TextServer.AUTOWRAP_OFF
	if uq > 0:
		qn.tooltip_text = PlayUI.quality_bonus_text(uq) + ("\n" + PlayUI.shiny_text() if u.get("shiny", false) else "")
		qn.mouse_filter = MOUSE_FILTER_STOP
	head.add_child(qn)
	var more := _silk_btn(Txt.t("ui.char.profile"), _toggle_side.bind("char"), false, 14)
	more.size_flags_vertical = SIZE_SHRINK_CENTER
	for st in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = more.get_theme_stylebox(st)
		sb.content_margin_top = 0
		sb.content_margin_bottom = 0
		sb.content_margin_left = 10
		sb.content_margin_right = 10
	head.add_child(more)
	_fit_in_row(who, head, INFO.size.x)
	var line := texrect(UI + "header_line.png", 0)
	line.stretch_mode = TextureRect.STRETCH_SCALE
	line.position = Vector2(x, 34)
	line.size = Vector2(INFO.size.x, 6)
	char_box.add_child(line)
	# cảnh giới và các viên ngọc tu vi
	var rl := HBoxContainer.new()
	rl.add_theme_constant_override("separation", 8)
	rl.position = Vector2(x, 41)
	rl.size = Vector2(INFO.size.x, 24)
	char_box.add_child(rl)
	rl.add_child(_ink(VK.realm_name(int(u.realm)), 16, VK.REALM_COLOR[int(u.realm)], true))
	var pips := PlayUI.realm_pips(u)
	rl.add_child(_pips(pips))
	if G.trial("pills") and Game.break_pill(u) != "" and not Game.has_pending(u) and bview.battle == null:
		rl.add_child(_silk_btn(Txt.t("ui.unit.free_break"), func():
			if not rolling and G.phase == "prep" and G.breakthrough(u):
				_celebrate_breakthrough(u), true, 14))
	else:
		var left := _ink(Txt.t("ui.unit.full") if pips.x >= pips.y else Txt.t("ui.unit.need", {"n": pips.y - pips.x}), 15, Da.DONG if pips.x >= pips.y else Da.SILK2)
		rl.add_child(left)
	rl.tooltip_text = PlayUI.next_realm_text(u)
	# Máu / Công / Tầm
	var st := HBoxContainer.new()
	st.add_theme_constant_override("separation", 20)
	st.position = Vector2(x, 65)
	st.size = Vector2(INFO.size.x, 24)
	TipCard.put(st, PlayUI.roll_card(u))
	char_box.add_child(st)
	for s in [["hp", "%d" % ceili(G.u_max_hp(u))], ["atk", PlayUI._vn_num(snappedf(G.u_dmg(u), 0.1))], ["range", PlayUI._vn_num(G.u_range(u))]]:
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override("separation", 5)
		pair.mouse_filter = MOUSE_FILTER_IGNORE
		pair.add_child(_ink(Txt.t("ui.char." + s[0]), 15, Da.SILK2))
		pair.add_child(_ink(s[1], 19, PlayUI.tier_color(u, s[0]), true, true))
		st.add_child(pair)
	# tuyệt kĩ, rồi hàng bị động
	var entries := {}
	for e in _skill_entries(u):
		entries[e.id] = e
	_info_skill(entries[Actives.unit_tk(u)], 91.0)
	var strip := PlayUI.skill_strip(u)
	var known := strip.filter(func(i): return i.kind != "empty")
	if known.size() == 1:
		_info_skill(entries[known[0].id], 143.0)
		return
	var size_px := PlayUI.strip_icon(strip.size(), INFO.size.x, STRIP_GAP)
	for i in strip.size():
		var at := Vector2(x + i * (size_px + STRIP_GAP), 146.0)
		if strip[i].kind == "empty":
			var ring := Control.new()
			ring.position = at
			ring.size = Vector2(size_px, size_px)
			ring.tooltip_text = Txt.t("ui.char.slot_empty")
			ring.draw.connect(func():
				for a in 14: # vòng nét đứt
					ring.draw_arc(ring.size / 2.0, size_px / 2.0 - 1.0, a * TAU / 14.0, (a + 0.55) * TAU / 14.0, 4, Color("6f8f85"), 1.5, true))
			char_box.add_child(ring)
		else:
			_skill_orb(entries[strip[i].id], at, size_px, KIND_COLOR[strip[i].kind], 2)


## Chưa chọn ai: lời hướng dẫn theo tình huống.
func _render_guide() -> void:
	var step := "ready"
	if G.units.is_empty():
		step = "first"
	elif G.over_cap() > 0:
		step = "over"
	elif G.on_field().is_empty():
		step = "place"
	var v := VBoxContainer.new()
	v.position = Vector2(28, 34)
	v.size = Vector2(WHO_W - 60.0, 130)
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	char_box.add_child(v)
	v.add_child(_ink(Txt.t("ui.guide." + step), 24, Color("f3dc9d"), true, true))
	v.add_child(_para(Txt.t("ui.guide.%s_tip" % step), 18, 0, Da.SILK))


## Chân dung trong cửa tròn, đầu nhô khỏi mép dock.
func _medallion(u) -> void:
	var c := Control.new()
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.position = Vector2(4, -3)
	c.size = Vector2(190, 190)
	char_box.add_child(c)
	c.draw.connect(func():
		var o := Vector2(95, 95)
		c.draw_circle(o, 100, Color("a9843f"), true, -1.0, true)
		c.draw_circle(o, 98.5, Color("10292a"), true, -1.0, true)
		c.draw_circle(o, 95, Color("c79d50"), true, -1.0, true)
		c.draw_circle(o, 92, Color("2c6157").lerp(VK.TONE[VK.sect_tone(u.sect)], 0.18), true, -1.0, true)
		c.draw_circle(o - Vector2(0, 18), 62, Color(Color("8fc3ab"), 0.35), true, -1.0, true)
		var tre: Texture2D = VK.tex(UI + "deco_bamboo.png")
		if tre != null:
			c.draw_texture_rect(tre, Rect2(28, 28, 134, 134), false, Color(1, 1, 1, 0.5))
		c.draw_arc(o, 87, 0, TAU, 64, Color(Color("a9843f"), 0.55), 1.0, true))
	var t := TextureRect.new()
	t.texture = VK.portrait_texture(u)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = MOUSE_FILTER_IGNORE
	t.position = Vector2(-10, -47)
	t.size = Vector2(210, 236)
	t.material = _fade_mat()
	char_box.add_child(t)


## Nút Giải tán ở chân cửa tròn (chỉ lúc chuẩn bị, không có bảng bắt buộc đang mở).
func _dismiss_btn(u) -> void:
	if bview.battle != null or pick_open:
		return
	var b := _drop_btn(u, 14)
	for st in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = b.get_theme_stylebox(st)
		sb.content_margin_top = 1
		sb.content_margin_bottom = 1
		sb.content_margin_left = 12
		sb.content_margin_right = 12
	char_box.add_child(b)
	var fit := func():
		b.size = b.get_combined_minimum_size()
		b.position = Vector2(99.0 - b.size.x / 2.0, 186.0 - b.size.y)
	b.minimum_size_changed.connect(fit) # chữ hỏi lại dài ngắn khác nhau: luôn canh giữa
	fit.call()


const DROP_ASK := 3.0 # giây chờ bấm lần hai


## Nút Giải tán đệ tử u: bấm lần đầu thì hỏi lại (nền đỏ), bấm lần nữa trong DROP_ASK giây mới giải tán; quá giờ hoặc vẽ lại dock thì thôi.
func _drop_btn(u, px: int) -> Button:
	var n := int(G.discard_gain(u))
	var b := _silk_btn(Txt.t("ui.char.discard", {"n": n}), func(): pass, false, px)
	var paint := func(asking: bool):
		b.set_meta("asking", asking)
		b.text = Txt.t("ui.char.discard_ask" if asking else "ui.char.discard", {"n": n})
		for st in ["normal", "hover", "pressed"]:
			var sb: StyleBoxFlat = b.get_theme_stylebox(st)
			sb.bg_color = SON_CHU.lightened(0.12 if st == "hover" else 0.0) if asking else (Color.WHITE if st == "hover" else Color("e3e8d5"))
		for col in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(col, Color.WHITE if asking else SON_CHU)
	paint.call(false)
	b.pressed.connect(func():
		if b.get_meta("asking"):
			_discard_sel()
			return
		paint.call(true)
		var tw := b.create_tween() # gắn với nút: nút bị bỏ thì tự dừng
		tw.tween_interval(DROP_ASK)
		tw.tween_callback(paint.bind(false)))
	return b


static var _fade: ShaderMaterial


## Mờ dần ở mép dưới chân dung.
static func _fade_mat() -> ShaderMaterial:
	if _fade == null:
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;\nvoid fragment() { COLOR.a *= 1.0 - smoothstep(0.84, 1.0, UV.y); }"
		_fade = ShaderMaterial.new()
		_fade.shader = sh
	return _fade


func _pips(n: Vector2i) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(n.y * 16.0, 16)
	c.size_flags_vertical = SIZE_SHRINK_CENTER
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		for i in n.y:
			var o := Vector2(8.0 + i * 16.0, 8.0)
			var d := PackedVector2Array([o + Vector2(0, -7), o + Vector2(7, 0), o + Vector2(0, 7), o + Vector2(-7, 0)])
			c.draw_colored_polygon(d, Color("f0cf7c") if i < n.x else Color("28504a"))
			d.append(d[0])
			c.draw_polyline(d, Color("a9843f"), 1.0, true))
	return c


## Biểu tượng tròn của một kĩ năng: rê chuột xem thẻ mô tả, bấm mở Hồ sơ tại đúng kĩ năng đó.
func _skill_orb(e: Dictionary, at: Vector2, px: float, ring: Color, bw := 2) -> Control:
	var b := Control.new()
	b.position = at
	b.size = Vector2(px, px)
	char_box.add_child(b)
	var disc := Panel.new()
	disc.mouse_filter = MOUSE_FILTER_IGNORE
	disc.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	disc.add_theme_stylebox_override("panel", box(Color("120e1e"), ring, 0, int(px / 2.0), 0))
	b.add_child(full(disc))
	var t := TextureRect.new()
	var mini := _mini_icon(e.mini)
	t.texture = mini if mini != null else e.icon
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	t.mouse_filter = MOUSE_FILTER_IGNORE
	disc.add_child(full(t))
	var rim := Panel.new()
	rim.mouse_filter = MOUSE_FILTER_IGNORE
	var sb := box(Color.TRANSPARENT, ring, bw, int(px / 2.0), 0)
	if bw > 2:
		sb.shadow_color = Color(ring, 0.5)
		sb.shadow_size = 5
	rim.add_theme_stylebox_override("panel", sb)
	b.add_child(full(rim))
	clickable(b, _open_profile.bind(e.id))
	_preview_on_hover(b, e, false)
	return b


## Biểu tượng + tên + mô tả hai dòng.
func _info_skill(e: Dictionary, y: float) -> void:
	_skill_orb(e, Vector2(INFO.position.x, y + 2.0), 42.0, KIND_COLOR.own)
	var h := HBoxContainer.new()
	h.position = Vector2(INFO.position.x + 51.0, y - 5.0)
	h.size = Vector2(INFO.size.x - 51.0, 20)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 6)
	char_box.add_child(h)
	h.add_child(_ink(e.name, 15, Color.WHITE, true))
	if e.get("cd", "") != "":
		h.add_child(_ink(e.cd, 14, Da.DONG, true))
	var d := _para(e.desc, 14, 2, Da.SILK2)
	d.add_theme_constant_override("line_spacing", -3)
	char_box.add_child(d)
	d.position = Vector2(h.position.x, y + 13.0)
	d.size = Vector2(h.size.x, 34)


## Hồ sơ đầy đủ: chỉ số, việc làm được với đệ tử, toàn bộ kĩ năng.
func _render_profile() -> void:
	clear(char_body)
	var u = G.get_unit(G.sel)
	if u == null:
		return
	var in_battle: bool = bview.battle != null
	var uid: int = u.id
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	char_body.add_child(head)
	head.add_child(portrait(u, 64))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(v)
	var nr := HBoxContainer.new()
	nr.add_theme_constant_override("separation", 8)
	v.add_child(nr)
	var who := _ink(("✦ " if u.get("shiny", false) else "") + VK.sect_name(u.sect), 26, Da.INK, true, true)
	nr.add_child(who)
	var q := int(u.get("q", 0))
	nr.add_child(_ink(VK.unit_quality(u), 17, MUC2 if q == 0 else VK.QUALITY[q].color.darkened(0.45), true))
	v.add_child(_ink("%s, %s" % [Game.realm_name(u), Txt.t("ui.unit.pts", {"n": int(u.pts)})], 17, MUC2))
	var edit: bool = not in_battle and not pick_open # đang có bảng bắt buộc: chỉ xem
	if edit:
		var drop := _drop_btn(u, 16)
		drop.size_flags_vertical = SIZE_SHRINK_BEGIN
		head.add_child(drop)
	var shut := _silk_btn(Txt.t("ui.stage.close"), _toggle_side.bind("char"), false, 16)
	shut.size_flags_vertical = SIZE_SHRINK_BEGIN
	head.add_child(shut)
	_fit_in_row(who, head, CHAR_W)
	# icon tô màu riêng từng chỉ số; chỉ dùng ký tự có trong font (⚔ ⚡ không có glyph → hiện chỗ trống)
	var stat := "%s %s   %s %s   %s %s   %s %s" % [
		_stat_icon("hp"), Txt.t("ui.unit.hp", {"n": PlayUI.stat_bb(u, "hp", str(ceili(G.u_max_hp(u))))}), _stat_icon("atk"), Txt.t("ui.unit.atk", {"n": PlayUI.stat_bb(u, "atk", Txt.num(snappedf(G.u_dmg(u), 0.1)))}),
		_stat_icon("aspd"), Txt.t("ui.unit.aspd", {"n": PlayUI.stat_bb(u, "aspd", Txt.num(snappedf(G.u_aspd(u), 0.01)))}), _stat_icon("range"), Txt.t("ui.unit.range", {"n": PlayUI.stat_bb(u, "range", Txt.num(snappedf(G.u_range(u), 0.01)))})]
	if u.sect == "dan" and G.u_heal(u) > 0.0:
		stat += "   %s %s" % [_stat_icon("heal"), Txt.t("ui.unit.heal", {"n": Txt.num(snappedf(G.u_heal(u), 0.1))})]
	var sl := rich(silk_bb(stat), 14)
	sl.add_theme_color_override("default_color", MUC)
	TipCard.put(sl, PlayUI.roll_card(u))
	sl.mouse_filter = MOUSE_FILTER_STOP
	char_body.add_child(sl)
	if edit and G.mods.get("line", false):
		_add_formation_picker()
	char_scroll = ScrollContainer.new()
	char_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	char_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	char_body.add_child(char_scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	char_scroll.add_child(body)
	if edit and G.phase == "prep":
		_char_tree_actions(body, uid)
	var known: Array = PlayUI.passive_order(u)
	for e in _skill_entries(u):
		if not known.is_empty() and e.id == known[0]:
			_passive_head(body, known.size())
		_skill_line(body, e)
	if known.is_empty():
		_passive_head(body, 0)


func _passive_head(body: VBoxContainer, n: int) -> void:
	var h := _ink(Txt.t("ui.char.passives", {"n": n, "max": Game.MAX_PASSIVES}), 19, Da.INK, true, true)
	h.custom_minimum_size.y = 40
	h.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_rule(h)
	body.add_child(h)


func _add_formation_picker() -> void:
	var formation_picker := OptionButton.new()
	char_body.add_child(formation_picker)
	formation_picker.fit_to_longest_item = false
	_silk_style(formation_picker, false, 15)
	formation_picker.item_selected.connect(func(index):
		if G.phase == "prep":
			G.formation_focus = formation_picker.get_item_metadata(index)
			render_play())
	var F := preload("res://scripts/formations.gd")
	var groups := F.detect(G.on_field(), G.mods)
	var bagua: bool = G.mods.get("bagua", false)
	formation_picker.add_item(Txt.t("ui.roster.formations", {"n": groups.size()}))
	formation_picker.set_item_metadata(0, "")
	var names := PackedStringArray()
	for key in groups:
		var title: String = F.title(key)
		names.append(title)
		formation_picker.add_item(title)
		var index := formation_picker.item_count - 1
		formation_picker.set_item_metadata(index, key)
		formation_picker.set_item_disabled(index, not bagua)
		if key == G.formation_focus:
			formation_picker.select(index)
	TipCard.put(formation_picker, {"head": Txt.t("ui.roster.formation_bagua" if bagua else "ui.roster.formation_tip"), "lines": Array(names)})


# ================= THẺ ĐỘI =================
func _render_roster() -> void:
	clear(roster_row)
	roster_live.clear()
	var b = bview.battle
	roster_battle = b
	var n: int = G.units.size()
	var room: int = G.unit_cap() - n
	var spare: bool = b == null and n > 0 and room > 0 and n != 7 # ô "Còn N chỗ"; 7 người đã kín hàng
	var lay := PlayUI.roster_layout(n + int(spare), b != null)
	roster_row.columns = lay.cols
	roster_cols = mini(lay.cols, 5) if lay.scroll else lay.cols
	for u in G.units:
		roster_row.add_child(_roster_card(u, _battle_unit(b, u.id), G.sel == u.id, lay.rows > 1))
	if spare:
		roster_row.add_child(_spare_card(room))
	if n == 0 and b == null:
		_empty_roster()
	_place_dock()


## Nhịp cập nhật trong trận: chỉ đổi số trên thẻ có sẵn — dựng lại thẻ sẽ làm mất tooltip.
func _tick_roster() -> void:
	var b = bview.battle
	if b == null or b != roster_battle or roster_live.keys() != G.units.map(func(u): return u.id):
		_render_roster()
		return
	for u in G.units:
		_sync_roster_card(roster_live[u.id], u, _battle_unit(b, u.id))


func _sync_roster_card(card: Dictionary, u, f) -> void:
	var plain := "\n".join(PlayUI.unit_tip(G, u, f))
	for b in card.bands:
		plain += "\n" + b.text
	TipCard.put(card.pc, {"unit": PlayUI.unit_card(G, u, f), "bands": card.bands, "text": plain})
	if card.hp == null:
		return
	card.hp.value = 1.0 if f == null else clampf(f.hp / f.max_hp, 0.0, 1.0)
	card.cd.value = maxf(0.0, bview._tk_fill(f)) if f != null else 0.0
	var dealt := float(bview.battle.dmg_by.get(u.id, 0.0))
	card.dmg.text = Battle.dmg_text(dealt) if dealt > 0.0 else "0"
	card.pc.modulate = Color(0.45, 0.45, 0.45) if f != null and not f.alive else Color.WHITE


func _empty_roster() -> void:
	var intro := VBoxContainer.new()
	intro.alignment = BoxContainer.ALIGNMENT_CENTER
	intro.add_theme_constant_override("separation", 8)
	roster_row.add_child(intro)
	intro.add_child(_ink(Txt.t("ui.roster.empty"), 24, Da.SILK, true, true))
	intro.add_child(_ink(Txt.t("ui.roster.empty_tip"), 17, Da.SILK2))


func _spare_card(room: int) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", box(Color("17332f", 0.55), Color("4d7a70", 0.7), 1, 3, 0))
	p.tooltip_text = PlayUI.team_summary(G)
	var l := _ink(Txt.t("ui.roster.room", {"n": room}), 16, Color("9dbdb1"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(full(l))
	return p


## Một thẻ. small = đội từ 8 người: thẻ thấp, chân dung lệch phải.
func _roster_card(u, f, selected: bool, small: bool) -> Panel:
	var uid: int = u.id
	var fight: bool = bview.battle != null
	var uq := int(u.get("q", 0))
	var elc: Color = VK.TONE[VK.sect_tone(u.sect)]
	var pc := Panel.new()
	var bands := [] # phần thêm dưới thẻ tooltip
	var names: Array = PlayUI.skill_strip(u).filter(func(i): return i.kind != "empty").map(func(i): return Game.skill_name(i.id))
	if not names.is_empty():
		bands.append({"text": Txt.t("ui.roster.skills", {"list": ", ".join(names)}), "col": Da.DONG})
	var aiming := _aiming()
	var no: String = bview.aim.get(uid, "") if aiming else "" # vì sao chưa dùng được viên đan đang cầm
	var edge := Color("0c1c1b")
	var bw := 1
	if aiming:
		if no == "":
			edge = Color("ffdf8c")
			bw = 3
	elif selected:
		edge = Color("ffdf8c")
		bw = 3
	elif not fight and not pick_open and G.sel >= 0 and G.can_merge(G.sel, uid):
		edge = Color("68edc4")
		bw = 3
		bands.append({"head": Txt.t("ui.roster.merge_tip"), "text": "\n".join(Game.merge_preview_lines(G.merge_preview(G.sel, uid))), "col": edge})
	var sb := box(Color("16322f"), edge, bw, 2, 0)
	sb.set_expand_margin_all(bw)
	if bw > 1:
		sb.shadow_color = Color(edge, 0.45)
		sb.shadow_size = 5
	pc.add_theme_stylebox_override("panel", sb)
	var clip := Control.new()
	clip.clip_contents = true
	clip.mouse_filter = MOUSE_FILTER_IGNORE
	pc.add_child(full(clip))
	var glow := TextureRect.new()
	glow.texture = _grad([Color("1b3d39").lerp(elc, 0.5), Color("16322f")], Vector2(0.5, 0.3), Vector2(1.1, 0.9), true)
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.mouse_filter = MOUSE_FILTER_IGNORE
	clip.add_child(full(glow))
	var t := TextureRect.new()
	t.texture = VK.portrait_texture(u)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = MOUSE_FILTER_IGNORE
	clip.add_child(t)
	var px := 112.0 if small else 156.0
	t.anchor_left = 0.7 if small else 0.5
	t.anchor_right = t.anchor_left
	t.offset_left = -px / 2.0
	t.offset_right = px / 2.0
	t.offset_bottom = px
	var shade := TextureRect.new()
	shade.texture = _grad([Color(Da.INK, 0.0), Color(Da.INK, 0.95)], Vector2(0, 0.35 if fight else 0.5), Vector2(0, 0.8))
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	clip.add_child(full(shade))
	var frame := Panel.new()
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", Da.khung(Color.TRANSPARENT, 14.0 if small else 18.0, 0.0))
	pc.add_child(full(frame))
	var extra: bool = not fight and G.over_cap_ids().has(uid) # người vượt giới hạn đệ tử (vào sau cùng)
	if extra:
		var ex := _ink(Txt.t("ui.roster.extra"), 14, Color.WHITE, true)
		var xs := box(Da.SON, Color.WHITE, 0, 5, 0)
		xs.content_margin_left = 6
		xs.content_margin_right = 6
		ex.add_theme_stylebox_override("normal", xs)
		pc.add_child(ex)
		ex.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
		ex.grow_horizontal = GROW_DIRECTION_BEGIN
		ex.offset_right = -5
		ex.offset_top = 5
		bands.append({"text": Txt.t("ui.roster.extra_tip", {"n": int(G.unit_cap())}), "col": Color("f0826f")})
	var nm := _ink(("✦ " if u.get("shiny", false) else "") + VK.sect_name(u.sect), 16 if roster_cols >= 7 and not fight else 17, VK.QUALITY[uq].color.lightened(0.25) if uq > 0 else Color.WHITE, true, true)
	_card_line(pc, nm, 66.0 if fight else (31.0 if small else 35.0))
	var card := {"pc": pc, "hp": null, "cd": null, "dmg": null, "bands": bands}
	if fight:
		card.hp = _bar(Color("6ed391"))
		card.cd = _bar(Da.DONG)
		_card_line(pc, card.hp, 43.0, 8.0)
		_card_line(pc, card.cd, 32.0, 8.0)
		var dr := HBoxContainer.new()
		dr.mouse_filter = MOUSE_FILTER_IGNORE
		var dl := _ink(Txt.t("ui.roster.dmg") if roster_cols <= 8 else STAT_ICON.atk[0], 14, Da.SILK2)
		dl.size_flags_horizontal = SIZE_EXPAND_FILL
		dl.clip_text = true
		dr.add_child(dl)
		card.dmg = _ink("", 17, Color.WHITE, true, true)
		dr.add_child(card.dmg)
		_card_line(pc, dr, 18.0, 24.0)
	elif aiming:
		_card_line(pc, _ink(no if no != "" else Txt.t("ui.aim.ok"), 14, Color("f0b9ad") if no != "" else Da.DONG, no == ""), 14.0 if small else 17.0)
		clip.modulate = Color.WHITE if no == "" else Color(0.5, 0.5, 0.5)
		pc.mouse_entered.connect(_aim_show.bind(uid))
	else:
		var col := PlayUI.realm_badge(G, u)
		if col == Color.TRANSPARENT:
			var pips := PlayUI.realm_pips(u)
			_card_line(pc, _ink("%s %d/%d" % [VK.realm_short(int(u.realm)), pips.x, pips.y], 14, VK.REALM_COLOR[int(u.realm)]), 14.0 if small else 17.0)
		else:
			var badge := _ink(Txt.t("ui.roster.break" if col == PlayUI.BREAK_READY else "ui.full_badge"), 14, col, true)
			var bs := PlayUI.badge_style(col)
			if col == PlayUI.BREAK_READY:
				bs.bg_color = Color("dfb863")
				bs.border_color = Color("ffe39a")
				badge.add_theme_color_override("font_color", Color("2b1d05"))
			bs.content_margin_top = 0
			bs.content_margin_bottom = 0
			badge.add_theme_stylebox_override("normal", bs)
			badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_card_line(pc, badge, 12.0 if small else 15.0, 20.0)
			if col != PlayUI.BREAK_CAP:
				clickable(badge, _open_breakthrough.bind(uid))
				badge.tooltip_text = Txt.t("ui.roster.badge_free" if G.trial("pills") else ("ui.roster.badge_bag" if col == PlayUI.BREAK_READY else "ui.roster.badge_shop"))
	roster_live[uid] = card
	_sync_roster_card(card, u, f)
	clickable(pc, _pick_unit.bind(uid))
	return pc


## Đặt một dòng trong thẻ, `up` = khoảng từ đáy thẻ tới đáy dòng.
func _card_line(card: Control, c: Control, up: float, h := 20.0) -> void:
	card.add_child(c)
	c.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	c.offset_left = 8
	c.offset_right = -8
	c.offset_bottom = -up + (8.0 if h > 8.0 else 0.0)
	c.offset_top = c.offset_bottom - h
	if c is Label:
		c.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		c.clip_text = true
		var px: int = c.get_theme_font_size("font_size")
		c.resized.connect(func(): _fit_label(c, c.size.x, px))
		if c.get_theme_stylebox("normal") is StyleBoxEmpty:
			c.add_theme_constant_override("outline_size", 4)
			c.add_theme_color_override("font_outline_color", Color(Color("0c1c1b"), 0.85))


func _bar(col: Color) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.max_value = 1.0
	p.step = 0.0
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("background", box(Color("0a1817"), Color(Color("a9843f"), 0.55), 1, 1, 0))
	p.add_theme_stylebox_override("fill", box(col, Color.TRANSPARENT, 0, 1, 0))
	return p


func _grad(cols: Array, from: Vector2, to: Vector2, radial := false) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, cols[0])
	g.set_color(1, cols[1])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = from
	t.fill_to = to
	if radial:
		t.fill = GradientTexture2D.FILL_RADIAL
	return t


# ================= KHUNG YÊU VÀ NÚT VÀO TRẬN =================
## Mỗi nhóm yêu một hàng. Chuẩn bị: số lượng.
## Giao chiến: số còn / tổng, nhóm đã diệt hết thì mờ. Chỉ dựng lại khi dữ liệu đổi — dựng liên tục sẽ mất tooltip.
func _render_foes() -> void:
	if G == null:
		return
	var b = bview.battle
	var groups: Array = PlayUI.wave_groups(G.wave, b, G.surge, G.waves)
	var tight: bool = b != null or G.over_cap() > 0 # chừa chỗ cho nút tốc độ / Tự sắp xếp
	var key := "%d|%s|%s|%s|%s|%.2f" % [G.wave, tight, b != null, b.over if b != null else "", str(groups.map(func(x): return x.alive)), G.surge] + str(G.route_offer) + str(G.routes_taken)
	if key == strip_key:
		return
	strip_key = key
	clear(foe_box)
	if not G.route_offer.is_empty(): # chưa chọn đường: chưa biết yêu
		foe_title.text = Txt.t("ui.foes.title")
		TipCard.put(foe_title, {"lines": [], "bands": []})
		foe_box.visible = false
		foe_note.visible = true
		foe_note.text = Txt.t("ui.route.unknown")
		p_track.next_tip = ""
		return
	if b == null:
		foe_title.text = Txt.t("ui.foes.title")
	else:
		foe_title.text = Txt.t("ui.foes.left", {"n": groups.reduce(func(s, x): return s + x.alive, 0), "max": groups.reduce(func(s, x): return s + x.count, 0)})
	var sum := {"lines": [PlayUI.team_summary(G)] if b == null else [], "bands": []}
	if not is_equal_approx(G.surge, 1.0): # yêu triều cảm ứng: chỉ ghi khi lệch khỏi ×1
		var mult := ("%.2f" % G.surge).replace(".", Txt.t("fmt.decimal"))
		foe_title.text += "  ×" + mult
		sum.bands.append({"col": Da.DONG, "text": Txt.t("ui.wave.surge_tip", {"mult": "%.2f" % G.surge, "pct": roundi(Game.SURGE_EASY * 100), "min": "%.2f" % Game.SURGE_MIN, "max": "%.2f" % Game.SURGE_MAX})})
	TipCard.put(foe_title, sum)
	for grp in groups:
		_foe_row(grp, b != null, tight, groups.size() > 3)
	var done: bool = b != null and b.over != ""
	foe_box.visible = not done
	foe_note.visible = done
	if done:
		foe_title.text = Txt.t("ui.foes.win" if b.over != "lose" else "ui.foes.lose")
		foe_note.text = _battle_hint(b)
	# đợt sau: xem ở tooltip của lộ trình
	p_track.next_tip = ""
	if Game.ROUTES_ON and Game.Routes.leg_at(G.wave + 1) >= 0 and not G.routes_taken.has(Game.Routes.leg_at(G.wave + 1)):
		p_track.next_tip = Txt.t("ui.wave.next") + ": " + Txt.t("ui.route.next")
	elif G.wave < Game.WAVE_COUNT:
		var parts: Array = PlayUI.wave_groups(G.wave + 1, null, G.surge, G.waves).map(func(x): return Txt.t("ui.foes.item", {"n": x.count, "enemy": x.name}))
		p_track.next_tip = Txt.t("ui.wave.next") + ": " + ", ".join(parts)


## small: có hàng thứ tư (nhện con được gọi thêm) → hàng thấp lại cho vừa khung.
func _foe_row(grp: Dictionary, fight: bool, tight: bool, small := false) -> void:
	var d: Dictionary = VK.ENEMY[grp.type]
	var st: Vector2 = Battle.enemy_stats(grp.type, G.wave, G.surge)
	var h := HBoxContainer.new()
	h.custom_minimum_size.y = 18 if small else (25 if tight else 30)
	h.add_theme_constant_override("separation", 6)
	h.mouse_filter = MOUSE_FILTER_STOP
	TipCard.put(h, PlayUI.foe_card(grp, st.x, st.y))
	h.draw.connect(func():
		if h.get_index() > 0:
			h.draw_line(Vector2(0, 0), Vector2(h.size.x, 0), Color(Color("a9843f"), 0.4), 1.0))
	foe_box.add_child(h)
	var ic := texrect(VK.enemy_tex(grp.type), 30)
	ic.custom_minimum_size = Vector2(36, 17 if small else 24)
	ic.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(ic)
	var cnt: String = "%d" % grp.count if not fight or grp.get("called", false) else "%d/%d" % [grp.alive, grp.count]
	var l := _ink("%s %s" % [cnt, grp.name], 13 if small else 16, Color("ff9d8c") if grp.boss else Da.SILK, grp.boss)
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(l)
	if fight and grp.alive == 0:
		h.modulate.a = 0.4


## Chữ và trạng thái nút Vào trận (PlayUI.go_state); vượt giới hạn thì hiện thêm nút Tự sắp xếp.
func _sync_go() -> void:
	var b = bview.battle
	btn_go.visible = b == null
	speed_box.visible = b != null and b.over == ""
	_sync_speed()
	var st := PlayUI.go_state(G, rolling)
	btn_go.text = st.text
	btn_go.tooltip_text = st.tip
	btn_go.disabled = not st.enabled
	btn_go.icon = VK.tex(UI + "icon_swords.png") if st.enabled else null
	btn_go.add_theme_constant_override("icon_max_width", 30)
	btn_go.add_theme_font_size_override("font_size", 25 if st.enabled else 18)
	btn_go.custom_minimum_size.y = 32 if st.fit else 54
	roster_fit.visible = st.fit and b == null
	if st.fit:
		TipCard.put(roster_fit, {"head": Txt.t("ui.roster.fit_tip", {"n": G.over_cap()}), "lines": G.fit_cap_lines(G.fit_cap_plan()).map(func(x): return "• " + String(x))})


## Tô sáng nút tốc độ đang chọn.
func _sync_speed() -> void:
	for p in speed_btns:
		_speed_style(p[1], is_equal_approx(float(p[0]), bview.speed))


func _speed_style(b: Button, on: bool) -> void:
	var bg := Da.DONG if on else Color("28504a")
	for st in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, box(bg.lightened(0.12) if st == "hover" else bg, Color("a9843f"), 1, 3, 2))
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Color("2b1d05") if on else Color.WHITE)
	b.add_theme_font_override("font", text_bold)
	b.add_theme_font_size_override("font_size", 16)


## Dòng dưới khung yêu khi hết đợt: kết quả và linh thạch nhận được.
func _battle_hint(b) -> String:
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


## Bản ghi trong trận b của đệ tử uid; không có → null.
func _battle_unit(b, uid: int):
	var f = null
	if b != null:
		for x in b.units:
			if x.u.id == uid:
				f = x
	return f


# ================= KĨ NĂNG VÀ VIỆC LÀM ĐƯỢC =================
## Phế bỏ đệ tử đang chọn (nút ở tiêu đề panel Nhân vật; chỉ lúc chuẩn bị).
func _discard_sel() -> void:
	var u = G.get_unit(G.sel) if G != null else null
	if u == null or bview.battle != null or pick_open:
		return
	var uid: int = u.id
	bview.summon_fx.show_unit(uid)
	_act_gain(func(): G.tan_cong(uid))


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
func _quality_label(q: int, fs := 12, label := "") -> RichTextLabel:
	var r := rich(_quality_bb(q, label), fs)
	r.install_effect(QUALITY_FX.new())
	if q >= 3:
		r.clip_contents = false # đốm/sao được tràn ra ngoài khung chữ
		var sp: Control = QUALITY_SPARKLE.new()
		sp.col = VK.QUALITY[q].color
		r.add_child(sp)
	return r


func _quality_bb(q: int, label := "") -> String:
	var col: Color = VK.QUALITY[q].color
	var c := col.to_html(false)
	var nm: String = VK.quality_name(q) if label.is_empty() else label
	var length := nm.length()
	if q <= 0:
		return "[color=#%s]%s[/color]" % [c, nm]
	if q >= 3:
		nm = "[b]%s[/b]" % nm
	var txt := "[qfx %s len=%d][color=#%s]%s[/color][/qfx]" % [QUALITY_FX_ARGS[q], length, c, nm]
	if q >= 2: # viền sáng màu phẩm, độ đục do `glow` trong qfx làm thở
		txt = "[outline_size=%d][outline_color=#%s]%s[/outline_color][/outline_size]" % [4 if q >= 3 else 3, col.lightened(0.15).to_html(false), txt]
	return txt


func _stat_icon(key: String) -> String:
	var ic: Array = STAT_ICON[key]
	return "[b][color=%s]%s[/color][/b]" % [ic[1], ic[0]]


## Hành động ◇ của cây cho đệ tử đang chọn (đầu Hồ sơ): Truyền Công, Tẩy Linh Căn — chỉ hiện khi đã mở nút.
func _char_tree_actions(body: VBoxContainer, uid: int) -> void:
	var u = G.get_unit(uid)
	if G.mods.get("evolve",false) and u.realm >= 1:
		if u.get("evolved","") != "":
			body.add_child(_ink(Txt.t("ui.char.evolved", {"skill": Game.skill_name(u.evolved)}), 17, Color("8a5200"), true))
		else:
			for key in u.skills:
				var upgrade := _silk_btn(Txt.t("ui.char.evolve", {"skill": Game.skill_name(key)}),func(): act(func(): G.evolve_passive(uid,key)), false, 15)
				upgrade.tooltip_text = Txt.t("ui.char.evolve_tip." + u.sect)
				upgrade.size_flags_horizontal = SIZE_SHRINK_BEGIN
				body.add_child(upgrade)
	if G.mods.get("heir",false) and G.phase == "prep":
		var choose := _silk_btn(Txt.t("ui.char.heir_off" if G.heir_id == uid else "ui.char.heir_on"), func(): act(func(): G.choose_heir(uid)), false, 15)
		choose.tooltip_text = Txt.t("ui.char.heir_tip")
		choose.size_flags_horizontal = SIZE_SHRINK_BEGIN
		body.add_child(choose)
	if G.can_truyen_cong(uid): # ◇ Truyền Công: phế bỏ, đồng môn mạnh nhất nhận tu vi
		var tcb := _silk_btn(Txt.t("ui.char.transfer"), func():
			bview.summon_fx.show_unit(uid)
			act(func(): G.tan_cong(uid, true)), false, 15)
		tcb.size_flags_horizontal = SIZE_SHRINK_BEGIN
		tcb.tooltip_text = Txt.t("ui.char.transfer_tip", {"n": int(u.pts) / 3})
		body.add_child(tcb)
	if G.can_wash(uid) or G.can_wash_undo(uid): # ◇ Tẩy Tủy: 1 lần mỗi đợt, chỉ Luyện Khí
		var undo: bool = G.can_wash_undo(uid)
		var wb := _silk_btn(Txt.t("ui.char.wash_undo" if undo else "ui.char.wash"), func(): act(func(): G.wash_undo(uid) if undo else G.wash(uid)), false, 15)
		wb.size_flags_horizontal = SIZE_SHRINK_BEGIN
		wb.tooltip_text = Txt.t("ui.char.wash_undo_tip" if undo else "ui.char.wash_tip")
		body.add_child(wb)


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


## Các kĩ năng của u theo thứ tự hiện: tuyệt kĩ, buff thẻ, bị động.
## {id, name, cd, title (BBCode), desc, tip, icon, tag, sub, art, accent, mini}
func _skill_entries(u) -> Array:
	var out := []
	var realm: String = VK.realm_name(int(u.realm))
	var tk: String = Actives.unit_tk(u)
	var hoa := Actives.is_hoa(u)
	var now := Actives.unit_preview(u, Actives.unit_lv(u))
	var cooldown := _skill_values(now.cd)
	out.append({"id": tk, "name": Actives.unit_tk_name(u), "cd": now.cd, "title": "[color=#f0c96a]◆ %s[/color] [b]%s[/b]%s · %s" % [Txt.t("ui.skill.active_head"), Actives.unit_tk_name(u), " [color=#e3a8ff]◈[/color]" if hoa else "", Txt.t("ui.skill.cd", {"cd": cooldown})],
		"desc": now.detail, "tip": _skill_values(now.detail), "icon": _cast_image(u, tk), "tag": Txt.t("ui.skill.active_hoa" if hoa else "ui.skill.active"),
		"sub": Txt.t("ui.skill.level_cd", {"level": realm, "cd": cooldown}), "art": false, "accent": Color("d7a4ff" if hoa else "88d5ff"), "mini": tk})
	for b in Actives.unit_buffs(u): # buff thẻ đột phá
		var preview := _buff_comparison(u, b, "", false)
		out.append({"id": "buff:" + String(b), "name": preview.title, "title": "[color=#f0c96a]✦ %s[/color]" % preview.title, "desc": preview.summary, "tip": preview.detail,
			"icon": _skill_art(b), "tag": preview.badge, "sub": preview.sub, "art": true, "accent": C_GOLD, "mini": ""})
	for id in PlayUI.passive_order(u):
		var own: bool = Passives.stat_active(u, id)
		var evolved: bool = u.get("evolved", "") == id
		var summary := Passives.summary(id, Passives.eff_lv(u, id), own, evolved, u)
		var star := Txt.t("ui.skill.evolved")
		var from := String(id).get_slice(".", 0) # nguồn: công pháp chung, môn mình, hay kế thừa từ môn khác
		var src: String
		if from == "hanh":
			src = Txt.t("ui.pick.tag_shared")
		else:
			src = Txt.t("ui.pick.tag_sect" if own else "ui.skill.from", {"sect": VK.sect_short(from)})
		out.append({"id": id, "name": Game.skill_name(id), "title": "[b]%s[/b]%s" % [Game.skill_name(id), " [color=#f0c96a]%s[/color]" % star if evolved else ""], "desc": summary, "tip": _skill_values(summary),
			"icon": _skill_art(id), "tag": Txt.t("ui.skill.passive" if own else "ui.skill.passive_inherited"), "sub": realm + (" · " + star if evolved else ""), "art": true, "accent": Color("8ce0c2"), "mini": id, "src": src})
	return out


## Một kĩ năng trong Hồ sơ: tranh, tên (đậm), mô tả tự xuống dòng (không cắt chữ); rê chuột hiện thẻ lớn.
func _skill_line(parent: Control, e: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.set_meta("skill", e.id)
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = MOUSE_FILTER_PASS
	parent.add_child(row)
	if e.icon != null:
		var picture := Control.new()
		picture.custom_minimum_size = Vector2(84, 50)
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		picture.size_flags_vertical = SIZE_SHRINK_BEGIN
		picture.clip_contents = true
		picture.mouse_filter = MOUSE_FILTER_IGNORE
		row.add_child(picture)
		var mini := _mini_icon(e.mini)
		if mini != null:
			_draw_skill_art(picture, mini, e.accent, false, true)
		else:
			_draw_skill_art(picture, e.icon, e.accent, false, e.art)
		row.accessibility_description = _stat_tags.sub(e.tip, "", true)
		_preview_on_hover(row, e, true)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.size_flags_horizontal = SIZE_EXPAND_FILL
	col.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(col)
	var src: String = e.get("src", "")
	var t := rich(silk_bb(e.title) + ("  [color=#3f5a54]%s[/color]" % src if src != "" else ""), 15)
	t.add_theme_color_override("default_color", Da.INK)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(t)
	if e.desc != "":
		var d := rich(silk_bb(_skill_values(e.desc)), 13)
		d.add_theme_color_override("default_color", MUC)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(d)


## Thẻ kĩ năng lớn khi rê chuột: beside = bên trái khung phải (Hồ sơ), không thì ngay trên dock.
func _preview_on_hover(c: Control, e: Dictionary, beside: bool) -> void:
	c.mouse_entered.connect(func():
		if c.has_node("SkillPreview"):
			return
		var layer := CanvasLayer.new()
		layer.name = "SkillPreview"
		layer.layer = 10
		c.add_child(layer)
		var bounds := MarginContainer.new()
		bounds.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
		layer.add_child(full(bounds))
		var card := _preview_card(e.name, e.tag, e.accent, e.icon, e.sub, e.tip, e.art)
		card.add_theme_stylebox_override("panel", Da.khung(Color(Da.INK, 0.97), 16.0, 10.0)) # cùng khung với tooltip
		card.theme = theme # CanvasLayer không kế thừa theme
		card.custom_minimum_size.x += 12.0 # lề khung 10 thay vì 4: giữ bề ngang tranh
		card.size_flags_vertical = SIZE_SHRINK_END
		if beside:
			bounds.offset_right = stage.position.x - play.size.x - 40.0
			bounds.offset_bottom = -18
			card.size_flags_horizontal = SIZE_SHRINK_END
		else:
			bounds.offset_left = 24
			bounds.offset_bottom = -DOCK_H - 6.0
			card.size_flags_horizontal = SIZE_SHRINK_BEGIN
		bounds.add_child(card))
	c.mouse_exited.connect(func():
		var layer := c.get_node_or_null("SkillPreview")
		if layer:
			c.remove_child(layer)
			layer.queue_free())


# ================= THỐNG KÊ =================
## Sát thương mỗi đệ tử (thanh màu môn, dài theo người cao nhất), Đợt này / Cả ván.
## Trong trận: Đợt này = trận đang đánh; Cả ván = dmg_run + trận đang đánh (chưa finish_wave).
## Chú thích thế trận: [ô hình (cột, hàng; yêu ở bên phải), môn của từng ô ("" = môn nào cũng được)].
const FORM_SHAPE := {
	"line": [[Vector2(0, 1), Vector2(1, 1), Vector2(2, 1)], ["", "", ""]],
	"triangle": [[Vector2(0.3, 2), Vector2(1, 0.2), Vector2(1.7, 2)], ["", "", ""]],
	"square": [[Vector2(0.3, 0.2), Vector2(1.7, 0.2), Vector2(1.7, 1.8), Vector2(0.3, 1.8)], ["", "", "", ""]],
	"four_sects": [[Vector2(0, 0.4), Vector2(0.8, 1.7), Vector2(1.3, 0.2), Vector2(2, 1.5)], ["kiem", "the", "loi", "dan"]],
	"heart": [[Vector2(1, 1), Vector2(0, 1), Vector2(1, 0), Vector2(2, 1), Vector2(1, 2)], ["", "", "", "", ""]],
	"wind": [[Vector2(0.4, 1), Vector2(1.6, 1)], ["loi", "the"]],
	"swords": [[Vector2(0.4, 0.4), Vector2(1.4, 1), Vector2(0.4, 1.7)], ["kiem", "kiem", "kiem"]]}


func _render_forms() -> void:
	if forms_list == null or G == null:
		return
	clear(forms_list)
	var F := preload("res://scripts/formations.gd")
	var on := F.effects(G.on_field(), G.mods, G.heir_id, G.formation_focus)
	for key in FORM_SHAPE:
		var open: bool = G.mods.get("line", false) and G.mods.get(key, false)
		var node: Dictionary = meta.tree.nodes.filter(func(n): return n.get("effects", []).any(func(e): return e.get("key", "") == key))[0]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		row.set_meta("form", key)
		forms_list.add_child(row)
		var pic := Control.new()
		pic.custom_minimum_size = Vector2(104, 78)
		pic.size_flags_vertical = SIZE_SHRINK_BEGIN
		pic.draw.connect(_draw_form.bind(pic, key))
		row.add_child(pic)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 1)
		v.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(v)
		var h := HBoxContainer.new()
		v.add_child(h)
		var nm := _ink(F.title(key), 19, Da.INK, true, true)
		nm.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(nm)
		h.add_child(_ink(Txt.t("ui.forms.on" if on.has(key) else ("ui.forms.off" if open else "ui.forms.locked")), 15, Color("1f7a52") if on.has(key) else MUC2, on.has(key)))
		var how := rich(silk_bb(Meta.node_desc(node)), 15)
		how.add_theme_color_override("default_color", MUC)
		v.add_child(how)
		if on.has(key): # số thật, đã gồm Bát Quái / Chân Truyền / Đại Đạo
			v.add_child(_ink(on[key], 16, Color("1f7a52"), true))
		if not open:
			row.modulate.a = 0.72


## Hình cách đứng: chấm = đệ tử (tô màu môn nếu trận đòi môn), mũi tên = phía yêu tới.
func _draw_form(c: Control, key: String) -> void:
	c.draw_style_box(box(Color(Da.INK, 0.08), Color(Da.INK, 0.25), 1, 6, 0), Rect2(Vector2.ZERO, c.size))
	var spec: Array = FORM_SHAPE[key]
	for i in spec[0].size():
		var p := Vector2(16, 15) + Vector2(spec[0][i].x * 29.0, spec[0][i].y * 24.0)
		var sect: String = spec[1][i]
		var core: bool = key == "heart" and i == 0 # người được hưởng
		c.draw_circle(p, 8.0, Da.INK, true, -1.0, true)
		c.draw_circle(p, 6.0, VK.TONE[VK.sect_tone(sect)] if sect != "" else (Da.DONG if core else Da.SILK), true, -1.0, true)
	c.draw_colored_polygon(PackedVector2Array([Vector2(97, 34), Vector2(97, 44), Vector2(90, 39)]), Color(Da.SON, 0.85))


func _render_stats() -> void:
	if stats_list == null or G == null:
		return
	clear(stats_chips)
	for k in ["wave", "run"]:
		stats_chips.add_child(_chip(Txt.t("ui.stats." + k), k == stats_scope, func():
			stats_scope = k
			_render_stats()))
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
		stats_list.add_child(_ink(Txt.t("ui.stats.empty"), 18, MUC2))
		return
	var top: float = rows[0].dmg
	for r in rows:
		var u = G.get_unit(r.id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		stats_list.add_child(row)
		row.add_child(portrait(u, 34))
		var nm := _ink(("✦ " if u.get("shiny", false) else "") + VK.sect_name(u.sect), 17, Da.INK, true)
		nm.custom_minimum_size.x = 84
		row.add_child(nm)
		_fit_label(nm, 84.0, 17)
		var bar := _bar(VK.TONE[VK.sect_tone(u.sect)])
		bar.add_theme_stylebox_override("background", box(Color(Da.INK, 0.14), Color.TRANSPARENT, 0, 2, 0))
		bar.custom_minimum_size.y = 12
		bar.value = float(r.dmg) / top if top > 0.0 else 0.0
		bar.size_flags_horizontal = SIZE_EXPAND_FILL
		bar.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(bar)
		var num := _ink("%s (%d%%)" % [Battle.dmg_text(float(r.dmg)), roundi(float(r.pct) * 100.0)], 17, Da.INK, true)
		num.custom_minimum_size.x = 104
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(num)
