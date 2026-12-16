extends "res://scripts/ui/ui_home.gd"
## Màn Tông Môn Truyền Thừa (cây kĩ năng).
## Một tầng của giao diện main.gd (chuỗi kế thừa: ui_base → ui_home → ui_tree → ui_result → ui_board → ui_play → ui_admin → main).


const BonusTree = preload("res://scripts/tree_effects.gd")
var tree_search: LineEdit
var tree_filter: OptionButton
var tree_slot: OptionButton
var tree_hits: Label
var tree_pin: Button
var tree_status: Label
var tree_results := []
var detail_scroll: ScrollContainer
const TREE_SECTS := {"thu":"Ngự Thú sư", "tran":"Trận sư", "khoi":"Khôi Lỗi sư", "the": "Thể tu", "kiem": "Kiếm tu", "loi": "Lôi phù sư", "dan": "Đan sư"}


func _matches_sect(n: Dictionary, sect: String) -> bool:
	for effect in n.effects:
		if effect.get("sect", "") == sect or str(effect.get("passive", "")).begins_with(sect + "."):
			return true
	return String(n.desc).to_lower().contains(TREE_SECTS[sect].to_lower())


func _tree_confirm(message: String, action: Callable) -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "Thiên Bàn"
	dialog.dialog_text = message
	dialog.ok_button_text = "Đồng ý"
	dialog.cancel_button_text = "Hủy"
	tree_scr.add_child(dialog)
	dialog.confirmed.connect(action)
	dialog.visibility_changed.connect(func():
		if not dialog.visible:
			dialog.queue_free())
	dialog.popup_centered()


func _tree_slot_action(store: bool) -> void:
	var slot := str(tree_slot.selected + 1)
	var exists: bool = meta.presets.has(slot)
	if not store and not exists:
		tree_status.text = "Bộ %s chưa có dữ liệu." % slot
		return
	var action := func():
		if store:
			meta.store_preset(slot)
		elif not meta.apply_preset(slot):
			tree_status.text = "Bộ đã cũ hoặc thiếu Đạo Vận."
			return
		render_tree()
		tree_status.text = ("Đã lưu bộ " if store else "Đã dùng bộ ") + slot
	if exists:
		_tree_confirm(("Ghi đè bộ %s?" if store else "Thay cây đang dùng bằng bộ %s?") % slot, action)
	else:
		action.call()


func _tree_filter_update() -> void:
	tree_results.clear()
	tv.matches_filter.clear()
	var query := tree_search.text.strip_edges().to_lower()
	var idx := tree_filter.selected
	tv.filtering = idx > 0 or query != ""
	for n in meta.tree.nodes:
		if n.id == "goc" or (query != "" and not String(n.name).to_lower().contains(query)):
			continue
		if idx == 1 and not meta.can_unlock(n.id):
			continue
		if idx == 2 and not meta.is_owned(n.id):
			continue
		if idx >= 3:
			var key: String = tree_filter.get_item_metadata(idx)
			if TREE_SECTS.has(key):
				if not _matches_sect(n, key):
					continue
			elif n.region != key:
				continue
		tree_results.append(n.id)
		tv.matches_filter[n.id] = true
	if tv.filtering:
		tree_hits.text = "%d nút" % tree_results.size()
	else:
		var available: Array = meta.tree.nodes.filter(func(n): return n.id != "goc" and not meta.is_soon(n.id))
		tree_hits.text = "%d / %d đã mở" % [meta.owned.size() - 1, available.size()]


func _tree_jump(id: String) -> void:
	tv.selected = id
	tv.focus_point(tv.node_pos(meta.nodes[id]))
	render_tree()


func _tree_next() -> void:
	if not tree_results.is_empty():
		_tree_jump(tree_results[(tree_results.find(tv.selected) + 1) % tree_results.size()])


# ================= TÔNG MÔN TRUYỀN THỪA =================
func _build_tree() -> void:
	tree_scr = full(Control.new())
	tree_scr.theme = Theme.new()
	tree_scr.theme.default_font = TreeView.CAPTION_FONT
	tree_scr.theme.default_font_size = 14
	add_child(tree_scr)
	var h := full(HBoxContainer.new())
	h.add_theme_constant_override("separation", 0)
	tree_scr.add_child(h)
	var left := PanelContainer.new()
	left.custom_minimum_size.x = 364
	left.add_theme_stylebox_override("panel", box(Color("#101921"), C_LINE, 0, 0, 14))
	h.add_child(left)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	left.add_child(lv)
	var back := btn("←  Màn hình chính", func(): show_screen("home"))
	back.size_flags_horizontal = SIZE_SHRINK_BEGIN
	back.custom_minimum_size.y = 42
	var nav := HBoxContainer.new()
	lv.add_child(nav)
	nav.add_child(back)
	nav.add_spacer(false)
	nav.add_child(heading("Thiên Bàn", 20))
	var details := ScrollContainer.new()
	detail_scroll = details
	details.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	details.custom_minimum_size.y = 230
	lv.add_child(details)
	t_detail = panel(details, "")
	t_detail.get_parent().size_flags_horizontal = SIZE_EXPAND_FILL
	t_detail.get_parent().add_theme_stylebox_override("panel", box(Color("#16242c"), Color("#50606a"), 1, 10, 12))
	t_detail.minimum_size_changed.connect(func():
		details.custom_minimum_size.y = clampf(t_detail.get_combined_minimum_size().y + 28, 210, 390))
	# danh sách dài (cây đầy) → cuộn dọc trong khung, không đẩy tràn cột trái
	var sp := panel(lv, "Áp dụng cho ván kế", true)
	sp.get_parent().add_theme_stylebox_override("panel", box(Color("#131f27"), Color("#37454d"), 1, 10, 12))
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
	tree_status = label("", 12, C_GOLD)
	lv.add_child(tree_status)
	var slots := HBoxContainer.new()
	lv.add_child(slots)
	tree_slot = OptionButton.new()
	for i in 3:
		tree_slot.add_item("Bộ %d" % (i + 1))
	tree_slot.size_flags_horizontal = SIZE_EXPAND_FILL
	slots.add_child(tree_slot)
	slots.add_child(btn("Lưu", func(): _tree_slot_action(true)))
	slots.add_child(btn("Dùng", func(): _tree_slot_action(false)))
	var reset := btn("Tẩy Tủy", func():
		_tree_confirm("Hoàn toàn bộ Đạo Vận đã dùng trên cây?", func():
			meta.reset_tree()
			render_tree()))
	reset.tooltip_text = "Đặt lại cây và hoàn toàn bộ Đạo Vận"
	reset.add_theme_color_override("font_color", Color(0.96, 0.56, 0.5))
	slots.add_child(reset)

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
	tree_search = LineEdit.new()
	tree_search.placeholder_text = "Tìm kỹ năng"
	tree_search.clear_button_enabled = true
	tree_search.custom_minimum_size.x = 170
	tree_search.text_changed.connect(func(_text): _tree_filter_update())
	tree_search.text_submitted.connect(func(_text): _tree_next())
	bar.add_child(tree_search)
	tree_filter = OptionButton.new()
	for title in ["Tất cả", "Đủ Đạo Vận", "Đã mở"]:
		tree_filter.add_item(title)
	for reg in meta.tree.regions:
		if reg.has("angle"):
			tree_filter.add_item(reg.name)
			tree_filter.set_item_metadata(tree_filter.item_count - 1, reg.id)
	for key in TREE_SECTS:
		tree_filter.add_item(TREE_SECTS[key])
		tree_filter.set_item_metadata(tree_filter.item_count - 1, key)
	tree_filter.item_selected.connect(func(idx):
		_tree_filter_update()
		tree_status.text = Paths.progress(meta.peak)
		if idx >= 3 and not TREE_SECTS.has(tree_filter.get_item_metadata(idx)):
			var reg = meta.regions[tree_filter.get_item_metadata(idx)]
			tv.focus_point(tv.layout_pos(reg.angle, 3.6, 0), 1.0)

		else:
			tv.reset_view())
	bar.add_child(tree_filter)
	tree_hits = label("", 12)
	bar.add_child(tree_hits)
	bar.add_child(btn("Tiếp", _tree_next))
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
	var foot := HBoxContainer.new()
	right.add_child(foot)
	foot.add_child(label("   Kéo để di chuyển  ·  Cuộn để thu phóng  ·  Nhấn tên nhánh để xem gần", 12))
	foot.add_spacer(false)
	tree_pin = btn("", func(): _tree_jump(meta.target))
	tree_pin.clip_text = true
	tree_pin.custom_minimum_size.x = 285
	foot.custom_minimum_size.y = 36
	foot.add_child(tree_pin)


func render_tree() -> void:
	t_dao.text = "%d Đạo Vận" % meta.dao_van
	t_dao.tooltip_text = "Đạo Vận: nhận sau mỗi ván (thắng hay thua), dùng để mở nút trên cây."
	t_dao.mouse_filter = MOUSE_FILTER_STOP
	_tree_filter_update()
	tree_status.text = Paths.progress(meta.peak) + " · Đã dùng %d" % meta.spent()
	tree_pin.visible = meta.nodes.has(meta.target)
	if tree_pin.visible:
		tree_pin.text = "Mục tiêu · " + meta.nodes[meta.target].name
	detail_scroll.scroll_vertical = 0
	clear(t_detail)
	var n = meta.nodes[tv.selected]
	var reg = meta.regions[n.region]
	var route: Dictionary = meta.route(n.id)
	tv.route_edges = route.edges
	var st: String = meta.state(n.id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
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
	nv.size_flags_horizontal = SIZE_EXPAND_FILL
	var title := heading(n.name, 17)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nv.add_child(title)
	var unlock_pid := "" # nút "Truyền: …": id bị động được mở
	for e in n.get("effects", []):
		if e.get("type", "") == "passive.unlock":
			unlock_pid = e.passive
	var kind_txt: String = " · Sắp có" if st == "soon" else ((" · ◇ Mở bị động mới" if unlock_pid != "" else " · ◇ Thêm thao tác trong ván") if n.get("kind", "") == "choice" else "")
	var sub: String = ("%s · %s%s" % [reg.name, {"tieu":"Tiểu", "trung":"Trung", "dai":"Đại"}[n.tier], kind_txt]) if n.id != "goc" else "Gốc của cây"
	if String(n.id).begins_with("ch."):
		sub = "Cộng hưởng · " + reg.name
	var subtitle := label(sub, 11, Color(reg.color).lightened(0.2))
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nv.add_child(subtitle)
	row.add_child(nv)
	t_detail.add_child(row)
	if n.id != "goc":
		var total := 0
		var count := 0
		for skill in meta.tree.nodes:
			if skill.region == n.region and not meta.is_soon(skill.id):
				total += 1
				if meta.is_owned(skill.id):
					count += 1
		if total > 0:
			var bar := ProgressBar.new()
			bar.max_value = total
			bar.value = count
			bar.show_percentage = false
			bar.custom_minimum_size.y = 5
			bar.add_theme_stylebox_override("background", box(Color("#0b151b"), Color.TRANSPARENT, 0, 2, 0))
			bar.add_theme_stylebox_override("fill", box(Color(reg.color), Color.TRANSPARENT, 0, 2, 0))
			bar.tooltip_text = "%s · %d / %d" % [reg.name, count, total]
			t_detail.add_child(bar)
	t_detail.add_child(rich(n.desc if n.id != "goc" else "Chọn một kỹ năng để xem đường lĩnh ngộ và tổng Đạo Vận cần dùng.", 14))
	if n.has("trial") and st == "owned":
		t_detail.add_child(label("Bật Kiếp tại màn hình chính trước ván.",12,C_GOLD))
	if n.id == "goc":
		t_detail.add_child(rich("Nguyên Anh · 50 nút mở Đại Đạo\nHóa Thần · 70 nút bật Vạn Kiếp\nLuyện Hư · 90 nút mở biến thể Đại Đạo\nĐại Thừa · 100 nút mở Nhất Mạch\nPhi Thăng · 109 nút mở hào quang",12))
		t_detail.add_child(rich("[color=#ffda83]Giá vàng · Đủ điểm[/color]    [color=#ff9484]Giá đỏ · Thiếu điểm[/color]", 12))
		t_detail.add_child(rich("Vòng đơn · Tiểu    Vòng đôi · Trung    Thoi · Đại", 11))
	if st == "avail":
		# Dùng cùng giới hạn và cách gộp với ván chơi, kể cả khi đã có bonus cùng loại.
		var before := {}
		for line in meta.summary():
			before[line[0]] = line[1]
		for line in BonusTree.summary(BonusTree.mods(meta.tree, meta.owned + [n.id])):
			if before.has(line[0]) and before[line[0]] != line[1]:
				t_detail.add_child(rich("%s  ·  %s → [color=#ffda83]%s[/color]" % [line[0], before[line[0]], line[1]], 12))
	if unlock_pid != "" and VK.PASSIVES.has(unlock_pid): # nói luôn bị động mới làm gì
		t_detail.add_child(rich("[color=%s]%s[/color]" % [MUTED, Passives.tooltip(unlock_pid, 0)], 11))
	if n.id != "goc":
		if st != "soon" and st != "owned":
			var gap := maxi(0, route.cost - meta.dao_van)
			var cost_text := "Cả lộ trình · %d Đạo Vận" % route.cost
			if gap > 0:
				cost_text += "  ·  Thiếu %d" % gap
			t_detail.add_child(label(cost_text, 12, Color("#ffab98") if gap else C_GOLD))
		var req: Dictionary = n.requires
		var lst: Array = req.get("all", req.get("any", []))
		var parts := []
		for r in lst:
			parts.append("[color=%s]%s %s[/color]" % [GOOD if meta.is_owned(r) else BAD, "✓" if meta.is_owned(r) else "✗", meta.nodes[r].name])
		var joiner := " và " if req.has("all") else " hoặc "
		t_detail.add_child(rich("[color=%s]Yêu cầu:[/color] %s" % [MUTED, joiner.join(parts)], 12))
		if st == "locked":
			for key in route.edges:
				if not meta.is_owned(key) and meta.reqs_met(key):
					var step := btn("Đến " + meta.nodes[key].name, _tree_jump.bind(key))
					step.clip_text = true
					t_detail.add_child(step)
					break
		var b: Button
		if st == "owned":
			b = btn("Hoàn %d Đạo Vận" % n.cost, func():
				meta.refund_node(n.id)
				render_tree(), meta.can_refund(n.id))
			if b.disabled:
				b.text = "Đã mở · Có nút phụ thuộc"
		elif st == "soon":
			b = btn("Sắp có", func(): pass, false)
		else:
			var nid: String = n.id
			var do_unlock := func():
				if meta.unlock(nid):
					tv.flash_id = nid
					tv.flash = 1.0
					sfx.play("unlock")
				render_tree()
			b = btn("Mở · %d Đạo Vận" % int(n.cost), do_unlock, meta.can_unlock(nid))
			if not b.disabled:
				primary(b, Color(reg.color), Color(0.06, 0.05, 0.04))
		b.custom_minimum_size.y = 44
		var actions := HBoxContainer.new()
		t_detail.add_child(actions)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		actions.add_child(b)
		if st != "soon" and (st != "owned" or meta.target == n.id):
			actions.add_child(btn("Bỏ ghim" if meta.target == n.id else "Ghim", func():
				meta.target = "" if meta.target == n.id else n.id
				meta.save_profile()
				render_tree()))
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
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		r2.add_child(l)
		r2.add_child(label(line[1], 13, Color(0.94, 0.79, 0.42)))
		t_summary.add_child(r2)
