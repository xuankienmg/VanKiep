extends Control
## Nền giao diện: hằng, trạng thái dùng chung, theme, hàm dựng control, chuyển màn.
## Một tầng của giao diện main.gd (chuỗi kế thừa: ui_base → ui_home → ui_tree → ui_result → ui_board → ui_play → ui_admin → main).


const VK = preload("res://scripts/data.gd")


const Game = preload("res://scripts/game.gd")


const Meta = preload("res://scripts/meta.gd")


const FieldView = preload("res://scripts/battle_view.gd")


const TreeView = preload("res://scripts/tree_view.gd")


const Sfx = preload("res://scripts/sfx.gd")


const PlayUI = preload("res://scripts/play_ui.gd")


const Shop = preload("res://scripts/shop.gd")
const Battle = preload("res://scripts/battle.gd")
const Actives = preload("res://scripts/actives.gd")
## Tab của panel phải dock dưới (thứ tự hiển thị) và tên hiện
const DOCK_TABS := ["roster", "shop", "bag", "stats"]
const DOCK_TAB_NAMES := {"roster": "Đội hình", "shop": "Phường Thị", "bag": "Túi đan", "stats": "Thống kê"}


const Passives = preload("res://scripts/passives.gd")


## Chiều cao dành cho mọi thứ không phải sân trong cột giữa (đo thực tế): thanh trên 61, lề 28, dải yêu triều 32, khoảng cách 24, thanh dưới 124.
const FIELD_RESERVED_H := 422.0 # thanh trên + dải dự báo + dock dưới + lề: phần chiều cao sân không được dùng


const DOCK_H := 196.0


const CELL_W := 96.0 # bề rộng nút xoay lại cột của bàn Bát Quái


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
## Giao diện thuỷ mặc (2026-12-04): chữ viết tay Patrick Hand, tiêu đề / logo / nút chính Dancing Script.
const F_HAND = preload("res://assets/fonts/PatrickHand-Regular.ttf")
const F_SCRIPT = preload("res://assets/fonts/DancingScript-Variable.ttf")
## Ảnh khung giao diện (godot/assets/ui/); thiếu file thì skin() trả về kiểu vẽ phẳng cũ.
const UI := "res://assets/ui/"
## Patrick Hand có chữ thường thấp hơn Be Vietnam Pro: phóng cỡ chữ trong label()/rich() để giữ độ dễ đọc.
const FONT_K := 1.15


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


var serif_font: FontVariation # tiêu đề, logo, nút chính (Dancing Script 700)
var hand_bold: FontVariation # chữ đậm (Patrick Hand làm đậm, nghiêng)
var caps_font: FontVariation # chữ in hoa có chân: CHƯƠNG, số đợt, CHUẨN BỊ (Noto Serif 700)
var caps_italic: FontVariation # như caps_font, nghiêng (số đợt)


var G = null


# hiệu ứng chiêu mộ
var cells: Array = [] # mỗi cung: {pc, tr, lbl, glow, tapl (ký hiệu Tạp khí / ?), sz}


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


var char_box: VBoxContainer # panel Nhân vật (trái dock): nội dung đệ tử đang chọn
var char_discard: Button # nút Phế bỏ ở tiêu đề panel Nhân vật (chỉ lúc chuẩn bị)
var dock_tab := "roster" # tab đang mở ở panel phải dock: roster | shop | bag | stats
var dock_tab_prev := "roster" # tab trước khi vào trận (hết trận quay lại)
var stats_scope := "wave" # tab Thống kê: wave (đợt này) | run (cả ván)
var tab_btns := {} # khoá tab → Button trên hàng tab
var tab_panes := {} # khoá tab → Control nội dung
var tab_extra := {} # khoá tab → Control vùng phụ bên phải hàng tab
var bag_list: HBoxContainer # thẻ đan trong tab Túi đan
var bag_active: RichTextLabel # dòng "Đang hiệu lực" trong tab Túi đan
var stats_list: VBoxContainer # các hàng tab Thống kê
var stats_total: Label
var stats_scope_btns := {} # "wave"/"run" → Button


var roster_row: HBoxContainer # thẻ chân dung đội hình (dock dưới)


var roster_hint: Label
var roster_fit: Button # "Tự sắp xếp": chỉ hiện khi vượt giới hạn đệ tử (Game.fit_cap)


var roster_t := 0.0


var speed_btns: Array = [] # [[tốc độ, Button]]


var p_phase: Label # nhãn pha CHUẨN BỊ / GIAO CHIẾN · 12.4s


var p_stones: Label


var p_veins: Label


var p_relics: HBoxContainer # thanh cổ vật/bùa đang hiệu lực (biểu tượng, hover xem chi tiết)


var gear: MenuButton


func presentation_options() -> void:
	var popup := PopupPanel.new()
	add_child(popup)
	popup.add_theme_stylebox_override("panel", box(C_PANEL, C_GOLD, 2, 12, 22))
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	content.custom_minimum_size.x = 410
	popup.add_child(content)
	content.add_child(heading("Âm thanh và hiệu ứng", 22))
	for i in 3:
		var row := HBoxContainer.new()
		content.add_child(row)
		var caption := label(["Nhạc nền", "Chiến đấu", "Giao diện"][i], 16)
		caption.custom_minimum_size.x = 110
		row.add_child(caption)
		var slider := HSlider.new()
		slider.size_flags_horizontal = SIZE_EXPAND_FILL
		slider.size_flags_vertical = SIZE_SHRINK_CENTER
		slider.value = sfx.levels[i]
		row.add_child(slider)
		var percent := label("%d%%" % slider.value, 16, C_GOLD)
		percent.custom_minimum_size.x = 56
		percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(percent)
		slider.value_changed.connect(func(value):
			sfx.levels[i] = int(value)
			percent.text = "%d%%" % value
			sfx.apply_levels())
	var mode := OptionButton.new()
	for title in ["Thấp", "Vừa", "Cao"]:
		mode.add_item("Hiệu ứng chiến đấu · " + title)
	mode.select(sfx.quality)
	mode.item_selected.connect(func(idx): sfx.quality = idx)
	content.add_child(mode)
	for pair in [["allow_shake", "Rung màn hình"], ["low_flash", "Giảm chớp sáng"]]:
		var toggle := CheckBox.new()
		toggle.text = pair[1]
		toggle.button_pressed = sfx.get(pair[0])
		toggle.toggled.connect(func(on): sfx.set(pair[0], on))
		content.add_child(toggle)
	content.add_child(primary(btn("Xong", popup.hide)))
	popup.popup_hide.connect(func():
		sfx.save_options()
		popup.queue_free())
	popup.popup_centered()


var hdr_style_key := "" # trạng thái màu thanh trên lần đặt gần nhất (pha|linh mạch thấp)


var last_stones := -1
var stone_pops: Array = [] # các dòng "+N" / "−N" đang hiện dưới số linh thạch (mới nhất ở trên)


var last_veins := -1


var board_grid: Control # vòng Bát Quái (bat_quai_dial.gd) chứa 9 cung
var dial # = board_grid, kiểu bat_quai_dial.gd
## Màu đường trúng theo môn trên vòng Bát Quái
const SECT_COL := {"the": Color(1.0, 0.68, 0.36), "kiem": Color(1.0, 0.78, 0.23), "loi": Color(0.73, 0.63, 1.0), "dan": Color(0.5, 0.89, 0.67)}




var reroll_btn: Button # Cải vận: rút lại cung đang chọn (Game.reroll_cell), ghi số lượt còn khi có Tái Chuyển
var fate_btn: Button
var reroll_sel := -1 # cung (0–8) người chơi đang chọn để rút lại; -1 = chưa chọn


var tree_row: HBoxContainer # hàng nút ◇ dưới vòng Bát Quái (Định Quẻ + Chủ Môn)
var hold_btn: Button # ◇ Định Quẻ: giữ nguyên trung cung ở lần chiêu mộ kế


var favored_pick: OptionButton
var favored_box: HBoxContainer
var favored_lbl: Label # nhãn đầu favored_box ("Môn ưu tiên:" / "Đã khoá:")


var preview_lbl: Label # ◇ Tiên Tri: trung cung của lần chiêu mộ kế


var odds_lbl: Label # nút "!" ở góc bàn quay: bấm để mở/đóng bảng tỉ lệ (kèm tooltip)


var odds_box: RichTextLabel # bảng tỉ lệ chiêu mộ, ẩn mặc định


var speed_btn: Button
var spin_btn: Button
var spirit_lbl: Label
var spirit_segments: Array[ColorRect] = []
var spin_lbl: Label # chữ trên nút Chiêu mộ (nút để text rỗng; chữ + icon linh thạch canh giữa)
var spin_ico: TextureRect


var shop_list: HBoxContainer # các lá phù Phường Thị (quầy + thương nhân, một hàng)
var merch_note: Button # tiêu đề tab Phường Thị: thương nhân đang ghé → bấm mở lại bảng; chưa ghé → ghi đợt trở lại
var merch_seen := "" # "<ván>:<đợt>" đã bấm Bỏ qua bảng Thương Nhân (mỗi lần đến hiện một lần)


var shop_refresh: Button


var left_lock: Control


var bview


var field_wrap: Control


var field_btns: HBoxContainer


var btn_go: Button


var speed_box: HBoxContainer


var wave_strip: HBoxContainer


var strip_t := 0.0


var strip_key := "" # dữ liệu dải yêu triều lần dựng gần nhất




# result
var r_bg: TextureRect


var r_box: VBoxContainer


# ================= THEME & HELPERS =================
func _build_theme() -> void:
	# Patrick Hand (viết tay) cho chữ thường, bản làm đậm cho chữ đậm; Dancing Script 700 cho tiêu đề — xem heading()
	# chữ cọ nghiêng như hình mẫu: Patrick Hand làm đậm nhẹ + nghiêng ~11°
	var slant := Transform2D(Vector2(1, 0.2), Vector2(0, 1), Vector2.ZERO) # trục x lệch lên: nghiêng phải (thử: trục y lệch không có tác dụng)
	var fv := FontVariation.new()
	fv.base_font = F_HAND
	fv.variation_embolden = 0.3
	fv.variation_transform = slant
	var f: Font = fv
	hand_bold = FontVariation.new()
	hand_bold.base_font = F_HAND
	hand_bold.variation_embolden = 0.9
	hand_bold.variation_transform = slant
	var fb: Font = hand_bold
	var wght := TextServerManager.get_primary_interface().name_to_tag("wght")
	caps_font = FontVariation.new()
	caps_font.base_font = F_SERIF
	caps_font.variation_opentype = {wght: 700}
	caps_italic = FontVariation.new()
	caps_italic.base_font = F_SERIF
	caps_italic.variation_opentype = {wght: 600}
	caps_italic.variation_transform = slant
	serif_font = FontVariation.new()
	serif_font.base_font = F_SCRIPT
	serif_font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
	var th := Theme.new()
	th.default_font = f
	th.default_font_size = 15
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
	# Tooltip: nền đặc (mặc định hơi trong, chữ lẫn với thẻ phía sau), chữ sáng cỡ lớn hơn, viền vàng
	var tp := box(Color(C_BG.r, C_BG.g, C_BG.b, 0.98), C_GOLD, 1, 6, 12)
	tp.shadow_color = Color(0, 0, 0, 0.55)
	tp.shadow_size = 6
	th.set_stylebox("panel", "TooltipPanel", tp)
	th.set_color("font_color", "TooltipLabel", Color.WHITE)
	th.set_color("font_outline_color", "TooltipLabel", Color(0, 0, 0, 0.9))
	th.set_constant("outline_size", "TooltipLabel", 3)
	th.set_font_size("font_size", "TooltipLabel", 17)
	theme = th


func box(bg: Color, border: Color, bw := 1, radius := 8, margin := 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	return sb


## Khung bằng ảnh NinePatch trong assets/ui/ (tm: lề ảnh không kéo giãn, cm: lề nội dung).
## Thiếu ảnh thì trả về fallback (kiểu vẽ phẳng) — game vẫn chạy khi chưa có asset.
func skin(name: String, tm: int, cm: int, fallback: StyleBox) -> StyleBox:
	var t: Texture2D = VK.tex(UI + name + ".png")
	if t == null:
		return fallback
	var sb := StyleBoxTexture.new()
	sb.texture = t
	sb.texture_margin_left = tm
	sb.texture_margin_right = tm
	sb.texture_margin_top = tm
	sb.texture_margin_bottom = tm
	sb.set_content_margin_all(cm)
	return sb


## Nút dùng ảnh (btn_red / btn_gold): normal sáng vừa, hover/pressed sáng hơn, chữ Dancing Script.
func skin_button(b: Button, name: String, fg: Color) -> Button:
	var t: Texture2D = VK.tex(UI + name + ".png")
	if t == null:
		return b
	var sn: StyleBox = skin(name, 32, 12, null)
	var sh: StyleBoxTexture = sn.duplicate()
	sh.modulate_color = Color(1.12, 1.12, 1.12)
	var sd: StyleBoxTexture = sn.duplicate()
	sd.modulate_color = Color(0.6, 0.6, 0.6)
	b.add_theme_stylebox_override("normal", sn)
	b.add_theme_stylebox_override("hover", sh)
	b.add_theme_stylebox_override("pressed", sh)
	b.add_theme_stylebox_override("disabled", sd)
	b.add_theme_font_override("font", hand_bold) # chữ cọ nghiêng đậm như hình mẫu
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, fg)
	b.add_theme_color_override("font_disabled_color", Color(fg, 0.55))
	return b


## Trang trí vẽ sau nền panel, dưới con: ảnh assets/ui/<name>.png đặt ở góc dưới trái (mờ).
func deco(pc: Control, name: String, sz: float, alpha := 0.35, at := Vector2(0, 1)) -> void:
	var t: Texture2D = VK.tex(UI + name + ".png")
	if t == null:
		return
	pc.draw.connect(func():
		var p := Vector2(at.x * (pc.size.x - sz), at.y * (pc.size.y - sz))
		pc.draw_texture_rect(t, Rect2(p, Vector2(sz, sz)), false, Color(1, 1, 1, alpha)))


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
	l.add_theme_font_size_override("font_size", roundi(fs * FONT_K))
	l.add_theme_color_override("font_color", col)
	return l


func rich(text: String, fs := 13) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.mouse_filter = MOUSE_FILTER_IGNORE
	r.size_flags_horizontal = SIZE_EXPAND_FILL
	r.add_theme_font_size_override("normal_font_size", roundi(fs * FONT_K))
	r.add_theme_font_size_override("bold_font_size", roundi(fs * FONT_K))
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


func _render_merchant() -> bool:
	return false


func _render_relic_pick() -> bool:
	return false


func render_play() -> void:
	pass

func _render_board_choices(_in_battle: bool) -> void:
	pass
