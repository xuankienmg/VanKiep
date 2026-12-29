extends "res://scripts/ui/ui_board.gd"
## Khung phải của màn chơi: ba phướn (Chiêu mộ, Phường Thị, Túi trữ vật) và nội dung từng mục; thanh cổ vật.
## Một tầng của giao diện main.gd (ui_board → ui_stage → ui_pick → ui_dock → ui_play). Đặt chỗ trong ui_play._fit_field; giao chiến thì trượt ra ngoài.

const STAGE_SIZE := Vector2(684, 524) # mục 596 bên trái, phướn 80 bên phải
const PANE_W := 596.0
const SHEET := Rect2(0, 8, 584, 500) # cuộn lụa trong một mục (trục cuộn nhô ra ngoài)
const DIAL_K := 1.5 # phóng vòng Bát Quái (vòng gốc 300)
const MUC := Color("2d4841") # chữ thường trên lụa
const MUC2 := Color("48635a") # chữ phụ trên lụa
const SON_CHU := Color("a12c1f") # lý do bị khoá trên lụa
const STAGE_TABS := {"recruit": "tab_roster", "shop": "tab_shop", "bag": "tab_bag"}

var stage: Control
var stage_btns := {} # "recruit" | "shop" | "bag" → Button phướn
var stage_panes := {} # cùng khoá → Control
var stage_home := Vector2.ZERO # chỗ của khung khi mở hẳn (_fit_field đặt)
var stage_k := 1.0 # 1 = mở hẳn, 0 = đã trượt ra ngoài
var stage_shown := true
var stage_tween: Tween
var stage_folded := false # người chơi ẩn khung để xem trọn sân (nút fold_btn / phím H); vào trận hoặc mở một mục thì hiện lại
var fold_btn: Button


# ================= KHUNG VÀ PHƯỚN =================
func _build_stage() -> void:
	stage = Control.new()
	stage.size = STAGE_SIZE
	stage.mouse_filter = MOUSE_FILTER_IGNORE
	play.add_child(stage)
	for k in STAGE_TABS:
		var pane := Control.new()
		pane.size = Vector2(PANE_W, STAGE_SIZE.y)
		pane.mouse_filter = MOUSE_FILTER_IGNORE
		stage.add_child(pane)
		stage_panes[k] = pane
	_build_recruit(stage_panes.recruit)
	_build_shop(stage_panes.shop)
	_build_bag(stage_panes.bag)
	_build_picks()
	var y := 22.0
	for k in STAGE_TABS:
		stage_btns[k] = _phuon(k, y)
		y += 134.0


## Một lá phướn: tua treo dưới, thanh gỗ trên đầu, biểu tượng, tên mục, chấm đỏ báo việc.
func _phuon(k: String, y: float) -> Button:
	var b := Button.new()
	b.position = Vector2(STAGE_SIZE.x - 80.0, y)
	b.size = Vector2(80, 104)
	b.focus_mode = FOCUS_NONE
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.pressed.connect(func():
		sfx.play("click")
		_set_dock_tab(k))
	b.draw.connect(func():
		var tua := Da.tex("tua")
		if tua != null:
			b.draw_texture_rect(tua, Rect2(32, 99, 16, 32), false)
		b.draw_rect(Rect2(-5, -5, 90, 7), Color("8a6428"))
		b.draw_rect(Rect2(-5, -5, 90, 3), Color("e6c077")))
	var ic := texrect(UI + STAGE_TABS[k] + ".png", 36)
	ic.name = "icon"
	ic.position = Vector2(22, 14)
	ic.size = Vector2(36, 36)
	b.add_child(ic)
	var l := _ink("", 14, Da.SILK, true)
	l.name = "ten"
	l.position = Vector2(4, 50)
	l.size = Vector2(72, 38)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", -4)
	b.add_child(l)
	var dot := _dot()
	dot.position = Vector2(62, 4)
	b.add_child(dot)
	stage.add_child(b)
	return b


func _dot() -> Panel:
	var p := Panel.new()
	p.name = "cham"
	p.size = Vector2(15, 15)
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", box(Da.SON, Color.WHITE, 2, 8, 0))
	return p


## Mở một mục của khung phải: recruit | shop | bag.
func _set_dock_tab(k: String) -> void:
	stage_tab = k
	stage_folded = false
	side = ""
	if aim_pill != "": # đổi mục = hủy bước chọn người, giữ đan
		aim_pill = ""
		render_play()
		return
	_sync_stage()


func _sync_stage() -> void:
	if stage == null or G == null:
		return
	if pick_open and G.phase == "route_pick": # thẻ đường giữa màn: thu bảng hoặc xem Hồ sơ / Thống kê thì ẩn
		mid.visible = not stage_folded and side == ""
		overlay.visible = mid.visible
	_slide_stage(_stage_open())
	var hints := _breakthrough_hints()
	var fight: bool = bview.battle != null
	var busy: bool = rolling or fight
	var open := stage_tab
	if side != "":
		open = side
	elif fight and side_last != "":
		open = side_last
	elif pick_open:
		open = "pick"
	elif _aiming():
		open = "aim"
	for k in stage_panes:
		stage_panes[k].visible = k == open
	for k in stage_btns:
		var on: bool = k == open or (k == "bag" and open == "aim")
		var b: Button = stage_btns[k]
		var title := Txt.t("ui.stage." + k)
		if k == "bag" and not G.shop.bag.is_empty():
			title += " (%d)" % G.shop.bag.size()
		var tip := title
		var needed: Dictionary = hints.get(k, {})
		for pid in needed:
			tip += "\n" + Txt.t("ui.dock.use_pill" if k == "bag" else "ui.dock.buy_pill", {"pill": Shop.item_name(pid), "unit": needed[pid]})
		b.tooltip_text = tip
		b.visible = not pick_open and (not fight or side_last == "") # có bảng bắt buộc, hoặc trong trận mở Hồ sơ / Thống kê: ẩn phướn
		b.disabled = busy
		b.modulate = Color(0.72, 0.72, 0.72) if busy and not on else Color.WHITE
		b.get_node("ten").text = title
		b.get_node("ten").add_theme_color_override("font_color", Da.INK if on else Da.SILK)
		b.get_node("icon").modulate = Da.INK if on else Color(1, 1, 1, 0.85)
		b.get_node("cham").visible = not needed.is_empty() or (k == "shop" and _merchant_unseen())
		for st in ["normal", "hover", "pressed", "disabled"]:
			var sb := StyleBoxTexture.new()
			sb.texture = Da.tex("phuon_sang" if on else "phuon")
			if st == "hover" and not on:
				sb.modulate_color = Color(1.25, 1.25, 1.25)
			b.add_theme_stylebox_override(st, sb)
	fold_btn.visible = not fight
	fold_btn.disabled = not _can_fold()
	fold_btn.modulate.a = 0.45 if fold_btn.disabled else 1.0
	fold_btn.tooltip_text = Txt.t("ui.stage.unfold" if stage_folded else "ui.stage.fold")
	fold_btn.get_node("cham").visible = stage_folded and stage_btns.values().any(func(b): return b.get_node("cham").visible)
	fold_btn.queue_redraw()


## Có bảng bắt buộc không được thu lại (mọi bảng chọn trừ ngã rẽ).
func _pick_locked() -> bool:
	return pick_open and G.phase != "route_pick"


## Khung phải có đang cần hiện không: trong trận chỉ khi xem Hồ sơ / Thống kê; lúc chuẩn bị thì trừ khi người chơi đã ẩn.
## Việc bắt buộc hoặc đang làm dở (thẻ phải chọn, chọn người dùng đan, đang quay) thì luôn hiện.
func _stage_open() -> bool:
	if side != "":
		return true
	if G.phase == "route_pick": # thẻ đường nằm giữa màn, khung phải không có gì để hiện
		return false
	return bview.battle == null and (not stage_folded or _pick_locked() or _aiming() or rolling)


func _can_fold() -> bool:
	return G != null and bview.battle == null and side == "" and not (_pick_locked() or _aiming() or rolling)


func _toggle_fold() -> void:
	if not _can_fold():
		return
	sfx.play("click")
	stage_folded = not stage_folded
	_sync_stage()


## Biểu tượng nút ẩn / hiện: khung màn có cột phải (đặc = đang hiện) và mũi tên chỉ hướng khung sẽ trượt.
func _draw_fold() -> void:
	var o := fold_btn.size / 2.0
	var col := Da.SILK
	fold_btn.draw_rect(Rect2(o + Vector2(-11, -8), Vector2(22, 16)), col, false, 2.0)
	if stage_folded:
		fold_btn.draw_line(o + Vector2(4, -8), o + Vector2(4, 8), col, 2.0)
	else:
		fold_btn.draw_rect(Rect2(o + Vector2(3, -8), Vector2(8, 16)), col)
	var d := -1.0 if stage_folded else 1.0
	fold_btn.draw_polyline([o + Vector2(-3.5 - 2.0 * d, -4), o + Vector2(-3.5 + 2.0 * d, 0), o + Vector2(-3.5 - 2.0 * d, 4)], col, 2.0, true)


## Trượt khung ra ngoài mép phải lúc giao chiến và trở vào lúc chuẩn bị.
func _slide_stage(shown: bool, instant := false) -> void:
	if shown == stage_shown and not instant:
		return
	stage_shown = shown
	if stage_tween != null:
		stage_tween.kill()
	var to := 1.0 if shown else 0.0
	if instant:
		_place_stage(to)
		return
	stage_tween = create_tween()
	stage_tween.tween_method(_place_stage, stage_k, to, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _place_stage(k := stage_k) -> void:
	stage_k = k
	stage.position = stage_home + Vector2((1.0 - k) * 720.0, 0)
	stage.modulate.a = 0.0 if mid != null and mid.visible else k # bảng nâng cấp giữa màn: cuộn lụa sáng nằm ngay sau tiêu đề, để lại thì khó đọc
	stage.visible = k > 0.01
	bview.tip_right = stage.position.x if stage.visible else INF
	bview.prep_right = minf(bview.W, (stage.position.x - bview.position.x) / bview.scale.x) # khung ẩn thì nhãn trên sân được dùng hết bề ngang


# ================= MẢNH DÙNG CHUNG =================
## Chữ đúng px. serif = chữ tiêu đề (Alegreya).
func _ink(s: String, px: int, col := MUC, bold := false, serif := false) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	if serif:
		l.add_theme_font_override("font", serif_font)
	elif bold:
		l.add_theme_font_override("font", text_bold)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	return l


## Thu cỡ chữ một dòng tới khi vừa bề ngang `w` (tên ở ngôn ngữ khác có thể dài hơn tiếng Việt). Cỡ gốc `px` là trần.
func _fit_label(l: Label, w: float, px: int, min_px := 10) -> void:
	var font := l.get_theme_font("font")
	var room := w - l.get_theme_stylebox("normal").get_minimum_size().x
	while px > min_px and font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px -= 1
	if l.get_theme_font_size("font_size") != px:
		l.add_theme_font_size_override("font_size", px)


## Như _fit_label, bề ngang là phần còn lại của hàng `row` rộng `w` sau khi trừ các ô khác.
func _fit_in_row(l: Label, row: Container, w: float) -> void:
	var rest := row.get_combined_minimum_size().x - l.get_combined_minimum_size().x
	_fit_label(l, w - rest, l.get_theme_font_size("font_size"), 12)


## Chữ nhiều dòng, cắt bằng dấu ba chấm khi quá `lines` dòng (-1 = không giới hạn).
func _para(s: String, px: int, lines: int, col := MUC) -> Label:
	var l := _ink(s, px, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if lines > 0:
		l.max_lines_visible = lines
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.add_theme_constant_override("line_spacing", -1)
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	return l


## Cuộn lụa: nền lụa có núi và trúc in chìm, viền gấm, hai trục cuốn. Trả về cột nội dung rộng 536.
func _sheet(parent: Control, title := "") -> VBoxContainer:
	var root := Control.new()
	root.position = SHEET.position
	root.size = SHEET.size
	root.mouse_filter = MOUSE_FILTER_STOP # chỉ phần lụa nhận chuột; trục nhô ra thì không, để còn bấm được người đứng sát mép
	parent.add_child(root)
	var silk := box(Color("dfe5cf"), Da.NET, 0, 0, 0)
	silk.shadow_color = Color(0.04, 0.1, 0.09, 0.4)
	silk.shadow_size = 14
	silk.shadow_offset = Vector2(0, 8)
	var rim := Da.Khung9.new()
	rim.tex = Da.tex("vien_gam")
	rim.cut = 48.0
	rim.edge = 12.0
	rim.tile = true
	root.draw.connect(func():
		var r := Rect2(Vector2.ZERO, root.size)
		root.draw_style_box(silk, r)
		var tre: Texture2D = VK.tex(UI + "deco_bamboo.png")
		if tre != null:
			root.draw_texture_rect_region(tre, Rect2(r.size.x - 188, 12, 176, 176), Rect2(0, 80, 432, 432), Color(1, 1, 1, 0.16))
		var nui: Texture2D = VK.tex(UI + "deco_mountains.png")
		if nui != null:
			root.draw_texture_rect(nui, Rect2(12, r.size.y - 82, r.size.x - 24, 70), false, Color(1, 1, 1, 0.3))
		root.draw_style_box(rim, r)
		var truc := Da.tex("truc_cuon")
		if truc != null:
			var w := r.size.x + 52.0
			for y in [-15.0, r.size.y - 3.0]:
				root.draw_texture_rect_region(truc, Rect2(-26, y, 26, 18), Rect2(0, 0, 52, 36))
				root.draw_texture_rect_region(truc, Rect2(0, y, w - 52, 18), Rect2(52, 0, 88, 36))
				root.draw_texture_rect_region(truc, Rect2(w - 52, y, 26, 18), Rect2(140, 0, 52, 36)))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.position = Vector2(24, 22)
	v.size = SHEET.size - Vector2(48, 38)
	root.add_child(v)
	if title != "":
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		h.add_child(_ink(title, 28, Da.INK, true, true))
		var may := texrect(UI + "cloud_l.png", 0)
		may.custom_minimum_size = Vector2(90, 27)
		may.size_flags_vertical = SIZE_SHRINK_CENTER
		h.add_child(may)
		v.add_child(h)
	return v


## Nút trên lụa: đặc (ngọc sẫm, viền đồng) hoặc viền mảnh.
func _silk_btn(text: String, cb: Callable, solid := true, px := 18) -> Button:
	var b := btn(text, cb)
	_silk_style(b, solid, px)
	return b


func _silk_style(b: Button, solid: bool, px: int) -> void:
	b.focus_mode = FOCUS_NONE
	b.add_theme_font_override("font", text_bold)
	b.add_theme_font_size_override("font_size", px)
	var bg := Color("1f4a43") if solid else Color("e3e8d5")
	var fg := Color.WHITE if solid else Da.INK
	for st in ["normal", "hover", "pressed", "disabled"]:
		var s := box(bg, Color("c79d50"), 2, 20, 4)
		s.content_margin_left = 14
		s.content_margin_right = 14
		if st == "hover":
			s.bg_color = bg.lightened(0.15) if solid else Color.WHITE
		elif st == "disabled":
			s.bg_color = Color("b4c2af")
			s.border_color = Color("9fb09b")
		b.add_theme_stylebox_override(st, s)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, fg)
	b.add_theme_color_override("font_disabled_color", Color("4d6158"))


## Nút đang chọn trong một nhóm trên lụa (mục Quầy Đan / Thương Nhân, bộ lọc túi).
func _chip(text: String, on: bool, cb: Callable, px := 17) -> Button:
	var b := _silk_btn(text, cb, on, px)
	b.custom_minimum_size.y = 34
	return b


## Tranh món (không khung), dấu ✦ khi cộng hưởng với món đang có.
func _dia(id: String, px: float) -> Control:
	var it: Dictionary = Shop.item(id)
	var relic: bool = it.kind == "co_vat"
	var p := Panel.new()
	p.custom_minimum_size = Vector2(px, px)
	p.size_flags_vertical = SIZE_SHRINK_CENTER
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	if it.kind == "dan":
		_put_art(p, id, px * 0.84)
		return p
	_put_art(p, id, px * 0.92)
	if relic and G.shop.relics.matches_owned(id):
		var star := _ink("✦", 20, Color("ffdc64"))
		star.add_theme_color_override("font_outline_color", Color("382007"))
		star.add_theme_constant_override("outline_size", 5)
		star.position = Vector2(px - 18, -6)
		p.add_child(star)
	return p


## Tranh món canh giữa ô cha (thiếu tranh thì chữ glyph).
func _put_art(parent: Control, id: String, px: float) -> void:
	var tex := _shop_item_icon(id)
	var c: Control
	if tex != null:
		var t := texrect("", px)
		t.texture = tex
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS # tranh 256 px thu nhỏ: không lọc thì răng cưa
		c = t
	else:
		var l := _ink(String(Shop.item(id).get("glyph", "◆")), int(px * 0.8), Da.INK)
		l.custom_minimum_size = Vector2(px, px)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		c = l
	parent.add_child(c)
	c.set_anchors_and_offsets_preset(PRESET_CENTER)
	c.offset_left = -px / 2.0
	c.offset_right = px / 2.0
	c.offset_top = -px / 2.0
	c.offset_bottom = px / 2.0


func _pill_badge(id: String) -> String:
	var item := Shop.item(id)
	if item.kind != "dan":
		return ""
	if item.effects.any(func(e): return e.stat == "breakthrough"):
		return "breakthrough"
	return "wave_buff" if item.get("use_waves", 0) > 0 else ""


## Vạch ngăn vẽ ở mép trên một hàng trên lụa.
func _rule(c: Control) -> void:
	c.draw.connect(func():
		var t := Da.tex("vach_ngan")
		if t != null:
			c.draw_texture_rect(t, Rect2(0, 0, c.size.x, 11), false))


# ================= CHIÊU MỘ =================
func _build_recruit(pane: Control) -> void:
	var c := Vector2(PANE_W / 2.0, 235.0) # tâm vòng
	var ring := Control.new() # vành đồng chia vạch và mây quanh vòng Bát Quái
	ring.mouse_filter = MOUSE_FILTER_IGNORE
	pane.add_child(ring)
	ring.draw.connect(func():
		var v := Da.tex("vong_khac")
		if v != null:
			ring.draw_texture_rect(v, Rect2(c - Vector2.ONE * 246.0, Vector2.ONE * 492.0), false))
	# vòng Bát Quái: 9 cung (bàn 3×3 xếp theo Lạc Thư), phóng DIAL_K; dial tự nhún (scale) nên phóng ở nút bọc
	var zoom := Control.new()
	zoom.scale = Vector2.ONE * DIAL_K
	zoom.mouse_filter = MOUSE_FILTER_IGNORE
	pane.add_child(zoom)
	dial = preload("res://scripts/ui/bat_quai_dial.gd").new()
	board_grid = dial
	zoom.add_child(dial)
	zoom.position = c - dial.center() * DIAL_K
	for i in 9:
		_build_cell(i)
	var may := Control.new()
	may.mouse_filter = MOUSE_FILTER_IGNORE
	pane.add_child(may)
	may.draw.connect(func():
		for m in [["cloud_l", 6.0], ["cloud_r", PANE_W - 146.0]]:
			var t: Texture2D = VK.tex(UI + m[0] + ".png")
			if t != null:
				may.draw_texture_rect(t, Rect2(m[1], 356, 140, 42), false))

	# bốn góc ngoài vòng: "!" + Tiên Tri | tốc độ quay | Hoán Cung | Chủ Môn (chỉ hiện khi đã mở nút cây)
	odds_lbl = _corner_label("!")
	odds_lbl.custom_minimum_size = Vector2(34, 34)
	preview_lbl = _corner_label("")
	preview_lbl.tooltip_text = Txt.t("ui.board.preview_tip")
	var tl := HBoxContainer.new()
	tl.add_theme_constant_override("separation", 6)
	tl.mouse_filter = MOUSE_FILTER_IGNORE
	tl.position = Vector2(0, 8)
	tl.add_child(odds_lbl)
	tl.add_child(preview_lbl)
	pane.add_child(tl)
	speed_btn = _corner_btn("×3" if sfx.quick_spin else "×1", _toggle_spin_speed)
	speed_btn.tooltip_text = Txt.t("ui.board.speed_tip")
	speed_btn.custom_minimum_size = Vector2(46, 34)
	speed_btn.position = Vector2(PANE_W - 50, 8)
	pane.add_child(speed_btn)
	swap_btn = _corner_btn("", _toggle_swap) # ◇ Hoán Cung
	swap_btn.position = Vector2(0, 420)
	pane.add_child(swap_btn)
	favored_box = VBoxContainer.new() # ◇ Chủ Môn
	favored_box.add_theme_constant_override("separation", 2)
	favored_box.position = Vector2(PANE_W - 124, 398)
	favored_box.size = Vector2(120, 56)
	pane.add_child(favored_box)
	favored_lbl = _ink(Txt.t("ui.board.favored"), 14, Da.SILK, true)
	favored_lbl.add_theme_color_override("font_outline_color", Da.INK)
	favored_lbl.add_theme_constant_override("outline_size", 6)
	favored_lbl.mouse_filter = MOUSE_FILTER_STOP
	favored_box.add_child(favored_lbl)
	favored_pick = OptionButton.new()
	favored_pick.fit_to_longest_item = false
	favored_pick.focus_mode = FOCUS_NONE
	favored_pick.add_theme_font_size_override("font_size", 15)
	for st in ["normal", "hover", "pressed", "disabled"]:
		favored_pick.add_theme_stylebox_override(st, Da.nang(16, 10.0))
	favored_pick.item_selected.connect(func(i: int):
		if i > 0:
			var key: String = G.sects[i - 1]
			act(func(): G.set_favored(key)))
	favored_box.add_child(favored_pick)

	# hàng dưới: Chiêu mộ | Cải vận | Cải Mệnh (khi có Thiên Cơ)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.position = Vector2(0, 464)
	row.size = Vector2(PANE_W, 56)
	pane.add_child(row)
	spin_btn = primary(btn("", do_spin), Color(0.6, 0.19, 0.14), Color(0.98, 0.93, 0.85))
	skin_button(spin_btn, "btn_red", Color(0.99, 0.93, 0.8))
	spin_btn.custom_minimum_size = Vector2(270, 56)
	spin_btn.focus_mode = FOCUS_NONE
	row.add_child(spin_btn)
	_build_spin_label()
	reroll_btn = _corner_btn("", do_reroll)
	if VK.tex(UI + "icon_taiji.png") != null:
		reroll_btn.icon = VK.tex(UI + "icon_taiji.png")
		reroll_btn.add_theme_constant_override("icon_max_width", 20)
	reroll_btn.custom_minimum_size = Vector2(150, 56)
	row.add_child(reroll_btn)
	fate_btn = _corner_btn(Txt.t("ui.board.fate"), do_reroll.bind(true))
	fate_btn.add_theme_color_override("font_color", Color("64ffde"))
	fate_btn.add_theme_color_override("font_disabled_color", Color("70cbbf"))
	fate_btn.custom_minimum_size = Vector2(120, 56)
	fate_btn.hide()
	row.add_child(fate_btn)
	for b in [reroll_btn, fate_btn]:
		for st in ["normal", "hover", "pressed", "disabled"]:
			var s: StyleBoxFlat = b.get_theme_stylebox(st).duplicate()
			s.set_corner_radius_all(26)
			b.add_theme_stylebox_override(st, s)


## Nút nhỏ nổi trên cảnh quanh vòng.
func _corner_btn(text: String, cb: Callable) -> Button:
	var b := btn(text, cb)
	b.focus_mode = FOCUS_NONE
	b.custom_minimum_size.y = 34
	b.add_theme_font_override("font", text_bold)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", Da.SILK)
	b.add_theme_color_override("font_disabled_color", Color("9fb8ab"))
	for st in ["normal", "hover", "pressed", "disabled"]:
		var s := Da.nang(17, 12.0)
		if st == "hover":
			s.bg_color = Color("275a54")
		elif st == "disabled":
			s.border_color = Color("6e6a4a")
		b.add_theme_stylebox_override(st, s)
	return b


func _corner_label(text: String) -> Label:
	var l := _ink(text, 17, Da.DONG, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_stylebox_override("normal", Da.nang(17, 11.0))
	l.mouse_filter = MOUSE_FILTER_STOP # chỉ hiện tooltip khi rê chuột
	return l


## Một cung của vòng: quầng trúng, biểu tượng môn / Tạp khí, "?" khi trống, tên môn.
func _build_cell(i: int) -> void:
	var sz: float = dial.cell_size(i)
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(sz, sz)
	pc.size = Vector2(sz, sz)
	pc.position = dial.cell_center(i) - Vector2(sz, sz) / 2.0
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
	tr.offset_top = (sz - ssz) / 2.0 # biểu tượng giữa cung
	tr.offset_bottom = (sz + ssz) / 2.0
	tr.pivot_offset = Vector2(ssz / 2.0, ssz / 2.0)
	holder.add_child(tr)
	# "?" khi bàn còn trống
	var tapl := label("?", int(sz * 0.4), Color(0.78, 0.8, 0.86))
	tapl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tapl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	holder.add_child(tapl)
	tapl.size = Vector2(sz, sz) # khít cung, không dùng neo: lúc dựng khung cha còn rộng 0, neo làm nhãn thừa cỡ chữ và lệch xuống phải
	# tên môn dưới cung (3 cung trên: đặt phía trên); viết ở cỡ thật rồi thu lại để nét không mờ theo độ phóng của vòng
	var l := _ink("", 15, Color(0.95, 0.92, 0.84), true)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.09, 0.08, 0.95))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.scale = Vector2.ONE / DIAL_K
	l.size = Vector2(120, 20)
	l.position = Vector2(sz / 2.0 - 60.0 / DIAL_K, -21.0 / DIAL_K if i <= 2 else sz)
	holder.add_child(l)
	dial.add_child(pc)
	clickable(pc, _select_cell.bind(i)) # chọn cung để rút lại
	cells.append({"pc": pc, "tr": tr, "lbl": l, "glow": glow, "tapl": tapl, "sz": sz, "holder": holder})


## Chữ "Chiêu mộ · 10" + biểu tượng linh thạch giữa nút, thanh Tụ Linh ở mép dưới nút.
func _build_spin_label() -> void:
	var sh := HBoxContainer.new()
	spin_btn.add_child(sh)
	sh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sh.alignment = BoxContainer.ALIGNMENT_CENTER
	sh.add_theme_constant_override("separation", 6)
	sh.mouse_filter = MOUSE_FILTER_IGNORE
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
	spin_lbl.add_theme_font_size_override("font_size", 24)
	spin_lbl.add_theme_color_override("font_color", spin_btn.get_theme_color("font_color"))
	spin_lbl.size_flags_vertical = SIZE_SHRINK_CENTER
	sh.add_child(spin_lbl)
	spin_ico = texrect("res://assets/icons/resources/linh_thach.png", 28)
	spin_ico.size_flags_vertical = SIZE_SHRINK_CENTER
	sh.add_child(spin_ico)


func _toggle_spin_speed() -> void:
	if rolling:
		return
	sfx.quick_spin = not sfx.quick_spin
	sfx.save_options()
	speed_btn.text = "×3" if sfx.quick_spin else "×1"


# ================= PHƯỜNG THỊ =================
var shop_view := "counter" # kệ đang mở: counter | merch
var shop_head: HBoxContainer
var shop_note: Label
const WARE_H := 97.0


func _build_shop(pane: Control) -> void:
	var v := _sheet(pane)
	shop_head = HBoxContainer.new()
	shop_head.add_theme_constant_override("separation", 8)
	shop_head.custom_minimum_size.y = 38
	v.add_child(shop_head)
	shop_note = _ink("", 16, MUC2)
	shop_note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	shop_note.mouse_filter = MOUSE_FILTER_STOP
	v.add_child(shop_note)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(sc)
	shop_list = VBoxContainer.new()
	shop_list.add_theme_constant_override("separation", 0)
	shop_list.size_flags_horizontal = SIZE_EXPAND_FILL
	sc.add_child(shop_list)


func _merchant_key() -> String:
	return "%d:%d" % [G.get_instance_id(), G.wave]


func _merchant_unseen() -> bool:
	return G.phase == "prep" and not G.shop.merch.is_empty() and merch_seen != _merchant_key()


## Thương Nhân Thần Bí ghé: lần đầu vẽ màn chuẩn bị của đợt đó thì hiện băng chữ trên sân và tự mở kệ, một lần.
func _greet_merchant() -> void:
	if G.shop.merch.is_empty():
		shop_view = "counter"
	elif _merchant_unseen() and not rolling and bview.battle == null:
		merch_seen = _merchant_key()
		stage_tab = "shop"
		stage_folded = false
		shop_view = "merch"
		sfx.play("merchant")
		bview.show_banner(Txt.t("ui.shop.merchant_here"), Color(0.94, 0.79, 0.42), 2.6)


func _render_shop() -> void:
	if shop_list == null:
		return
	var sh = G.shop
	var has_merch: bool = not sh.merch.is_empty()
	var at_merch: bool = has_merch and shop_view == "merch"
	clear(shop_head)
	if has_merch:
		for k in ["counter", "merch"]:
			var kk: String = k
			var tab := _chip(Txt.t("ui.shop.counter" if k == "counter" else "ui.shop.merchant"), (k == "merch") == at_merch, func():
				shop_view = kk
				_render_shop(), 20)
			tab.size_flags_vertical = SIZE_SHRINK_CENTER
			shop_head.add_child(tab)
	else:
		shop_head.add_child(_ink(Txt.t("ui.shop.counter"), 28, Da.INK, true, true))
	var gap := Control.new()
	gap.size_flags_horizontal = SIZE_EXPAND_FILL
	shop_head.add_child(gap)
	var needed: Dictionary = _breakthrough_hints().shop
	shop_note.tooltip_text = ""
	shop_note.add_theme_color_override("font_color", MUC2)
	if at_merch:
		var bought: bool = sh.merch.any(func(slot): return slot.sold)
		var skip := _silk_btn(Txt.t("ui.shop.done" if bought else "ui.shop.skip"), func(): _set_dock_tab("recruit"), false, 17)
		skip.size_flags_vertical = SIZE_SHRINK_CENTER
		shop_head.add_child(skip)
		var nw: int = G.wave + Shop.MERCHANT_EVERY
		shop_note.text = Txt.t("ui.shop.merchant_sub", {"next": nw}) if nw <= Game.WAVE_COUNT else Txt.t("ui.shop.merchant_sub_last")
	else:
		shop_refresh = _silk_btn(Txt.t("ui.shop.refresh", {"n": int(sh.refresh_cost())}), func(): act(func(): G.shop.refresh(G)), false, 17)
		shop_refresh.icon = VK.tex("res://assets/icons/resources/linh_thach.png") # giá: số + viên linh thạch, như nút Chiêu mộ
		shop_refresh.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		shop_refresh.add_theme_constant_override("icon_max_width", 22)
		shop_refresh.size_flags_vertical = SIZE_SHRINK_CENTER
		shop_refresh.disabled = G.stones < sh.refresh_cost() or G.phase != "prep" or rolling
		if G.stones < sh.refresh_cost():
			shop_refresh.tooltip_text = Txt.t("ui.shop.lack", {"n": int(sh.refresh_cost()) - int(G.stones)})
		shop_head.add_child(shop_refresh)
		var missing := PackedStringArray()
		for pid in needed:
			if not sh.slots.any(func(slot): return slot.id == pid and not slot.sold):
				missing.append(Shop.item_name(pid))
		if not missing.is_empty():
			shop_note.text = Txt.t("ui.shop.find", {"list": Txt.list(missing)})
			shop_note.tooltip_text = Txt.t("ui.shop.find_tip", {"list": Txt.list(missing)})
			shop_note.add_theme_color_override("font_color", SON_CHU)
		else:
			var next: int = G.wave + 1
			while not Shop.is_merchant_wave(next) and next <= Game.WAVE_COUNT:
				next += 1
			shop_note.text = Txt.t("ui.shop.merchant_next", {"n": next}) if next <= Game.WAVE_COUNT else ""
	clear(shop_list)
	var shelf := "merch" if at_merch else "counter"
	for i in sh.shelf(shelf).size():
		_ware(shelf, i, needed)
	_sync_stage()


## Một món hàng: tranh | tên, nhãn, mô tả | nút giá và lý do khi bị khoá.
func _ware(shelf: String, i: int, needed: Dictionary) -> void:
	var sh = G.shop
	var s: Dictionary = sh.shelf(shelf)[i]
	var it: Dictionary = Shop.item(s.id)
	var relic: bool = it.kind == "co_vat"
	var hot: bool = needed.has(it.id) and not s.sold
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = WARE_H
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = MOUSE_FILTER_STOP
	TipCard.put(row, PlayUI.relic_card(sh.relics, it.id, meta.relic_pairs_seen) if relic else {"title": Shop.item_name(it.id), "tag": VK.sect_name(s.sect) if s.sect != "" else "", "lines": [Shop.desc(it.id)]})
	if hot: # đan đột phá đang có người cần
		row.draw.connect(func(): row.draw_rect(Rect2(0, 8, row.size.x, row.size.y - 10), Color(1.0, 0.82, 0.36, 0.34)))
	_rule(row)
	shop_list.add_child(row)
	row.add_child(_dia(it.id, 70))
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 0)
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.size_flags_horizontal = SIZE_EXPAND_FILL
	mid.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(mid)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.mouse_filter = MOUSE_FILTER_IGNORE
	mid.add_child(head)
	head.add_child(_ink(Shop.item_name(it.id), 21, Da.INK, true, true))
	var tag := ""
	var tag_col := Color("1d62a8")
	if hot:
		tag = Txt.t("ui.bag.break_for", {"unit": needed[it.id]})
		tag_col = SON_CHU
	elif relic:
		tag = VK.tier_name(int(it.tier))
		tag_col = VK.RELIC_TIER[int(it.tier)].color.darkened(0.45)
	elif s.sect != "":
		tag = VK.sect_name(s.sect)
	var pill_type := _pill_badge(it.id)
	if tag.is_empty() and not pill_type.is_empty():
		tag = Txt.t("ui.pill." + pill_type)
		tag_col = Color("88430d") if pill_type == "breakthrough" else Color("00605b")
	var tl := _ink(tag, 15, tag_col, true)
	tl.size_flags_horizontal = SIZE_EXPAND_FILL
	tl.size_flags_vertical = SIZE_SHRINK_CENTER
	tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(tl)
	if shelf == "merch" and G.mods.get("shop_hold", false) and not s.sold: # ◇ Ký Gửi: giữ món tới lần thương nhân đến sau
		var pin := _silk_btn(Txt.t("ui.shop.pinned" if sh.held == i else "ui.shop.pin"), func(): act(func(): G.shop.toggle_hold(i)), sh.held == i, 14)
		pin.tooltip_text = Txt.t("ui.shop.pin_tip")
		pin.disabled = G.phase != "prep" or rolling
		head.add_child(pin)
	mid.add_child(_para(Shop.desc(it.id), 16, 3))
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 2)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.custom_minimum_size.x = 112
	side.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(side)
	var why := PlayUI.buy_block(G, i, shelf)
	var pr: int = sh.price(i, shelf)
	var b := _silk_btn(why if s.sold else (Txt.t("ui.shop.free") if pr == 0 else str(pr)), _buy_shop_item.bind(i, shelf, row), true, 18 if s.sold else 21)
	b.custom_minimum_size.y = 42
	if not s.sold and pr > 0: # số và biểu tượng linh thạch đi liền, canh giữa nút
		b.text = ""
		var cost := HBoxContainer.new()
		cost.alignment = BoxContainer.ALIGNMENT_CENTER
		cost.add_theme_constant_override("separation", 5)
		cost.mouse_filter = MOUSE_FILTER_IGNORE
		cost.add_child(_ink(str(pr), 21, Color.WHITE if why == "" and not rolling else Color("4d6158"), true))
		var gem := texrect("res://assets/icons/resources/linh_thach.png", 22)
		gem.size_flags_vertical = SIZE_SHRINK_CENTER
		cost.add_child(gem)
		b.add_child(cost)
		full(cost)
	b.disabled = why != "" or rolling
	side.add_child(b)
	if why != "" and not s.sold:
		var wl := _para(why, 14, 2, SON_CHU)
		wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		side.add_child(wl)
	if s.sold:
		row.modulate.a = 0.5


func _buy_shop_item(index: int, shelf_name := "counter", card: Control = null) -> void:
	if rolling or not G.shop.buy(G, index, shelf_name):
		return
	sfx.play("coin")
	var id: String = G.shop.shelf(shelf_name)[index].id
	var origin: Vector2 = card.get_child(0).get_global_rect().get_center() if card != null else get_global_mouse_position() # từ ảnh món trên kệ
	if Game.BREAK_PILL.has(id): # mua đan đột phá là để dùng ngay
		_aim_start(id)
	render_play()
	if Shop.item(id).kind == "co_vat":
		_fly_relic(id, origin)
	else:
		_fly_to_bag(id, origin)


# ================= TÚI TRỮ VẬT =================
var bag_filter := "all" # all | dan | bua | co_vat
var bag_sel := "" # khoá món đang chọn (PlayUI.bag_items)
var bag_kinds: HBoxContainer
var bag_grid: GridContainer
var bag_item: HBoxContainer
const BAG_COLS := 7


func _build_bag(pane: Control) -> void:
	var v := _sheet(pane, Txt.t("ui.stage.bag"))
	v.add_child(_ink(Txt.t("ui.bag.sub"), 16, MUC2))
	bag_kinds = HBoxContainer.new()
	bag_kinds.add_theme_constant_override("separation", 6)
	v.add_child(bag_kinds)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.custom_minimum_size.y = 224 # đúng 3 hàng ô
	v.add_child(sc)
	bag_grid = GridContainer.new()
	bag_grid.columns = BAG_COLS
	bag_grid.add_theme_constant_override("h_separation", 7)
	bag_grid.add_theme_constant_override("v_separation", 7)
	sc.add_child(bag_grid)
	bag_item = HBoxContainer.new()
	bag_item.add_theme_constant_override("separation", 14)
	bag_item.size_flags_vertical = SIZE_EXPAND_FILL
	_rule(bag_item)
	v.add_child(bag_item)


## Mở túi và chọn sẵn một món.
func _open_bag(key := "") -> void:
	side = ""
	aim_pill = ""
	stage_tab = "bag"
	stage_folded = false
	bag_filter = "all"
	bag_sel = key


func _render_bag() -> void:
	if bag_grid == null or G == null:
		return
	var sh = G.shop
	var ready: Dictionary = _breakthrough_hints().bag
	var all: Array = PlayUI.bag_items(G)
	clear(bag_kinds)
	for k in ["all", "dan", "bua", "co_vat"]:
		var kk: String = k
		var n: int = all.size() if k == "all" else (sh.bag.size() if k == "dan" else PlayUI.bag_items(G, k).size())
		bag_kinds.add_child(_chip(Txt.t("ui.bag." + k, {"n": n, "max": sh.bag_max()}), k == bag_filter, func():
			bag_filter = kk
			_render_bag()))
	var items: Array = PlayUI.bag_items(G, bag_filter)
	var cur := {}
	for it in items:
		if it.key == bag_sel:
			cur = it
	if cur.is_empty() and not items.is_empty():
		cur = items[0]
	clear(bag_grid)
	for it in items:
		bag_grid.add_child(_slot(it, it.key == cur.key, it.kind == "dan" and ready.has(it.id)))
	for i in maxi(BAG_COLS * 3 - items.size(), posmod(-items.size(), BAG_COLS)):
		bag_grid.add_child(_void_slot())
	clear(bag_item)
	if cur.is_empty():
		_render_bag_empty(all.is_empty())
	else:
		_render_bag_item(cur)


func _slot_style(bg: Color, edge: Color, picked := false) -> StyleBoxFlat:
	var s := box(bg, edge, 0, 0, 0)
	s.border_width_bottom = 4
	if picked:
		s.border_color = Da.INK
		s.set_border_width_all(3)
	return s


func _slot_deco(c: Control, tex_name: String, r: Rect2, a := 1.0) -> void:
	c.draw.connect(func():
		var t := Da.tex(tex_name)
		if t != null:
			c.draw_texture_rect(t, r, false, Color(1, 1, 1, a)))


## Hiệu ứng phẩm cấp dưới tranh cổ vật (shader bag_tier); Phàm khí không có.
func _slot_tier(b: Button, tier: int, picked: bool) -> void:
	if tier <= 0:
		return
	var glow := ColorRect.new()
	glow.mouse_filter = MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/fx/shader/bag_tier.gdshader")
	mat.set_shader_parameter("tier", tier)
	mat.set_shader_parameter("tint", VK.RELIC_TIER[tier].color)
	glow.material = mat
	b.add_child(glow)
	glow.position = Vector2(3, 3) if picked else Vector2.ZERO # chừa viền đen của ô đang chọn
	glow.size = Vector2(64, 64) if picked else Vector2(70, 66)


func _slot(it: Dictionary, picked: bool, hot: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(70, 70)
	b.focus_mode = FOCUS_NONE
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	TipCard.put(b, PlayUI.relic_card(G.shop.relics, it.id, meta.relic_pairs_seen) if it.kind == "co_vat" else {"title": Shop.item_name(it.id), "lines": [Shop.desc(it.id)]})
	var edge: Color = VK.RELIC_TIER[int(Shop.item(it.id).tier)].color if it.kind == "co_vat" else Color("8a9c8a")
	b.add_theme_stylebox_override("normal", _slot_style(Color("f1e8bd") if picked else Color("d3dcc4"), edge, picked))
	b.add_theme_stylebox_override("hover", _slot_style(Color("f1e8bd") if picked else Color("eaeedb"), edge, picked))
	b.add_theme_stylebox_override("pressed", _slot_style(Color("f1e8bd"), edge, picked))
	_slot_deco(b, "o_tui", Rect2(0, 0, 70, 70))
	if it.kind == "co_vat":
		_slot_tier(b, int(Shop.item(it.id).tier), picked)
	_put_art(b, it.id, 50)
	var mark := ""
	if it.n > 1:
		mark = "×%d" % it.n
	elif it.left > 0:
		mark = str(it.left)
	if mark != "":
		var l := _ink(mark, 14, Color.WHITE, true)
		l.add_theme_stylebox_override("normal", box(Da.INK, Da.INK, 0, 3, 3))
		b.add_child(l)
		l.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
		l.grow_horizontal = GROW_DIRECTION_BEGIN
		l.grow_vertical = GROW_DIRECTION_BEGIN
		l.offset_right = -3
		l.offset_bottom = -5
	if hot:
		var dot := _dot()
		dot.position = Vector2(51, 4)
		b.add_child(dot)
	b.pressed.connect(func():
		sfx.play("click")
		bag_sel = it.key
		_render_bag())
	return b


func _void_slot() -> Panel:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(70, 70)
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _slot_style(Color(0.8, 0.84, 0.745, 0.6), Color("aebca6")))
	_slot_deco(p, "o_tui", Rect2(0, 0, 70, 70), 0.6)
	_slot_deco(p, "may_nhat", Rect2(13, 17, 44, 35))
	return p


func _render_bag_empty(nothing: bool) -> void:
	var l := _para(Txt.t("ui.bag.empty" if nothing else "ui.bag.none"), 18, 2)
	l.size_flags_vertical = SIZE_SHRINK_CENTER
	bag_item.add_child(l)
	if nothing:
		var b := _silk_btn(Txt.t("ui.stage.shop"), func(): _set_dock_tab("shop"))
		b.custom_minimum_size.y = 44
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		bag_item.add_child(b)


## Mô tả cổ vật và cộng hưởng, bỏ dòng tên và phẩm.
func _relic_body(id: String) -> String:
	var tip := TipCard.plain(PlayUI.relic_card(G.shop.relics, id, meta.relic_pairs_seen))
	return tip.substr(tip.find("\n") + 1)


## Chi tiết món đang chọn: tên, loại, mô tả; đan có nút Dùng (hoặc lý do chưa dùng được), món khác ghi thời hạn.
func _render_bag_item(cur: Dictionary) -> void:
	var it: Dictionary = Shop.item(cur.id)
	bag_item.add_child(_dia(cur.id, 78))
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 0)
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.size_flags_horizontal = SIZE_EXPAND_FILL
	bag_item.add_child(mid)
	mid.add_child(_ink(Shop.item_name(cur.id), 22, Da.INK, true, true))
	var kind := Txt.t("ui.bag.is_dan", {"n": cur.n})
	var pill_type := _pill_badge(cur.id)
	if not pill_type.is_empty():
		kind = Txt.t("ui.pill." + pill_type) + " ×" + str(cur.n)
	var kind_col := MUC2
	var body := Shop.desc(cur.id)
	if cur.kind == "bua":
		kind = Txt.t("ui.bag.is_bua")
		if cur.act.sect != "":
			kind += " · " + VK.sect_name(cur.act.sect)
	elif cur.kind == "co_vat":
		kind = Txt.t("ui.bag.is_co_vat", {"tier": VK.tier_name(int(it.tier))})
		kind_col = VK.RELIC_TIER[int(it.tier)].color.darkened(0.45)
		body = _relic_body(cur.id)
	mid.add_child(_ink(kind, 15, kind_col, true))
	var sc := ScrollContainer.new() # cổ vật có cộng hưởng thì chữ dài
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size.y = 58
	mid.add_child(sc)
	sc.add_child(_para(body, 16, -1))
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 4)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.custom_minimum_size.x = 122
	bag_item.add_child(side)
	if cur.kind != "dan":
		var left := Txt.t("ui.bag.always")
		if cur.kind == "bua" and cur.act.dur == "waves":
			left = Txt.t("ui.bag.last_waves", {"n": cur.left})
		elif cur.kind == "bua" and cur.act.dur == "spins":
			left = Txt.t("ui.bag.last_spins", {"n": cur.left})
		var l := _para(left, 16, 3, Color("1c6a4f"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		side.add_child(l)
		return
	var bi: int = cur.bag_idx
	var why := PlayUI.pill_block(G, bi)
	var aims: bool = G.shop.pill_needs_target(bi)
	var ub := _silk_btn(Txt.t("ui.bag.aim" if aims else "ui.bag.use"), func():
		if aims:
			_aim_start(cur.id, G.sel)
			render_play()
		else:
			_use_pill(bi))
	ub.custom_minimum_size.y = 40
	ub.disabled = why != "" or G.phase != "prep" or rolling
	side.add_child(ub)
	if why != "":
		var wl := _para(why, 14, 3, SON_CHU)
		wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		side.add_child(wl)
	if G.mods.get("sell_pill", false): # ◇ Đan Thương
		var sb := _silk_btn(Txt.t("ui.bag.sell", {"n": int(it.price) / 2}), func(): _act_gain(func(): G.shop.sell_pill(G, bi)), false, 15)
		sb.tooltip_text = Txt.t("ui.bag.sell_tip", {"pill": Shop.item_name(cur.id)})
		sb.disabled = G.phase != "prep" or rolling
		side.add_child(sb)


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
			dest[pid] = VK.sect_name(u.sect)
	return hints


# ================= ĐIỀU KHIỂN BÀN CHIÊU MỘ =================
## Điều khiển ◇ quanh bàn chiêu mộ: chỉ hiện khi nút cây tương ứng đã mở.
func _render_board_choices(in_battle: bool) -> void:
	var busy: bool = rolling or in_battle or G.phase != "prep"
	swap_btn.visible = G.mods.get("swap_cell", false)
	swap_btn.disabled = busy or not G.can_swap()
	swap_on = swap_on and not swap_btn.disabled
	swap_btn.text = Txt.t("ui.board.swap_used" if G.swap_used else ("ui.board.swap_on" if swap_on else "ui.board.swap"))
	swap_btn.tooltip_text = Txt.t("ui.board.swap_used_tip" if G.swap_used else "ui.board.swap_tip")
	_gold_text(swap_btn, swap_on)
	favored_box.visible = G.mods.get("favored_sect", false)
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


## Nút Hoán Cung: bật/tắt lượt chọn hai cung (cung đang chọn sẵn được tính là cung thứ nhất).
func _toggle_swap() -> void:
	if G == null or rolling or bview.battle != null or not G.can_swap():
		return
	swap_on = not swap_on
	render_play()


## Bấm vào một cung: chọn/bỏ chọn nó để rút lại (chỉ khi còn lượt và bàn đang yên). Đang Hoán Cung: bấm cung thứ hai thì đổi chỗ.
func _select_cell(i: int) -> void:
	if G == null or rolling or bview.battle != null:
		return
	if swap_on and reroll_sel >= 0 and G.can_swap(reroll_sel, i):
		do_swap(reroll_sel, i)
		return
	if not (swap_on or G.can_reroll(i) or G.can_change_fate(i)):
		return
	reroll_sel = -1 if reroll_sel == i else i
	sfx.play("tick", 1.1)
	render_play()


## Nút Cải vận, Cải Mệnh + vòng chọn trên vòng Bát Quái.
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
	if (not G.can_reroll() and fate_btn.disabled and not swap_on) or in_battle:
		reroll_sel = -1
	dial.sel_cell = reroll_sel
	dial.swap_cells = range(9).filter(func(i): return G.can_swap(reroll_sel, i)) if swap_on and reroll_sel >= 0 else []
	var left: int = maxi(0, G.reroll_max() - G.rerolls_used)
	reroll_btn.disabled = rolling or in_battle or reroll_sel < 0 or not G.can_reroll(reroll_sel)
	var txt := Txt.t("ui.board.reroll_pick" if reroll_sel < 0 and G.can_reroll() else ("ui.board.reroll_this" if reroll_sel >= 0 else "ui.board.reroll_one"))
	reroll_btn.text = txt if G.reroll_max() <= 1 else "%s (%d)" % [txt, left]
	if fate_btn.visible:
		reroll_btn.text = Txt.t("ui.board.reroll_left", {"n": left})
		fate_btn.text = Txt.t("ui.board.fate_pick" if fate_btn.disabled else "ui.board.fate")
	var tip := Txt.t("ui.board.reroll_sel_tip", {"cell": Txt.t("ui.board.cell." + CUNG_ID[reroll_sel]), "n": G.reroll_max()}) if reroll_sel >= 0 else Txt.t("ui.board.reroll_tip", {"n": G.reroll_max()})
	reroll_btn.tooltip_text = tip + ("\n" + Txt.t("ui.board.reroll_no_tap") if G.mods.get("reroll_no_tap", false) else "")


## Chữ vàng cho nút đang bật (Hoán Cung / môn ưu tiên), kể cả khi nút bị tắt.
func _gold_text(b: Button, on: bool) -> void:
	if on:
		b.add_theme_color_override("font_color", C_GOLD)
		b.add_theme_color_override("font_disabled_color", C_GOLD.darkened(0.25))
	else:
		b.remove_theme_color_override("font_color")
		b.remove_theme_color_override("font_disabled_color")


## Nút nhỏ (chữ 11, cao 22) cho các điều khiển ◇ quanh bàn chiêu mộ.
func _small_btn(text: String, cb: Callable) -> Button:
	var b := btn(text, cb)
	b.custom_minimum_size.y = 22
	b.add_theme_font_size_override("font_size", 11)
	b.focus_mode = Control.FOCUS_NONE
	return b


# ================= THANH CỔ VẬT, TRANH MÓN =================
const RELIC_ICON := 40 # cỡ ô biểu tượng trên thanh cổ vật
var relic_nodes := {}
var relic_items: Array = [] # dữ liệu thanh cổ vật lần dựng gần nhất


## Thanh cổ vật (góc trên trái, dưới linh mạch): chỉ cổ vật, viền màu phẩm; hiện đủ mọi món, hết hàng thì xuống hàng; hover xem chi tiết. Bùa đang hiệu lực xem trong túi.
## Chỉ dựng lại khi dữ liệu hiển thị đổi: trong trận hàm này chạy mỗi khung, dựng lại liên tục sẽ làm mất tooltip.
func _render_relic_bar() -> void:
	var items: Array = []
	for id in G.shop.relics.owned:
		var it: Dictionary = Shop.item(id)
		var tier: Dictionary = VK.RELIC_TIER[int(it.tier)]
		items.append({"id": id, "col": tier.color, "tip": PlayUI.relic_card(G.shop.relics, id, meta.relic_pairs_seen)})
	p_relics.visible = not items.is_empty()
	if items == relic_items:
		return
	relic_items = items
	clear(p_relics)
	relic_nodes.clear()
	for item in items:
		var icon := _relic_icon(item.id, item.col, item.tip, RELIC_ICON)
		p_relics.add_child(icon)
		relic_nodes[item.id] = icon
		icon.mouse_entered.connect(_highlight_pair.bind(item.id, true))
		icon.mouse_exited.connect(_highlight_pair.bind(item.id, false))
	p_relics.reset_size()


## Cổ vật đang trỏ thì sáng cả ô; cổ vật cộng hưởng với nó chỉ phóng to dấu ✦ (không sáng ô, tránh tưởng trỏ nhầm).
func _highlight_pair(id: String, enabled: bool) -> void:
	if relic_nodes.has(id):
		relic_nodes[id].modulate = Color(1.55, 1.4, 1.1) if enabled else Color.WHITE
	for pair in Shop.Relics.pairs_of(id):
		var other: String = pair.b if pair.a == id else pair.a
		var star: Control = relic_nodes[other].get_node_or_null("star") if relic_nodes.has(other) else null
		if star != null:
			star.pivot_offset = star.size * 0.5
			star.scale = Vector2.ONE * (1.7 if enabled else 1.0)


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
		sfx.play("bag_in", 0.85) # cổ vật: trầm hơn đan, bùa
		_highlight_pair(id, true)
		target.modulate = Color(1.8, 1.6, 1.3)
		var flash := target.create_tween()
		flash.tween_property(target, "modulate", Color.WHITE, 0.35)
		flash.tween_callback(_highlight_pair.bind(id, false)))


const FLY_S := 0.62 # giây từ kệ tới phướn Túi trữ vật


## Đan, bùa vừa mua: ảnh món nhấc khỏi kệ, bay vòng cung vào phướn Túi trữ vật kèm vệt linh khí, tới nơi thì phướn đung đưa.
func _fly_to_bag(id: String, origin: Vector2) -> void:
	var icon: Control = stage_btns.bag.get_node("icon")
	var tex := _shop_item_icon(id)
	if tex == null or not stage_btns.bag.is_visible_in_tree():
		return
	var fly := Control.new()
	fly.name = "bay_vao_tui"
	fly.mouse_filter = MOUSE_FILTER_IGNORE
	fly.z_index = 100
	add_child(fly)
	var inv := fly.get_global_transform().affine_inverse()
	var a := inv * origin
	var trail: Array = [] # các điểm vừa qua, mới nhất ở cuối
	var pose := {"p": a, "k": 0.0}
	fly.draw.connect(func():
		for i in trail.size():
			var w := float(i + 1) / trail.size()
			fly.draw_circle(trail[i], 7.0 * w, Color(Da.DONG, 0.42 * w * w), true, -1, true)
		var px := lerpf(62.0, 30.0, smoothstep(0.35, 1.0, pose.k)) * (1.0 + 0.22 * sin(PI * minf(pose.k / 0.35, 1.0)))
		fly.draw_circle(pose.p, px * 0.62, Color(Da.DONG, 0.22), true, -1, true)
		var corner: Vector2 = pose.p - Vector2.ONE * px * 0.5
		fly.draw_texture_rect(tex, Rect2(corner, Vector2.ONE * px), false))
	var t := fly.create_tween()
	t.tween_method(func(k: float):
		var b := inv * icon.get_global_rect().get_center() # phướn có thể đang trượt: lấy lại mỗi khung
		var top := Vector2(lerpf(a.x, b.x, 0.45), minf(a.y, b.y) - 90.0)
		pose.k = k
		pose.p = a.lerp(top, k).lerp(top.lerp(b, k), k)
		trail.append(pose.p)
		if trail.size() > 12:
			trail.pop_front()
		fly.queue_redraw(), 0.0, 1.0, FLY_S).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(_swing_bag)
	t.tween_callback(fly.queue_free)


var bag_swing: Tween


## Phướn Túi nhận món: đung đưa quanh thanh treo, biểu tượng nảy lên.
func _swing_bag() -> void:
	sfx.play("bag_in")
	var b: Button = stage_btns.bag
	var icon: Control = b.get_node("icon")
	if bag_swing != null:
		bag_swing.kill()
	b.pivot_offset = Vector2(b.size.x / 2.0, 0.0)
	icon.pivot_offset = icon.size / 2.0
	bag_swing = b.create_tween()
	bag_swing.tween_method(func(k: float):
		var fade := (1.0 - k) * (1.0 - k)
		b.rotation = deg_to_rad(7.0) * sin(k * TAU * 1.75) * fade
		icon.scale = Vector2.ONE * (1.0 + 0.45 * fade * absf(cos(k * PI * 1.5))), 0.0, 1.0, 0.7)


## Ô biểu tượng cổ vật: nền tối, viền màu phẩm, ảnh món (thiếu ảnh thì chữ glyph), tooltip chi tiết.
func _relic_icon(id: String, col: Color, tip: Dictionary, size_px: int) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color(0.1, 0.08, 0.06), col, 2 if size_px < 40 else 3, 5, 1))
	p.custom_minimum_size = Vector2(size_px, size_px)
	TipCard.put(p, tip)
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
		star.name = "star"
		star.add_theme_color_override("font_outline_color", Color("382007"))
		star.add_theme_constant_override("outline_size", 4)
		star.size_flags_horizontal = SIZE_SHRINK_END
		star.size_flags_vertical = SIZE_SHRINK_BEGIN
		star.mouse_filter = MOUSE_FILTER_IGNORE
		p.add_child(star)
	return p


const SHOP_ART = preload("res://assets/shop/items.png")
const PILL_ART := {
	"hoi_linh_dan": preload("res://assets/shop/hoi_linh_dan.png"),
	"tay_tuy_dan": preload("res://assets/shop/tay_tuy_dan.png"),
	"cuong_bao_dan": preload("res://assets/shop/cuong_bao_dan.png"),
	"ho_the_dan": preload("res://assets/shop/ho_the_dan.png"),
	"truc_co_dan": preload("res://assets/shop/truc_co_dan.png"),
	"ket_dan_dan": preload("res://assets/shop/ket_dan_dan.png"),
	"nguyen_anh_dan": preload("res://assets/shop/nguyen_anh_dan.png"),
	"dai_hoi_linh_dan": preload("res://assets/shop/dai_hoi_linh_dan.png"),
	"cuong_bao_dan_thuong": preload("res://assets/shop/cuong_bao_dan_thuong.png"),
	"ho_the_dan_thuong": preload("res://assets/shop/ho_the_dan_thuong.png"),
	"dich_can_dan": preload("res://assets/shop/dich_can_dan.png"),
	"cuu_chuyen_dan": preload("res://assets/shop/cuu_chuyen_dan.png"),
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
	if PILL_ART.has(id):
		return PILL_ART[id]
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
