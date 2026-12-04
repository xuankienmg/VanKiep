extends Control
## Giao diện Vận Kiếp: 4 màn — Màn hình chính, Tông Môn Truyền Thừa, Màn hình game, Màn hình tổng kết.

const VK = preload("res://scripts/data.gd")
const Game = preload("res://scripts/game.gd")
const Meta = preload("res://scripts/meta.gd")
const FieldView = preload("res://scripts/battle_view.gd")
const TreeView = preload("res://scripts/tree_view.gd")
const Sfx = preload("res://scripts/sfx.gd")
const PlayUI = preload("res://scripts/play_ui.gd")
const Shop = preload("res://scripts/shop.gd")
const Passives = preload("res://scripts/passives.gd")
## Chiều cao dành cho mọi thứ không phải sân trong cột giữa (đo thực tế): thanh trên 61, lề 28, dải yêu triều 32, khoảng cách 24, thanh dưới 124.
const FIELD_RESERVED_H := 380.0 # thanh trên + dải dự báo + dock dưới + lề: phần chiều cao sân không được dùng
const DOCK_H := 196.0
const CELL_W := 96.0 # ô Cửu Cung Bàn
const CELL_H := 84.0
const CELL_GAP := 8
const SYM_SZ := 76.0 # biểu tượng phủ kín chiều cao ô (ô 84 − lề 2×4); trước 58

const C_BG := Color(0.067, 0.055, 0.047)
const C_PANEL := Color(0.106, 0.086, 0.071)
const C_PANEL2 := Color(0.141, 0.114, 0.09)
const C_LINE := Color(0.23, 0.18, 0.15)
const C_GOLD := Color(0.83, 0.65, 0.29)
const C_TEXT := Color(0.945, 0.91, 0.847)
const C_RED := Color(0.79, 0.27, 0.18)
const F_BODY = preload("res://assets/fonts/BeVietnamPro-Regular.ttf")
const F_BOLD = preload("res://assets/fonts/BeVietnamPro-Bold.ttf")
const F_SERIF = preload("res://assets/fonts/NotoSerif-Variable.ttf")
const C_PAPER := Color(0.91, 0.86, 0.74) # lá phù Phường Thị
const C_INK := Color(0.16, 0.12, 0.07)
const GOOD := "#7fdb98"
const BAD := "#f49080"
const MUTED := "#a99a87"
const GOLD := "#d4a64a"
const TIER := {"tieu": "Tiểu", "trung": "Trung", "dai": "Đại"}
const REST_Y := 0.0 # vị trí nghỉ của icon trong cung (sát mép trên: icon phủ kín ô)
const PITCH := CELL_H + CELL_GAP # khoảng cách giữa 2 hàng cung

var meta
var sfx
var serif_font: FontVariation # tiêu đề (Noto Serif 600)
var G = null
# hiệu ứng chiêu mộ
var cells: Array = [] # mỗi cung: {pc, tr, lbl, glow}
var rolling := false
var roll_t := 0.0
var roll_tick := 0.0
var roll_stop: Array = []
var roll_done: Array = []
var roll_info := {}
var board_banner: Label
var mute_btns: Array = []
var screen := ""

# màn hình
var home: Control
var tree_scr: Control
var play: Control
var result_scr: Control
var overlay: Control
var modal_box: VBoxContainer

# home
var home_tree_btn: Button
# tree
var tv
var t_dao: Label
var t_detail: VBoxContainer
var t_summary: VBoxContainer
# play
var p_wave: Label # "Đợt 1 / 30 · Chương I"
var p_track: HBoxContainer # thanh tiến độ 30 đợt, ô boss ở đợt 10/20/30
var track_key := ""
var p_vein_bar: ProgressBar
var detail_pop: PanelContainer # thẻ chi tiết đệ tử đang chọn, nổi trên sân
var roster_row: HBoxContainer # thẻ chân dung đội hình (dock dưới)
var roster_hint: Label
var roster_t := 0.0
var shop_box: VBoxContainer # Phường Thị (dock dưới, lúc chuẩn bị)
var dock_sep: VSeparator # vạch giữa Đội hình và Phường Thị (ẩn lúc giao chiến)
var speed_btns: Array = [] # [[tốc độ, Button]]
var p_phase: Label # nhãn pha CHUẨN BỊ / GIAO CHIẾN · 12.4s
var p_stones: Label
var p_veins: Label
var p_relics: Label
var gear: MenuButton
var hdr_style_key := "" # trạng thái màu thanh trên lần đặt gần nhất (pha|linh mạch thấp)
var last_stones := -1
var last_veins := -1
var board_grid: GridContainer
var respin_btns: Array = [] # 3 nút ▼ xoay lại từng cột
var odds_lbl: Label # nút "!" ở góc bàn quay: bấm để mở/đóng bảng tỉ lệ (kèm tooltip)
var odds_box: RichTextLabel # bảng tỉ lệ chiêu mộ, ẩn mặc định
var spin_btn: Button
var shop_list: HBoxContainer # các lá phù Phường Thị
var shop_refresh: Button
var bag_row: HBoxContainer # túi đan
var left_lock: Control
var bview
var field_wrap: Control
var field_btns: HBoxContainer
var btn_go: Button
var speed_box: HBoxContainer
var wave_strip: HBoxContainer
var strip_t := 0.0
var strip_key := "" # dữ liệu dải yêu triều lần dựng gần nhất
var bar_box: HBoxContainer # nội dung thẻ chi tiết đệ tử (trong detail_pop)
# result
var r_bg: TextureRect
var r_box: VBoxContainer


func _ready() -> void:
	randomize()
	meta = Meta.new()
	sfx = Sfx.new()
	add_child(sfx)
	_build_theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = C_BG
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	_build_home()
	_build_tree()
	_build_play()
	_build_result()
	_build_overlay()
	bview.sfx = sfx
	show_screen("home")


func _process(_d: float) -> void:
	if screen == "play" and btn_go != null and btn_go.visible:
		var dragging := get_viewport().gui_is_dragging()
		btn_go.modulate.a = 0.0 if dragging else 1.0
		btn_go.mouse_filter = MOUSE_FILTER_IGNORE if dragging else MOUSE_FILTER_STOP
	if rolling and roll_t > -100.0:
		_roll_process(_d)
	if screen == "play" and G != null and bview.battle != null:
		var b = bview.battle
		_render_header()
		strip_t -= _d
		if strip_t <= 0.0:
			strip_t = 0.25
			_render_wave_strip()
			_render_roster() # máu trên thẻ đội hình


# ================= THEME & HELPERS =================
func _build_theme() -> void:
	# Be Vietnam Pro cho chữ thường/đậm, Noto Serif (biến thể đậm 600) cho tiêu đề — xem heading()
	var f: Font = F_BODY
	var fb: Font = F_BOLD
	serif_font = FontVariation.new()
	serif_font.base_font = F_SERIF
	serif_font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 600}
	var th := Theme.new()
	th.default_font = f
	th.default_font_size = 14
	th.set_font("bold_font", "RichTextLabel", fb)
	th.set_color("default_color", "RichTextLabel", C_TEXT)
	th.set_color("font_color", "Label", C_TEXT)
	var bn := box(C_PANEL2, C_LINE, 1, 6, 8)
	var bh: StyleBoxFlat = bn.duplicate()
	bh.border_color = C_GOLD
	var bd: StyleBoxFlat = bn.duplicate()
	bd.bg_color = Color(C_PANEL2, 0.5)
	th.set_stylebox("normal", "Button", bn)
	th.set_stylebox("hover", "Button", bh)
	th.set_stylebox("pressed", "Button", bh)
	th.set_stylebox("disabled", "Button", bd)
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", C_TEXT)
	th.set_color("font_hover_color", "Button", Color.WHITE)
	th.set_color("font_disabled_color", "Button", Color(C_TEXT, 0.35))
	theme = th


func box(bg: Color, border: Color, bw := 1, radius := 8, margin := 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	return sb


func panel(parent: Control, title: String, expand := false) -> VBoxContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", box(C_PANEL, C_LINE, 1, 10, 12))
	if expand:
		pc.size_flags_vertical = SIZE_EXPAND_FILL
	parent.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	pc.add_child(v)
	if title != "":
		v.add_child(heading(title))
	return v


func heading(s: String, fs := 15) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_override("font", serif_font)
	l.add_theme_color_override("font_color", C_GOLD)
	l.add_theme_font_size_override("font_size", fs)
	return l


func label(s: String, fs := 13, col := C_TEXT) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	return l


func rich(text: String, fs := 13) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.mouse_filter = MOUSE_FILTER_IGNORE
	r.size_flags_horizontal = SIZE_EXPAND_FILL
	r.add_theme_font_size_override("normal_font_size", fs)
	r.add_theme_font_size_override("bold_font_size", fs)
	r.text = text
	return r


func btn(text: String, cb: Callable, enabled := true) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = not enabled
	b.pressed.connect(func(): sfx.play("click"))
	b.pressed.connect(cb)
	return b


func primary(b: Button, col := C_GOLD, fg := Color(0.1, 0.07, 0.04)) -> Button:
	var sb := box(col, col, 0, 8, 10)
	b.add_theme_stylebox_override("normal", sb)
	var sh: StyleBoxFlat = sb.duplicate()
	sh.bg_color = col.lightened(0.12)
	b.add_theme_stylebox_override("hover", sh)
	b.add_theme_stylebox_override("pressed", sh)
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	return b


func texrect(path: String, sz: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = VK.tex(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(sz, sz)
	t.mouse_filter = MOUSE_FILTER_IGNORE
	return t


func portrait(u, sz: float) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", box(C_PANEL2, VK.EL_COLOR[u.el], 2, 8, 0))
	pc.custom_minimum_size = Vector2(sz, sz)
	pc.mouse_filter = MOUSE_FILTER_IGNORE
	pc.clip_contents = true
	var t := TextureRect.new()
	t.texture = VK.tex(VK.SECT[u.sect].portrait)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = MOUSE_FILTER_IGNORE
	pc.add_child(t)
	return pc


func clickable(pc: Control, cb: Callable) -> void:
	pc.mouse_filter = MOUSE_FILTER_STOP
	pc.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	pc.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and not ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			cb.call()
	)


func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


func full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	return c


func act(f: Callable) -> void:
	f.call()
	render_play()


func show_screen(s: String) -> void:
	screen = s
	home.visible = s == "home"
	tree_scr.visible = s == "tree"
	play.visible = s == "play"
	result_scr.visible = s == "result"
	match s:
		"home": render_home()
		"tree": render_tree()
		"play": render_play()
		"result": render_result()
	_render_overlay()


# ================= MÀN HÌNH CHÍNH =================
func _build_home() -> void:
	home = full(Control.new())
	add_child(home)
	var bg := full(TextureRect.new())
	bg.texture = VK.tex(VK.BG_HOME)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	home.add_child(bg)
	var dim := full(ColorRect.new())
	dim.color = Color(0.067, 0.055, 0.047, 0.35)
	home.add_child(dim)
	var cc := full(CenterContainer.new())
	home.add_child(cc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.custom_minimum_size.x = 430
	cc.add_child(v)
	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 16)
	v.add_child(title_row)
	var seal := PanelContainer.new()
	seal.add_theme_stylebox_override("panel", box(C_RED, C_RED, 0, 8, 6))
	seal.add_child(label("劫", 40, Color(0.96, 0.9, 0.81)))
	seal.size_flags_vertical = SIZE_SHRINK_CENTER
	title_row.add_child(seal)
	var t := label("VẬN KIẾP", 76, C_GOLD)
	t.add_theme_font_override("font", serif_font)
	t.add_theme_constant_override("outline_size", 10)
	t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	title_row.add_child(t)
	var sub := label("CHIÊU MỘ · HỢP THÀNH · HỘ TÔNG MÔN", 16, Color(0.85, 0.8, 0.72))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_constant_override("outline_size", 6)
	sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	v.add_child(sub)
	var sp := Control.new()
	sp.custom_minimum_size.y = 40
	v.add_child(sp)
	var go := primary(btn("KHAI TÔNG — VÁN MỚI", start_run))
	go.custom_minimum_size = Vector2(430, 60)
	go.add_theme_font_size_override("font_size", 19)
	v.add_child(go)
	home_tree_btn = btn("", func(): show_screen("tree"))
	home_tree_btn.custom_minimum_size.y = 52
	home_tree_btn.icon = VK.tex(VK.ICON_DAO_VAN)
	home_tree_btn.expand_icon = false
	home_tree_btn.add_theme_constant_override("icon_max_width", 30)
	home_tree_btn.add_theme_font_size_override("font_size", 16)
	home_tree_btn.add_theme_stylebox_override("normal", box(Color(0.106, 0.086, 0.071, 0.92), Color(0.42, 0.29, 0.13), 1, 8, 10))
	v.add_child(home_tree_btn)
	var mb := _mute_button()
	mb.custom_minimum_size.y = 40
	v.add_child(mb)
	var quit := btn("Thoát", func(): get_tree().quit())
	quit.custom_minimum_size.y = 46
	quit.add_theme_stylebox_override("normal", box(Color(0.067, 0.055, 0.047, 0.7), C_LINE, 1, 8, 10))
	v.add_child(quit)
	var foot := label("Bản thử · %d đợt · 3 boss ·" % Game.WAVE_COUNT + " 1 sơn môn · 4 môn phái · 5 hành", 12, Color(0.85, 0.8, 0.72))
	foot.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	foot.position += Vector2(24, -30)
	foot.add_theme_constant_override("outline_size", 5)
	foot.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	home.add_child(foot)


func render_home() -> void:
	home_tree_btn.text = "  Tông Môn Truyền Thừa  ·  %d Đạo Vận" % meta.dao_van


# ================= TÔNG MÔN TRUYỀN THỪA =================
func _build_tree() -> void:
	tree_scr = full(Control.new())
	add_child(tree_scr)
	var h := full(HBoxContainer.new())
	h.add_theme_constant_override("separation", 0)
	tree_scr.add_child(h)
	var left := PanelContainer.new()
	left.custom_minimum_size.x = 340
	left.add_theme_stylebox_override("panel", box(Color(0.09, 0.075, 0.06), C_LINE, 0, 0, 20))
	h.add_child(left)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 12)
	left.add_child(lv)
	var back := btn("←  Màn hình chính", func(): show_screen("home"))
	back.size_flags_horizontal = SIZE_SHRINK_BEGIN
	back.custom_minimum_size.y = 42
	lv.add_child(back)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 10)
	lv.add_child(th)
	th.add_child(texrect("res://assets/skills/nhap_mon.png", 52))
	var tvv := VBoxContainer.new()
	tvv.add_theme_constant_override("separation", 0)
	tvv.add_child(heading("Tông Môn Truyền Thừa", 20))
	tvv.add_child(label("Áp dụng cho mọi ván mới", 11, Color(0.66, 0.6, 0.54)))
	th.add_child(tvv)
	var go := primary(btn("Vào ván mới", start_run))
	go.custom_minimum_size.y = 46
	lv.add_child(go)
	t_detail = panel(lv, "")
	t_summary = panel(lv, "Áp dụng cho ván kế", true)
	var reset := btn("Tẩy Tủy · hoàn lại toàn bộ Đạo Vận", func():
		meta.reset_tree()
		render_tree())
	reset.add_theme_color_override("font_color", Color(0.96, 0.56, 0.5))
	lv.add_child(reset)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 0)
	h.add_child(right)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	var bm := MarginContainer.new()
	for s in ["left", "right", "top"]:
		bm.add_theme_constant_override("margin_" + s, 14)
	bm.add_child(bar)
	right.add_child(bm)
	bar.add_child(label("Nút gốc ở giữa · 5 hướng ngũ hành · kéo để di chuyển, cuộn để phóng to", 12, Color(0.66, 0.6, 0.54)))
	var spc := Control.new()
	spc.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.add_child(spc)
	bar.add_child(texrect(VK.ICON_DAO_VAN, 26))
	t_dao = label("", 16, Color(0.94, 0.79, 0.42))
	bar.add_child(t_dao)
	bar.add_child(btn("+", func(): tv.zoom_by(1.15)))
	bar.add_child(btn("−", func(): tv.zoom_by(1.0 / 1.15)))
	bar.add_child(btn("Về gốc", func(): tv.reset_view()))
	tv = TreeView.new()
	tv.meta = meta
	tv.size_flags_vertical = SIZE_EXPAND_FILL
	tv.size_flags_horizontal = SIZE_EXPAND_FILL
	tv.node_selected.connect(func(_id): render_tree())
	right.add_child(tv)


func render_tree() -> void:
	t_dao.text = "%d Đạo Vận" % meta.dao_van
	clear(t_detail)
	var n = meta.nodes[tv.selected]
	var reg = meta.regions[n.region]
	var st: String = meta.state(n.id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var icon := "res://assets/skills/%s%s.png" % [n.icon, "_locked" if st == "locked" else ""]
	if ResourceLoader.exists(icon):
		row.add_child(texrect(icon, 60))
	else:
		var gl := label(n.glyph, 34, Color(reg.color))
		gl.custom_minimum_size = Vector2(60, 60)
		gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(gl)
	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 0)
	nv.add_child(heading(n.name, 18))
	var sub: String = ("%s · %s · %s" % [reg.get("element", ""), reg.name, TIER.get(n.tier, "")]) if n.id != "goc" else "Gốc của cây"
	nv.add_child(label(sub, 11, Color(reg.color)))
	row.add_child(nv)
	t_detail.add_child(row)
	t_detail.add_child(rich(n.desc if n.id != "goc" else "Nút gốc, mở sẵn. Mọi hướng đều bắt đầu từ đây.", 14))
	if n.id != "goc":
		var req: Dictionary = n.requires
		var lst: Array = req.get("all", req.get("any", []))
		var parts := []
		for r in lst:
			parts.append("[color=%s]%s %s[/color]" % [GOOD if meta.is_owned(r) else BAD, "✓" if meta.is_owned(r) else "✗", meta.nodes[r].name])
		var joiner := " và " if req.has("all") else " hoặc "
		t_detail.add_child(rich("[color=%s]Yêu cầu:[/color] %s" % [MUTED, joiner.join(parts)], 12))
		var b: Button
		if st == "owned":
			b = btn("Đã lĩnh ngộ", func(): pass, false)
		else:
			var nid: String = n.id
			var do_unlock := func():
				if meta.unlock(nid):
					sfx.play("unlock")
				render_tree()
			b = btn("Lĩnh ngộ · %d Đạo Vận" % int(n.cost), do_unlock, meta.can_unlock(nid))
			primary(b, Color(reg.color), Color(0.06, 0.05, 0.04))
		b.custom_minimum_size.y = 44
		t_detail.add_child(b)
	# tổng hợp
	while t_summary.get_child_count() > 1:
		var c := t_summary.get_child(1)
		t_summary.remove_child(c)
		c.queue_free()
	var sm: Array = meta.summary()
	if sm.is_empty():
		t_summary.add_child(label("Chưa lĩnh ngộ kĩ năng nào.", 12, Color(0.66, 0.6, 0.54)))
	for line in sm:
		var r2 := HBoxContainer.new()
		var l := label(line[0], 13)
		l.size_flags_horizontal = SIZE_EXPAND_FILL
		r2.add_child(l)
		r2.add_child(label(line[1], 13, Color(0.94, 0.79, 0.42)))
		t_summary.add_child(r2)


# ================= MÀN HÌNH GAME =================
func _build_play() -> void:
	play = full(Control.new())
	add_child(play)
	var root := full(VBoxContainer.new())
	root.add_theme_constant_override("separation", 0)
	play.add_child(root)

	# ---- thanh trên: đợt + thanh tiến độ 30 đợt | pha | linh thạch, linh mạch | ⚙
	var hp := PanelContainer.new()
	var hsb := box(Color(0.055, 0.047, 0.035), C_LINE, 0, 0, 10)
	hsb.border_width_bottom = 1
	hsb.content_margin_left = 18
	hsb.content_margin_right = 18
	hp.add_theme_stylebox_override("panel", hsb)
	root.add_child(hp)
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 16)
	hp.add_child(hdr)
	var seal := PanelContainer.new()
	seal.add_theme_stylebox_override("panel", box(C_RED, C_RED, 0, 8, 6))
	seal.add_child(label("劫", 26, Color(0.96, 0.9, 0.81)))
	seal.size_flags_vertical = SIZE_SHRINK_CENTER
	hdr.add_child(seal)
	var wcol := VBoxContainer.new()
	wcol.add_theme_constant_override("separation", 5)
	wcol.size_flags_vertical = SIZE_SHRINK_CENTER
	hdr.add_child(wcol)
	p_wave = label("", 20, C_TEXT)
	wcol.add_child(p_wave)
	p_track = HBoxContainer.new()
	p_track.add_theme_constant_override("separation", 2)
	wcol.add_child(p_track)
	var sp1 := Control.new()
	sp1.size_flags_horizontal = SIZE_EXPAND_FILL
	hdr.add_child(sp1)
	p_phase = label("", 13, C_GOLD)
	p_phase.size_flags_vertical = SIZE_SHRINK_CENTER
	p_phase.custom_minimum_size.x = 210 # rộng cố định: đồng hồ trận đổi số không làm cụm tài nguyên rung ngang
	p_phase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_child(p_phase)
	var sp2 := Control.new()
	sp2.size_flags_horizontal = SIZE_EXPAND_FILL
	hdr.add_child(sp2)
	var res := HBoxContainer.new()
	res.add_theme_constant_override("separation", 10)
	res.size_flags_vertical = SIZE_SHRINK_CENTER
	hdr.add_child(res)
	p_relics = label("", 12, C_GOLD)
	p_relics.custom_minimum_size.x = 0
	p_relics.size_flags_vertical = SIZE_SHRINK_CENTER
	p_relics.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	p_relics.mouse_filter = MOUSE_FILTER_STOP
	res.add_child(p_relics)
	var cs := _res_chip(res, "res://assets/icons/resources/linh_thach.png", "Linh thạch")
	p_stones = label("", 22)
	p_stones.tooltip_text = "Linh thạch: tiền duy nhất trong ván"
	p_stones.mouse_filter = MOUSE_FILTER_STOP
	cs.add_child(p_stones)
	var cv := _res_chip(res, "res://assets/icons/resources/linh_mach.png", "Linh mạch")
	var vrow := HBoxContainer.new()
	vrow.add_theme_constant_override("separation", 8)
	cv.add_child(vrow)
	p_veins = label("", 22)
	p_veins.pivot_offset = Vector2(12, 12)
	vrow.add_child(p_veins)
	p_vein_bar = ProgressBar.new()
	p_vein_bar.show_percentage = false
	p_vein_bar.custom_minimum_size = Vector2(120, 9)
	p_vein_bar.size_flags_vertical = SIZE_SHRINK_CENTER
	p_vein_bar.add_theme_stylebox_override("background", box(Color(0.23, 0.12, 0.1), Color(0, 0, 0, 0), 0, 5, 0))
	p_vein_bar.add_theme_stylebox_override("fill", box(Color(0.86, 0.32, 0.25), Color(0, 0, 0, 0), 0, 5, 0))
	vrow.add_child(p_vein_bar)
	gear = MenuButton.new()
	gear.text = "⚙"
	gear.add_theme_font_size_override("font_size", 20)
	gear.size_flags_vertical = SIZE_SHRINK_CENTER
	var pm := gear.get_popup()
	pm.add_item(_mute_text(), 0)
	pm.add_item("Về màn chính (bỏ ván)", 1)
	pm.id_pressed.connect(func(id):
		if id == 0:
			_toggle_mute()
		elif id == 1:
			_abandon_run())
	hdr.add_child(gear)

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
	bpc.add_theme_stylebox_override("panel", box(C_PANEL, C_LINE, 1, 12, 14))
	left_wrap.add_child(bpc)
	var bp := VBoxContainer.new()
	bp.add_theme_constant_override("separation", 8)
	bpc.add_child(bp)
	# tiêu đề + nút "!" nhỏ ở góc phải: bấm (hoặc rê chuột) để xem tỉ lệ chiêu mộ
	var bhead := HBoxContainer.new()
	bp.add_child(bhead)
	var bt := heading("Cửu Cung Bàn", 19)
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
	# nút xoay lại từng cột (miễn phí, 1 lần mỗi đợt)
	var arrows := HBoxContainer.new()
	arrows.add_theme_constant_override("separation", CELL_GAP)
	bp.add_child(arrows)
	for c in 3:
		var ab := btn("↻ Cột %d" % (c + 1), do_respin.bind(c))
		ab.custom_minimum_size = Vector2(CELL_W, 28)
		ab.add_theme_font_size_override("font_size", 12)
		ab.add_theme_color_override("font_color", C_GOLD)
		ab.focus_mode = Control.FOCUS_NONE
		ab.tooltip_text = "Xoay lại cột này (miễn phí, 1 lần mỗi đợt)"
		arrows.add_child(ab)
		respin_btns.append(ab)
	board_grid = GridContainer.new()
	board_grid.columns = 3
	board_grid.add_theme_constant_override("h_separation", CELL_GAP)
	board_grid.add_theme_constant_override("v_separation", CELL_GAP)
	bp.add_child(board_grid)
	for i in 9:
		var pc := PanelContainer.new()
		pc.custom_minimum_size = Vector2(CELL_W, CELL_H)
		pc.add_theme_stylebox_override("panel", box(C_PANEL2, C_LINE, 1, 10, 4))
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
		var tr := texrect(VK.SYM_TEX["tap"], SYM_SZ)
		tr.anchor_left = 0.5
		tr.anchor_right = 0.5
		tr.offset_left = -SYM_SZ / 2.0
		tr.offset_right = SYM_SZ / 2.0
		tr.offset_top = REST_Y
		tr.offset_bottom = REST_Y + SYM_SZ
		tr.pivot_offset = Vector2(SYM_SZ / 2.0, SYM_SZ / 2.0)
		holder.add_child(tr)
		var l := label("", 10, Color(0.95, 0.9, 0.82))
		l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.03, 0.95))
		l.add_theme_constant_override("outline_size", 4) # tên môn đè lên đáy biểu tượng
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.anchor_right = 1.0
		l.anchor_top = 1.0
		l.anchor_bottom = 1.0
		l.offset_top = -14
		holder.add_child(l)
		board_grid.add_child(pc)
		cells.append({"pc": pc, "tr": tr, "lbl": l, "glow": glow})
	var bsp := Control.new()
	bsp.size_flags_vertical = SIZE_EXPAND_FILL
	bp.add_child(bsp)
	spin_btn = primary(btn("", do_spin), Color(0.6, 0.19, 0.14), Color(0.98, 0.93, 0.85))
	spin_btn.custom_minimum_size.y = 56
	spin_btn.add_theme_font_size_override("font_size", 18)
	bp.add_child(spin_btn)
	left_lock = full(PanelContainer.new())
	left_lock.add_theme_stylebox_override("panel", box(Color(0.067, 0.055, 0.047, 0.72), Color(0, 0, 0, 0), 0, 12, 20))
	left_lock.mouse_filter = MOUSE_FILTER_STOP
	var ll := label("Đang giao chiến\nBàn quay mở lại khi hết đợt.", 14, Color(0.94, 0.79, 0.42))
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
	wave_strip = HBoxContainer.new()
	wave_strip.add_theme_constant_override("separation", 8)
	wave_strip.custom_minimum_size.y = 54
	center.add_child(wave_strip)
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
	bview.unit_placed.connect(_on_place)
	bview.unit_merged.connect(_on_merge)
	field_wrap.add_child(bview)
	# thẻ chi tiết đệ tử đang chọn: nổi ở góc trên trái sân (vùng trời), chỉ lúc chuẩn bị
	detail_pop = PanelContainer.new()
	var dsb := box(Color(0.075, 0.062, 0.047, 0.95), C_GOLD, 1, 12, 12)
	dsb.shadow_color = Color(0, 0, 0, 0.45)
	dsb.shadow_size = 10
	detail_pop.add_theme_stylebox_override("panel", dsb)
	detail_pop.mouse_filter = MOUSE_FILTER_STOP
	detail_pop.visible = false
	field_wrap.add_child(detail_pop)
	bar_box = HBoxContainer.new()
	bar_box.add_theme_constant_override("separation", 14)
	detail_pop.add_child(bar_box)
	# nút nổi ở góc dưới phải sân: Vào trận (chuẩn bị) / tốc độ (giao chiến); hết đợt tự chuyển
	field_btns = HBoxContainer.new()
	field_btns.add_theme_constant_override("separation", 6)
	field_btns.mouse_filter = MOUSE_FILTER_IGNORE
	field_wrap.add_child(field_btns)
	btn_go = primary(btn("⚔  Vào trận", start_battle), Color(0.9, 0.7, 0.32))
	btn_go.custom_minimum_size = Vector2(176, 56)
	btn_go.add_theme_font_size_override("font_size", 20)
	btn_go.tooltip_text = "Vào trận"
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
	var skb := btn("Bỏ qua ⏭", func(): bview.skip())
	skb.custom_minimum_size = Vector2(0, 42)
	skb.focus_mode = FOCUS_NONE
	speed_box.add_child(skb)

	# ---- dock dưới: Đội hình | Phường Thị (chuẩn bị) / Diễn biến (giao chiến)
	var dm := MarginContainer.new()
	for s in ["left", "right", "bottom"]:
		dm.add_theme_constant_override("margin_" + s, 12)
	root.add_child(dm)
	var dock := PanelContainer.new()
	dock.custom_minimum_size.y = DOCK_H
	dock.add_theme_stylebox_override("panel", box(C_PANEL, C_LINE, 1, 12, 12))
	dm.add_child(dock)
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 14)
	dock.add_child(dh)
	var rsec := VBoxContainer.new()
	rsec.add_theme_constant_override("separation", 6)
	rsec.size_flags_horizontal = SIZE_EXPAND_FILL
	rsec.size_flags_stretch_ratio = 0.9
	dh.add_child(rsec)
	var rhead := HBoxContainer.new()
	rhead.add_theme_constant_override("separation", 10)
	rsec.add_child(rhead)
	rhead.add_child(heading("Đội hình", 18))
	roster_hint = label("", 12, Color(0.66, 0.6, 0.54))
	roster_hint.size_flags_vertical = SIZE_SHRINK_CENTER
	roster_hint.size_flags_horizontal = SIZE_EXPAND_FILL
	roster_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	rhead.add_child(roster_hint)
	var rsc := ScrollContainer.new()
	rsc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rsc.size_flags_vertical = SIZE_EXPAND_FILL
	rsec.add_child(rsc)
	roster_row = HBoxContainer.new()
	roster_row.add_theme_constant_override("separation", 8)
	rsc.add_child(roster_row)
	dock_sep = VSeparator.new()
	dh.add_child(dock_sep)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	dh.add_child(right)
	# Phường Thị: 4 lá phù bày ngang
	shop_box = VBoxContainer.new()
	shop_box.add_theme_constant_override("separation", 6)
	shop_box.size_flags_vertical = SIZE_EXPAND_FILL
	right.add_child(shop_box)
	var shead := HBoxContainer.new()
	shead.add_theme_constant_override("separation", 8)
	shop_box.add_child(shead)
	shead.add_child(heading("Phường Thị", 18))
	var bag_l := label("Túi đan:", 12, Color(0.66, 0.6, 0.54))
	bag_l.size_flags_vertical = SIZE_SHRINK_CENTER
	shead.add_child(bag_l)
	bag_row = HBoxContainer.new()
	bag_row.add_theme_constant_override("separation", 4)
	bag_row.size_flags_horizontal = SIZE_EXPAND_FILL
	shead.add_child(bag_row)
	shop_refresh = btn("", func(): act(func(): G.shop.refresh(G)))
	shop_refresh.focus_mode = FOCUS_NONE
	shead.add_child(shop_refresh)
	shop_list = HBoxContainer.new()
	shop_list.add_theme_constant_override("separation", 8)
	shop_list.size_flags_vertical = SIZE_EXPAND_FILL
	shop_box.add_child(shop_list)


## Ô tài nguyên trên thanh trên: biểu tượng lớn + chú thích nhỏ; trả về cột chữ để gắn giá trị.
func _res_chip(parent: Control, icon_path: String, caption: String) -> VBoxContainer:
	var pc := PanelContainer.new()
	var sb := box(Color(0.1, 0.083, 0.063), Color(0.22, 0.18, 0.13), 1, 10, 6)
	sb.content_margin_left = 12
	sb.content_margin_right = 14
	pc.add_theme_stylebox_override("panel", sb)
	parent.add_child(pc)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	pc.add_child(h)
	var ic := texrect(icon_path, 22)
	ic.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(ic)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	h.add_child(v)
	v.add_child(label(caption, 11, Color(0.66, 0.6, 0.54)))
	return v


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
	# thẻ chi tiết: góc trên trái sân, rộng tối đa ~70% sân
	detail_pop.position = bview.position + Vector2(12, 12)
	detail_pop.custom_minimum_size.x = minf(PlayUI.FIELD_W * k * 0.7, 820.0)
	detail_pop.reset_size()


## Hiện đúng nút theo pha: chuẩn bị → Vào trận; giao chiến → tốc độ; hết đợt → không nút (tự chuyển).
func _sync_field_buttons() -> void:
	var b = bview.battle
	btn_go.visible = b == null
	speed_box.visible = b != null and b.over == ""
	_sync_speed()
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
		var ws: Vector2 = VK.wave_scale(G.wave)
		var cnt: String = "%d×" % grp.count if b == null else "còn %d/%d" % [grp.alive, grp.count]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.add_child(label("%s %s" % [cnt, d.n], 15))
		row.add_child(el_pill(grp.el, 12))
		row.add_child(label("khắc chế", 12, Color(0.75, 0.69, 0.6)))
		row.add_child(el_pill(VK.counter_of(grp.el), 12))
		var pc := _strip_card(VK.enemy_tex(grp.type), "☠ BOSS ĐỢT NÀY" if grp.boss else "YÊU TRIỀU ĐỢT NÀY", row, border, 2 if (mark != 0 or grp.boss) else 1)
		pc.tooltip_text = "%s · HP %d · tốc độ %.1f · sát thương %d\n%s" % [d.n, int(d.hp * ws.x), float(d.sp), int(d.dmg * ws.y), d.get("desc", "Yêu rải khắp sân, nhắm người đứng trước nhất.")]
		if b != null and grp.alive == 0:
			pc.modulate.a = 0.4
	# đợt sau (chỉ lúc chuẩn bị) và boss sắp tới (căn phải)
	var nx: Dictionary = PlayUI.wave_brief(G.wave + 1)
	if b == null and not nx.is_empty():
		var r2 := HBoxContainer.new()
		r2.add_theme_constant_override("separation", 6)
		r2.add_child(label(nx.text, 15))
		r2.add_child(el_pill(nx.el, 12))
		_strip_card(VK.enemy_tex(nx.type), "ĐỢT SAU", r2, C_LINE, 1).modulate.a = 0.85
	var bw: int = PlayUI.next_boss_wave(G.wave + 1)
	if bw > 0 and not groups.any(func(x): return x.boss):
		var sp := Control.new()
		sp.size_flags_horizontal = SIZE_EXPAND_FILL
		wave_strip.add_child(sp)
		var bg: Dictionary = PlayUI.wave_groups(bw).filter(func(x): return x.boss)[0]
		var r3 := label("%s · còn %d đợt" % [bg.name, bw - G.wave], 15, Color(1.0, 0.72, 0.64))
		_strip_card(VK.enemy_tex(bg.type), "BOSS ĐỢT %d" % bw, r3, Color(C_RED, 0.7), 1)


## Một thẻ trong dải dự báo: ảnh yêu + dòng chú thích nhỏ + nội dung.
func _strip_card(tex_path: String, caption: String, content: Control, border: Color, bw: int) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := box(Color(0.09, 0.075, 0.058), border, bw, 10, 4)
	sb.content_margin_left = 6
	sb.content_margin_right = 14
	pc.add_theme_stylebox_override("panel", sb)
	pc.mouse_filter = MOUSE_FILTER_STOP
	wave_strip.add_child(pc)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	pc.add_child(h)
	h.add_child(texrect(tex_path, 42))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	v.add_child(label(caption, 10, Color(0.75, 0.69, 0.6)))
	v.add_child(content)
	return pc


## Dock dưới + thẻ chi tiết: chuẩn bị → Phường Thị, thẻ đệ tử đang chọn nổi trên sân; giao chiến → chỉ còn Đội hình.
func _render_bar() -> void:
	var b = bview.battle
	shop_box.get_parent().visible = b == null
	dock_sep.visible = b == null
	var u = G.get_unit(G.sel) if G.sel >= 0 and b == null else null
	detail_pop.visible = u != null
	if u != null:
		_render_bar_unit(u)
		# chữ tự xuống dòng đo chiều cao theo bề rộng tạm lúc mới dựng → thu lại sau khi bố cục xong
		detail_pop.reset_size()
		detail_pop.call_deferred("reset_size")
	_render_roster()


## Dòng chú thích cạnh "Đội hình" lúc giao chiến: hết đợt thì báo kết quả và linh thạch nhận được.
func _battle_hint(b) -> String:
	if b.over == "":
		return "máu cập nhật theo trận"
	var lose: bool = b.over == "lose"
	var msg: String = ("Thất thủ!" if G.veins <= 0 or G.wave == Game.WAVE_COUNT else "Đội hình gục ngã, −%d máu." % b.veins_lost) if lose else "Đợt %d đã bị đẩy lùi!" % G.wave
	var gain: int = G.wave_end_reward(b.over)
	if gain > 0:
		msg += "  +%d linh thạch" % gain
		if lose and G.loss_streak_bonus(G.loss_streak + 1) > 0:
			msg += " (gồm +%d gỡ thế)" % G.loss_streak_bonus(G.loss_streak + 1)
	return msg


## Thẻ chân dung đội hình ở dock dưới. Lúc giao chiến lấy máu từ bản ghi trong trận; bấm thẻ để chọn (chuẩn bị).
func _render_roster() -> void:
	clear(roster_row)
	var b = bview.battle
	roster_hint.text = PlayUI.team_summary(G).trim_prefix("Đội hình: ") if b == null else _battle_hint(b)
	for u in G.units:
		var f = null
		if b != null:
			for x in b.units:
				if x.u.id == u.id:
					f = x
		roster_row.add_child(_roster_card(u, f, b == null and G.sel == u.id))
	if G.units.is_empty():
		roster_row.add_child(label("Chưa có đệ tử. Bấm Chiêu mộ để nhận đệ tử.", 13, Color(0.66, 0.6, 0.54)))


func _roster_card(u, f, selected: bool) -> PanelContainer:
	var uid: int = u.id
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(118, 168)
	pc.clip_contents = true
	pc.add_theme_stylebox_override("panel", box(C_PANEL2, C_GOLD if selected else C_LINE, 2 if selected else 1, 10, 0))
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
	var rk := label(VK.REALMS[int(u.realm)], 10, Color(0.94, 0.79, 0.42))
	rk.add_theme_stylebox_override("normal", box(Color(0, 0, 0, 0.6), Color(0, 0, 0, 0), 0, 6, 2))
	top.add_child(rk)
	var fill := Control.new()
	fill.size_flags_vertical = SIZE_EXPAND_FILL
	fill.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_child(fill)
	# icon bị động: bản có hiệu ứng (cùng môn / ngũ hành) trước, tối đa Game.MAX_PASSIVES
	var ids: Array = u.skills.keys()
	ids.sort_custom(func(x, y): return int(Passives.effect_active(u, x)) > int(Passives.effect_active(u, y)))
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
			if not Passives.effect_active(u, id):
				tr.modulate = Color(1, 1, 1, 0.45)
			ir.add_child(tr)
	var nm := label(VK.SECT[u.sect].name, 13)
	nm.add_theme_font_override("font", get_theme_font("bold_font", "RichTextLabel"))
	v.add_child(nm)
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


func _render_bar_unit(u) -> void:
	clear(bar_box)
	var uid: int = u.id
	var s = VK.SECT[u.sect]
	# khối trái: luôn hiện
	var left := HBoxContainer.new()
	left.custom_minimum_size.x = 330
	left.add_theme_constant_override("separation", 10)
	bar_box.add_child(left)
	var por := portrait(u, 72)
	por.size_flags_vertical = SIZE_SHRINK_BEGIN
	left.add_child(por)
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
	# khối giữa: kĩ năng (hợp thành chỉ bằng kéo-thả trên sân)
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 6)
	bar_box.add_child(mid)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size.y = 58
	sc.size_flags_vertical = SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mid.add_child(sc)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 2)
	sc.add_child(body)
	_tab_skill(body, u)
	bar_box.add_child(VSeparator.new())
	# khối phải: hành động
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 170
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 6)
	bar_box.add_child(right)
	var tc := btn("Phế bỏ +%d ◆" % Game.discard_value(u), func():
		bview.summon_fx.show_unit(uid)
		act(func(): G.tan_cong(uid)))
	tc.add_theme_color_override("font_color", Color(0.96, 0.56, 0.5))
	right.add_child(tc)
	right.add_child(btn("✕ Đóng", func(): act(func(): G.sel = -1)))


## Một dòng kĩ năng: tên + mô tả ngắn (cắt), rê chuột xem đủ.
func _skill_line(parent: Control, text: String, tip: String, icon: Texture2D = null) -> void:
	var r := rich(text, 12)
	r.autowrap_mode = TextServer.AUTOWRAP_OFF # một dòng, dài thì cắt; mô tả đủ nằm trong tooltip
	r.clip_contents = true
	r.mouse_filter = MOUSE_FILTER_PASS
	r.tooltip_text = tip
	if icon != null:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_BEGIN
		row.add_theme_constant_override("separation", 6)
		row.tooltip_text = tip
		parent.add_child(row)
		var picture := TextureRect.new()
		picture.texture = icon
		picture.custom_minimum_size = Vector2(28, 28)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.mouse_filter = MOUSE_FILTER_IGNORE
		row.add_child(picture)
		r.size_flags_horizontal = SIZE_EXPAND_FILL
		r.size_flags_vertical = SIZE_SHRINK_CENTER
		parent = row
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
		_skill_line(body, "[b]%s Lv%d/%d[/b] [color=%s]— %s%s[/color]" % [Game.skill_name(id), lvl, VK.MAX_LV, MUTED, Game.passive_stat_text(id, lvl), extra], Passives.tooltip(id, lvl), Passives.icon(id))


func start_run() -> void:
	G = Game.new(randi() % 1000000, meta.mods())
	bview.game = G
	bview.battle = null
	bview.summon_fx.clear_all() # id đệ tử ván mới trùng ván cũ: bỏ trạng thái triệu hồi dở
	strip_key = ""
	track_key = ""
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


## Thanh tiến độ 30 đợt: đợt đã qua vàng, đợt hiện tại sáng, ô boss tròn (đỏ, vàng khi đã hạ); chỉ dựng lại khi đổi đợt.
func _render_track() -> void:
	var key := "%d|%s" % [G.wave, str(G.stats.bosses)]
	if key == track_key:
		return
	track_key = key
	clear(p_track)
	for t in PlayUI.wave_track(G.wave, G.stats.bosses):
		var cr := Panel.new()
		var col := Color(0.24, 0.2, 0.15)
		if t.state == "done":
			col = C_GOLD
		elif t.state == "cur":
			col = Color(1.0, 0.85, 0.5)
		if t.boss:
			cr.custom_minimum_size = Vector2(14, 14)
			var sb := box(C_GOLD if t.slain else Color(0.23, 0.1, 0.08), Color(1.0, 0.85, 0.5) if t.state == "cur" else C_RED, 2 if t.state == "cur" else 1, 7, 0)
			cr.add_theme_stylebox_override("panel", sb)
			cr.tooltip_text = "Boss đợt %d" % t.w + (" · đã hạ" if t.slain else "")
		else:
			cr.custom_minimum_size = Vector2(9, 6)
			cr.add_theme_stylebox_override("panel", box(col, col, 0, 2, 0))
		cr.size_flags_vertical = SIZE_SHRINK_CENTER
		p_track.add_child(cr)
		if t.boss and t.w < Game.WAVE_COUNT:
			var gap := Control.new()
			gap.custom_minimum_size.x = 5
			p_track.add_child(gap)


func _render_header() -> void:
	p_wave.text = "Đợt %d / %d   ·   Chương %s" % [G.wave, Game.WAVE_COUNT, ["I", "II", "III"][mini(2, (G.wave - 1) / 10)]]
	_render_track()
	var b = bview.battle
	if b == null:
		p_phase.text = "◇  CHUẨN BỊ"
	elif b.over != "":
		p_phase.text = "HẾT ĐỢT · %.1fs" % b.t
	else:
		p_phase.text = "⚔  GIAO CHIẾN · %.1fs" % b.t
	p_stones.text = "%d" % G.stones
	var v: int = maxi(0, G.veins)
	p_veins.text = "%d" % v
	p_vein_bar.max_value = G.vein_max
	p_vein_bar.value = v
	p_vein_bar.tooltip_text = "Linh mạch %d/%d" % [v, G.vein_max]
	var low := PlayUI.low_veins(v, G.vein_max)
	# màu/khung chỉ đặt lại khi đổi trạng thái (hàm này chạy mỗi khung lúc giao chiến)
	var style_key := "%s|%s" % [b != null, low]
	if style_key != hdr_style_key:
		hdr_style_key = style_key
		var pcol: Color = Color(0.91, 0.34, 0.29) if b != null else C_GOLD
		p_phase.add_theme_color_override("font_color", pcol)
		var psb := box(Color(C_RED, 0.16) if b != null else Color(C_GOLD, 0.08), C_RED if b != null else C_GOLD, 1, 16, 7)
		p_phase.add_theme_stylebox_override("normal", psb)
		p_veins.add_theme_color_override("font_color", Color(0.96, 0.56, 0.5) if low else C_TEXT)
	p_relics.text = " · ".join(G.shop.active.map(func(a): return _active_label(a)))
	p_relics.tooltip_text = "Phù đang hiệu lực:\n" + "\n".join(G.shop.active.map(func(a): return _active_label(a)))
	p_relics.custom_minimum_size.x = 0.0 if p_relics.text == "" else 240.0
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


const SHOP_ART = preload("res://assets/shop/items.png")
# Ô ảnh theo mã vật phẩm, đọc từ trái sang phải trên atlas.
const SHOP_ART_IDS := [
	"tu_linh_tran", "luyen_hu_dinh", "bat_quai_la_ban", "huyen_thiet_lenh", "thanh_moc_tam",
	"kiem_y_phu", "kim_cang_phu", "loi_an", "dan_huong_phu", "cuong_phong_phu",
	"huyet_chien_phu", "tu_khi_phu", "nhat_mon_phu", "hoi_linh_dan", "tay_tuy_dan",
	"cuong_bao_dan", "ho_the_dan", "de_tu_luyen_khi", "de_tu_tu_vi_3",
]
const SHOP_ART_X := [0, 300, 565, 835, 1120, 1402]
const SHOP_ART_Y := [0, 285, 565, 829, 1122]


func _shop_item_icon(id: String) -> Texture2D:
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
	clear(bag_row)
	var sh = G.shop
	shop_refresh.text = "Làm mới · %d◆" % sh.refresh_cost()
	shop_refresh.disabled = G.stones < sh.refresh_cost() or G.phase != "prep" or rolling
	for i in sh.slots.size():
		var s: Dictionary = sh.slots[i]
		var it: Dictionary = Shop.item(s.id)
		# lá phù: nền giấy, chữ mực, giá ở góc dưới
		var card := PanelContainer.new()
		card.size_flags_horizontal = SIZE_EXPAND_FILL
		card.size_flags_stretch_ratio = 1.0
		card.custom_minimum_size.x = 120
		card.add_theme_stylebox_override("panel", box(C_PAPER, Color(0.72, 0.6, 0.37), 1, 10, 10))
		card.tooltip_text = it.desc
		shop_list.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		card.add_child(v)
		var nm := label(it.name, 15, C_INK)
		nm.add_theme_font_override("font", get_theme_font("bold_font", "RichTextLabel"))
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(nm)
		var details := HBoxContainer.new()
		details.add_theme_constant_override("separation", 6)
		details.size_flags_vertical = SIZE_EXPAND_FILL
		details.mouse_filter = MOUSE_FILTER_IGNORE
		v.add_child(details)
		var art := TextureRect.new()
		art.texture = _shop_item_icon(it.id)
		art.custom_minimum_size = Vector2(38, 38)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.size_flags_vertical = SIZE_SHRINK_CENTER
		art.mouse_filter = MOUSE_FILTER_IGNORE
		details.add_child(art)
		var desc := rich("[color=#4a3b26]%s[/color]" % it.desc, 12)
		desc.mouse_filter = MOUSE_FILTER_PASS
		desc.size_flags_horizontal = SIZE_EXPAND_FILL
		desc.clip_contents = true
		details.add_child(desc)
		var foot := HBoxContainer.new()
		v.add_child(foot)
		var tag := ""
		if s.sect != "":
			tag = VK.SECT[s.sect].name
		if s.el != "":
			tag += ("" if tag == "" else " · ") + s.el
		var tl := label(tag, 11, Color(0.42, 0.34, 0.21))
		tl.size_flags_horizontal = SIZE_EXPAND_FILL
		tl.size_flags_vertical = SIZE_SHRINK_CENTER
		foot.add_child(tl)
		var idx: int = i
		var b := btn("Đã mua" if s.sold else "%d ◆" % int(it.price), func(): act(func(): G.shop.buy(G, idx)))
		primary(b, Color(0.17, 0.12, 0.07), Color(0.95, 0.8, 0.48))
		b.custom_minimum_size = Vector2(64, 30)
		b.focus_mode = FOCUS_NONE
		b.disabled = s.sold or not sh.can_buy(G, i) or rolling
		foot.add_child(b)
		if s.sold:
			card.modulate = Color(1, 1, 1, 0.45)
	if sh.bag.is_empty():
		bag_row.add_child(label("(trống)", 11, Color(0.5, 0.45, 0.4)))
	for i in sh.bag.size():
		var pit: Dictionary = Shop.item(sh.bag[i].id)
		var bi: int = i
		var pb := btn(pit.name, func(): act(func(): G.shop.use_pill(G, bi, G.sel)))
		pb.icon = _shop_item_icon(pit.id)
		pb.add_theme_constant_override("icon_max_width", 20)
		pb.tooltip_text = pit.desc + ("
Chọn một đệ tử trước khi dùng." if sh.pill_needs_target(i) else "")
		if sh.pill_blocked(G, i):
			pb.tooltip_text += "\nMáu tông môn đã đầy."
		pb.disabled = G.phase != "prep" or rolling or sh.pill_blocked(G, i) or (sh.pill_needs_target(i) and G.get_unit(G.sel) == null)
		bag_row.add_child(pb)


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
	odds_lbl.tooltip_text = "Tỉ lệ mỗi ô:\n  %s\n\nTrúng ≥1 đường mỗi lần chiêu mộ: ~%d%%\n(chưa tính combo, Khí vận)" % ["\n  ".join(parts), hit_pct]
	odds_box.text = "[color=%s][font_size=11]Tỉ lệ mỗi ô: %s\nTrúng ≥1 đường: ~%d%% (chưa tính combo, Khí vận)[/font_size][/color]" % [MUTED, " · ".join(parts), hit_pct]
	for rb in respin_btns:
		rb.disabled = rolling or in_battle or not G.can_respin()
	var cost: int = G.spin_cost()
	spin_btn.text = "Chiêu mộ · %s" % ("miễn phí" if cost == 0 else "%d linh thạch" % cost)
	spin_btn.disabled = G.stones < cost or in_battle or rolling
	btn_go.disabled = rolling # đang quay/rơi: chờ triệu hồi xong mới vào trận

	_render_shop()
	_render_bar()
	_render_overlay() # điểm chung mọi đường (hợp thành, kéo thả, đan dược, cửa hàng): đột phá Trúc Cơ mở bảng chọn


# ================= TỔNG KẾT =================
func _build_result() -> void:
	result_scr = full(Control.new())
	add_child(result_scr)
	r_bg = full(TextureRect.new())
	r_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	result_scr.add_child(r_bg)
	var dim := full(ColorRect.new())
	dim.color = Color(0.067, 0.055, 0.047, 0.72)
	result_scr.add_child(dim)
	var m := full(MarginContainer.new())
	for s in ["left", "right"]:
		m.add_theme_constant_override("margin_" + s, 64)
	for s in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 40)
	result_scr.add_child(m)
	r_box = VBoxContainer.new()
	r_box.add_theme_constant_override("separation", 22)
	m.add_child(r_box)


func render_result() -> void:
	var win: bool = G.result == "win"
	r_bg.texture = VK.tex(VK.BG_WIN if win else VK.BG_LOSE)
	clear(r_box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 24)
	r_box.add_child(head)
	var seal := PanelContainer.new()
	seal.add_theme_stylebox_override("panel", box(Color(0, 0, 0, 0), C_RED, 4, 10, 12))
	seal.add_child(label("胜" if win else "败", 64, C_RED))
	head.add_child(seal)
	var hv := VBoxContainer.new()
	hv.size_flags_vertical = SIZE_SHRINK_CENTER
	head.add_child(hv)
	var cleared: int = Game.WAVE_COUNT if win else G.wave - 1
	hv.add_child(label("VƯỢT %d/%d ĐỢT · HẠ %d BOSS · %s" % [cleared, Game.WAVE_COUNT, G.stats.bosses.size(), "CHIẾN THẮNG" if win else "THẤT THỦ"], 13, Color(0.66, 0.6, 0.54)))
	hv.add_child(heading("Tông môn trụ vững" if win else "Thất thủ", 40))
	var sub_txt: String = "Yêu triều tràn qua sơn môn ở đợt %d." % G.wave
	if win:
		var last_boss: String = VK.WAVES[Game.WAVE_COUNT - 1][0][0]
		sub_txt = "%s đã bị hạ. Linh mạch còn %d / %d." % [VK.ENEMY[last_boss].n, maxi(0, G.veins), G.vein_max]
	hv.add_child(label(sub_txt, 15, Color(0.85, 0.8, 0.72)))

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 18)
	r_box.add_child(cols)
	var st = G.stats
	var tot: int = maxi(1, st.khac + st.bi + st.neu)
	var p1 := panel(cols, "Xếp đội theo ngũ hành", true)
	p1.get_parent().size_flags_horizontal = SIZE_EXPAND_FILL
	p1.add_child(rich("[font_size=40][color=%s]%d%%[/color][/font_size] đòn đánh là đòn khắc" % [GOOD, roundi(100.0 * st.khac / tot)], 13))
	p1.add_child(rich("[color=%s]Khắc ×1,3[/color]  %d%%\nThường  %d%%\n[color=%s]Bị khắc ×0,8[/color]  %d%%" % [GOOD, roundi(100.0 * st.khac / tot), roundi(100.0 * st.neu / tot), BAD, roundi(100.0 * st.bi / tot)], 13))
	var sp = st.spend
	var p2 := panel(cols, "Hợp thành & tu luyện", true)
	p2.get_parent().size_flags_horizontal = SIZE_EXPAND_FILL
	p2.add_child(rich("[font_size=40]%d[/font_size] lần hợp thành" % st.merges, 13))
	p2.add_child(rich("Kết Đan: %s" % (", ".join(st.ket_dan) if not st.ket_dan.is_empty() else "—"), 13))
	var p3 := panel(cols, "Đội hình cuối", true)
	p3.get_parent().size_flags_horizontal = SIZE_EXPAND_FILL
	for u in G.on_field():
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		h.add_child(portrait(u, 46))
		var sk_list := []
		for sk in u.skills:
			sk_list.append("%s Lv%d" % [Game.skill_name(sk), int(u.skills[sk])])
		var extra: String = ", ".join(sk_list) if not sk_list.is_empty() else "—"
		h.add_child(rich("[b]%s · %s[/b]\n[color=%s][font_size=11]%s · %s[/font_size][/color]" % [VK.SECT[u.sect].name, Game.realm_name(u), GOLD if u.realm == 2 else MUTED, u.el, extra], 13))
		p3.add_child(h)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 30)
	r_box.add_child(foot)
	foot.add_child(rich("[font_size=24][b]%d[/b][/font_size]\n[color=%s]lần chiêu mộ[/color]" % [st.spins, MUTED], 12))
	foot.add_child(rich("[font_size=24][b]%d[/b][/font_size]\n[color=%s]đệ tử chiêu mộ[/color]" % [st.recruited, MUTED], 12))
	var spc := Control.new()
	spc.size_flags_horizontal = SIZE_EXPAND_FILL
	foot.add_child(spc)
	var dv := PanelContainer.new()
	dv.add_theme_stylebox_override("panel", box(Color(0.16, 0.125, 0.086), Color(0.42, 0.29, 0.13), 1, 10, 12))
	dv.size_flags_vertical = SIZE_SHRINK_CENTER
	foot.add_child(dv)
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 12)
	dv.add_child(dh)
	dh.add_child(texrect(VK.ICON_DAO_VAN, 44))
	var dvl := rich("[font_size=28][color=#f0c96a][b]+%d[/b][/color][/font_size]\nĐạo Vận" % G.dao_van_earned, 12)
	dvl.autowrap_mode = TextServer.AUTOWRAP_OFF
	dvl.size_flags_horizontal = SIZE_SHRINK_BEGIN
	dh.add_child(dvl)
	var br := []
	for b in G.dao_van_breakdown:
		br.append("%s +%d" % [b[0], b[1]])
	var bl := label("\n".join(br), 11, Color(0.66, 0.6, 0.54))
	dh.add_child(bl)
	var back := primary(btn("Về màn hình chính  →", func():
		G = null
		bview.game = null
		show_screen("home")))
	back.custom_minimum_size = Vector2(230, 52)
	back.size_flags_vertical = SIZE_SHRINK_CENTER
	foot.add_child(back)


# ================= OVERLAY (chọn pháp bảo) =================
func _build_overlay() -> void:
	overlay = full(Control.new())
	overlay.visible = false
	add_child(overlay)
	var dim := full(ColorRect.new())
	dim.color = Color(0, 0, 0, 0.65)
	overlay.add_child(dim)
	var cc := full(CenterContainer.new())
	overlay.add_child(cc)
	var mp := PanelContainer.new()
	mp.add_theme_stylebox_override("panel", box(C_PANEL, C_GOLD, 1, 12, 20))
	mp.custom_minimum_size.x = 540
	cc.add_child(mp)
	modal_box = VBoxContainer.new()
	modal_box.add_theme_constant_override("separation", 8)
	mp.add_child(modal_box)


## Bảng chọn bị động: Trúc Cơ (`choice`) trước, rồi giữ/thay khi đã đủ bị động (`swap`); hiện lần lượt từng đệ tử,
## không hiện khi đang quay/trong trận.
func _render_overlay() -> void:
	clear(modal_box)
	overlay.visible = false
	if G == null or screen != "play" or G.phase != "prep" or bview.battle != null or rolling:
		return
	var ids: Array = G.pending_choice_ids()
	if ids.is_empty():
		return
	var uid: int = ids[0]
	var u = G.get_unit(uid)
	overlay.visible = true
	if u.choice.is_empty():
		_render_swap(u)
		return
	modal_box.add_child(heading("%s %s đột phá Trúc Cơ: chọn 1 bị động" % [VK.SECT[u.sect].name, u.el], 18))
	for sid in u.choice:
		var skill_id: String = sid
		var p: Dictionary = VK.PASSIVES[skill_id]
		var tag: String = "Ngũ hành " + String(p.element) if p.tier == "truc_co_hanh" else "Môn " + String(VK.SECT[u.sect].short)
		var label := "%s  [%s]\n%s" % [p.name, tag, Passives.stat_text(skill_id, 1)]
		var b := btn(label, func():
			G.choose_passive(uid, skill_id)
			sfx.play("unlock")
			render_play()) # render_play tự gọi _render_overlay: đóng hộp thoại hoặc sang đệ tử kế
		b.icon = Passives.icon(skill_id)
		b.add_theme_constant_override("icon_max_width", 38)
		b.add_theme_constant_override("h_separation", 8)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = SIZE_FILL
		b.custom_minimum_size.y = 56
		modal_box.add_child(b)


## Nút một bị động trong bảng chọn (icon, tên, cấp, chỉ số).
func _passive_btn(id: String, lv: int, title: String, cb: Callable) -> Button:
	var b := btn("%s
%s Lv%d · %s" % [title, Game.skill_name(id), lv, Passives.stat_text(id, lv)], cb)
	b.icon = Passives.icon(id)
	b.tooltip_text = Passives.tooltip(id, lv)
	b.add_theme_constant_override("icon_max_width", 38)
	b.add_theme_constant_override("h_separation", 8)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = SIZE_FILL
	b.custom_minimum_size.y = 56
	return b


## Đã đủ Game.MAX_PASSIVES bị động mà có bị động mới: giữ nguyên, hoặc chọn 1 bị động cũ để thay.
func _render_swap(u) -> void:
	var uid: int = u.id
	var e: Array = u.swap[0]
	var new_id: String = e[0]
	var new_lv: int = int(e[1])
	modal_box.add_child(heading("%s %s đã đủ %d bị động" % [VK.SECT[u.sect].name, u.el, Game.MAX_PASSIVES], 18))
	var nb := _passive_btn(new_id, new_lv, "Bị động mới", func(): pass)
	nb.disabled = true
	nb.focus_mode = Control.FOCUS_NONE
	modal_box.add_child(nb)
	var keep := btn("Giữ bị động hiện có (bỏ %s)" % Game.skill_name(new_id), func():
		G.resolve_swap(uid, "")
		render_play())
	keep.custom_minimum_size.y = 40
	modal_box.add_child(keep)
	modal_box.add_child(label("Hoặc thay một bị động đang có bằng %s Lv%d:" % [Game.skill_name(new_id), new_lv], 13, Color(0.75, 0.7, 0.62)))
	for sid in u.skills:
		var old_id: String = sid
		var note := "" if Passives.effect_active(u, old_id) else " (bản chung)"
		modal_box.add_child(_passive_btn(old_id, mini(VK.MAX_LV, int(u.skills[old_id])), "Thay" + note, func():
			G.resolve_swap(uid, old_id)
			sfx.play("unlock")
			render_play()))


# ================= HIỆU ỨNG CHIÊU MỘ =================
func _update_cells() -> void:
	for i in 9:
		var c: Dictionary = cells[i]
		var s: String = G.grid[i] if not G.grid.is_empty() else ""
		var hit: bool = not G.grid.is_empty() and G.hit_cells.has(i)
		c.pc.add_theme_stylebox_override("panel", box(Color(0.2, 0.16, 0.1) if hit else C_PANEL2, C_GOLD if hit else C_LINE, 2 if hit else 1, 8, 4))
		c.tr.texture = VK.tex(VK.SYM_TEX[s]) if s != "" else null
		c.tr.modulate = Color.WHITE
		c.tr.scale = Vector2.ONE
		c.tr.position.y = REST_Y
		c.lbl.text = VK.SYM[s] if s != "" else "?"
		c.lbl.add_theme_color_override("font_color", Color(0.95, 0.9, 0.82))
		c.glow.modulate = Color(1, 1, 1, 0.5 if hit else 0.0)


func do_spin() -> void:
	if rolling or G == null or G.phase != "prep":
		return
	if G.stones < G.spin_cost():
		act(G.spin)
		return
	var units_before: int = G.units.size()
	var locked_idx: int = -1 # Định quẻ (khoá cung) đã bỏ
	G.spin()
	roll_info = {"steps": G.steps.duplicate(true), "new_units": G.units.slice(units_before), "locked": locked_idx}
	for nu in roll_info.new_units:
		bview.summon_fx.hide_unit(nu.id) # ẩn tới khi đường trúng sáng lên
	rolling = true
	_render_shop() # khoá nút Mua / Làm mới / Dùng đan khi bàn đang quay
	roll_t = 0.0
	roll_tick = 0.0
	roll_stop = []
	roll_done = []
	for i in 9:
		roll_stop.append(0.45 + float(i % 3) * 0.2 + float(i / 3) * 0.06)
		roll_done.append(i == locked_idx) # cung đã khoá đứng yên
		cells[i].glow.modulate = Color(1, 1, 1, 0)
		cells[i].pc.add_theme_stylebox_override("panel", box(C_PANEL2, C_GOLD if i == locked_idx else C_LINE, 2 if i == locked_idx else 1, 8, 4))
	if locked_idx >= 0:
		_set_cell(locked_idx, roll_info.steps[0].grid[locked_idx])
	spin_btn.disabled = true
	btn_go.disabled = true
	_render_header()


## Xoay lại cột c: chỉ 3 ô của cột đó quay, các ô khác đứng yên; sau đó chạy chuỗi rơi như chiêu mộ.
func do_respin(c: int) -> void:
	if rolling or G == null or not G.can_respin() or bview.battle != null:
		return
	var units_before: int = G.units.size()
	G.respin_col(c)
	roll_info = {"steps": G.steps.duplicate(true), "new_units": G.units.slice(units_before), "locked": -1}
	for nu in roll_info.new_units:
		bview.summon_fx.hide_unit(nu.id)
	rolling = true
	_render_shop()
	roll_t = 0.0
	roll_tick = 0.0
	roll_stop = []
	roll_done = []
	for i in 9:
		var mine: bool = i % 3 == c
		roll_stop.append(0.35 + float(i / 3) * 0.12)
		roll_done.append(not mine)
		cells[i].glow.modulate = Color(1, 1, 1, 0)
		cells[i].pc.add_theme_stylebox_override("panel", box(C_PANEL2, C_LINE, 1, 8, 4))
		if not mine:
			_set_cell(i, roll_info.steps[0].grid[i])
			cells[i].tr.modulate = Color.WHITE
	spin_btn.disabled = true
	btn_go.disabled = true
	for rb in respin_btns:
		rb.disabled = true
	_render_header()


func _set_cell(i: int, s: String) -> void:
	cells[i].tr.texture = VK.tex(VK.SYM_TEX[s])
	cells[i].lbl.text = VK.SYM[s]


func _roll_process(dt: float) -> void:
	roll_t += dt
	roll_tick += dt
	var syms := ["the", "kiem", "loi", "dan", "tap"]
	var flip := roll_tick >= 0.055
	if flip:
		roll_tick = 0.0
		sfx.play("tick", randf_range(0.9, 1.2))
	var all_done := true
	for i in 9:
		if roll_done[i]:
			continue
		if roll_t >= roll_stop[i]:
			roll_done[i] = true
			_set_cell(i, roll_info.steps[0].grid[i])
			var tr: TextureRect = cells[i].tr
			tr.modulate = Color.WHITE
			tr.pivot_offset = tr.size / 2.0
			tr.scale = Vector2(1.35, 1.35)
			create_tween().tween_property(tr, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			sfx.play("stop", randf_range(0.95, 1.1))
		else:
			all_done = false
			if flip:
				_set_cell(i, syms[randi() % syms.size()])
				cells[i].tr.modulate = Color(1, 1, 1, 0.7)
	if all_done:
		roll_t = -999.0 # dừng nhánh quay, chuyển sang chuỗi rơi
		_play_cascade()


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


## Chuỗi hiệu ứng sau khi quay: sáng ô của đường trúng (hàng, cột, chéo) → vỡ → rơi theo cột, ô mới rơi vào → xét combo.
func _play_cascade() -> void:
	var steps: Array = roll_info.steps
	var run_g = G # chuỗi rơi gắn với ván này: bỏ ván / ván mới giữa chừng thì dừng
	for si in steps.size():
		var st: Dictionary = steps[si]
		var hits: Array = st.hits # chỉ số đường trúng (hàng, cột, chéo)
		var hcells: Array = st.cells # các ô thuộc những đường đó
		if hits.is_empty():
			if si == 0:
				sfx.play("miss")
				_banner("Trượt", Color(0.75, 0.69, 0.6), 22)
			break
		# 1. sáng các ô của đường trúng
		for i in hcells:
			var c: int = i % 3
			var cell: Dictionary = cells[i]
			cell.pc.add_theme_stylebox_override("panel", box(Color(0.2, 0.16, 0.1), C_GOLD, 2, 8, 4))
			var g: TextureRect = cell.glow
			var tw := create_tween()
			tw.set_loops(2)
			tw.tween_property(g, "modulate:a", 1.0, 0.14)
			tw.tween_property(g, "modulate:a", 0.5, 0.16)
			var tr: TextureRect = cell.tr
			var tb := create_tween()
			tb.tween_interval(c * 0.05)
			tb.tween_property(tr, "scale", Vector2(1.3, 1.3), 0.1)
			tb.tween_property(tr, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK)
		# triệu hồi: đốm sáng bay từ ô giữa của đường trúng xuống chỗ đứng của đệ tử mới
		var to_field: Transform2D = bview.get_global_transform().affine_inverse()
		for k in st.recruit_ids.size():
			var nu = run_g.get_unit(int(st.recruit_ids[k]))
			if nu == null or bview.battle != null:
				continue
			# mỗi đường trúng ra 1 đệ tử, cùng thứ tự với hits → đệ tử thứ k bay ra từ đường thứ k
			var line: Array = Game.LINES[hits[mini(k, hits.size() - 1)]]
			var from: Vector2 = to_field * cells[line[1]].pc.get_global_rect().get_center()
			bview.summon_fx.spawn(nu.id, nu.el, float(nu.pos), float(nu.row), from)
		# gộp theo môn: "Chiêu mộ 2 Kiếm tu, Lôi phù sư!"
		var per_sect := {}
		var order := []
		for s in st.recruits:
			if not per_sect.has(s):
				order.append(s)
			per_sect[s] = int(per_sect.get(s, 0)) + 1
		var names := []
		for s in order:
			names.append(("%d %s" % [per_sect[s], VK.SECT[s].name]) if int(per_sect[s]) > 1 else VK.SECT[s].name)
		var txt: String = ("Chiêu mộ %s!" % ", ".join(names)) if not names.is_empty() else ("Trúng %d đường" % hits.size())
		var tam_tai: bool = hits.size() >= Game.TAM_TAI_LINES
		if tam_tai:
			txt = "TAM TÀI HỘI TỤ! %d đường" % hits.size()
			sfx.play("tam_tai")
		else:
			sfx.play("hit_row", 1.0 + 0.12 * si)
		if si > 0:
			txt = "COMBO ×%d!  %s" % [si + 1, txt]
		_banner(txt, Color(1, 0.85, 0.45) if si > 0 or tam_tai else Color(0.94, 0.79, 0.42), 30 if si > 0 else 26)
		await _wait(0.65)
		if G != run_g:
			return
		if si == steps.size() - 1:
			break # đã tới giới hạn combo: hàng trúng cuối cùng giữ nguyên trên bàn
		# 2. vỡ
		sfx.play("pop")
		for i in hcells:
			var cell: Dictionary = cells[i]
			var tr: TextureRect = cell.tr
			var tw := create_tween()
			tw.set_parallel(true)
			tw.tween_property(tr, "scale", Vector2(1.5, 1.5), 0.08)
			tw.chain().tween_property(tr, "scale", Vector2.ZERO, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw.tween_property(tr, "modulate:a", 0.0, 0.2)
			create_tween().tween_property(cell.glow, "modulate:a", 0.0, 0.2)
		await _wait(0.26)
		if G != run_g:
			return
		# 3. rơi theo từng cột: ô còn lại dồn xuống, ô mới rơi vào từ trên
		var next_grid: Array = steps[si + 1].grid
		for c in 3:
			var surv := [] # hàng (từ trên xuống) của các ô còn lại trong cột
			for r in 3:
				if not hcells.has(r * 3 + c):
					surv.append(r)
			var nnew: int = 3 - surv.size()
			for r in 3:
				var i := r * 3 + c
				var cell: Dictionary = cells[i]
				cell.pc.add_theme_stylebox_override("panel", box(C_PANEL2, C_LINE, 1, 8, 4))
				_set_cell(i, next_grid[i])
				var tr: TextureRect = cell.tr
				tr.scale = Vector2.ONE
				var is_new := r < nnew
				var drop: int = nnew if is_new else r - int(surv[r - nnew])
				tr.modulate = Color(1, 1, 1, 0.0 if is_new else 1.0)
				if drop == 0:
					continue
				tr.position.y = REST_Y - drop * PITCH
				var tw := create_tween()
				tw.set_parallel(true)
				tw.tween_property(tr, "position:y", REST_Y, 0.38 + c * 0.04).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
				if is_new:
					tw.tween_property(tr, "modulate:a", 1.0, 0.18)
		get_tree().create_timer(0.3).timeout.connect(func(): sfx.play("stop", 0.8))
		await _wait(0.5)
		if G != run_g:
			return
	rolling = false
	roll_t = 0.0
	render_play()


func _banner(text: String, col: Color, fs: int) -> void:
	board_banner.text = text
	board_banner.add_theme_font_size_override("font_size", fs)
	board_banner.add_theme_color_override("font_color", col)
	var gr: Rect2 = board_grid.get_global_rect()
	var w := maxf(340.0, gr.size.x + 60.0)
	board_banner.size = Vector2(w, 48)
	board_banner.pivot_offset = Vector2(w / 2.0, 24)
	board_banner.global_position = gr.get_center() - Vector2(w / 2.0, 24)
	board_banner.scale = Vector2(0.6, 0.6)
	board_banner.modulate = Color(1, 1, 1, 0)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(board_banner, "modulate:a", 1.0, 0.15)
	tw.tween_property(board_banner, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(0.9)
	tw.chain().tween_property(board_banner, "modulate:a", 0.0, 0.4)


# ================= KÉO-THẢ =================
func _on_place(uid: int, p: float, row := 1.0) -> void:
	bview.summon_fx.show_unit(uid)
	var before := {}
	for u in G.units:
		before[u.id] = Vector2(u.pos, u.row)
	act(func(): G.place(uid, p, row))
	if G == null:
		return
	for u in G.units: # người bị đổi chỗ (đang triệu hồi dở) cũng hiện đủ ngay
		if before.get(u.id, Vector2(u.pos, u.row)) != Vector2(u.pos, u.row):
			bview.summon_fx.show_unit(u.id)


func _on_merge(target_id: int, donor_id: int) -> void:
	if G == null or not G.can_merge(target_id, donor_id):
		return
	var t = G.get_unit(target_id)
	var old_realm: int = t.realm
	bview.summon_fx.show_unit(target_id) # hợp thành giữa lúc triệu hồi: hiện đủ ngay
	bview.summon_fx.show_unit(donor_id)
	G.merge(target_id, donor_id)
	render_play()
	if t.realm > old_realm:
		sfx.play("tam_tai")
		var extra_txt: String = " · " + VK.SECT[t.sect].active.name if t.realm == 1 else ""
		_field_banner("%s đột phá %s!%s" % [VK.SECT[t.sect].name, VK.REALMS[t.realm], extra_txt], Color(1, 0.85, 0.45))
	else:
		sfx.play("unlock")
		_field_banner("Hợp thành! %s %s" % [VK.SECT[t.sect].name, Game.realm_name(t)], Color(0.94, 0.79, 0.42))


func _field_banner(text: String, col: Color) -> void:
	bview.show_banner(text, col, 1.6)


func _mute_button() -> Button:
	var b := btn("", _toggle_mute)
	b.text = _mute_text()
	mute_btns.append(b)
	return b


func _toggle_mute() -> void:
	sfx.muted = not sfx.muted
	for x in mute_btns:
		x.text = _mute_text()
	if gear != null: # mục âm thanh trong menu ⚙ của màn chơi
		gear.get_popup().set_item_text(0, _mute_text())


func _mute_text() -> String:
	return "Âm thanh: Tắt" if sfx.muted else "Âm thanh: Bật"
