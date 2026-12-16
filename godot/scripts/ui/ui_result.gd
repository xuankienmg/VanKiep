extends "res://scripts/ui/ui_tree.gd"
## Màn tổng kết + lớp phủ hộp thoại.
## Một tầng của giao diện main.gd (chuỗi kế thừa: ui_base → ui_home → ui_tree → ui_result → ui_board → ui_play → ui_admin → main).


# ================= TỔNG KẾT =================
func _build_result() -> void:
	result_scr = full(Control.new())
	add_child(result_scr)
	r_bg = full(TextureRect.new())
	r_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	result_scr.add_child(r_bg)
	var dim := full(ColorRect.new())
	dim.color = Color(0.067, 0.055, 0.047, 0.72)
	result_scr.add_child(dim)
	var m := full(MarginContainer.new())
	for s in ["left", "right"]:
		m.add_theme_constant_override("margin_" + s, 64)
	for s in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 40)
	result_scr.add_child(m)
	r_box = VBoxContainer.new()
	r_box.add_theme_constant_override("separation", 22)
	m.add_child(r_box)


func render_result() -> void:
	var win: bool = G.result == "win"
	r_bg.texture = VK.tex(VK.BG_WIN if win else VK.BG_LOSE)
	clear(r_box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 24)
	r_box.add_child(head)
	var seal := PanelContainer.new()
	seal.add_theme_stylebox_override("panel", box(Color(0, 0, 0, 0), C_RED, 4, 10, 12))
	seal.add_child(label("胜" if win else "败", 64, C_RED))
	head.add_child(seal)
	var hv := VBoxContainer.new()
	hv.size_flags_vertical = SIZE_SHRINK_CENTER
	head.add_child(hv)
	var cleared: int = Game.WAVE_COUNT if win else G.wave - 1
	hv.add_child(label("VƯỢT %d/%d ĐỢT · HẠ %d BOSS · %s" % [cleared, Game.WAVE_COUNT, G.stats.bosses.size(), "CHIẾN THẮNG" if win else "THẤT THỦ"], 13, Color(0.66, 0.6, 0.54)))
	hv.add_child(heading("Tông môn trụ vững" if win else "Thất thủ", 40))
	var sub_txt: String = "Yêu triều tràn qua sơn môn ở đợt %d." % G.wave
	if win:
		var last_boss: String = VK.WAVES[Game.WAVE_COUNT - 1][0][0]
		sub_txt = "%s đã bị hạ. Linh mạch còn %d / %d." % [VK.ENEMY[last_boss].n, maxi(0, G.veins), G.vein_max]
	hv.add_child(label(sub_txt, 15, Color(0.85, 0.8, 0.72)))

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 18)
	r_box.add_child(cols)
	var st = G.stats
	var tot: int = maxi(1, st.khac + st.bi + st.neu)
	var p1 := panel(cols, "Xếp đội theo ngũ hành", true)
	p1.get_parent().size_flags_horizontal = SIZE_EXPAND_FILL
	p1.add_child(rich("[font_size=40][color=%s]%d%%[/color][/font_size] đòn đánh là đòn khắc" % [GOOD, roundi(100.0 * st.khac / tot)], 13))
	p1.add_child(rich("[color=%s]Khắc ×1,3[/color]  %d%%\nThường  %d%%\n[color=%s]Bị khắc ×0,8[/color]  %d%%" % [GOOD, roundi(100.0 * st.khac / tot), roundi(100.0 * st.neu / tot), BAD, roundi(100.0 * st.bi / tot)], 13))
	var sp = st.spend
	var p2 := panel(cols, "Hợp thành & tu luyện", true)
	p2.get_parent().size_flags_horizontal = SIZE_EXPAND_FILL
	p2.add_child(rich("[font_size=40]%d[/font_size] lần hợp thành" % st.merges, 13))
	p2.add_child(rich("Kết Đan: %s" % (", ".join(st.ket_dan) if not st.ket_dan.is_empty() else "—"), 13))
	var p3 := panel(cols, "Đội hình cuối", true)
	p3.get_parent().size_flags_horizontal = SIZE_EXPAND_FILL
	for u in G.on_field():
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		h.add_child(portrait(u, 46))
		var sk_list := []
		for sk in u.skills:
			sk_list.append("%s Lv%d" % [Game.skill_name(sk), int(u.skills[sk])])
		var extra: String = ", ".join(sk_list) if not sk_list.is_empty() else "—"
		h.add_child(rich("[b]%s · %s[/b]\n[color=%s][font_size=11]%s · %s[/font_size][/color]" % [VK.SECT[u.sect].name, Game.realm_name(u), GOLD if u.realm == 2 else MUTED, u.el, extra], 13))
		p3.add_child(h)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 30)
	r_box.add_child(foot)
	foot.add_child(rich("[font_size=24][b]%d[/b][/font_size]\n[color=%s]lần chiêu mộ[/color]" % [st.spins, MUTED], 12))
	foot.add_child(rich("[font_size=24][b]%d[/b][/font_size]\n[color=%s]đệ tử chiêu mộ[/color]" % [st.recruited, MUTED], 12))
	var spc := Control.new()
	spc.size_flags_horizontal = SIZE_EXPAND_FILL
	foot.add_child(spc)
	var dv := PanelContainer.new()
	dv.add_theme_stylebox_override("panel", box(Color(0.16, 0.125, 0.086), Color(0.42, 0.29, 0.13), 1, 10, 12))
	dv.size_flags_vertical = SIZE_SHRINK_CENTER
	foot.add_child(dv)
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 12)
	dv.add_child(dh)
	dh.add_child(texrect(VK.ICON_DAO_VAN, 44))
	var dvl := rich("[font_size=28][color=#f0c96a][b]+%d[/b][/color][/font_size]\nĐạo Vận" % G.dao_van_earned, 12)
	dvl.autowrap_mode = TextServer.AUTOWRAP_OFF
	dvl.size_flags_horizontal = SIZE_SHRINK_BEGIN
	dh.add_child(dvl)
	var br := []
	for b in G.dao_van_breakdown:
		br.append("%s +%d" % [b[0], b[1]])
	var bl := label("\n".join(br), 11, Color(0.66, 0.6, 0.54))
	dh.add_child(bl)
	var back := primary(btn("Về màn hình chính  →", func():
		G = null
		bview.game = null
		show_screen("home")))
	back.custom_minimum_size = Vector2(230, 52)
	back.size_flags_vertical = SIZE_SHRINK_CENTER
	foot.add_child(back)


# ================= OVERLAY (chọn pháp bảo) =================
func _build_overlay() -> void:
	overlay = full(Control.new())
	overlay.visible = false
	add_child(overlay)
	var dim := full(ColorRect.new())
	dim.color = Color(0, 0, 0, 0.65)
	overlay.add_child(dim)
	var cc := full(CenterContainer.new())
	overlay.add_child(cc)
	var mp := PanelContainer.new()
	mp.add_theme_stylebox_override("panel", box(C_PANEL, C_GOLD, 1, 12, 20))
	mp.custom_minimum_size.x = 540
	cc.add_child(mp)
	modal_box = VBoxContainer.new()
	modal_box.add_theme_constant_override("separation", 8)
	mp.add_child(modal_box)


## Bảng chọn bị động: Trúc Cơ (`choice`) trước, rồi giữ/thay khi đã đủ bị động (`swap`); hiện lần lượt từng đệ tử,
## không hiện khi đang quay/trong trận.
func _render_overlay() -> void:
	clear(modal_box)
	overlay.visible = false
	if G == null or screen != "play" or G.phase != "prep" or bview.battle != null or rolling:
		return
	var ids: Array = G.pending_choice_ids()
	if ids.is_empty():
		return
	var uid: int = ids[0]
	var u = G.get_unit(uid)
	overlay.visible = true
	if u.choice.is_empty():
		if u.get("swap", []).is_empty(): # chỉ còn lượt chưa rút (không xảy ra trong luồng thường)
			overlay.visible = false
			return
		_render_swap(u)
		return
	var head: Dictionary = Game.boon_head(u)
	if String(head.get("kind", "")) == "tk":
		_render_tk_boon(u, head)
		return
	var step := " · bước 2/2" if not head.is_empty() else ""
	if int(head.get("realm", 1)) >= 2:
		_render_ult_boon(u, step)
		return
	modal_box.add_child(heading("%s %s đột phá Trúc Cơ%s: chọn 1 bị động" % [VK.SECT[u.sect].name, u.el, step], 18))
	for sid in u.choice:
		var skill_id: String = sid
		var p: Dictionary = VK.PASSIVES[skill_id]
		var tag: String = "Ngũ hành " + String(p.element) if p.tier == "truc_co_hanh" else "Môn " + String(VK.SECT[u.sect].short)
		var label := "%s  [%s]\n%s" % [p.name, tag, Passives.summary(skill_id, 1, true)]
		var pv: int = Game.choice_ver(u)
		var b := btn(label, func():
			G.choose_passive(uid, skill_id, pv)
			sfx.play("unlock")
			render_play()) # render_play tự gọi _render_overlay: đóng hộp thoại hoặc sang đệ tử kế
		b.icon = Passives.icon(skill_id)
		b.add_theme_constant_override("icon_max_width", 38)
		b.add_theme_constant_override("h_separation", 8)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = SIZE_FILL
		b.custom_minimum_size.y = 56
		modal_box.add_child(b)
	if G.can_reroll_offer(uid): # ◇ Tái Ngộ: rút lại bảng chọn, 1 lần mỗi ván
		var rr := btn("Tái Ngộ · rút lại bảng chọn (1 lần/ván)", func():
			G.reroll_offer(uid)
			render_play())
		rr.add_theme_color_override("font_color", C_GOLD)
		modal_box.add_child(rr)


## Lượt bị động Kết Đan: chọn 1 trong 3 thần thông của môn (thẻ "ult:<id>", spec v2 §5.1).
func _render_ult_boon(u, step: String) -> void:
	var uid: int = int(u.id)
	modal_box.add_child(heading("%s %s đột phá Kết Đan%s: chọn 1 thần thông" % [VK.SECT[u.sect].name, u.el, step], 18))
	for card in u.choice:
		var cid: String = card
		var d: Dictionary = VK.ULTS[cid.substr(4)]
		var uv: int = Game.choice_ver(u)
		var b := btn("◆ %s\n%s" % [d.name, d.desc], func():
			G.choose_passive(uid, cid, uv)
			sfx.play("unlock")
			render_play())
		b.add_theme_color_override("font_color", C_GOLD)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = SIZE_FILL
		b.custom_minimum_size.y = 56
		b.tooltip_text = String(d.desc)
		modal_box.add_child(b)


## Lượt tuyệt kĩ của thẻ đột phá: Tăng lực / Đổi chiêu (spec 2026-12-16-bi-dong-ba-canh-gioi-v2, giai đoạn 1).
func _render_tk_boon(u, head: Dictionary) -> void:
	var uid: int = u.id
	var realm := int(head.realm)
	modal_box.add_child(heading("%s %s đột phá %s · bước 1/2: tuyệt kĩ" % [VK.SECT[u.sect].name, u.el, VK.REALMS[realm]], 18))
	var ver: int = Game.choice_ver(u) # gửi kèm khi chọn: bảng đã đổi (nhấn kép, thẻ cũ) thì Game từ chối
	var tk := Actives.unit_tk(u)
	var own: Array = Actives.unit_buffs(u)
	var cur := "Hiện tại: %s%s Lv%d" % [Actives.unit_tk_name(u), " (Hoá)" if Actives.is_hoa(u) else "", Actives.unit_lv(u)]
	if not own.is_empty():
		cur += " · " + ", ".join(own.map(func(b): return Actives.buff_name(b)))
	modal_box.add_child(label(cur, 13, Color(0.75, 0.7, 0.62)))
	var picked := [false] # khoá sau lần nhấn đầu (chống nhấn kép)
	for c in u.choice:
		var card: String = c
		var tx: Array = Actives.card_text(card, u)
		var b := btn("%s\n%s" % [tx[0], tx[1]], func():
			if picked[0]:
				return
			if Game.needs_replace(u, card): # đủ ô buff: chọn buff cũ để thay trước
				_render_buff_replace(u, card, ver)
				return
			picked[0] = true
			G.pick_boon(uid, card, "", ver)
			sfx.play("unlock")
			render_play())
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = SIZE_FILL
		b.custom_minimum_size.y = 56
		b.tooltip_text = Actives.tooltip(card.substr(4).get_slice("+", 0), mini(VK.TK_MAX_LV, Actives.unit_lv(u) + 1)) if card.begins_with("tks:") else Actives.tooltip(tk, Actives.unit_lv(u))
		if card.begins_with("tks:"):
			b.add_theme_color_override("font_color", Color(0.65, 0.85, 1.0))
		elif card == "tkh":
			b.add_theme_color_override("font_color", Color(0.89, 0.66, 1.0)) # Hoá: tím (cùng màu dấu ◈ ở panel Nhân vật)
			b.tooltip_text = "%s → %s\n%s" % [Actives.tk_name(tk), Actives.hoa_name(tk), Actives.hoa_text(tk, Actives.unit_lv(u))]
		modal_box.add_child(b)
	if G.can_reroll_offer(uid):
		var rr := btn("Tái Ngộ · rút lại bảng chọn (1 lần/ván)", func():
			G.reroll_offer(uid)
			render_play())
		rr.add_theme_color_override("font_color", C_GOLD)
		modal_box.add_child(rr)


## Thẻ Tăng lực khi đã đủ ô buff: chọn buff cũ để thay (hoặc quay lại bảng thẻ).
func _render_buff_replace(u, card: String, ver: int) -> void:
	clear(modal_box)
	var uid: int = int(u.id)
	var nb := card.substr(4)
	var tk := Actives.unit_tk(u)
	modal_box.add_child(heading("Nhận %s: chọn buff cũ để thay" % Actives.buff_name(nb), 18))
	modal_box.add_child(label(Actives.buff_text(nb, tk), 13, Color(0.75, 0.7, 0.62)))
	var picked := [false]
	for ob in Actives.unit_buffs(u):
		var old: String = ob
		var b := btn("Thay %s\n%s" % [Actives.buff_name(old), Actives.buff_text(old, tk)], func():
			if picked[0]:
				return
			picked[0] = true
			G.pick_boon(uid, card, old, ver)
			sfx.play("unlock")
			render_play())
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = SIZE_FILL
		b.custom_minimum_size.y = 56
		modal_box.add_child(b)
	var back := btn("← Quay lại bảng thẻ", func(): _render_overlay())
	back.add_theme_color_override("font_color", C_GOLD)
	modal_box.add_child(back)


## Nút một bị động trong bảng chọn (icon, tên, cấp, chỉ số).
func _passive_btn(id: String, lv: int, title: String, cb: Callable) -> Button:
	var b := btn("%s\n%s Lv%d · %s" % [title, Game.skill_name(id), lv, Passives.summary(id, lv, true)], cb)
	b.icon = Passives.icon(id)
	b.tooltip_text = Passives.tooltip(id, lv)
	b.add_theme_constant_override("icon_max_width", 38)
	b.add_theme_constant_override("h_separation", 8)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = SIZE_FILL
	b.custom_minimum_size.y = 56
	return b


## Đã đủ Game.MAX_PASSIVES bị động mà có bị động mới: giữ nguyên, hoặc chọn 1 bị động cũ để thay.
func _render_swap(u) -> void:
	var uid: int = u.id
	var e: Array = u.swap[0]
	var new_id: String = e[0]
	var new_lv: int = int(e[1])
	modal_box.add_child(heading("%s %s đã đủ %d bị động" % [VK.SECT[u.sect].name, u.el, Game.MAX_PASSIVES], 18))
	var nb := _passive_btn(new_id, new_lv, "Bị động mới", func(): pass)
	nb.disabled = true
	nb.focus_mode = Control.FOCUS_NONE
	modal_box.add_child(nb)
	var keep := btn("Giữ bị động hiện có (bỏ %s)" % Game.skill_name(new_id), func():
		G.resolve_swap(uid, "")
		render_play())
	keep.custom_minimum_size.y = 40
	modal_box.add_child(keep)
	modal_box.add_child(label("Hoặc thay một bị động đang có bằng %s Lv%d:" % [Game.skill_name(new_id), new_lv], 13, Color(0.75, 0.7, 0.62)))
	for sid in u.skills:
		var old_id: String = sid
		var note := "" if Passives.stat_active(u, old_id) else " (kế thừa)"
		modal_box.add_child(_passive_btn(old_id, mini(VK.MAX_LV, int(u.skills[old_id])), "Thay" + note, func():
			G.resolve_swap(uid, old_id)
			sfx.play("unlock")
			render_play()))
