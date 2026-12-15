extends "res://scripts/ui/ui_home.gd"
## Màn Tông Môn Truyền Thừa (cây kĩ năng).
## Một tầng của giao diện main.gd (chuỗi kế thừa: ui_base → ui_home → ui_tree → ui_result → ui_board → ui_play → ui_admin → main).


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
	t_detail = panel(lv, "")
	# danh sách dài (cây đầy) → cuộn dọc trong khung, không đẩy tràn cột trái
	var sp := panel(lv, "Áp dụng cho ván kế", true)
	var ss := ScrollContainer.new()
	ss.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ss.size_flags_vertical = SIZE_EXPAND_FILL
	ss.custom_minimum_size.y = 120
	sp.add_child(ss)
	var sm_pad := MarginContainer.new() # chừa chỗ thanh cuộn khỏi đè số bên phải
	sm_pad.add_theme_constant_override("margin_right", 14)
	sm_pad.size_flags_horizontal = SIZE_EXPAND_FILL
	ss.add_child(sm_pad)
	t_summary = VBoxContainer.new()
	t_summary.add_theme_constant_override("separation", 6)
	sm_pad.add_child(t_summary)
	var reset := btn("Đặt lại cây · hoàn lại toàn bộ Đạo Vận", func():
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
	bar.add_child(label("Nút gốc ở giữa · 7 nhánh · kéo để di chuyển, cuộn để phóng to", 12, Color(0.66, 0.6, 0.54)))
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
	var backdrop := TextureRect.new()
	backdrop.texture = preload("res://assets/backgrounds/bg_inheritance_tree.png")
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.size_flags_vertical = SIZE_EXPAND_FILL
	backdrop.mouse_filter = MOUSE_FILTER_IGNORE
	right.add_child(backdrop)
	backdrop.add_child(full(tv))


func render_tree() -> void:
	t_dao.text = "%d Đạo Vận" % meta.dao_van
	t_dao.tooltip_text = "Đạo Vận: nhận sau mỗi ván (thắng hay thua), dùng để mở nút trên cây."
	t_dao.mouse_filter = MOUSE_FILTER_STOP
	clear(t_detail)
	var n = meta.nodes[tv.selected]
	var reg = meta.regions[n.region]
	var st: String = meta.state(n.id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var icon := "res://assets/skills/%s%s.png" % [n.icon, "_locked" if st == "locked" or st == "soon" else ""]
	if String(n.icon) != "" and ResourceLoader.exists(icon):
		var icon_frame := PanelContainer.new()
		var edge := Color(reg.color) if st != "locked" and st != "soon" else C_LINE
		icon_frame.add_theme_stylebox_override("panel", box(Color(0.075, 0.065, 0.055), edge, 1, 30, 0))
		icon_frame.add_child(texrect(icon, 60))
		row.add_child(icon_frame)
	else:
		var gl := label(n.glyph, 34, Color(reg.color))
		gl.custom_minimum_size = Vector2(60, 60)
		gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(gl)
	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 0)
	nv.add_child(heading(n.name, 18))
	var unlock_pid := "" # nút "Truyền: …": id bị động được mở
	for e in n.get("effects", []):
		if e.get("type", "") == "passive.unlock":
			unlock_pid = e.passive
	var kind_txt: String = " · Sắp có" if st == "soon" else ((" · ◇ Mở bị động mới" if unlock_pid != "" else " · ◇ Thêm thao tác trong ván") if n.get("kind", "") == "choice" else "")
	var sub: String = ("%s%s" % [reg.name, kind_txt]) if n.id != "goc" else "Gốc của cây"
	nv.add_child(label(sub, 11, Color(reg.color)))
	row.add_child(nv)
	t_detail.add_child(row)
	t_detail.add_child(rich(n.desc if n.id != "goc" else "Nút gốc, mở sẵn. Mọi hướng đều bắt đầu từ đây.", 14))
	if unlock_pid != "" and VK.PASSIVES.has(unlock_pid): # nói luôn bị động mới làm gì
		t_detail.add_child(rich("[color=%s]%s[/color]" % [MUTED, Passives.tooltip(unlock_pid, 0)], 11))
	if n.id != "goc":
		t_detail.add_child(label("Giá mở: %d Đạo Vận" % int(n.cost), 12, Color(0.66, 0.6, 0.54)))
		var req: Dictionary = n.requires
		var lst: Array = req.get("all", req.get("any", []))
		var parts := []
		for r in lst:
			parts.append("[color=%s]%s %s[/color]" % [GOOD if meta.is_owned(r) else BAD, "✓" if meta.is_owned(r) else "✗", meta.nodes[r].name])
		var joiner := " và " if req.has("all") else " hoặc "
		t_detail.add_child(rich("[color=%s]Yêu cầu:[/color] %s" % [MUTED, joiner.join(parts)], 12))
		var b: Button
		if st == "owned":
			b = btn("Đã mở", func(): pass, false)
		elif st == "soon":
			b = btn("Sắp có", func(): pass, false)
		else:
			var nid: String = n.id
			var do_unlock := func():
				if meta.unlock(nid):
					sfx.play("unlock")
				render_tree()
			b = btn("Mở · %d Đạo Vận" % int(n.cost), do_unlock, meta.can_unlock(nid))
			primary(b, Color(reg.color), Color(0.06, 0.05, 0.04))
		b.custom_minimum_size.y = 44
		t_detail.add_child(b)
	# tổng hợp
	for c in t_summary.get_children():
		t_summary.remove_child(c)
		c.queue_free()
	var sm: Array = meta.summary()
	if sm.is_empty():
		t_summary.add_child(label("Chưa mở nút nào.", 12, Color(0.66, 0.6, 0.54)))
	for line in sm:
		var r2 := HBoxContainer.new()
		var l := label(line[0], 13)
		l.size_flags_horizontal = SIZE_EXPAND_FILL
		r2.add_child(l)
		r2.add_child(label(line[1], 13, Color(0.94, 0.79, 0.42)))
		t_summary.add_child(r2)
