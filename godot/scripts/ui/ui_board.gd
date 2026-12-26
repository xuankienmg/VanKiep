extends "res://scripts/ui/ui_result.gd"
## Hiệu ứng khai quẻ (quay, rơi, combo), kéo-thả đệ tử, nút tắt tiếng.
## Một tầng của giao diện main.gd (chuỗi kế thừa: ui_base → ui_home → ui_tree → ui_result → ui_board → ui_stage → ui_dock → ui_play → ui_admin → main).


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
		_set_rim(i, hit, _hit_col(i) if hit else C_GOLD)
		_rest_cell(i)
		c.pc.modulate = Color.WHITE
		c.glow.modulate = Color(1, 1, 1, 0.5 if hit else 0.0)
	_sync_luck()
	var luck_tip := Txt.t("ui.board.luck_full") if dial.luck >= 2 else Txt.t("ui.board.luck_tip", {"n": G.miss, "need": G.qi_need()})
	var core: Control = cells[Game.CENTER].pc
	core.tooltip_text = luck_tip if empty else core.tooltip_text + "\n" + luck_tip
	# đường trúng cuối cùng giữ sáng trên vòng
	dial.hit_lines = []
	dial.near_lines = []
	dial.trace = INF # bàn đứng yên: đường hiện đủ, không vẽ lại từ đầu
	if not empty:
		for li in G.hits:
			dial.hit_lines.append({"li": li, "col": SECT_COL.get(G.grid[Game.LINES[li][0]], C_GOLD)})


## Hai nửa Thái Cực sáng theo Khí vận. Trong lượt quay chỉ gọi khi kết quả đã lộ.
func _sync_luck() -> void:
	dial.luck = PlayUI.luck_halves(G.miss, G.qi_need())


## Biểu tượng cung i về chỗ nghỉ giữa cung, hiện đủ, cất trống cuộn.
func _rest_cell(i: int) -> void:
	var c: Dictionary = cells[i]
	if c.has("reel"):
		c.reel.hide()
	c.tr.show()
	for n in [c.tr, c.tapl, c.lbl]:
		n.modulate = Color.WHITE
	c.tr.scale = Vector2.ONE
	_nudge_cell(0.0, i)


## Lệch dọc biểu tượng khỏi chỗ nghỉ (px của vòng).
func _nudge_cell(off: float, i: int) -> void:
	var c: Dictionary = cells[i]
	c.tr.position.y = (c.sz - round(c.sz * 0.6)) / 2.0 + off
	c.tapl.position.y = off


const Reel = preload("res://scripts/ui/dial_reel.gd")


## Cung i bắt đầu cuộn từ ký hiệu đang hiện tới kết quả.
func _start_reel(i: int, from: String, near: bool) -> void:
	var c: Dictionary = cells[i]
	if not c.has("reel"):
		c.reel = Reel.new(c.sz)
		c.holder.add_child(c.reel)
	c.reel.begin(from, roll_info.steps[0].grid[i], G.sects + ["tap"], float(roll_stop[i]), near)
	c.tr.hide()
	c.tapl.hide()
	_roll_tween().tween_property(c.lbl, "modulate:a", 0.0, 0.15)


## Cung i chốt: hiện kết quả, trượt quá một chút rồi nảy về, viền chớp màu môn.
func _latch_cell(i: int) -> void:
	_set_cell(i, roll_info.steps[0].grid[i])
	_set_rim(i)
	_rest_cell(i)
	var c: Dictionary = cells[i]
	c.lbl.modulate.a = 0.0
	var tw := _roll_tween().set_parallel(true)
	tw.tween_property(c.lbl, "modulate:a", 1.0, 0.12)
	tw.tween_method(func(y: float): _nudge_cell(0.104 * c.sz * exp(-y * 13.0) * sin(y * 30.0), i), 0.0, 0.32, 0.32)
	tw.chain().tween_callback(_nudge_cell.bind(0.0, i))
	dial.fx.flash(dial.cell_center(i), c.sz / 2.0, _sym_col(roll_info.steps[0].grid[i]))


## Màu lúc ký hiệu s chốt vào cung: theo môn, Tạp khí màu bạc.
func _sym_col(s: String) -> Color:
	return VK.TONE[VK.sect_tone(s)] if VK.SECT.has(s) else C_TAP


## Màu đường trúng đi qua cung i (theo môn của bàn hiện tại).
func _hit_col(i: int) -> Color:
	var s: String = G.grid[i] if not G.grid.is_empty() else ""
	return SECT_COL.get(s, C_GOLD)


## Cung tròn: viền vàng trầm; trúng thì viền dày, sáng theo màu môn.
func _set_rim(i: int, hit := false, hit_col := C_GOLD) -> void:
	var c: Dictionary = cells[i]
	var ec := C_GOLD.darkened(0.3)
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


const STOP_ORDER := [1, 2, 5, 8, 7, 6, 3, 0, 4] # thứ tự chốt cung


var _roll_tweens: Array = [] # tween của lượt quay đang chạy, để dừng được khi đổi ván


## Tween của bàn theo nhịp quay (nút ×3).
func _roll_tween() -> Tween:
	_roll_tweens = _roll_tweens.filter(func(t): return t.is_valid())
	var tw := create_tween().set_speed_scale(dial.rate)
	_roll_tweens.append(tw)
	return tw


## Bỏ lượt quay dở khi đổi sang ván khác: chuỗi rơi cũ tự dừng (G != run_g) nên không ai mở khoá bàn.
func _cancel_roll() -> void:
	if not rolling:
		return
	rolling = false
	roll_t = 0.0
	reroll_sel = -1
	swap_on = false
	for tw in _roll_tweens:
		tw.kill()
	_roll_tweens.clear()
	dial.stop()
	for i in cells.size():
		_rest_cell(i)
		_set_rim(i)
		cells[i].pc.modulate = Color.WHITE
		cells[i].glow.modulate = Color(1, 1, 1, 0)
	if _banner_tween != null:
		_banner_tween.kill()
	board_banner.modulate.a = 0.0


func do_spin() -> void:
	if rolling or G == null or G.phase != "prep" or not G.encounter.is_empty():
		return
	if G.stones < G.spin_cost():
		act(G.spin)
		return
	var units_before: int = G.units.size()
	var empowered: bool = G.spirit_ready()
	var before: Array = G.grid.duplicate()
	G.spin()
	if empowered:
		sfx.play("summon_gather", 0.8)
		_banner(Txt.t("ui.board.spirit_go"), Color("85ffdf"), 26)
	reroll_sel = -1
	swap_on = false
	dial.sel_cell = -1
	dial.swap_cells = []
	dial.fate_cells = {}
	fate_btn.hide()
	roll_info = {"steps": G.steps.duplicate(true), "new_units": G.units.slice(units_before), "full_spin": true, "still": 0}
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
	for i in 9:
		roll_stop.append(0.6 + float(STOP_ORDER.find(i)) * 0.12)
		roll_done.append(false)
		cells[i].glow.modulate = Color(1, 1, 1, 0)
		_set_rim(i)
	# Chỉ xét hai ô đã dừng, không nhìn trước kết quả ô cuối.
	var last := Game.CENTER
	var near := [] if sfx.quick_spin else _near_pairs(roll_info.steps[0].grid, last)
	if not near.is_empty():
		roll_info.slow_from = float(roll_stop[last]) - 0.12
		roll_info.near = near
		roll_stop[last] += 0.3
	dial.begin_spin(1.0)
	for i in 9:
		_start_reel(i, before[i] if before.size() == 9 else "", i == last and not near.is_empty())
	dial.hit_lines = []
	dial.start_highlight()
	spin_btn.disabled = true
	_sync_go()
	_render_header()


## Cải vận: rút lại cung đang chọn (reroll_sel; miễn phí, G.reroll_max() lần mỗi đợt): chỉ cung đó cuộn rồi dừng ở ký hiệu mới,
## các cung khác đứng yên. Xong thì xét đường + combo như chiêu mộ.
func do_reroll(use_fate := false) -> void:
	var i: int = reroll_sel
	if rolling or G == null or i < 0 or bview.battle != null or not G.encounter.is_empty():
		return
	var units_before: int = G.units.size()
	var before: String = G.grid[i]
	if use_fate:
		if not G.change_fate(i):
			return
		_banner(Txt.t("ui.board.fate_go"), Color("64ffde"), 26)
	elif not G.reroll_cell(i):
		return
	dial.omen_cell = -1
	dial.fate_cells = {}
	fate_btn.hide()
	reroll_sel = -1
	swap_on = false
	dial.sel_cell = -1
	dial.swap_cells = []
	roll_info = {"steps": G.steps.duplicate(true), "new_units": G.units.slice(units_before), "still": 8}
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
		roll_done.append(j != i) # chỉ cung được chọn cuộn
		cells[j].glow.modulate = Color(1, 1, 1, 0)
		_set_rim(j)
	dial.begin_spin(0.35)
	_start_reel(i, before, false)
	dial.hit_lines = []
	dial.start_highlight()
	spin_btn.disabled = true
	_sync_go()
	reroll_btn.disabled = true
	_render_header()


## Hoán Cung: hai cung a, b bay đổi chỗ cho nhau rồi xét đường + combo như chiêu mộ.
func do_swap(a: int, b: int) -> void:
	if rolling or G == null or bview.battle != null or not G.encounter.is_empty():
		return
	var units_before: int = G.units.size()
	if not G.swap_cells(a, b):
		return
	var run_g = G
	dial.omen_cell = -1
	dial.fate_cells = {}
	dial.swap_cells = []
	fate_btn.hide()
	reroll_sel = -1
	swap_on = false
	dial.sel_cell = -1
	roll_info = {"steps": G.steps.duplicate(true), "new_units": G.units.slice(units_before), "still": 9}
	for nu in roll_info.new_units:
		bview.summon_fx.hide_unit(nu.id)
	rolling = true
	roll_t = -999.0 # không có cung nào cuộn: bỏ nhánh quay, vào thẳng chuỗi rơi
	speed_btn.disabled = true
	dial.rate = 3.0 if sfx.quick_spin else 1.0
	_render_shop()
	_render_board_choices(false)
	for i in 9:
		cells[i].glow.modulate = Color(1, 1, 1, 0)
		_set_rim(i)
	dial.hit_lines = []
	spin_btn.disabled = true
	reroll_btn.disabled = true
	_sync_go()
	_render_header()
	sfx.play("summon_seal")
	_fly_cell(a, b, roll_info.steps[0].grid[a], 1.0)
	_fly_cell(b, a, roll_info.steps[0].grid[b], 1.0)
	await _wait(0.45)
	if G != run_g:
		return
	sfx.play("spin_lock")
	_play_cascade()


func _set_cell(i: int, s: String) -> void:
	var c: Dictionary = cells[i]
	c.tr.texture = VK.tex(VK.BQ_TEX[s]) if VK.BQ_TEX.has(s) else null
	c.tapl.visible = false # "?" chỉ hiện khi bàn còn trống
	c.lbl.text = VK.sym_name(s)
	c.pc.tooltip_text = Txt.t("ui.board.cell_tap") if s == "tap" else (
		Txt.t("ui.board.cell_sect", {"sect": VK.sect_name(s)}) if VK.SECT.has(s) else "")


const COMBO_NOTES := [0, 2, 4, 7, 9, 12]
var _bamboo_index := 0

## Các đường chỉ còn chờ cung last mà hai cung kia đã cùng môn: [{"li", "col"}].
func _near_pairs(grid: Array, last: int) -> Array:
	var out := []
	for li in (3 if Game.ONLY_ROWS else Game.LINES.size()):
		var line: Array = Game.LINES[li]
		var j := line.find(last)
		if j < 0:
			continue
		var a: String = grid[line[(j + 1) % 3]]
		if a != "tap" and a == grid[line[(j + 2) % 3]]:
			out.append({"li": li, "col": SECT_COL.get(a, C_GOLD)})
	return out


## Suýt trúng: hai cung đã khớp và cung đang chờ sáng lên, đường mờ nối chúng, các cung khác tối đi.
func _show_near() -> void:
	dial.near_lines = roll_info.near
	var hot := []
	for h in dial.near_lines:
		hot.append_array(Game.LINES[h.li])
	_dim_cells(hot)
	_roll_tween().tween_property(dial, "near_k", 1.0, 0.15)


func _roll_process(dt: float) -> void:
	dt *= dial.rate
	roll_t += dt
	roll_tick += dt
	var slow: bool = roll_t >= float(roll_info.get("slow_from", INF))
	if slow and dial.near_lines.is_empty():
		_show_near()
	if roll_t >= dial.WINDUP and roll_tick >= (0.17 if slow else 0.085): # tiếng bóng vỡ lúc quay
		roll_tick = 0.0
		_bamboo_index = (_bamboo_index + randi_range(1, 3)) % 4
		sfx.play("spin_pop_%d" % _bamboo_index, randf_range(0.96, 1.04) - (0.2 if slow else 0.0), -3.0 if roll_t > 0.6 else 0.0)
	for i in 9:
		if roll_done[i]:
			continue
		if roll_t < roll_stop[i]:
			cells[i].reel.advance(roll_t)
			continue
		roll_done[i] = true
		_latch_cell(i)
		if sfx.allow_shake:
			dial.kick(not roll_done.has(false))
		if roll_done.has(false):
			sfx.play("spin_latch_%d" % (roll_done.count(true) - 1)) # cao dần theo số cung đã chốt
		else:
			sfx.play("spin_lock")
	var still: int = roll_info.get("still", 0) # số cung đứng yên cả lượt
	dial.spin_goal = (1.0 - 0.6 * (roll_done.count(true) - still) / (9.0 - still)) * (0.4 if slow else 1.0)
	if not roll_done.has(false):
		dial.end_spin()
		if roll_info.has("near") and roll_info.steps[0].hits.is_empty(): # trúng thì chuỗi sau tự chỉnh độ mờ
			_dim_cells([])
		roll_t = -999.0 # dừng nhánh quay, chuyển sang chuỗi rơi
		_play_cascade()


## rate < 0: theo nhịp quay (dial.rate, nút ×3); dị tượng truyền 1.0 để luôn chạy tốc độ thường.
func _wait(t: float, rate := -1.0) -> void:
	await get_tree().create_timer(t / (dial.rate if rate < 0.0 else rate)).timeout


## Giây giữ các đường trúng trên bàn trước khi ô vỡ, để người chơi kịp thấy đường nào trúng: đủ thời gian vẽ lần lượt
## từng đường + HIT_HOLD để nhìn. Combo sau ngắn dần theo pace; nút ×3 rút ngắn nhưng không dưới HIT_HOLD_MIN giây thật.
const HIT_HOLD := 1.1
const HIT_HOLD_MIN := 0.8
const TRACE_LAG := 0.12 # chờ vòng sáng lan ra rồi mới vẽ đường trúng đầu tiên


func _hit_hold(n: int, pace: float) -> float:
	var draw_t: float = dial.TRACE_SEC * (1.0 + dial.TRACE_GAP * (n - 1))
	return maxf(HIT_HOLD_MIN, (draw_t + HIT_HOLD * pace) / dial.rate)


## Bàn chấn động khi ra Chân truyền (2) / Thiên kiêu (3): giây lên đỉnh và biên độ (px của vòng, chưa nhân DIAL_K).
const QUAKE_PEAK := {2: 0.7, 3: 1.0} # tiếng nổ trong spin_win_chan / spin_win_kieu rơi đúng mốc này (build_spin.mjs)
const QUAKE_AMP := {2: 3.2, 3: 5.0}
const ECLIPSE_LAG := 0.92 # sớm nhất được mở cảnh Thiên kiêu (che màn sau ~0,22 giây: phải rơi sau đỉnh rung); còn chờ triệu hồi trên sân xong


## Làm mờ các cung không trúng (cells = các cung trúng; rỗng = sáng lại hết).
func _dim_cells(hcells: Array) -> void:
	for i in 9:
		var to := Color.WHITE if hcells.is_empty() or hcells.has(i) else Color(0.42, 0.42, 0.42)
		_roll_tween().tween_property(cells[i].pc, "modulate", to, 0.15)


## Chuỗi hiệu ứng sau khi quay: sáng ô của đường trúng (hàng, cột, chéo) → tan về tâm → ô còn lại dồn theo cột, ô mới bay từ tâm ra → xét combo.
func _play_cascade() -> void:
	var linked: bool = G.mods.get("max_combo_add", 0) > 0
	var steps: Array = roll_info.steps
	var run_g = G # chuỗi rơi gắn với ván này: bỏ ván / ván mới giữa chừng thì dừng
	for si in steps.size():
		var pace := maxf(0.56, pow(0.82, si)) if linked else 1.0
		var st: Dictionary = steps[si]
		var hits: Array = st.hits # chỉ số đường trúng (hàng, cột, chéo)
		var hcells: Array = st.cells # các ô thuộc những đường đó
		if si == 0:
			_sync_luck()
		if hits.is_empty():
			if si == 0:
				sfx.play("summon_wind")
				if roll_info.get("full_spin", false) and G.mods.get("tu_linh", false):
					var lines := PackedStringArray()
					if G.spirit_ready():
						lines.append(Txt.t("ui.board.spirit_full"))
						sfx.play("unlock")
					else:
						lines.append(Txt.t("ui.board.miss_spirit_qi" if G.miss >= G.qi_need() else "ui.board.miss_spirit", {"n": G.spirit, "max": Game.SPIRIT_MAX}))
					if G.fate_power > 0:
						lines.append(Txt.t("ui.board.fate_gain"))
					_banner("\n".join(lines), Color("85ffdf"), 22)
				elif G.fate_power > 0:
					_banner(Txt.t("ui.board.fate_gain"), Color("64ffde"), 23)
				else:
					_banner(Txt.t("ui.board.miss_qi" if G.miss >= G.qi_need() else "ui.board.miss"), Color(0.75, 0.69, 0.6), 22, false)
			break
		# 1. sáng các ô và đường trúng trên vòng (màu theo môn)
		var lag: float = TRACE_LAG if si == 0 else 0.0
		dial.trace = -lag / dial.TRACE_SEC
		dial.spirit_ready = false
		if linked and si > 0:
			dial.chain_level = si + 1
			dial.chain_time = 0.85
			sfx.play("spin_lock", 0.85 + 0.1 * si, -5.0)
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
			_set_rim(i, true, cell_col.get(i, C_GOLD))
			var g: TextureRect = cell.glow
			var tw := _roll_tween()
			tw.set_loops(2)
			tw.tween_property(g, "modulate:a", 1.0, 0.14 * pace)
			tw.tween_property(g, "modulate:a", 0.5, 0.16 * pace)
			var tr: TextureRect = cell.tr
			var tb := _roll_tween()
			tb.tween_interval(cell_at.get(i, 0.0) + lag + 0.01) # nảy lên khi đường của nó được vẽ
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
			if nu.get("shiny", false) and k < dial.hit_lines.size():
				dial.hit_lines[k]["peerless"] = true
			bview.summon_fx.spawn(nu.id, VK.sect_tone(nu.sect), float(nu.pos), float(nu.row), from, int(nu.get("q", 0)), dial.rate, nu.get("shiny", false))
		# gộp theo môn: "Chiêu mộ 2 Kiếm tu, Lôi phù sư!"
		var per_sect := {}
		var order := []
		for s in st.recruits:
			if not per_sect.has(s):
				order.append(s)
			per_sect[s] = int(per_sect.get(s, 0)) + 1
		var names := []
		for s in order:
			names.append(Txt.t("ui.board.recruit_many", {"n": int(per_sect[s]), "sect": VK.sect_name(s)}) if int(per_sect[s]) > 1 else VK.sect_name(s))
		var txt: String = Txt.t("ui.board.recruited", {"list": Txt.list(names)}) if not names.is_empty() else Txt.t("ui.board.lines_hit", {"n": hits.size()})
		var tam_tai: bool = hits.size() >= Game.TAM_TAI_LINES
		if tam_tai:
			txt = Txt.t("ui.board.triad", {"n": hits.size(), "stones": int(Game.TAM_TAI_STONES + int(G.mods.get("tam_tai_add", 0)))})
			sfx.play("summon_triad")
		var semitones: int = COMBO_NOTES[mini(si, COMBO_NOTES.size() - 1)] if linked else 0
		# đệ tử ra Chân truyền/Thiên kiêu: báo riêng sau banner chiêu mộ (chọn phẩm cao nhất của bước)
		var best = null
		for rid in st.recruit_ids:
			var ru = run_g.get_unit(int(rid))
			if ru != null and int(ru.get("q", 0)) >= 2 and (best == null or int(ru.q) > int(best.q) or (ru.get("shiny", false) and not best.get("shiny", false))):
				best = ru
		# tiếng trúng theo phẩm: hai bậc cao giữ nguyên cao độ để tiếng nổ rơi đúng QUAKE_PEAK
		if best == null:
			sfx.play("spin_win", pow(2.0, semitones / 12.0), -3.0 if tam_tai else 0.0)
		else:
			sfx.play("spin_win_kieu" if int(best.q) == 3 else "spin_win_chan")
		if si > 0:
			txt = Txt.t("ui.board.chain" if linked else "ui.board.combo", {"n": si + 1, "text": txt})
		if st.get("omen_uid", -1) >= 0:
			var promoted = run_g.get_unit(st.omen_uid)
			if promoted != null:
				txt += "\n" + Txt.t("ui.board.omen_up", {"sect": VK.sect_name(promoted.sect), "quality": VK.unit_quality(promoted)})
		if best != null and best.get("shiny", false):
			var headline := Txt.t("ui.board.fortune", {"sect": VK.sect_name(best.sect), "quality": VK.unit_quality(best)})
			if tam_tai or si > 0 or st.recruits.size() > 1 or st.get("omen_uid", -1) >= 0:
				headline += "\n" + txt
			_banner(headline, Color("fff0be"), 24, true, true)
		else:
			_banner(txt, Color(1, 0.85, 0.45) if si > 0 or tam_tai else Color(0.94, 0.79, 0.42), 30 if si > 0 else 26)
		var spectacle: bool = best != null
		if spectacle:
			var bq := int(best.q)
			var cue := "summon_eclipse" if bq == 3 else "summon_moon"
			dial.quake(QUAKE_PEAK[bq], QUAKE_AMP[bq] if sfx.allow_shake else 0.0, best.get("shiny", false))
			if bq == 3: # cảnh Thiên kiêu che cả màn: cho bàn chấn động và đệ tử hiện xong trên sân rồi mới mở
				sfx.play("summon_seal", 0.62)
				await _wait(dial.FORTUNE_LAG if best.get("shiny", false) else ECLIPSE_LAG, 1.0)
				while G == run_g and bview.summon_fx.busy():
					await get_tree().process_frame
				if G != run_g:
					return
			sfx.play(cue) # dị tượng không theo nút ×3 (chỉ vòng quay nhanh)
			if bq == 3:
				if eclipse == null:
					eclipse = EclipseReveal.new()
					play.add_child(eclipse)
				eclipse.begin(best, 1.0, sfx.low_flash, caps_font, serif_font)
				if best.get("shiny", false):
					sfx.play("summon_moon", 0.78, -5.0)
			await _wait(0.7, 1.0)
			if G != run_g:
				return
			if bq == 3:
				_banner_tween.kill()
				board_banner.modulate.a = 0.0
				while eclipse.visible and G == run_g:
					await get_tree().process_frame
				if G != run_g:
					return
				await _wait(HIT_HOLD_MIN, 1.0) # dị tượng vừa che bàn: cho nhìn lại đường trúng
			else:
				_banner(Txt.t("ui.board.vision", {"sect": VK.sect_name(best.sect)}), VK.QUALITY[bq].color.lightened(0.28), 25)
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
		# 2. ô trúng tan thành linh khí hút về tâm
		sfx.play("summon_gather", 1.5 / sqrt(pace))
		dial.hit_lines = []
		_dim_cells([])
		for i in hcells:
			var cell: Dictionary = cells[i]
			var tr: TextureRect = cell.tr
			var tw := _roll_tween()
			tw.set_parallel(true)
			tw.tween_property(tr, "scale", Vector2(0.6, 0.6), 0.2 * pace).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw.tween_property(tr, "modulate:a", 0.0, 0.2 * pace)
			tw.tween_property(cell.lbl, "modulate:a", 0.0, 0.2 * pace)
			dial.fx.gather(dial.cell_center(i), cell_col.get(i, C_GOLD), 0.26 * pace)
			_roll_tween().tween_property(cell.glow, "modulate:a", 0.0, 0.2 * pace)
		dial.fx.core(0.12 * pace, 0.44 * pace)
		await _wait(0.26 * pace)
		if G != run_g:
			return
		# 3. ô còn lại dồn theo cột của luật (cột ngoài trượt theo vành, cột giữa qua tâm), ô mới bay từ tâm ra
		var next_grid: Array = steps[si + 1].grid
		var src := fall_sources(hcells)
		for i in 9:
			_set_rim(i)
			if src[i] != i:
				_fly_cell(i, src[i], next_grid[i], pace)
		get_tree().create_timer(0.34 * pace / dial.rate).timeout.connect(func():
			if G == run_g:
				sfx.play("spin_latch_1", 1.0 / sqrt(pace)))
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
		_field_banner(Txt.t("ui.field.over_cap", {"n": G.units.size(), "max": int(G.unit_cap())}), Color(0.95, 0.42, 0.36))


## Cung nguồn của từng cung sau khi hcells biến mất và mỗi cột dồn xuống (khớp Game._resolve); -1 = ô mới.
static func fall_sources(hcells: Array) -> Array:
	var out := []
	out.resize(9)
	for c in 3:
		var surv := []
		for r in 3:
			if not hcells.has(r * 3 + c):
				surv.append(r * 3 + c)
		for r in 3:
			var k: int = r - (3 - surv.size())
			out[r * 3 + c] = surv[k] if k >= 0 else -1
	return out


const C_TAP := Color(0.6, 0.66, 0.78) # vệt bay của Tạp khí, khớp sym_tap.png


## Ký hiệu s bay tới cung i từ cung src (-1 = từ tâm); tới nơi mới hiện biểu tượng thật.
func _fly_cell(i: int, src: int, s: String, pace: float) -> void:
	var c: Dictionary = cells[i]
	_set_cell(i, s)
	_rest_cell(i)
	for n in [c.tr, c.tapl, c.lbl]:
		n.modulate.a = 0.0
	var to: Vector2 = dial.cell_center(i)
	var born := src < 0
	var delay := (0.06 + 0.02 * STOP_ORDER.find(i)) * pace if born else 0.0
	var dur := (0.26 if born else 0.3) * pace
	var path: Callable
	if born or i % 3 == 1: # đường thẳng: từ tâm ra, hoặc cột giữa đi qua trung cung
		var from: Vector2 = dial.center() if born else dial.cell_center(src)
		path = func(u: float) -> Vector2: return from.lerp(to, u)
	else:
		var off: Vector2 = dial.cell_center(src) - dial.center()
		var turn := off.angle_to(to - dial.center())
		path = func(u: float) -> Vector2: return dial.center() + off.rotated(turn * u)
	dial.fx.fly(s, path, c.sz if born else cells[src].sz, c.sz, SECT_COL.get(s, C_TAP), born, delay, dur)
	var tw := _roll_tween()
	tw.tween_interval(delay + dur)
	tw.tween_callback(func():
		c.tr.modulate.a = 1.0
		c.tapl.modulate.a = 1.0
		if born:
			dial.fx.flash(to, c.sz / 2.0, _sym_col(s), 0.7))
	tw.tween_property(c.lbl, "modulate:a", 1.0, 0.1 * pace)


var _banner_tween: Tween
var _fortune_border: TextureRect


func _style_fortune_banner(enabled: bool) -> void:
	if enabled and _fortune_border == null:
		_fortune_border = TextureRect.new()
		_fortune_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fortune_border.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var gradient := Gradient.new()
		gradient.colors = PackedColorArray(VK.FIVE_COLORS)
		gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
		var strip := GradientTexture1D.new()
		strip.gradient = gradient
		_fortune_border.texture = strip
		board_banner.add_child(_fortune_border)
		_fortune_border.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		_fortune_border.offset_left = 12
		_fortune_border.offset_right = -12
		_fortune_border.offset_top = -3
	if _fortune_border != null:
		_fortune_border.visible = enabled


func _banner(text: String, col: Color, fs: int, centered := true, fortune := false) -> void:
	_style_fortune_banner(fortune)
	if _banner_tween != null:
		_banner_tween.kill()
	board_banner.scale = Vector2.ONE
	board_banner.text = text
	board_banner.add_theme_font_size_override("font_size", fs)
	board_banner.add_theme_color_override("font_color", col)
	var gr := field_wrap.get_global_rect() if centered else board_grid.get_global_rect()
	if centered: # chỉ dùng phần sân bên trái khung phải
		gr.size.x = clampf(bview.tip_right, gr.size.x * 0.3, gr.size.x)
	board_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	board_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# vừa khít chữ, quá bề ngang cho phép thì xuống dòng
	var room := gr.size.x * 0.92 if centered else maxf(340.0, gr.size.x + 60.0)
	var need: float = board_banner.get_theme_font("font").get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 40.0
	board_banner.size = Vector2(minf(room, need), 48)
	board_banner.size.y = maxf(48.0, board_banner.get_minimum_size().y)
	board_banner.pivot_offset = board_banner.size * 0.5
	board_banner.global_position = gr.get_center() - board_banner.pivot_offset
	if fortune:
		board_banner.global_position.y = gr.position.y + gr.size.y * 0.16
	board_banner.scale = Vector2(0.6, 0.6)
	board_banner.modulate = Color(1, 1, 1, 0)
	var tw := create_tween()
	_banner_tween = tw
	tw.set_parallel(true)
	tw.tween_property(board_banner, "modulate:a", 1.0, 0.15)
	tw.tween_property(board_banner, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(1.24 if fortune else 0.9)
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
		_field_banner(Txt.t("ui.field.merged", {"sect": VK.sect_name(t.sect), "realm": Game.realm_name(t)}), Color(0.94, 0.79, 0.42))


func _field_banner(text: String, col: Color) -> void:
	bview.show_banner(text, col, 1.6)
