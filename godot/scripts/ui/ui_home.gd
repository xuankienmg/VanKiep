extends "res://scripts/ui/ui_base.gd"
## Màn hình chính.
## Một tầng của giao diện main.gd (chuỗi kế thừa: ui_base → ui_home → ui_tree → ui_result → ui_board → ui_play → ui_admin → main).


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
	# ◇ Truyền Nhân: chọn môn của đệ tử khởi đầu (nút dựng lại trong render_home)
	home_sect_row = HBoxContainer.new()
	home_sect_row.alignment = BoxContainer.ALIGNMENT_CENTER
	home_sect_row.add_theme_constant_override("separation", 6)
	v.add_child(home_sect_row)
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
	var options := HBoxContainer.new()
	v.add_child(options)
	mb.size_flags_horizontal = SIZE_EXPAND_FILL
	options.add_child(mb)
	var settings := btn("Tùy chỉnh", presentation_options)
	settings.size_flags_horizontal = SIZE_EXPAND_FILL
	options.add_child(settings)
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
	_render_home_sects()
	if not meta.refund_notes.is_empty():
		# Cây kĩ năng đổi phiên bản: báo các nút đã được hoàn Đạo Vận (một lần).
		var dlg := AcceptDialog.new()
		dlg.title = "Cây kĩ năng đã cập nhật"
		dlg.dialog_text = "Một số nút không còn hợp lệ đã được gỡ và hoàn Đạo Vận:\n\n• " + "\n• ".join(meta.refund_notes)
		dlg.ok_button_text = "Đã hiểu"
		dlg.confirmed.connect(dlg.queue_free)
		dlg.canceled.connect(dlg.queue_free)
		add_child(dlg)
		dlg.popup_centered()
		meta.refund_notes = []


## ◇ Truyền Nhân: hàng chọn môn khởi đầu (chỉ hiện khi đã mở nút). Môn đang chọn tô vàng.
func _render_home_sects() -> void:
	home_sect_row.visible = meta.mods().get("choose_starter_sect", false)
	clear(home_sect_row)
	if not home_sect_row.visible:
		return
	var cur: String = starter_sect if starter_sect != "" else "the"
	var lb := label("Truyền nhân:", 15, Color(0.94, 0.88, 0.78))
	lb.add_theme_constant_override("outline_size", 5)
	lb.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	lb.size_flags_vertical = SIZE_SHRINK_CENTER
	home_sect_row.add_child(lb)
	for k in VK.SECT_KEYS:
		var key: String = k
		var b := btn(VK.SECT[key].short, func():
			starter_sect = key
			render_home())
		b.custom_minimum_size = Vector2(64, 36)
		b.tooltip_text = "Đệ tử khởi đầu là %s" % VK.SECT[key].name
		if key == cur:
			primary(b)
		home_sect_row.add_child(b)
