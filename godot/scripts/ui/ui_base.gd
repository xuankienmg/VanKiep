extends Control
## Nền giao diện: hằng, trạng thái dùng chung, theme, hàm dựng control, chuyển màn.
## Một tầng của giao diện main.gd (chuỗi kế thừa: ui_base → ui_home → ui_tree → ui_result → ui_board → ui_play → main).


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


var home_sect_row: HBoxContainer # ◇ Truyền Nhân: chọn môn khởi đầu, ẩn khi chưa mở nút


var starter_sect := "" # môn khởi đầu đang chọn ("" = mặc định Thể tu)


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


var respin_row_box: HBoxContainer # ◇ Hoành Chuyển: 3 nút xoay lại từng hàng


var hold_btns: Array = [] # ◇ Định Quẻ: 3 nút "Giữ" cạnh nút xoay lại cột (giữ cột ở lần chiêu mộ kế)


var favored_box: HBoxContainer # ◇ Chủ Môn: 4 nút chọn môn ưu tiên của đợt


var preview_lbl: Label # ◇ Tiên Tri: cột trái của lần chiêu mộ kế


var odds_lbl: Label # nút "!" ở góc bàn quay: bấm để mở/đóng bảng tỉ lệ (kèm tooltip)


var odds_box: RichTextLabel # bảng tỉ lệ chiêu mộ, ẩn mặc định


var spin_btn: Button


var shop_list: HBoxContainer # các lá phù Phường Thị


var shop_refresh: Button


var bag_row: HFlowContainer # túi đan (xuống dòng khi túi rộng hoặc có nút Bán)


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
		"tree":
			tv.reset_view()
			render_tree()
		"play": render_play()
		"result": render_result()
	_render_overlay()


# ================= HÀM KHAI BÁO TRƯỚC =================
# Định nghĩa thật ở tầng sau (ui_*.gd kế thừa file này); khai báo ở đây để tầng dưới gọi được.
func render_home() -> void:
	pass


func render_tree() -> void:
	pass


func render_result() -> void:
	pass


func _render_overlay() -> void:
	pass


func _mute_button() -> Button:
	return null


func start_run() -> void:
	pass


func _render_header() -> void:
	pass


func _render_shop() -> void:
	pass


func render_play() -> void:
	pass

func _render_board_choices(_in_battle: bool) -> void:
	pass
