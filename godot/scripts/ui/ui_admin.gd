extends "res://scripts/ui/ui_play.gd"
## Bảng Admin (F1 hoặc bảng Cài đặt ⚙ trong ván): công cụ thử mọi chức năng — chỉ là lối tắt sửa trạng thái, không thêm luật.
## Một tầng của giao diện main.gd (chuỗi kế thừa: ui_base → … → ui_play → ui_admin → main).

var adm: PanelContainer # khung bảng admin (ẩn mặc định)
var adm_status: Label # dòng báo thao tác gần nhất
var adm_unit_lbl: RichTextLabel # thông tin đệ tử đang chọn
var adm_wave: SpinBox
var adm_sect: OptionButton
var adm_q: OptionButton
var adm_tk: OptionButton
var adm_pts: SpinBox
var adm_tklv: SpinBox
var adm_item: OptionButton
var adm_item_ids: Array = []
var adm_passive: OptionButton
var adm_passive_ids: Array = []
var adm_buff: OptionButton # buff tuyệt kĩ (thẻ đột phá) để thêm cho đệ tử đang chọn
var adm_buff_ids: Array = []
var adm_god := false # bất tử: đệ tử được hồi đầy máu mỗi khung (chỉ lớp hiển thị chỉnh trận đang chạy)
## Quay chắc trúng, đệ tử ra từ Chân truyền trở lên: đè Game.Q_WEIGHTS (cột 5 = Tuyệt thế, phẩm 4 của Game.recruit) + giữ Khí vận đầy.
const ADM_HI_WEIGHTS := [0, 0, 50, 35, 15]
var adm_hi_q := false
var adm_q_keep: Dictionary = {} # Q_WEIGHTS gốc, trả lại khi tắt


func _build_admin() -> void:
	adm = PanelContainer.new()
	adm.add_theme_stylebox_override("panel", box(Color(0.06, 0.05, 0.04, 0.96), C_GOLD, 2, 10, 12))
	adm.anchor_left = 1.0
	adm.anchor_right = 1.0
	adm.anchor_bottom = 1.0
	adm.offset_left = -440
	adm.offset_right = -12
	adm.offset_top = 70
	adm.offset_bottom = -12
	adm.visible = false
	add_child(adm)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	adm.add_child(root)
	var top := HBoxContainer.new()
	var ttl := heading("BẢNG ADMIN  (F1)", 16)
	ttl.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(ttl)
	top.add_child(btn("✕", func(): _admin_toggle()))
	root.add_child(top)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	sc.add_child(v)
	adm_status = label("", 12, Color(0.5, 0.86, 0.6))
	adm_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(adm_status)

	# ---------- Truyền thừa (meta) ----------
	_adm_head(v, "Truyền thừa")
	_adm_row(v, [
		["+50 Đạo Vận", func(): meta.add_dao_van(50); return "+50 Đạo Vận (còn %d)." % meta.dao_van],
		["Mở cả cây", _adm_unlock_tree],
	])
	_adm_row(v, [["Ván mới (theo cây hiện tại)", func(): start_run(); return "Bắt đầu ván mới."]])

	# ---------- Ván ----------
	_adm_head(v, "Ván")
	_adm_row(v, [
		["+100 linh thạch", func(): return _adm_game(func(): G.stones += 100; return "+100 linh thạch (có %d)." % G.stones)],
		["Đầy linh mạch", func(): return _adm_game(func(): G.veins = G.vein_max; return "Linh mạch %d/%d." % [G.veins, G.vein_max])],
	])
	var wr := HBoxContainer.new()
	wr.add_child(label("Nhảy tới đợt", 13))
	adm_wave = _adm_spin(1, Game.WAVE_COUNT, 1)
	wr.add_child(adm_wave)
	wr.add_child(btn("Đi", func(): _adm_do(_adm_jump.bind(int(adm_wave.value)))))
	for bw in VK.boss_waves():
		wr.add_child(btn("Boss %d" % bw, func(): _adm_do(_adm_jump.bind(int(bw)))))
	v.add_child(wr)

	var hi := CheckBox.new()
	hi.text = "Quay chắc trúng, ra Chân truyền trở lên"
	hi.toggled.connect(func(on): _adm_do(_adm_high_quality.bind(on)))
	v.add_child(hi)

	# ---------- Thêm đệ tử ----------
	_adm_head(v, "Thêm đệ tử (pha chuẩn bị)")
	var g1 := GridContainer.new()
	g1.columns = 2
	v.add_child(g1)
	adm_sect = OptionButton.new()
	for s in VK.SECT_KEYS:
		adm_sect.add_item(VK.sect_name(s))
	adm_sect.item_selected.connect(func(_i): _adm_fill_tk())
	_adm_field(g1, "Môn", adm_sect)
	adm_q = OptionButton.new()
	for q in VK.QUALITY.size():
		adm_q.add_item(VK.quality_name(q))
	adm_q.add_item(Txt.t("quality.peerless"))
	_adm_field(g1, "Phẩm", adm_q)
	adm_pts = _adm_spin(1, 20, 1)
	_adm_field(g1, "Tu vi", adm_pts)
	adm_tk = OptionButton.new()
	_adm_field(g1, "Tuyệt kĩ", adm_tk)
	adm_tklv = _adm_spin(0, 1, 0)
	_adm_field(g1, "Thăng Cấp (0/1)", adm_tklv)
	_adm_fill_tk()
	_adm_row(v, [["Thêm đệ tử", _adm_add_unit], ["Đủ 4 môn (mỗi môn 1)", _adm_add_team]])

	# ---------- Đệ tử đang chọn ----------
	_adm_head(v, "Đệ tử đang chọn (bấm thẻ/sân để chọn)")
	adm_unit_lbl = rich("", 12)
	v.add_child(adm_unit_lbl)
	_adm_row(v, [
		["Tu vi −1", _adm_unit_op.bind("pts", -1)],
		["Tu vi +1", _adm_unit_op.bind("pts", 1)],
		["→ Kết Đan", _adm_unit_op.bind("ket_dan", 0)],
		["→ Nguyên Anh", _adm_unit_op.bind("nguyen_anh", 0)],
	])
	_adm_row(v, [
		["Bật/tắt Thăng Cấp", _adm_unit_op.bind("tk_up", 0)],
		["Đổi tuyệt kĩ", _adm_unit_op.bind("tk_next", 0)],
		["Bật/tắt Hoá", _adm_unit_op.bind("tk_hoa", 0)],
	])
	_adm_row(v, [
		["Phẩm kế", _adm_unit_op.bind("q_next", 0)],
	])
	var pr := HBoxContainer.new()
	adm_passive = OptionButton.new()
	adm_passive.size_flags_horizontal = SIZE_EXPAND_FILL
	adm_passive.clip_text = true
	for id in VK.PASSIVES:
		adm_passive_ids.append(id)
		var ps: String = String(VK.PASSIVES[id].get("sect", ""))
		adm_passive.add_item("%s · %s" % [VK.sect_name(ps) if VK.SECT.has(ps) else "Chung", VK.passive_name(id)])
	pr.add_child(adm_passive)
	pr.add_child(btn("Thêm / +1 cấp", func(): _adm_do(_adm_unit_op.bind("passive_add", 0))))
	v.add_child(pr)
	var br := HBoxContainer.new()
	adm_buff = OptionButton.new()
	adm_buff.size_flags_horizontal = SIZE_EXPAND_FILL
	adm_buff.clip_text = true
	for id in VK.TK_BUFFS:
		if id == "lv":
			continue
		adm_buff_ids.append(id)
		adm_buff.add_item("Buff · %s" % VK.buff_name(id))
	br.add_child(adm_buff)
	br.add_child(btn("Thêm buff", func(): _adm_do(_adm_unit_op.bind("buff_add", 0))))
	br.add_child(btn("Xoá buff cuối", func(): _adm_do(_adm_unit_op.bind("buff_pop", 0))))
	v.add_child(br)
	_adm_row(v, [["Xoá đệ tử", _adm_unit_op.bind("remove", 0)]])

	# ---------- Phường Thị ----------
	_adm_head(v, "Phường Thị")
	var ir := HBoxContainer.new()
	adm_item = OptionButton.new()
	adm_item.size_flags_horizontal = SIZE_EXPAND_FILL
	adm_item.clip_text = true
	for id in Shop.items():
		var it: Dictionary = Shop.item(id)
		if it.kind == "de_tu":
			continue
		adm_item_ids.append(id)
		var kind_lbl: String = VK.tier_name(int(it.tier)) if it.kind == "co_vat" else it.kind
		adm_item.add_item("%s (%s)" % [Shop.item_name(id), kind_lbl])
	ir.add_child(adm_item)
	ir.add_child(btn("Cấp món", func(): _adm_do(_adm_grant_item)))
	v.add_child(ir)
	_adm_row(v, [["Làm mới hàng (miễn phí)", func(): return _adm_game(func(): G.shop.restock(); return "Đã làm mới Phường Thị.")]])

	# ---------- Trận ----------
	_adm_head(v, "Trận (đang giao chiến)")
	_adm_row(v, [
		["Giết hết yêu", _adm_battle_op.bind("win")],
		["Thua ngay", _adm_battle_op.bind("lose")],
		["Tuyệt kĩ sẵn sàng", _adm_battle_op.bind("tk")],
	])
	var god := CheckBox.new()
	god.text = "Bất tử (đệ tử luôn đầy máu)"
	god.toggled.connect(func(on): adm_god = on; _adm_say("Bất tử: %s." % ("bật" if on else "tắt")))
	v.add_child(god)
	var tk_on := CheckBox.new()
	tk_on.text = "Bật tuyệt kĩ chủ động (Battle.TK_ON, áp dụng từ trận sau)"
	tk_on.button_pressed = Battle.TK_ON
	tk_on.toggled.connect(func(on): Battle.TK_ON = on; _adm_say("Tuyệt kĩ chủ động: %s." % ("bật" if on else "tắt")))
	v.add_child(tk_on)
	get_tree().process_frame.connect(_adm_frame)


# ---------- dựng control ----------
func _adm_head(v: VBoxContainer, s: String) -> void:
	var l := heading(s, 14)
	l.add_theme_color_override("font_color", C_GOLD)
	v.add_child(l)


## items: [[chữ, Callable trả về chuỗi báo (hoặc "" nếu không làm được)], ...]
func _adm_row(v: VBoxContainer, items: Array) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	for it in items:
		var b := btn(String(it[0]), func(): _adm_do(it[1]))
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(b)
	v.add_child(h)


func _adm_field(g: GridContainer, name: String, c: Control) -> void:
	g.add_child(label(name, 13))
	c.size_flags_horizontal = SIZE_EXPAND_FILL
	g.add_child(c)


func _adm_spin(lo: int, hi: int, val: int) -> SpinBox:
	var s := SpinBox.new()
	s.min_value = lo
	s.max_value = hi
	s.value = val
	s.rounded = true
	return s


func _adm_fill_tk() -> void:
	adm_tk.clear()
	for id in Actives.pool(VK.SECT_KEYS[adm_sect.selected]):
		adm_tk.add_item(VK.skill_name(id))
		adm_tk.set_item_metadata(adm_tk.item_count - 1, id)


# ---------- bật/tắt, làm mới ----------
## Chỉ mở khi chạy từ editor / bản debug; bản release và build có feature tag "no_admin" luôn khoá.
func admin_allowed() -> bool:
	return OS.is_debug_build() and not OS.has_feature("no_admin")


func _input(ev: InputEvent) -> void:
	if not admin_allowed():
		return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F1:
		_admin_toggle()
		get_viewport().set_input_as_handled()


func _admin_toggle() -> void:
	adm.visible = not adm.visible
	if adm.visible:
		move_child(adm, get_child_count() - 1)
		if G != null:
			adm_wave.value = G.wave
		_adm_render_unit()


func _adm_say(s: String) -> void:
	adm_status.text = s


## Chạy thao tác f (trả chuỗi báo; "" = không làm được, chuỗi bắt đầu "!" = lỗi) rồi vẽ lại màn hiện tại.
func _adm_do(f: Callable) -> void:
	var msg = f.call()
	_adm_say(String(msg) if msg != null else "")
	match screen:
		"play":
			if G != null:
				strip_key = ""
				track_key = ""
				render_play()
				_render_overlay()
		"home":
			render_home()
		"tree":
			render_tree()
	_adm_render_unit()


func _adm_game(f: Callable) -> String:
	if G == null:
		return "! Chưa có ván — bấm \"Ván mới\"."
	return f.call()


func _adm_prep() -> String:
	if G == null:
		return "! Chưa có ván — bấm \"Ván mới\"."
	if G.phase != "prep":
		return "! Chỉ dùng được ở pha chuẩn bị."
	return ""


# ---------- thao tác ----------
func _adm_unlock_tree() -> String:
	var n := 0
	for id in meta.nodes:
		if not meta.owned.has(id) and not meta.is_soon(id):
			meta.owned.append(id)
			meta.paid[id] = 0
			n += 1
	meta.save_profile()
	return "Mở thêm %d nút (miễn phí). Áp dụng từ ván mới." % n


func _adm_jump(w: int) -> String:
	var err := "" if G != null and G.phase == "route_pick" else _adm_prep() # đang ở ngã rẽ cũng nhảy đi được
	if err != "":
		return err
	w = clampi(w, 1, Game.WAVE_COUNT)
	G.wave = w
	G.grid = []
	G.hits = []
	G.hit_cells = []
	G.shop.wave = w
	G.shop.max_realm = G.max_realm()
	G.shop.team_sects = G.team_sects()
	G.shop.merch_wave = -1
	G.shop.restock()
	G.offer_route()
	G.phase = G.next_phase()
	stage_folded = false # nhảy khỏi ngã rẽ đang thu bảng thì khung phải hiện lại
	adm_wave.value = w
	return "Chuyển tới đợt %d." % w


func _adm_high_quality(on: bool) -> String:
	if on != adm_hi_q:
		adm_hi_q = on
		if on:
			adm_q_keep = Game.Q_WEIGHTS
			var w := {}
			for k in adm_q_keep:
				w[k] = ADM_HI_WEIGHTS
			Game.Q_WEIGHTS = w
		else:
			Game.Q_WEIGHTS = adm_q_keep
			if G != null:
				G.miss = 0
	_adm_fill_qi()
	return "Quay ra Chân truyền trở lên: %s." % ("bật" if on else "tắt")


## Đang bật "Chân truyền trở lên": Khí vận luôn đầy nên hàng giữa chắc trúng.
func _adm_fill_qi() -> void:
	if adm_hi_q and G != null and G.phase == "prep":
		G.miss = maxi(G.miss, G.qi_need())


func _adm_add_unit() -> String:
	var err := _adm_prep()
	if err != "":
		return err
	var sect: String = VK.SECT_KEYS[adm_sect.selected]
	var u: Dictionary = G.recruit(sect, int(adm_pts.value), null, adm_q.selected)
	if adm_tk.selected >= 0:
		u.tk = String(adm_tk.get_item_metadata(adm_tk.selected))
	u.tk_up = int(adm_tklv.value)
	return "Thêm %s tu vi %d, %s%s." % [VK.sect_name(sect), int(u.pts), VK.skill_name(u.tk), " (Thăng Cấp)" if u.tk_up > 0 else ""]


func _adm_add_team() -> String:
	var err := _adm_prep()
	if err != "":
		return err
	for s in VK.SECT_KEYS:
		G.recruit(s, int(adm_pts.value), null, adm_q.selected)
	return "Thêm 4 đệ tử (mỗi môn 1), tu vi %d." % int(adm_pts.value)


func _adm_grant_item() -> String:
	var err := _adm_game(func(): return "")
	if err != "":
		return err
	if adm_item.selected < 0:
		return "! Chưa chọn món."
	var id: String = adm_item_ids[adm_item.selected]
	var it: Dictionary = Shop.item(id)
	if it.kind == "dan":
		G.shop.bag.append({"id": id})
		return "Thêm %s vào túi đan." % Shop.item_name(id)
	var sect: String = VK.SECT_KEYS[adm_sect.selected]
	G.shop.grant(id, sect)
	return "Cấp %s (môn %s)." % [Shop.item_name(id), VK.sect_name(sect)]


func _adm_unit_op(op: String, d: int) -> String:
	var err := _adm_prep()
	if err != "":
		return err
	var u = G.get_unit(G.sel)
	if u == null:
		return "! Chưa chọn đệ tử."
	match op:
		"pts":
			G.set_pts(u, maxi(1, int(u.pts) + d))
		"ket_dan":
			G.set_pts(u, maxi(int(u.pts), Game.KET_DAN_PTS), true)
		"nguyen_anh":
			G.set_pts(u, maxi(int(u.pts), Game.NGUYEN_ANH_PTS), true)
		"tk_up":
			u.tk_up = 1 - Actives.unit_up(u)
		"tk_next":
			var pool: Array = Actives.pool(u.sect)
			u.tk = pool[(pool.find(Actives.unit_tk(u)) + 1) % pool.size()]
		"tk_hoa": # Hoá tuyệt kĩ (thẻ đột phá); mốc nhận = cảnh giới hiện tại (luật hợp thành cách (a))
			u.tk_hoa = not Actives.is_hoa(u)
			u.tk_hoa_realm = int(u.realm)
		"buff_add": # buff tuyệt kĩ, mốc nhận = cảnh giới hiện tại; đủ ô thì thay buff cũ nhất; buff không hợp chiêu thì bỏ qua
			var bid: String = adm_buff_ids[adm_buff.selected]
			if not Actives.buff_ok(Actives.unit_tk(u), bid, 1) or Actives.unit_buffs(u).has(bid):
				return "! %s không hợp chiêu / đã có." % VK.buff_name(bid)
			if u.tk_buffs.size() >= VK.TK_BUFF_SLOTS:
				u.tk_buffs.pop_front()
			u.tk_buffs.append({"id": bid, "realm": int(u.realm)})
		"buff_pop":
			if not u.get("tk_buffs", []).is_empty():
				u.tk_buffs.pop_back()
		"q_next":
			var next := (4 if u.get("shiny", false) else int(u.q)) + 1
			u.shiny = next == 4
			u.q = mini(next % 5, 3)
		"passive_add":
			var id: String = adm_passive_ids[adm_passive.selected]
			if not u.skills.has(id) and u.skills.size() >= Game.MAX_PASSIVES:
				return "! Đã đủ %d bị động — chọn bị động đã có." % Game.MAX_PASSIVES
			u.skills[id] = 1
		"remove":
			G.remove_unit(u.id)
			return "Đã xoá đệ tử."
	return "Đã chỉnh đệ tử #%d." % int(u.id)


func _adm_battle_op(op: String) -> String:
	var b = bview.battle if bview != null else null
	if b == null or b.over != "":
		return "! Không có trận đang giao chiến."
	match op:
		"win":
			b.q.clear()
			for e in b.enemies:
				e.alive = false
				e.hp = 0.0
			return "Đã giết hết yêu."
		"lose":
			for f in b.units:
				f.alive = false
				f.hp = 0.0
			return "Đội đã gục."
		"tk":
			for f in b.units:
				if f.has("act_next"):
					f.act_next = b.t
			return "Mọi tuyệt kĩ sẵn sàng."
	return ""


func _adm_render_unit() -> void:
	if adm == null or not adm.visible:
		return
	var u = G.get_unit(G.sel) if G != null else null
	if u == null:
		adm_unit_lbl.text = "[color=%s]Chưa chọn đệ tử.[/color]" % MUTED
		return
	var ps: Array = []
	for id in u.skills:
		ps.append(VK.passive_name(id))
	var tiers: Array = []
	for key in Game.STAT_KEYS:
		tiers.append("%s %s" % [{"hp": "Máu", "atk": "Công", "aspd": "Tốc đánh", "range": "Tầm"}[key], PlayUI.stat_bb(u, key, "%d/5" % Game.stat_tier(u, key))])
	var tk := Actives.unit_tk(u)
	adm_unit_lbl.text = "#%d %s · %s · [color=%s]%s[/color]\nBậc chỉ số: %s\nTuyệt kĩ: %s%s\nBị động: %s" % [
		int(u.id), VK.sect_name(u.sect), Game.realm_name(u), VK.QUALITY[int(u.q)].color.to_html(false), VK.unit_quality(u),
		" · ".join(tiers), VK.skill_name(tk), " (Thăng Cấp)" if Actives.unit_up(u) > 0 else "", ", ".join(ps)]



var _adm_sel_last := -2


func _adm_frame() -> void:
	_adm_fill_qi()
	if adm_god and bview != null and bview.battle != null:
		for f in bview.battle.units:
			if f.alive:
				f.hp = f.max_hp
	if adm.visible and G != null and G.sel != _adm_sel_last:
		_adm_sel_last = G.sel
		_adm_render_unit()
