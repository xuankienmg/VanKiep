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
		c.pc.modulate = Color.WHITE
		c.glow.modulate = Color(1, 1, 1, 0.5 if hit else 0.0)
	# đường trúng cuối cùng giữ sáng trên vòng
	dial.hit_lines = []
	dial.trace = INF # bàn đứng yên: đường hiện đủ, không vẽ lại từ đầu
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
	if i == Game.CENTER: # trung cung trong suốt: thấy Thái Cực của vòng bên dưới
		sb.bg_color = Color(0.3, 0.19, 0.07, 0.35) if hit else Color(0, 0, 0, 0.12)
	sb.border_color = hit_col.lerp(Color(1.0, 0.97, 0.9), 0.6) if hit else ec.darkened(0.1)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(int(c.sz / 2.0))
	sb.set_content_margin_all(0)
	sb.shadow_color = Color(hit_col if hit else ec, 0.3) # quầng cung trúng do shader dial_light
	sb.shadow_size = 0 if i == Game.CENTER else 4 # bóng tô cả lòng ô, che mất Thái Cực
	sb.anti_aliasing = true
	c.pc.add_theme_stylebox_override("panel", sb)


const EclipseReveal = preload("res://scripts/ui/eclipse_reveal.gd")
var eclipse: EclipseReveal


func do_spin() -> void:
	if rolling or G == null or G.phase != "prep" or not G.encounter.is_empty():
		return
	if G.stones < G.spin_cost():
		act(G.spin)
		return
	var units_before: int = G.units.size()
	var locked_idx: int = Game.CENTER if G.held_center and G.grid.size() == 9 and G.grid[Game.CENTER] != "tap" else -1 # ◇ Định Quẻ: trung cung giữ nguyên đứng yên khi quay (G.spin xoá cờ)
	var empowered: bool = G.spirit_ready()
	G.spin()
	if empowered:
		sfx.play("summon_gather", 0.8)
		_banner("Tụ Linh · Chắc trúng hàng giữa", Color("85ffdf"), 26)
	reroll_sel = -1
	dial.sel_cell = -1
	dial.fate_cells = {}
	fate_btn.hide()
	roll_info = {"steps": G.steps.duplicate(true), "new_units": G.units.slice(units_before), "locked": locked_idx}
	roll_info.full_spin = true
	for nu in roll_info.new_units:
		bview.summon_fx.hide_unit(nu.id) # ẩn tới khi đường trúng sáng lên
	sfx.play("summon_seal")
	rolling = true
	speed_btn.disabled = true
	dial.rate = 3.0 if sfx.quick_spin else 1.0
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
	# Chỉ xét hai ô đã dừng, không nhìn trước kết quả ô cuối.
	var last := 0 if locked_idx == Game.CENTER else Game.CENTER
	if not sfx.quick_spin and _near_last(roll_info.steps[0].grid, last):
		roll_info.slow_from = float(roll_stop[last]) - 0.12
		roll_stop[last] += 0.3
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
func do_reroll(use_fate := false) -> void:
	var i: int = reroll_sel
	if rolling or G == null or i < 0 or bview.battle != null or not G.encounter.is_empty():
		return
	var units_before: int = G.units.size()
	var keep_el: bool = use_fate or not G.mods.get("respin_row", false)
	if use_fate:
		if not G.change_fate(i):
			return
		_banner("Nghịch Thiên Cải Mệnh", Color("64ffde"), 26)
	elif not G.reroll_cell(i):
		return
	dial.omen_cell = -1
	dial.fate_cells = {}
	fate_btn.hide()
	reroll_sel = -1
	dial.sel_cell = -1
	roll_info = {"steps": G.steps.duplicate(true), "new_units": G.units.slice(units_before), "locked": -1, "keep_el": keep_el}
	for nu in roll_info.new_units:
		bview.summon_fx.hide_unit(nu.id)
	sfx.play("summon_seal")
	rolling = true
	speed_btn.disabled = true
	dial.rate = 3.0 if sfx.quick_spin else 1.0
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


const COMBO_NOTES := [0, 2, 4, 7, 9, 12]
var _bamboo_index := 0

func _near_last(grid: Array, last: int) -> bool:
	for li in (3 if Game.ONLY_ROWS else Game.LINES.size()):
		var line: Array = Game.LINES[li]
		var j := line.find(last)
		if j < 0:
			continue
		var a: String = grid[line[(j + 1) % 3]]
		if a != "tap" and a == grid[line[(j + 2) % 3]]:
			return true
	return false


func _roll_process(dt: float) -> void:
	dt *= dial.rate
	roll_t += dt
	dial.advance_highlight(float(roll_stop.max()) - roll_t)
	roll_tick += dt
	var syms: Array = G.sects + ["tap"]
	var slow := clampf((roll_t - float(roll_info.get("slow_from", 99.0))) / 0.42, 0.0, 1.0)
	var flip := roll_tick >= lerpf(0.075, 0.21, slow)
	if flip:
		roll_tick = 0.0
		_bamboo_index = (_bamboo_index + randi_range(1, 3)) % 4
		sfx.play("summon_bamboo_%d" % _bamboo_index, randf_range(0.96, 1.04) - slow * 0.22, -3.0 if roll_t > 0.6 else 0.0)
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
			create_tween().set_speed_scale(dial.rate).tween_property(tr, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if sfx.allow_shake:
				dial.kick(not roll_done.has(false))
			if roll_done.has(false):
				sfx.play("summon_latch", 0.88 + 0.035 * roll_done.count(true))
			else:
				sfx.play("summon_lock")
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


## rate < 0: theo nhịp quay (dial.rate, nút ×3); dị tượng truyền 1.0 để luôn chạy tốc độ thường.
func _wait(t: float, rate := -1.0) -> void:
	await get_tree().create_timer(t / (dial.rate if rate < 0.0 else rate)).timeout


## Giây giữ các đường trúng trên bàn trước khi ô vỡ, để người chơi kịp thấy đường nào trúng: đủ thời gian vẽ lần lượt
## từng đường + HIT_HOLD để nhìn. Combo sau ngắn dần theo pace; nút ×3 rút ngắn nhưng không dưới HIT_HOLD_MIN giây thật.
const HIT_HOLD := 1.1
const HIT_HOLD_MIN := 0.8


func _hit_hold(n: int, pace: float) -> float:
	var draw_t: float = dial.TRACE_SEC * (1.0 + dial.TRACE_GAP * (n - 1))
	return maxf(HIT_HOLD_MIN, (draw_t + HIT_HOLD * pace) / dial.rate)


## Làm mờ các cung không trúng (cells = các cung trúng; rỗng = sáng lại hết).
func _dim_cells(hcells: Array) -> void:
	for i in 9:
		var to := Color.WHITE if hcells.is_empty() or hcells.has(i) else Color(0.42, 0.42, 0.42)
		create_tween().set_speed_scale(dial.rate).tween_property(cells[i].pc, "modulate", to, 0.15)


## Chuỗi hiệu ứng sau khi quay: sáng ô của đường trúng (hàng, cột, chéo) → vỡ → rơi theo cột, ô mới rơi vào → xét combo.
func _play_cascade() -> void:
	var linked: bool = G.mods.get("max_combo_add", 0) > 0
	var steps: Array = roll_info.steps
	var run_g = G # chuỗi rơi gắn với ván này: bỏ ván / ván mới giữa chừng thì dừng
	for si in steps.size():
		var pace := maxf(0.56, pow(0.82, si)) if linked else 1.0
		var st: Dictionary = steps[si]
		var hits: Array = st.hits # chỉ số đường trúng (hàng, cột, chéo)
		var hcells: Array = st.cells # các ô thuộc những đường đó
		if hits.is_empty():
			if si == 0:
				sfx.play("summon_wind")
				if roll_info.get("full_spin", false) and G.mods.get("tu_linh", false):
					var notice := "Tụ Linh đầy · Lượt kế miễn phí và chắc trúng" if G.spirit_ready() else "Trượt · Tụ Linh %d/%d" % [G.spirit, Game.SPIRIT_MAX]
					if G.spirit_ready():
						sfx.play("unlock")
					elif G.miss >= G.qi_need():
						notice += " · Khí vận đầy"
					if G.fate_power > 0:
						notice += "\n+1 linh lực · Chọn ô viền xanh để Cải Mệnh"
					_banner(notice, Color("85ffdf"), 22)
				elif G.fate_power > 0:
					_banner("+1 linh lực · Chọn ô viền xanh để Cải Mệnh", Color("64ffde"), 23)
				else:
					_banner("Trượt · Khí vận đầy, lần sau chắc trúng" if G.miss >= G.qi_need() else "Trượt", Color(0.75, 0.69, 0.6), 22, false)
			break
		# 1. sáng các ô và đường trúng trên vòng (màu theo môn)
		dial.trace = 0.0
		dial.spirit_ready = false
		if linked and si > 0:
			dial.chain_level = si + 1
			dial.chain_time = 0.85
			sfx.play("summon_lock", 0.85 + 0.1 * si, -5.0)
		dial.hit_lines = []
		var cell_col := {}
		var cell_at := {} # cung → giây đường đầu tiên đi qua nó bắt đầu vẽ
		var hold := _hit_hold(hits.size(), pace)
		_dim_cells(hcells)
		for li in hits:
			for ci in Game.LINES[li]:
				if not cell_at.has(ci):
					cell_at[ci] = dial.hit_lines.size() * dial.TRACE_GAP * dial.TRACE_SEC
			var lc: Color = SECT_COL.get(st.grid[Game.LINES[li][0]], C_GOLD)
			dial.hit_lines.append({"li": li, "col": lc})
			for ci in Game.LINES[li]:
				cell_col[ci] = lc
		for i in hcells:
			var cell: Dictionary = cells[i]
			_set_el(i, _cell_el(i), true, cell_col.get(i, C_GOLD))
			var g: TextureRect = cell.glow
			var tw := create_tween().set_speed_scale(dial.rate)
			tw.set_loops(2)
			tw.tween_property(g, "modulate:a", 1.0, 0.14 * pace)
			tw.tween_property(g, "modulate:a", 0.5, 0.16 * pace)
			var tr: TextureRect = cell.tr
			var tb := create_tween().set_speed_scale(dial.rate)
			tb.tween_interval(cell_at.get(i, 0.0) + 0.01) # nảy lên khi đường của nó được vẽ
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
			bview.summon_fx.spawn(nu.id, nu.el, float(nu.pos), float(nu.row), from, int(nu.get("q", 0)), dial.rate)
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
			txt = "TAM TÀI HỘI TỤ! %d đường · +%d linh thạch" % [hits.size(), Game.TAM_TAI_STONES + int(G.mods.get("tam_tai_add", 0))]
			sfx.play("summon_triad")
		var semitones: int = COMBO_NOTES[mini(si, COMBO_NOTES.size() - 1)] if linked else 0
		sfx.play("summon_win", pow(2.0, semitones / 12.0), -3.0 if tam_tai else 0.0)
		if si > 0:
			txt = "%s ×%d · %s" % ["LIÊN HOÀN" if linked else "Combo", si + 1, txt]
		if st.get("omen_uid", -1) >= 0:
			var promoted = run_g.get_unit(st.omen_uid)
			if promoted != null:
				txt += "\nThiên Cơ · %s thăng lên %s" % [VK.SECT[promoted.sect].name, VK.QUALITY[promoted.q].name]
		_banner(txt, Color(1, 0.85, 0.45) if si > 0 or tam_tai else Color(0.94, 0.79, 0.42), 30 if si > 0 else 26)
		# đệ tử ra Chân truyền/Thiên kiêu: báo riêng sau banner chiêu mộ (chọn phẩm cao nhất của bước)
		var best = null
		for rid in st.recruit_ids:
			var ru = run_g.get_unit(int(rid))
			if ru != null and int(ru.get("q", 0)) >= 2 and (best == null or int(ru.q) > int(best.q)):
				best = ru
		var spectacle: bool = best != null
		if spectacle:
			var bq := int(best.q)
			var cue := "summon_eclipse" if bq == 3 else "summon_moon"
			sfx.play(cue) # dị tượng không theo nút ×3 (chỉ vòng quay nhanh)
			if bq == 3:
				if eclipse == null:
					eclipse = EclipseReveal.new()
					play.add_child(eclipse)
				eclipse.begin(best, 1.0, sfx.low_flash, caps_font, serif_font)
			await _wait(0.7, 1.0)
			if G != run_g:
				return
			dial.flash_el(best.el)
			if bq == 3:
				_banner_tween.kill()
				board_banner.modulate.a = 0.0
				while eclipse.visible and G == run_g:
					await get_tree().process_frame
				if G != run_g:
					return
				await _wait(HIT_HOLD_MIN, 1.0) # dị tượng vừa che bàn: cho nhìn lại đường trúng
			else:
				_banner("Dị Tượng · Tử Nguyệt Hiện Thân\nChân truyền %s" % VK.SECT[best.sect].name, VK.QUALITY[bq].color.lightened(0.28), 25)
		if not spectacle or best.q != 3:
			if spectacle:
				await _wait(maxf(0.88, hold - 0.7), 1.0)
			else:
				await _wait(hold, 1.0)
		if G != run_g:
			return
		dial.omen_cell = -1
		if si == steps.size() - 1:
			break # đã tới giới hạn combo: hàng trúng cuối cùng giữ nguyên trên bàn
		# 2. vỡ
		sfx.play("pop", 1.0 / sqrt(pace))
		dial.hit_lines = []
		_dim_cells([])
		for i in hcells:
			var cell: Dictionary = cells[i]
			var tr: TextureRect = cell.tr
			var tw := create_tween().set_speed_scale(dial.rate)
			tw.set_parallel(true)
			tw.tween_property(tr, "scale", Vector2(1.5, 1.5), 0.08 * pace)
			tw.chain().tween_property(tr, "scale", Vector2.ZERO, 0.16 * pace).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw.tween_property(tr, "modulate:a", 0.0, 0.16 * pace)
			create_tween().set_speed_scale(dial.rate).tween_property(cell.glow, "modulate:a", 0.0, 0.2 * pace)
		await _wait(0.26 * pace)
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
				var tw := create_tween().set_speed_scale(dial.rate)
				tw.set_parallel(true)
				tw.tween_property(tr, "position:y", rest, (0.38 + c * 0.04) * pace).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
				if is_new:
					tw.tween_property(tr, "modulate:a", 1.0, 0.18 * pace)
		get_tree().create_timer(0.3 * pace / dial.rate).timeout.connect(func():
			if G == run_g:
				sfx.play("stop", 0.8 / sqrt(pace)))
		await _wait(0.5 * pace)
		if G != run_g:
			return
	if not run_g.encounter.is_empty():
		while bview.summon_fx.busy() and bview.summon_fx.reveal(run_g.encounter.uid) < 1.0:
			await get_tree().process_frame
			if G != run_g:
				return
		_banner_tween.kill()
		board_banner.modulate.a = 0.0
		sfx.play("unlock")
	rolling = false
	roll_t = 0.0
	render_play()
	if G.over_cap() > 0 and not roll_info.get("new_units", []).is_empty():
		sfx.play("miss", 0.8)
		_field_banner("Vượt giới hạn %d/%d đệ tử — hợp thành hoặc giải tán trước khi vào trận" % [G.units.size(), G.unit_cap()], Color(0.95, 0.42, 0.36))


var _banner_tween: Tween

func _banner(text: String, col: Color, fs: int, centered := true) -> void:
	if _banner_tween != null:
		_banner_tween.kill()
	board_banner.scale = Vector2.ONE
	board_banner.text = text
	board_banner.add_theme_font_size_override("font_size", fs)
	board_banner.add_theme_color_override("font_color", col)
	var gr := field_wrap.get_global_rect() if centered else board_grid.get_global_rect()
	board_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	board_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	board_banner.size = Vector2(gr.size.x * 0.92 if centered else maxf(340.0, gr.size.x + 60.0), 48)
	board_banner.size.y = maxf(48.0, board_banner.get_minimum_size().y)
	board_banner.pivot_offset = board_banner.size * 0.5
	board_banner.global_position = gr.get_center() - board_banner.pivot_offset
	board_banner.scale = Vector2(0.6, 0.6)
	board_banner.modulate = Color(1, 1, 1, 0)
	var tw := create_tween()
	_banner_tween = tw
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
	if t.realm > old_realm:
		_celebrate_breakthrough(t)
	else:
		render_play()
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
