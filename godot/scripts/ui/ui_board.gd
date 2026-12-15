extends "res://scripts/ui/ui_result.gd"
## Hiệu ứng khai quẻ (quay, rơi, combo), kéo-thả đệ tử, nút tắt tiếng.
## Một tầng của giao diện main.gd (chuỗi kế thừa: ui_base → ui_home → ui_tree → ui_result → ui_board → ui_play → ui_admin → main).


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


func do_spin() -> void:
	if rolling or G == null or G.phase != "prep":
		return
	if G.stones < G.spin_cost():
		act(G.spin)
		return
	var units_before: int = G.units.size()
	var locked_idx: int = Game.CENTER if G.held_center and G.grid.size() == 9 and G.grid[Game.CENTER] != "tap" else -1 # ◇ Định Quẻ: trung cung giữ nguyên đứng yên khi quay (G.spin xoá cờ)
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
		roll_stop.append(0.6 + float(STOP_ORDER.find(i)) * 0.12)
		roll_done.append(i == locked_idx) # cung đã khoá đứng yên
		cells[i].glow.modulate = Color(1, 1, 1, 0)
		_set_el(i, "")
	dial.hit_lines = []
	dial.start_highlight(roll_info.new_units)
	dial.advance_highlight(float(roll_stop.max()))
	if locked_idx >= 0:
		_set_cell(locked_idx, roll_info.steps[0].grid[locked_idx])
	spin_btn.disabled = true
	btn_go.disabled = true
	_render_header()


## Cải vận: rút lại cung đang chọn (reroll_sel; miễn phí, G.reroll_max() lần mỗi đợt): chỉ cung đó nhảy hình rồi dừng ở ký hiệu mới,
## các cung khác đứng yên; viền hành cũng nhảy khi có ◇ Hoành Chuyển. Xong thì xét đường + combo như chiêu mộ.
func do_reroll() -> void:
	var i: int = reroll_sel
	if rolling or G == null or i < 0 or not G.can_reroll(i) or bview.battle != null:
		return
	var units_before: int = G.units.size()
	var keep_el: bool = not G.mods.get("respin_row", false)
	G.reroll_cell(i)
	reroll_sel = -1
	dial.sel_cell = -1
	roll_info = {"steps": G.steps.duplicate(true), "new_units": G.units.slice(units_before), "locked": -1, "keep_el": keep_el}
	for nu in roll_info.new_units:
		bview.summon_fx.hide_unit(nu.id)
	rolling = true
	_render_shop()
	_render_board_choices(false)
	roll_t = 0.0
	roll_tick = 0.0
	roll_stop = []
	roll_done = []
	for j in 9:
		roll_stop.append(0.65)
		roll_done.append(j != i) # chỉ cung được chọn nhảy hình
		cells[j].glow.modulate = Color(1, 1, 1, 0)
		_set_el(j, _cell_el(j))
	dial.hit_lines = []
	dial.start_highlight(roll_info.new_units)
	dial.advance_highlight(float(roll_stop.max()))
	spin_btn.disabled = true
	btn_go.disabled = true
	reroll_btn.disabled = true
	_render_header()


func _set_cell(i: int, s: String) -> void:
	var c: Dictionary = cells[i]
	c.tr.texture = VK.tex(VK.BQ_TEX[s]) if VK.BQ_TEX.has(s) else null
	c.tapl.text = "≋"
	c.tapl.visible = s == "tap"
	c.lbl.text = VK.SECT[s].name if VK.SECT.has(s) else VK.SYM.get(s, "")
	c.pc.tooltip_text = ("Tạp khí: ô trống, không tạo thành đường." if s == "tap"
		else "%s: 3 ô %s thẳng một đường → chiêu mộ 1 %s.\nHành ở viền ô quyết định linh căn (hành) của đệ tử." % [VK.SECT[s].name, VK.SECT[s].name, VK.SECT[s].name] if VK.SECT.has(s) else "")


func _roll_process(dt: float) -> void:
	roll_t += dt
	dial.advance_highlight(float(roll_stop.max()) - roll_t)
	roll_tick += dt
	var syms := ["the", "kiem", "loi", "dan", "tap"]
	var flip := roll_tick >= 0.075
	if flip:
		roll_tick = 0.0
		sfx.play("wheel_tick", randf_range(1.0, 1.13))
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
			sfx.play("wheel_final" if not roll_done.has(false) else "wheel_stop")
		else:
			all_done = false
			if flip:
				_set_cell(i, syms[randi() % syms.size()])
				if not roll_info.get("keep_el", false):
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
				_banner("Trượt · Khí vận đầy, lần sau chắc trúng" if G.miss >= G.qi_need() else "Trượt", Color(0.75, 0.69, 0.6), 22)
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
		if st.recruit_ids.size() == 1: # một đệ tử mới: kèm tên tuyệt kĩ
			var ru1 = run_g.get_unit(int(st.recruit_ids[0]))
			if ru1 != null:
				txt += " · " + Actives.tk_name(Actives.unit_tk(ru1))
		var tam_tai: bool = hits.size() >= Game.TAM_TAI_LINES
		if tam_tai:
			txt = "TAM TÀI HỘI TỤ! %d đường · +%d linh thạch" % [hits.size(), Game.TAM_TAI_STONES + int(G.mods.get("tam_tai_add", 0))]
			sfx.play("tam_tai")
		else:
			sfx.play("hit_row", 1.0 + 0.12 * si)
		if si > 0:
			txt = "COMBO ×%d!  %s" % [si + 1, txt]
		_banner(txt, Color(1, 0.85, 0.45) if si > 0 or tam_tai else Color(0.94, 0.79, 0.42), 30 if si > 0 else 26)
		# đệ tử ra Chân truyền/Thiên kiêu: báo riêng sau banner chiêu mộ (chọn phẩm cao nhất của bước)
		var best = null
		for rid in st.recruit_ids:
			var ru = run_g.get_unit(int(rid))
			if ru != null and int(ru.get("q", 0)) >= 2 and (best == null or int(ru.q) > int(best.q)):
				best = ru
		if best != null:
			await _wait(0.35)
			if G != run_g:
				return
			var bq := int(best.q)
			dial.flash_el(best.el)
			sfx.play("unlock" if bq == 3 else "recruit", 1.2 if bq == 3 else 1.1)
			_banner("%s %s!" % [VK.QUALITY[bq].name.to_upper(), VK.SECT[best.sect].name], VK.QUALITY[bq].color, 30 if bq == 3 else 24)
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
				var rest: float = (cell.sz - round(cell.sz * 0.6)) / 2.0 # vị trí nghỉ = giữa cung (khớp ui_play)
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
	if G.over_cap() > 0 and not roll_info.get("new_units", []).is_empty():
		sfx.play("miss", 0.8)
		_field_banner("Vượt giới hạn %d/%d đệ tử — hợp thành hoặc giải tán trước khi vào trận" % [G.units.size(), G.unit_cap()], Color(0.95, 0.42, 0.36))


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
		_field_banner("%s đột phá %s!" % [VK.SECT[t.sect].name, VK.REALMS[t.realm]], Color(1, 0.85, 0.45))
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
