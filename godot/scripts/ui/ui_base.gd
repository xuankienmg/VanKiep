extends Control
## Nền giao diện: hằng, trạng thái dùng chung, theme, hàm dựng control, chuyển màn.
## Một tầng của giao diện main.gd (chuỗi kế thừa: ui_base → ui_home → ui_tree → ui_result → ui_board → ui_stage → ui_dock → ui_play → ui_admin → main).


const VK = preload("res://scripts/data.gd")
const Txt = preload("res://scripts/text.gd")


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


const Passives = preload("res://scripts/passives.gd")


## Chiều cao dành cho mọi thứ không phải sân trong cột giữa (đo thực tế): thanh trên 61, lề 28, dải yêu triều 32, khoảng cách 24, thanh dưới 124.
const Da = preload("res://scripts/ui/skin.gd")
const TipCard = preload("res://scripts/ui/tip_card.gd")
const STAGE_Y := 86.0 # mép trên khung phải (bàn chiêu mộ)


const DOCK_H := 196.0


const CELL_H := 84.0


const CELL_GAP := 8


const C_BG := Color(0.067, 0.055, 0.047)


const C_PANEL := Color(0.106, 0.086, 0.071)


const C_PANEL2 := Color(0.141, 0.114, 0.09)


const C_LINE := Color(0.23, 0.18, 0.15)


const C_GOLD := Color(0.83, 0.65, 0.29)


const C_TEXT := Color(0.945, 0.91, 0.847)


const C_RED := Color(0.79, 0.27, 0.18)


## Bộ chữ (2026-12-22, so sánh ở design/demo-font.html): Alegreya Sans chữ thường, Alegreya tiêu đề, Charm logo.
const F_TEXT = preload("res://assets/fonts/AlegreyaSans-Medium.ttf")
const F_TEXT_BOLD = preload("res://assets/fonts/AlegreyaSans-Bold.ttf")
const F_TITLE = preload("res://assets/fonts/Alegreya-Variable.ttf")
const F_LOGO = preload("res://assets/fonts/Charm-Bold.ttf")
## Ảnh khung giao diện (godot/assets/ui/); thiếu file thì skin() trả về kiểu vẽ phẳng cũ.
const UI := "res://assets/ui/"
## Alegreya Sans có chữ thường thấp: phóng cỡ chữ trong label()/rich() để giữ độ dễ đọc.
const FONT_K := 1.15


const GOOD := "#7fdb98"


const BAD := "#f49080"


const MUTED := "#a99a87"


const GOLD := "#d4a64a"


var meta


var sfx


var logo_font: Font # chữ "Bagua Defense" (Charm)
var serif_font: FontVariation # tiêu đề — xem heading() (Alegreya 700)
var text_bold: Font # chữ đậm, chữ trên nút (Alegreya Sans Bold)
var caps_font: FontVariation # chữ in hoa có chân: CHƯƠNG, số đợt, CHUẨN BỊ (Alegreya 700)
var caps_italic: FontVariation # như caps_font, nghiêng (số đợt)


var G = null
var run_path := "" # file lưu ván đang dở (run_save.gd); rỗng = không lưu (test)


# hiệu ứng chiêu mộ
var cells: Array = [] # mỗi cung: {pc, tr, lbl, glow, tapl (ký hiệu Tạp khí / ?), sz}


var rolling := false


var roll_t := 0.0


var roll_tick := 0.0


var roll_stop: Array = []


var roll_done: Array = []


var roll_info := {}


var board_banner: Label


var screen := ""


# màn hình
var home: Control


var tree_scr: Control


var play: Control


var result_scr: Control


var overlay: Control


var modal_box: VBoxContainer # nội dung bảng chọn bắt buộc, trong cuộn lụa của khung phải
var mid: Control # bảng thẻ dọc giữa màn: nâng cấp, cổ vật sau boss (con của overlay), nội dung ở mid_box
var mid_box: VBoxContainer
var pick_open := false # đang có bảng chọn bắt buộc trong khung phải
var aim_pill := "" # id đan đang chọn người dùng; rỗng = không. Giữ id vì túi đổi thứ tự sau mỗi lần dùng


# home
var home_tree_btn: Button
var home_start_btn: Button
var home_resume_btn: Button # tiếp tục ván đang dở, chỉ hiện khi còn ván (G)


var home_sect_row: HBoxContainer # ◇ Truyền Nhân: chọn môn khởi đầu, ẩn khi chưa mở nút


var starter_sect := "" # môn khởi đầu đang chọn ("" = mặc định Thể tu)


# tree
var tv


var t_dao: Label


var t_detail: VBoxContainer


var t_summary: VBoxContainer


# play
var p_wave: Label # "Đợt 7"


var p_track: Control # lộ trình 30 đợt (wave_road.gd)


var track_key := ""


var char_box: Control # vùng đệ tử đang chọn (trái dock)
var side := "" # cuộn thêm đang mở ở khung phải: "" | char (Hồ sơ) | stats (Thống kê) | forms (Thế trận)
var side_last := "" # cuộn thêm mở gần nhất trong trận này (giữ nội dung lúc khung trượt ra)
var stage_tab := "recruit" # mục đang mở ở khung phải: recruit | shop | bag (ui_stage.gd)
var stats_scope := "wave" # tab Thống kê: wave (đợt này) | run (cả ván)
var stats_list: VBoxContainer # các hàng tab Thống kê
var stats_total: Label


var roster_scroll: ScrollContainer
var roster_row: GridContainer # thẻ chân dung đội hình (dock dưới)


var roster_fit: Button # "Tự sắp xếp": chỉ hiện khi vượt giới hạn đệ tử (Game.fit_cap)




var speed_btns: Array = [] # [[tốc độ, Button]]


var p_phase: Label # chuẩn bị: còn mấy đợt tới boss; giao chiến: đồng hồ trận


var p_stones: Label


var p_veins: Label


var p_relics: GridContainer # thanh cổ vật (biểu tượng, hover xem chi tiết)


var gear: Button


## Bảng Cài đặt duy nhất, mở từ màn chính và nút ⚙ trong ván (trong ván có thêm nút về màn chính).
func presentation_options() -> void:
	var popup := PopupPanel.new()
	add_child(popup)
	popup.add_theme_stylebox_override("panel", box(C_PANEL, C_GOLD, 2, 12, 22))
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	content.custom_minimum_size.x = 410
	popup.add_child(content)
	content.add_child(heading(Txt.t("ui.options.title"), 22))
	content.add_child(_option_toggle(Txt.t("ui.options.sound"), not sfx.muted, func(on): sfx.muted = not on))
	for i in 3:
		var row := HBoxContainer.new()
		content.add_child(row)
		var caption := label(Txt.t("ui.options." + ["music", "battle", "interface"][i]), 16)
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
	content.add_child(label(Txt.t("ui.options.music_credit"), 13))
	var mode := OptionButton.new()
	for level in ["low", "mid", "high"]:
		mode.add_item(Txt.t("ui.options.fx_" + level))
	mode.select(sfx.quality)
	mode.item_selected.connect(func(idx): sfx.quality = idx)
	content.add_child(mode)
	for pair in [["allow_shake", Txt.t("ui.options.shake")], ["low_flash", Txt.t("ui.options.low_flash")]]:
		content.add_child(_option_toggle(pair[1], sfx.get(pair[0]), func(on): sfx.set(pair[0], on)))
	_window_rows(content)
	if screen == "home": # đổi ngôn ngữ phải dựng lại giao diện nên chỉ cho đổi ngoài ván
		content.add_child(_language_row())
	content.add_child(primary(btn(Txt.t("ui.options.done"), popup.hide)))
	if screen == "play":
		content.add_child(btn(Txt.t("ui.play.to_menu"), func():
			popup.hide()
			_to_menu(), not rolling)) # bàn đang quay: đợi xong
		if admin_allowed():
			content.add_child(btn("Bảng Admin (F1)", func():
				popup.hide()
				_admin_toggle()))
	popup.popup_hide.connect(func():
		sfx.save_options()
		popup.queue_free())
	popup.popup_centered()


## Ô bật/tắt trong bảng Cài đặt. Ô trống mặc định của Godot gần đen, chìm vào nền nên vẽ khung vàng.
func _option_toggle(text: String, on: bool, changed: Callable) -> CheckBox:
	var toggle := CheckBox.new()
	toggle.text = text
	var img := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(1, 1, 14, 14), C_GOLD)
	img.fill_rect(Rect2i(2, 2, 12, 12), C_PANEL)
	toggle.add_theme_icon_override("unchecked", ImageTexture.create_from_image(img))
	toggle.button_pressed = on
	toggle.toggled.connect(changed)
	return toggle


## Toàn màn hình + cỡ cửa sổ (display.gd). Đang toàn màn hình thì cỡ cửa sổ không có tác dụng nên khoá.
func _window_rows(content: Control) -> void:
	var Display := preload("res://scripts/display.gd")
	var pick := OptionButton.new()
	var sizes: Array = Display.sizes_for(DisplayServer.screen_get_usable_rect(get_window().current_screen).size)
	var now: Vector2i = sfx.win_size if sfx.win_size != Vector2i.ZERO else get_window().size
	for s in sizes:
		pick.add_item("%d × %d" % [s.x, s.y])
	pick.select(sizes.find(now)) # cỡ tự kéo tay: để trống
	pick.disabled = sfx.fullscreen
	pick.size_flags_horizontal = SIZE_EXPAND_FILL
	pick.item_selected.connect(func(idx):
		sfx.win_size = sizes[idx]
		Display.apply(get_window(), sfx.fullscreen, sfx.win_size))
	content.add_child(_option_toggle(Txt.t("ui.options.fullscreen"), sfx.fullscreen, func(on):
		sfx.fullscreen = on
		pick.disabled = on
		Display.apply(get_window(), on, sfx.win_size)))
	var row := HBoxContainer.new()
	var caption := label(Txt.t("ui.options.win_size"), 16)
	caption.custom_minimum_size.x = 110
	row.add_child(caption)
	row.add_child(pick)
	content.add_child(row)


## Hàng chọn ngôn ngữ: mỗi file locale/*.po đã đăng ký là một mục, tên lấy từ chính file đó.
func _language_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	var caption := label(Txt.t("ui.options.language"), 16)
	caption.custom_minimum_size.x = 110
	row.add_child(caption)
	var pick := OptionButton.new()
	pick.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(pick)
	var locales := Txt.locales()
	for loc in locales:
		pick.add_item(Txt.locale_name(loc))
	pick.select(locales.find(Txt.current_locale()))
	pick.item_selected.connect(func(idx): _set_language(locales[idx]))
	return row


func _set_language(loc: String) -> void:
	if loc == Txt.current_locale():
		return
	_save_run() # ván dở nạp lại từ bản lưu sau khi dựng lại
	sfx.language = loc
	sfx.save_options()
	TranslationServer.set_locale(loc)
	get_tree().reload_current_scene.call_deferred() # chữ gắn lúc dựng màn nên dựng lại từ đầu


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


var swap_btn: Button # ◇ Hoán Cung: đổi chỗ hai cung liền nhau (Game.swap_cells)
var swap_on := false # đang chọn hai cung để đổi; cung thứ nhất là reroll_sel


var favored_pick: OptionButton
var favored_box: BoxContainer
var favored_lbl: Label # nhãn đầu favored_box ("Môn ưu tiên:" / "Đã khoá:")


var preview_lbl: Label # ◇ Tiên Tri: trung cung của lần chiêu mộ kế


var odds_lbl: Label # nút "!" ở góc bàn quay: rê chuột xem tỉ lệ chiêu mộ (tooltip)


var speed_btn: Button
var spin_btn: Button
var spirit_lbl: Label
var spirit_segments: Array[ColorRect] = []
var spin_lbl: Label # chữ trên nút Chiêu mộ (nút để text rỗng; chữ + icon linh thạch canh giữa)
var spin_ico: TextureRect


var shop_list: VBoxContainer # các món của kệ đang mở, mỗi món một hàng
var merch_seen := "" # "<ván>:<đợt>" đã xem kệ Thương Nhân (mỗi lần đến tự mở một lần)


var shop_refresh: Button


var dock_wrap: Control
var top_shade: TextureRect # nền tối dần ở đầu màn, che cả mép trên tranh khi màn cao


var bview


var field_wrap: Control


var field_btns: BoxContainer # cột phải dock: Vào trận / tốc độ


var btn_go: Button


var speed_box: BoxContainer


var strip_t := 0.0


var strip_key := "" # dữ liệu dải yêu triều lần dựng gần nhất


# result
var r_bg: TextureRect


var r_box: VBoxContainer


# ================= THEME & HELPERS =================
func _build_theme() -> void:
	text_bold = F_TEXT_BOLD
	var wght := TextServerManager.get_primary_interface().name_to_tag("wght")
	caps_font = FontVariation.new()
	caps_font.base_font = F_TITLE
	caps_font.variation_opentype = {wght: 700}
	caps_italic = caps_font.duplicate()
	caps_italic.variation_transform = Transform2D(Vector2(1, 0.2), Vector2(0, 1), Vector2.ZERO) # trục x lệch lên: nghiêng phải ~11°
	serif_font = caps_font
	logo_font = F_LOGO
	var th := Theme.new()
	th.default_font = F_TEXT
	th.default_font_size = 15
	th.set_font("bold_font", "RichTextLabel", text_bold)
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
	# Tooltip: khung đồng chung, ruột do TipCard dựng lúc popup vào cây
	th.set_stylebox("panel", "TooltipPanel", TipCard.panel_style())
	if not get_tree().node_added.is_connected(TipCard.dress):
		get_tree().node_added.connect(TipCard.dress)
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
	b.add_theme_font_override("font", text_bold)
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, fg)
	b.add_theme_color_override("font_disabled_color", Color(fg, 0.55))
	return b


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
	pc.add_theme_stylebox_override("panel", box(C_PANEL2, VK.TONE[VK.sect_tone(u.sect)], 2, 8, 0))
	pc.custom_minimum_size = Vector2(sz, sz)
	pc.mouse_filter = MOUSE_FILTER_IGNORE
	pc.clip_contents = true
	var t := TextureRect.new()
	t.texture = VK.portrait_texture(u)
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


## Như act, có tiếng tiền khi thao tác đem về linh thạch (bán đan, giải tán đệ tử).
func _act_gain(f: Callable) -> void:
	var before: int = G.stones
	act(f)
	if G != null and G.stones > before:
		sfx.play("coin", 0.9)


func show_screen(s: String) -> void:
	screen = s
	home.visible = s == "home"
	tree_scr.visible = s == "tree"
	play.visible = s == "play"
	result_scr.visible = s == "result"
	bview.process_mode = PROCESS_MODE_INHERIT if s == "play" else PROCESS_MODE_DISABLED # rời màn chơi thì trận tạm dừng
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


func _to_menu() -> void:
	pass


func _save_run() -> void:
	pass


func admin_allowed() -> bool:
	return false


func _admin_toggle() -> void:
	pass


func start_run() -> void:
	pass


func start_battle() -> void:
	pass


func resume_run() -> void:
	pass


func _confirm_drop_run(_cb: Callable) -> void:
	pass


func _render_header() -> void:
	pass


func _render_shop() -> void:
	pass


func _sync_go() -> void:
	pass


func _fit_field() -> void:
	pass


func _render_dock() -> void:
	pass


func _build_picks() -> void:
	pass


func _aiming() -> bool:
	return false


func _aim_start(_pid: String, _uid := -1) -> void:
	pass


func _use_pill(_bi: int, _uid := -1) -> void:
	pass


func render_play() -> void:
	pass

func _render_board_choices(_in_battle: bool) -> void:
	pass
