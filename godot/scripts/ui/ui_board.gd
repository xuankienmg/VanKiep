extends "res://scripts/ui/ui_result.gd"
## Hiệu ứng khai quẻ (quay, rơi, combo), kéo-thả đệ tử, nút tắt tiếng.
## Một tầng của giao diện main.gd (chuỗi kế thừa: ui_base → ui_home → ui_tree → ui_result → ui_board → ui_play → main).


# ================= HIỆU ỨNG CHIÊU MỘ =================
func _update_cells() -> void:
	var empty: bool = G.grid.is_empty()
	for i in 9:
		var c: Dictionary = cells[i]
		var hit: bool = not empty and G.hit_cells.has(i)
		if empty:
			c.tr.texture = null
			c.tapl.text = "?"
			c.tapl.visible = true
			c.lbl.text = ""
		else:
			_set_cell(i, G.grid[i])
		_set_el(i, _cell_el(i), hit, _hit_col(i) if hit else C_GOLD)
		c.tr.modulate = Color.WHITE
		c.tr.scale = Vector2.ONE
		c.tr.position.y = c.sz * 0.12
		c.glow.modulate = Color(1, 1, 1, 0.5 if hit else 0.0)
	# đường trúng cuối cùng giữ sáng trên vòng
	dial.hit_lines = []
	if not empty:
		for li in G.hits:
			dial.hit_lines.append({"li": li, "col": SECT_COL.get(G.grid[Game.LINES[li][0]], C_GOLD)})


## Hành viền của cung i (rỗng khi chưa chiêu mộ lần nào).
func _cell_el(i: int) -> String:
	return G.els[i] if G != null and G.els.size() == 9 else ""


## Màu đường trúng đi qua cung i (theo môn của bàn hiện tại).
func _hit_col(i: int) -> Color:
	var s: String = G.grid[i] if not G.grid.is_empty() else ""
	return SECT_COL.get(s, C_GOLD)


## Cung tròn: viền và quầng theo hành el; trúng thì viền dày, sáng theo màu môn.
func _set_el(i: int, el: String, hit := false, hit_col := C_GOLD) -> void:
	var c: Dictionary = cells[i]
	var ec: Color = VK.EL_COLOR[el] if el != "" else C_GOLD.darkened(0.3)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.1, 0.05, 0.96) if not hit else Color(0.3, 0.19, 0.07, 0.98)
	sb.border_color = hit_col.lightened(0.2) if hit else ec
	sb.set_border_width_all(4 if hit else (3 if i == Game.CENTER else 2))
	sb.set_corner_radius_all(int(c.sz / 2.0))
	sb.set_content_margin_all(0)
	sb.shadow_color = Color(hit_col if hit else ec, 0.75 if hit else 0.45)
	sb.shadow_size = 12 if hit else 5
	sb.anti_aliasing = true
	c.pc.add_theme_stylebox_override("panel", sb)
	c.ell.text = el
	c.ell.add_theme_color_override("font_color", ec.lightened(0.25))


func do_spin() -> void:
	if rolling or G == null or G.phase != "prep":
		return
	if G.stones < G.spin_cost():
		act(G.spin)
		return
	var units_before: int = G.units.size()
	var locked_idx: int = Game.CENTER if G.held_center and G.grid.size() == 9 else -1 # ◇ Định Quẻ: trung cung giữ nguyên đứng yên khi quay (G.spin xoá cờ)
	G.spin()
	roll_info = {"steps": G.steps.duplicate(true), "new_units": G.units.slice(units_before), "locked": locked_idx}
	for nu in roll_info.new_units:
		bview.summon_fx.hide_unit(nu.id) # ẩn tới khi đường trúng sáng lên
	rolling = true
	_render_shop() # khoá nút Mua / Làm mới / Dùng đan khi bàn đang quay
	_render_board_choices(false)
	roll_t = 0.0
	roll_tick = 0.0
	roll_stop = []
	roll_done = []
	# dừng lần lượt theo chiều kim đồng hồ từ cung Bắc, trung cung sau cùng
	const STOP_ORDER := [1, 2, 5, 8, 7, 6, 3, 0, 4]
	for i in 9:
		roll_stop.append(0.45 + float(STOP_ORDER.find(i)) * 0.09)
		roll_done.append(i == locked_idx) # cung đã khoá đứng yên
		cells[i].glow.modulate = Color(1, 1, 1, 0)
		_set_el(i, "")
	dial.hit_lines = []
	dial.spinning = true
	if locked_idx >= 0:
		_set_cell(locked_idx, roll_info.steps[0].grid[locked_idx])
	spin_btn.disabled = true
	btn_go.disabled = true
	_render_header()


## Xoay vòng ngoài 45° (miễn phí, G.rotate_max() lần mỗi đợt): biểu tượng 8 cung ngoài trượt theo vòng sang cung kế
## (dir = 1 chiều kim đồng hồ; -1 ngược chiều — ◇ Hoành Chuyển), viền hành và trung cung đứng yên;
## xong thì xét đường + combo như chiêu mộ.
func do_rotate(dir := 1) -> void:
	if rolling or G == null or not G.can_rotate(dir) or bview.battle != null:
		return
	var units_before: int = G.units.size()
	var old_grid: Array = G.grid.duplicate()
	G.rotate_ring(dir)
	_rot_dir = dir
	roll_info = {"steps": G.steps.duplicate(true), "new_units": G.units.slice(units_before), "locked": -1}
	for nu in roll_info.new_units:
		bview.summon_fx.hide_unit(nu.id)
	rolling = true
	roll_t = -999.0 # không chạy nhánh quay nhảy hình
	_render_shop()
	spin_btn.disabled = true
	btn_go.disabled = true
	rotate_btn.disabled = true
	rotate_ccw_btn.disabled = true
	_render_board_choices(false)
	_render_header()
	dial.hit_lines = []
	for i in 9:
		cells[i].glow.modulate = Color(1, 1, 1, 0)
		_set_el(i, _cell_el(i))
		_set_cell(i, old_grid[i])
	sfx.play("tick", 0.8)
	# bóng biểu tượng nổi trên cùng vòng (để không bị cung kế bên che), ruột cung thật ẩn trong lúc trượt
	_rot_ghosts = []
	for i in Game.RING:
		var c: Dictionary = cells[i]
		var gh: Control
		if c.tr.texture != null:
			var t := TextureRect.new()
			t.texture = c.tr.texture
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			gh = t
		else:
			var lb := label("≋", int(c.sz * 0.4), Color(0.78, 0.8, 0.86))
			lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			gh = lb
		var gs: float = c.sz * 0.6
		gh.size = Vector2(gs, gs)
		gh.mouse_filter = MOUSE_FILTER_IGNORE
		dial.add_child(gh)
		_rot_ghosts.append({"n": gh, "i": i})
		c.holder.visible = false
	_rotate_step(0.0)
	var run_g = G
	var tw := create_tween()
	tw.tween_method(_rotate_step, 0.0, 1.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	for gd in _rot_ghosts:
		gd.n.queue_free()
	_rot_ghosts = []
	for i in 9:
		cells[i].holder.visible = true
	if G != run_g:
		return
	for i in 9:
		_set_cell(i, roll_info.steps[0].grid[i])
	sfx.play("stop", 1.0)
	_play_cascade()


var _rot_dir := 1 # chiều của lần xoay vòng đang chạy hoạt cảnh
var _rot_ghosts: Array = [] # bóng biểu tượng đang trượt khi xoay vòng: [{n: Control, i: ô gốc}]


## Dời bóng biểu tượng của mỗi cung ngoài dọc vòng t × 45°.
func _rotate_step(t: float) -> void:
	for gd in _rot_ghosts:
		var a: float = dial.CELL_ANGLE[int(gd.i)] + 45.0 * t * _rot_dir
		var p: Vector2 = dial.center() + Vector2(sin(deg_to_rad(a)), -cos(deg_to_rad(a))) * dial.R
		gd.n.position = p - gd.n.size / 2.0 - Vector2(0, cells[int(gd.i)].sz * 0.08)


func _set_cell(i: int, s: String) -> void:
	var c: Dictionary = cells[i]
	c.tr.texture = VK.tex(VK.BQ_TEX[s]) if VK.BQ_TEX.has(s) else null
	c.tapl.text = "≋"
	c.tapl.visible = s == "tap"
	c.lbl.text = VK.SECT[s].name if VK.SECT.has(s) else VK.SYM.get(s, "")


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
			_set_el(i, _cell_el(i))
			var tr: TextureRect = cells[i].tr
			tr.modulate = Color.WHITE
			tr.pivot_offset = tr.size / 2.0
			tr.scale = Vector2(1.35, 1.35)
			create_tween().tween_property(tr, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			sfx.play("stop", randf_range(0.95, 1.1))
		else:
			all_done = false
			if flip:
				# trung cung không bao giờ ra Tạp khí, kể cả lúc nhảy hình
				_set_cell(i, syms[randi() % (4 if i == Game.CENTER else syms.size())])
				_set_el(i, VK.ELS[randi() % 5]) # viền đổi hành liên tục
				cells[i].tr.modulate = Color(1, 1, 1, 0.7)
	if all_done:
		dial.spinning = false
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
		# 1. sáng các ô và đường trúng trên vòng (màu theo môn)
		dial.hit_lines = []
		var cell_col := {}
		for li in hits:
			var lc: Color = SECT_COL.get(st.grid[Game.LINES[li][0]], C_GOLD)
			dial.hit_lines.append({"li": li, "col": lc})
			for ci in Game.LINES[li]:
				cell_col[ci] = lc
		for i in hcells:
			var c: int = i % 3
			var cell: Dictionary = cells[i]
			_set_el(i, _cell_el(i), true, cell_col.get(i, C_GOLD))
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
			dial.flash_el(nu.el) # nút ngũ hành của linh căn vừa ra sáng lên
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
		dial.hit_lines = []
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
				_set_el(i, _cell_el(i))
				_set_cell(i, next_grid[i])
				var tr: TextureRect = cell.tr
				tr.scale = Vector2.ONE
				var is_new := r < nnew
				var drop: int = nnew if is_new else r - int(surv[r - nnew])
				tr.modulate = Color(1, 1, 1, 0.0 if is_new else 1.0)
				if drop == 0:
					continue
				var rest: float = cell.sz * 0.12
				tr.position.y = rest - drop * 26.0 # rơi từ phía trên cung (khoảng cách cố định trên vòng)
				var tw := create_tween()
				tw.set_parallel(true)
				tw.tween_property(tr, "position:y", rest, 0.38 + c * 0.04).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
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
