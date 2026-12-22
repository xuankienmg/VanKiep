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
			sk_list.append(Game.skill_name(sk))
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
const RealmReveal = preload("res://scripts/ui/realm_reveal.gd")
var realm_reveal: RealmReveal


func _celebrate_breakthrough(u: Dictionary) -> void:
	if realm_reveal == null:
		realm_reveal = RealmReveal.new()
		bview.add_child(realm_reveal)
		realm_reveal.finished.connect(_render_overlay)
	G.sel = u.id
	dock_tab = "roster"
	bview.summon_fx.show_unit(u.id)
	bview.banner_t = 0.0
	realm_reveal.begin(u, sfx.low_flash)
	sfx.play("summon_truc_co" if u.realm == 1 else "summon_ket_dan")
	render_play()
	var index: int = G.units.find(u)
	if index >= 0:
		var scroll := roster_row.get_parent() as ScrollContainer
		scroll.ensure_control_visible.call_deferred(roster_row.get_child(index))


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
	overlay.modulate.a = 1.0
	if G == null or screen != "play" or bview.battle != null or rolling:
		return
	if G.phase == "relic_pick":
		overlay.visible = _render_relic_pick()
		return
	if G.phase != "prep":
		return
	if realm_reveal != null and realm_reveal.visible:
		# Giữ lớp chặn thao tác, đợi hiệu ứng trên sân xong mới hiện bảng chọn.
		overlay.modulate.a = 0.0
		overlay.visible = true
		return
	if not G.encounter.is_empty():
		var candidate = G.get_unit(G.encounter.uid)
		if candidate != null:
			overlay.visible = true
			_render_encounter(candidate)
			return
		G.encounter = {}
	var ids: Array = G.pending_choice_ids()
	if ids.is_empty():
		overlay.visible = _render_relic_pick() or _render_merchant() # thưởng boss chọn cổ vật; Thương Nhân Thần Bí ghé: bảng hàng giữa màn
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
	var step := " · Bước 2/2" if not head.is_empty() else ""
	if int(head.get("realm", 1)) >= 2:
		_render_ult_boon(u, step)
		return
	var cards := _skill_row(u, "Chọn một kỹ năng bị động", "Trúc Cơ" + step)
	for sid in u.choice:
		var skill_id: String = sid
		var p: Dictionary = VK.PASSIVES[skill_id]
		var tag: String = "Ngũ hành " + String(p.element) if p.tier == "truc_co_hanh" else "Môn " + String(VK.SECT[u.sect].short)
		var pv: int = Game.choice_ver(u)
		var b := btn("", func():
			G.choose_passive(uid, skill_id, pv)
			sfx.play("unlock")
			render_play())
		cards.add_child(_passive_card(u, b, skill_id, tag, "Lĩnh ngộ", u.choice.size()))
	if G.can_reroll_offer(uid): # ◇ Tái Ngộ: rút lại bảng chọn, 1 lần mỗi ván
		var rr := btn("Tái Ngộ · rút lại bảng chọn (1 lần/ván)", func():
			G.reroll_offer(uid)
			render_play())
		rr.add_theme_color_override("font_color", C_GOLD)
		modal_box.add_child(rr)


## Lượt bị động Kết Đan: chọn 1 trong 3 thần thông của môn (thẻ "ult:<id>", spec v2 §5.1).
func _render_ult_boon(u, step: String) -> void:
	var uid: int = int(u.id)
	var cards := _skill_row(u, "Chọn một thần thông", "Kết Đan" + step)
	for card in u.choice:
		var cid: String = card
		var uv: int = Game.choice_ver(u)
		var b := btn("", func():
			G.choose_passive(uid, cid, uv)
			sfx.play("unlock")
			render_play())
		cards.add_child(_ult_card(cid.substr(4), b))


func _ult_card(id: String, pick: Button) -> Control:
	var d: Dictionary = VK.ULTS[id]
	return _choice_card(pick, d.name, "Thần thông", C_GOLD, _skill_art(id),
		VK.SECT[d.sect].name, _skill_values(d.desc), "Lĩnh ngộ", 368, false, true)


## Lượt tuyệt kĩ của thẻ đột phá: Tăng lực / Đổi chiêu (spec 2026-12-16-bi-dong-ba-canh-gioi-v2, giai đoạn 1).
func _render_tk_boon(u, head: Dictionary) -> void:
	var uid: int = u.id
	var realm := int(head.realm)
	var ver: int = Game.choice_ver(u) # gửi kèm khi chọn: bảng đã đổi (nhấn kép, thẻ cũ) thì Game từ chối
	var tk := Actives.unit_tk(u)
	var own: Array = Actives.unit_buffs(u)
	var name_now := Actives.unit_tk_name(u)
	var can_switch: bool = u.choice.any(func(c): return String(c).begins_with("tks:"))
	var title := "Nâng cấp hoặc đổi %s" % name_now if can_switch else "Chọn cách nâng cấp %s" % name_now
	var info := "%s · Bước 1/2" % VK.REALMS[realm]
	if not own.is_empty():
		info += "   |   Đang dùng " + ", ".join(own.map(func(b): return Actives.buff_name(b)))
	var cards := _skill_row(u, title, info)
	var picked := [false] # khoá sau lần nhấn đầu (chống nhấn kép)
	for c in u.choice:
		var card: String = c
		var b := btn("", func():
			if picked[0]:
				return
			if Game.needs_replace(u, card): # đủ ô buff: chọn buff cũ để thay trước
				_render_buff_replace(u, card, ver)
				return
			picked[0] = true
			G.pick_boon(uid, card, "", ver)
			sfx.play("unlock")
			render_play())
		var buff := card.begins_with("tkb:")
		var change := card.begins_with("tks:")
		var id := card.substr(4).get_slice("+", 0)
		var target := id if change else tk
		var accent := C_GOLD if buff else Color("88d5ff" if change else "d7a4ff")
		var preview := _buff_comparison(u, id) if buff else _transform_comparison(u, card, realm)
		var detail: String = preview.detail
		var action := "Đổi chiêu" if change else "Hoá tuyệt kỹ"
		if buff:
			action = "Chọn tăng lực cần bỏ" if Game.needs_replace(u, card) else "Nâng cấp"
			if Game.needs_replace(u, card):
				detail += "\n\nTạm tính khi giữ các tăng lực cũ. Chọn để xem từng phương án thay."
		b.accessibility_description = _stat_tags.sub(preview.sub + "\n" + detail, "", true)
		var art := _skill_art(id) if buff else _cast_image(u, target, card == "tkh")
		cards.add_child(_choice_card(b, preview.title, preview.badge, accent, art, preview.sub, detail, action, 398, false, buff))
	if G.can_reroll_offer(uid):
		var rr := btn("Tái Ngộ · rút lại bảng chọn (1 lần/ván)", func():
			G.reroll_offer(uid)
			render_play())
		rr.add_theme_color_override("font_color", C_GOLD)
		modal_box.add_child(rr)


func _transform_comparison(u, card: String, realm: int) -> Dictionary:
	var result := Actives.transform_preview(u, card, realm)
	var current := Actives.unit_preview(u, Actives.unit_lv(u))
	var level: String = VK.REALMS[int(u.get("realm", 0))]
	var lines := PackedStringArray()
	for note in result.notes:
		var color := "#87e7bd"
		if note.begins_with("Thay") or note.begins_with("Mất"):
			color = "#ffb282"
		lines.append("[color=%s][b]%s[/b][/color]" % [color, note])
	# Hai chiêu khác nhau không có cùng thứ tự chỉ số. Chỉ so sánh trực tiếp khi Hoá giữ mẫu mô tả.
	var same_effect: bool = card == "tkh" and VK.ACTIVES[Actives.unit_tk(u)].kind != "sky_strike"
	lines.append(_skill_values(result.detail, current.detail if same_effect else "", 1))
	return {
		"title": result.title, "badge": "Hoá" if card == "tkh" else "Đổi chiêu",
		"sub": "%s · Hồi chiêu %s" % [level, _skill_values(result.cd, current.cd, -1)],
		"detail": "\n".join(lines),
	}


## Tiêu đề nói rõ công dụng. Tên tăng lực vẫn hiện trên ảnh để đối chiếu với panel Nhân vật.
func _buff_title(id: String, tk: String) -> String:
	var kind: String = VK.ACTIVES[tk].kind
	match id:
		"lv": return "Tuyệt kỹ mạnh thêm một bậc"
		"cd": return "Giảm thời gian hồi chiêu"
		"first_power": return "Tăng sức mạnh lần dùng đầu"
		"crit": return "Thêm cơ hội bạo kích"
		"pow":
			return {
				"guard": "Tăng lượng giáp",
				"heal_array": "Tăng lượng máu hồi",
				"buff": "Tăng công và tốc đánh",
				"puppet": "Tăng máu và sát thương khôi lỗi",
				"overdrive": "Tăng công cho khôi lỗi",
				"soul_link": "Tăng sát thương và phần san",
				"tame": "Tăng xác suất thu phục",
				"substitute": "Tăng lượng máu giữ lại",
				"bomb": "Tăng máu rối và sát thương nổ",
				"merge": "Tăng công và tốc đánh khi hợp thể",
				"debuff": "Tăng mức suy yếu",
			}.get(kind, "Tăng sát thương tuyệt kỹ")
		"area":
			return {
				"dash": "Tăng tầm lao và xuyên",
				"net": "Đánh thêm một mục tiêu",
				"smite": "Mở rộng vùng sét lan",
				"buff": "Buff thêm một đồng đội",
				"soul_link": "Nối thêm một yêu",
				"mark": "Kéo dài ấn",
				"substitute": "Kéo dài rối thế thân",
				"bomb": "Mở rộng vùng nổ",
				"merge": "Kéo dài hợp thể",
				"tame": "Tăng tầm thu phục",
				"puppet": "Kéo dài triệu hồi",
				"overdrive": "Kéo dài cường hóa",
				"stampede": "Tăng quãng đường đàn thú lao tới",
				"roar": "Mở rộng phạm vi tác động",
			}.get(kind, "Tăng phạm vi và thời gian")
	return Actives.buff_name(id)


## compare = false: chỉ hiện số sau khi có buff (thẻ kĩ năng ở tab Nhân vật), không "cũ → mới".
func _buff_comparison(u, added: String, removed := "", compare := true) -> Dictionary:
	var pair := Actives.buff_preview(u, added, removed)
	var level: String = VK.REALMS[int(u.get("realm", 0))] + (" · Thăng Cấp" if added == "lv" else "")
	var intro := Actives.buff_text(added, Actives.unit_tk(u)) if removed.is_empty() else "Hiệu ứng bị mất · " + _buff_title(removed, Actives.unit_tk(u)).to_lower()
	var timing := ""
	var base: Dictionary = pair[0] if compare else pair[1]
	if pair[1].first != pair[0].first:
		timing = "Dùng lần đầu sau %s.\n" % _skill_values(pair[1].first, base.first, -1)
	return {
		"title": _buff_title(added, Actives.unit_tk(u)),
		"badge": "Tăng lực · " + Actives.buff_name(added),
		"summary": intro,
		"sub": "%s · Hồi chiêu %s" % [level, _skill_values(pair[1].cd, base.cd, -1)],
		"detail": ("" if added == "lv" else _skill_values(intro) + "\n\n") + timing + _skill_values(pair[1].detail, base.detail, 1),
	}


## Thẻ Tăng lực khi đã đủ ô buff: chọn buff cũ để thay (hoặc quay lại bảng thẻ).
func _render_buff_replace(u, card: String, ver: int) -> void:
	clear(modal_box)
	var uid: int = int(u.id)
	var nb := card.substr(4)
	var tk := Actives.unit_tk(u)
	var cards := _skill_row(u, "Bỏ tăng lực nào để nhận %s?" % Actives.buff_name(nb), Actives.unit_tk_name(u) + " · " + _buff_title(nb, tk))
	var picked := [false]
	for ob in Actives.unit_buffs(u):
		var old: String = ob
		var b := btn("", func():
			if picked[0]:
				return
			picked[0] = true
			G.pick_boon(uid, card, old, ver)
			sfx.play("unlock")
			render_play())
		var preview := _buff_comparison(u, nb, old)
		cards.add_child(_choice_card(b, "Bỏ " + Actives.buff_name(old), "Đang dùng", Color("ffa891"), _skill_art(old),
			preview.sub, preview.detail, "Đổi lấy " + Actives.buff_name(nb), 368, false, true))
	var back := btn("← Quay lại bảng thẻ", func(): _render_overlay())
	back.add_theme_color_override("font_color", C_GOLD)
	modal_box.add_child(back)


func _skill_row(u, title: String, detail := "") -> HBoxContainer:
	var h := heading(title, 23)
	h.add_theme_font_override("font", caps_font)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modal_box.add_child(h)
	var info := label("%s · Linh căn %s" % [VK.SECT[u.sect].name, u.el] + ("   |   " + detail if detail else ""), 15)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	modal_box.add_child(info)
	var cards := HBoxContainer.new()
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.add_theme_constant_override("separation", 14)
	modal_box.add_child(cards)
	return cards


## Thẻ bị động: hiệu ứng ở bậc theo cảnh giới hiện tại của u (kĩ năng không còn cấp riêng).
func _passive_card(u, b: Button, id: String, tag: String, action: String, count: int) -> Control:
	var art := _skill_art(id)
	var realm := int(u.realm)
	var lv := Passives.realm_lv(realm)
	b.tooltip_text = Passives.tooltip(id, realm)
	return _choice_card(b, Game.skill_name(id), tag, Color("8ce0c2"), art, VK.REALMS[realm],
		_skill_values(Passives.summary(id, lv, Passives.stat_active(u, id) if u.skills.has(id) else true)), action, mini(368, int(1260.0 / count)), false, true)


# Thứ tự từng hàng trong bộ tranh, độc lập với thứ tự dữ liệu cân bằng.
const SKILL_ROWS := [
	["thu.linh_tuc", "thu.liep_nha", "thu.doc_trao"],
	["thu.huyet_khe", "thu.bay_dan", "thu.thu_tinh"],
	["tran.ho_phu", "tran.dinh_an", "tran.lien_hoan"],
	["tran.sinh_khi", "tran.tran_nhan", "tran.phuc_hy"],
	["khoi.phi_luan", "khoi.thiet_xuyen", "khoi.gai_dong"],
	["khoi.lien_kich", "khoi.hoa_duoc", "khoi.xao_thu"],
	["the.a", "the.b", "the.thiet_bo"],
	["the.long_tuong", "the.dich_can", "the.phuc_ma"],
	["kiem.a", "kiem.b", "kiem.doc_co"],
	["kiem.thanh_lien", "kiem.lang_ba", "kiem.tru_tien"],
	["loi.a", "loi.b", "loi.tu_tieu"],
	["loi.oanh_dinh", "loi.dan_loi", "loi.ho_the"],
	["dan.a", "dan.doc_dan", "dan.bo_de"],
	["dan.b", "dan.hoa_huong", "dan.bach_thao"],
	["hanh.kim", "hanh.moc", "hanh.thuy"],
	["hanh.hoa", "hanh.tho", "the.thiet_son"],
	["the.ho_phap", "kiem.pha_giap", "kiem.van_hoa"],
	["loi.loi_hoa", "loi.loi_nguc", "dan.dieu_dan"],
	["dan.kim_dan", "lv", "cd"],
	["pow", "first_power", "area"],
	["crit", "than_thu", "bach_ho"],
	["da_liep", "thien_can", "dia_phuc"],
	["sinh_mon", "thien_co_no", "dong_giap"],
	["pha_quan", "kim_than", "ban_thach"],
	["ho_giao", "van_kiem", "doan_hon"],
	["kiem_vuc", "thien_loi", "loi_kiep"],
	["loi_bao", "cuu_chuyen", "van_linh"],
	["doc_kinh"],
]
# Mốc chia theo chiều dọc của từng tấm, đo trên bản xem trước rộng 450.
const SKILL_EDGES := [
	[0, 74, 147, 219, 292, 375],
	[0, 72, 142, 213, 285, 375],
	[0, 71, 142, 214, 285, 375],
	[0, 75, 150, 225, 300, 375],
	[0, 75, 150, 225, 300, 375],
	[0, 99, 199, 300],
]


func _skill_art(id: String) -> Texture2D:
	if VK.ULTS.has(id):
		var portrait := VK.tex("res://assets/skills/%s_ult_cast.png" % id)
		if portrait != null:
			return portrait
	for row in SKILL_ROWS.size():
		var col: int = SKILL_ROWS[row].find(id)
		if col < 0:
			continue
		@warning_ignore("integer_division")
		var sheet := row / 5
		var edges: Array = SKILL_EDGES[sheet]
		var y := row % 5
		var art := AtlasTexture.new()
		art.atlas = VK.tex("res://assets/skills/cards/skills_%d.png" % sheet)
		var w := art.atlas.get_width() / 3.0
		var scale_y: float = float(art.atlas.get_height()) / edges.back()
		art.region = Rect2(col * w, edges[y] * scale_y, w, (edges[y + 1] - edges[y]) * scale_y).grow(-5)
		art.filter_clip = true
		return art
	push_warning("Thiếu tranh kỹ năng " + id)
	return Passives.icon(id)


const EncounterPose = preload("res://scripts/tk_scene.gd")
const ENCOUNTER_TYPES := {
	"soul_link": ["Nối tơ", "68e1dc"], "mark": ["Đánh dấu", "ffbc74"],
	"substitute": ["Thế mạng", "ff9947"], "bomb": ["Tự bạo", "ff9581"],
	"merge": ["Hợp thể", "ff91bd"], "devour": ["Cắn nuốt", "ff9581"],
	"puppet": ["Triệu hồi", "e7b870"], "overdrive": ["Cường hóa khôi lỗi", "68e1dc"],
	"hunt": ["Lệnh truy sát", "ff91bd"], "tame": ["Đổi phe 6 giây", "76efbb"],
	"stampede": ["Đàn thú xung phong", "ffbc74"], "roar": ["Choáng diện rộng", "ffbc74"], "guard": ["Phòng thủ", "80d6ff"],
	"dash": ["Đẩy lùi", "ff9581"], "sky_strike": ["Đơn mục tiêu", "ffb36e"],
	"sword_array": ["Làm chậm", "84d8d2"], "six_beams": ["Xuyên phá", "b7b1ff"],
	"net": ["Đa mục tiêu", "b1ccff"], "field": ["Khống chế", "c9a2ff"],
	"smite": ["Sát thương lan", "ffd080"], "buff": ["Tăng sức mạnh", "ffbd77"],
	"heal_array": ["Hồi máu", "81e6b0"], "debuff": ["Suy yếu", "dbabff"],
}


func _render_encounter(u: Dictionary) -> void:
	var title := heading("✦   CƠ DUYÊN   ✦", 26)
	title.add_theme_font_override("font", caps_font)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modal_box.add_child(title)
	var info := label("%s    ·    %s    ·    Linh căn %s" % [VK.SECT[u.sect].name, VK.QUALITY[u.q].name, u.el], 17, VK.QUALITY[u.q].color.lightened(0.35))
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modal_box.add_child(info)
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 18)
	modal_box.add_child(cards)
	for option in G.encounter.options:
		cards.add_child(_encounter_card(u, option, cards.get_child_count() == 1))


func _encounter_card(u: Dictionary, tk: String, right: bool) -> Control:
	var run_g = G
	var uid: int = u.id
	var tag: Array = ENCOUNTER_TYPES.get(VK.ACTIVES[tk].kind, ["Tuyệt kỹ", "efd695"])
	var pick := btn("", func():
		if G == run_g and G.choose_encounter(uid, tk):
			sfx.play("summon_win")
			render_play()
			bview.show_banner("Cơ Duyên · " + Actives.tk_name(tk), C_GOLD, 1.4))
	pick.accessibility_name = "Chọn %s · %s" % [VK.SECT[u.sect].name, Actives.tk_name(tk)]
	return _choice_card(pick, Actives.tk_name(tk), tag[0], Color(tag[1]), _cast_image(u, tk),
		"Hồi chiêu  ·  %s giây" % Actives.num(Actives.cd(tk, 1)), _skill_values(Actives.effect_text(tk, 1)), "Chọn đệ tử", 372, right, false, 228)


func _cast_image(u: Dictionary, tk: String, preview_hoa := false) -> Texture2D:
	var key := tk.replace(".", "_")
	# Khi đổi chiêu, đệ tử đã Hoá vẫn giữ Hoá trên chiêu mới.
	if preview_hoa or Actives.is_hoa(u):
		var evolved := VK.tex("res://assets/skills/%s_hoa_cast.png" % key)
		if evolved != null:
			return evolved
	var art := VK.tex("res://assets/skills/%s_cast.png" % key)
	if art != null:
		return art
	# Bộ tư thế thi triển chỉ có tranh cũ. Dùng cùng sprite chibi với đệ tử trên sân.
	if VK.USE_CHIBI:
		return VK.tex(VK.SECT[u.sect].sprite)
	var pose: String = EncounterPose.POSE[tk][0]
	var path: String = VK.SECT[u.sect].sprite if pose.begins_with("../") else EncounterPose.POSE_DIR % pose
	return VK.tex(path)


func _is_cast_art(image: Texture2D) -> bool:
	return image != null and image.resource_path.ends_with("_cast.png")


func _draw_skill_art(art: Control, image: Texture2D, accent: Color, right: bool, illustration: bool) -> void:
	var cast_art := _is_cast_art(image)
	if not illustration and not cast_art:
		var landscape := texrect("res://assets/backgrounds/bg_lane.png", 0)
		landscape.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		landscape.flip_h = right
		landscape.modulate = accent.lightened(0.25)
		landscape.mouse_filter = MOUSE_FILTER_IGNORE
		art.add_child(full(landscape))
	var figure := TextureRect.new()
	figure.texture = image
	figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	figure.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if illustration and not cast_art else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	figure.flip_h = right
	figure.mouse_filter = MOUSE_FILTER_IGNORE
	art.add_child(full(figure))


# So sánh từng con số trong cùng mẫu mô tả. Bỏ qua nhãn Lv và giữ cả dấu, phần thập phân, đơn vị.
var _stat_pattern := RegEx.create_from_string(r"(?<![Lv0-9])[+−-]?[0-9]+(?:[.,][0-9]+)?(?:%|s\b)?")
var _stat_tags := RegEx.create_from_string(r"\[/?(?:color(?:=#[0-9a-fA-F]+)?|b|u)\]")


func _skill_values(value: String, previous := "", better_direction := 0) -> String:
	var old := _stat_pattern.search_all(previous)
	var out := ""
	var start := 0
	var index := 0
	for hit in _stat_pattern.search_all(value):
		out += value.substr(start, hit.get_start() - start)
		var token := hit.get_string()
		var current := old[index].get_string() if index < old.size() else token
		var time := token.ends_with("s") or value.substr(hit.get_end(), 5) == " giây"
		out += "[color=%s]%s[/color]" % ["#87dfff" if time else "#ffcf69", current]
		if current != token:
			# Giữ hai giá trị trên cùng dòng khi mô tả xuống hàng.
			var delta := token.replace(",", ".").to_float() - current.replace(",", ".").to_float()
			var tint := "#ff956b" if delta * better_direction < 0 else "#79ffb5"
			out += "\u00a0→\u00a0[color=%s][b][u]%s[/u][/b][/color]" % [tint, token]
		start = hit.get_end()
		index += 1
	return out + value.substr(start)


func _choice_card(pick: Button, name_text: String, tag: String, accent: Color, image: Texture2D,
		sub: String, description: String, action_text: String, width: int, right := false, illustration := false, art_height := 190) -> Control:
	var compact := width < 290
	var frame := PanelContainer.new()
	frame.custom_minimum_size.x = width
	frame.add_theme_stylebox_override("panel", box(Color("211c18"), C_LINE, 1, 10, 4))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 9)
	frame.add_child(body)
	var art := Control.new()
	art.custom_minimum_size.y = 155 if compact else art_height
	if _is_cast_art(image):
		# Tranh toàn cảnh có mục tiêu ở cả hai mép, kể cả trên thẻ Cơ Duyên hẹp.
		var inner_width := width - frame.get_theme_stylebox("panel").get_minimum_size().x
		art.custom_minimum_size.y = ceilf(inner_width * image.get_height() / image.get_width())
	art.clip_contents = true
	body.add_child(art)
	_draw_skill_art(art, image, accent, right, illustration)
	var badge := label(tag, 12, accent)
	badge.add_theme_stylebox_override("normal", box(Color("181515ed"), accent.darkened(0.35), 1, 6, 6))
	if _is_cast_art(image):
		badge.size_flags_horizontal = SIZE_SHRINK_CENTER
		body.add_child(badge)
	else:
		art.add_child(badge)
		badge.position = Vector2(9, 9)
	var title := heading(name_text, 17 if compact else 20)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.custom_minimum_size.y = 46 if compact else 30
	title.add_theme_font_override("font", caps_font)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(title)
	var cooldown := rich("[center]%s[/center]" % sub, 13)
	cooldown.add_theme_color_override("default_color", accent)
	cooldown.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cooldown.visible = not sub.is_empty()
	body.add_child(cooldown)
	var desc := rich(description, 13 if compact or pick == null else 14)
	desc.add_theme_color_override("default_color", C_TEXT)
	desc.add_theme_stylebox_override("normal", box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 0, 12))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.y = 140 if pick != null else 0
	desc.size_flags_vertical = SIZE_EXPAND_FILL
	body.add_child(desc)
	if pick == null: # Thẻ xem nhanh trong panel Nhân vật
		return frame
	var action := heading(action_text, 16 if compact else 18)
	action.add_theme_font_override("font", caps_font)
	action.add_theme_color_override("font_color", Color("fff1c9"))
	action.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	action.add_theme_stylebox_override("normal", skin("btn_red", 20, 12, box(Color("742816"), C_GOLD, 1, 6, 12)))
	body.add_child(action)
	# Một nút phủ trọn thẻ để ảnh, lời mô tả và nút chọn cùng nhận thao tác.
	if pick.accessibility_name.is_empty():
		pick.accessibility_name = action_text + " · " + name_text
	pick.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	pick.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	for state in ["hover", "focus", "pressed"]:
		pick.add_theme_stylebox_override(state, box(Color(accent, 0.09 if state == "pressed" else 0.035), accent, 2, 8, 0))
	frame.add_child(pick)
	return frame


## Đã đủ Game.MAX_PASSIVES bị động mà có bị động mới: giữ nguyên, hoặc chọn 1 bị động cũ để thay.
func _render_swap(u) -> void:
	var uid: int = u.id
	var e: Array = u.swap[0]
	var new_id: String = e[0]
	var cards := _skill_row(u, "Thay bị động để nhận %s" % Game.skill_name(new_id),
		Passives.summary(new_id, Passives.realm_lv(int(u.realm)), true))
	var keep := btn("Giữ bị động hiện có (bỏ %s)" % Game.skill_name(new_id), func():
		G.resolve_swap(uid, "")
		render_play())
	keep.custom_minimum_size.y = 40
	modal_box.add_child(keep)
	for sid in u.skills:
		var old_id: String = sid
		var note := "" if Passives.stat_active(u, old_id) else " (kế thừa)"
		var b := btn("", func():
			G.resolve_swap(uid, old_id)
			sfx.play("unlock")
			render_play())
		cards.add_child(_passive_card(u, b, old_id,
			"Đang có" + note,
 "Thay bị động này", u.skills.size()))
