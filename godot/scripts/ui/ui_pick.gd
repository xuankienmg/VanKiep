extends "res://scripts/ui/ui_stage.gd"
## Việc cần người chơi chỉ định. Trong khung phải: dùng đan (chọn đan → chọn đệ tử), giữ/thay bị động, Cơ Duyên.
## Giữa màn, thẻ dọc: bảng nâng cấp khi đột phá (tuyệt kĩ, tăng lực cần thay, công pháp), cổ vật thưởng boss / thưởng chặng, ngã rẽ. Một tầng của main.gd (ui_stage → ui_pick → ui_dock).

const CARD_ROW_H := 120.0 # chiều cao tối thiểu của một thẻ; từ 4 thẻ thì CARD_ROW_LOW. Chữ dài thì thẻ tự cao thêm
const CARD_ROW_LOW := 100.0
const ROUTE_GUARD_MS := 400 # bảng ngã rẽ vừa hiện thì bỏ qua lần bấm: nhấn đúp thẻ cổ vật thưởng trúng luôn thẻ đường
const CARD_ART := Vector2(172, 102)
## Màu số liệu của _skill_values (cho nền tối) → màu đọc được trên lụa.
const SILK_COLORS := {"#87dfff": "#1d62a8", "#ffcf69": "#8a5200", "#79ffb5": "#1c7446", "#ff956b": "#a12c1f", "#87e7bd": "#1c7446", "#ffb282": "#a12c1f",
	"#f0c96a": "#8a5200", "#e3a8ff": "#7a3fa0", # đầu dòng kĩ năng trong Hồ sơ
	"#ffffff": "#0f2322", "#5fd45f": "#1c7446", "#4fa3ff": "#1d62a8", "#b46cff": "#7a3fa0", "#ffc83d": "#8a5200", # VK.STAT_TIER
	"#ff6b6b": "#a12c1f", "#ffb347": "#a35a00", "#6cc4ff": "#1d62a8", "#4fd6c0": "#14655a", "#7ee07e": "#1c7446"} # STAT_ICON

var aim_hover := -1 # đệ tử đang xem trước
var aim_bad := false # vừa bấm người không dùng được: nhắc đan vẫn còn
var aim_box: VBoxContainer
var aim_info: HBoxContainer
var aim_body: HBoxContainer
var route_shown_ms := 0 # lúc bảng ngã rẽ hiện
var pick_key := "" # bảng đang hiện; đổi bảng thì chọn sẵn người liên quan và đóng Hồ sơ
var pick_drop := "" # thẻ Tăng lực đang chờ chọn buff cũ để thay


func _build_picks() -> void:
	for k in ["aim", "pick"]:
		var pane := Control.new()
		pane.size = Vector2(PANE_W, STAGE_SIZE.y)
		pane.mouse_filter = MOUSE_FILTER_IGNORE
		pane.visible = false
		stage.add_child(pane)
		stage_panes[k] = pane
	modal_box = _sheet(stage_panes.pick)
	aim_box = _sheet(stage_panes.aim, Txt.t("ui.aim.title"))
	var head: HBoxContainer = aim_box.get_child(0)
	var gap := Control.new()
	gap.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(gap)
	head.add_child(_silk_btn(Txt.t("ui.aim.cancel"), _aim_cancel, false, 16))
	aim_box.add_child(_ink(Txt.t("ui.aim.sub"), 17, MUC2))
	aim_info = HBoxContainer.new()
	aim_info.custom_minimum_size.y = 134
	aim_info.add_theme_constant_override("separation", 20)
	_rule(aim_info)
	aim_box.add_child(aim_info)
	aim_body = HBoxContainer.new()
	aim_body.size_flags_vertical = SIZE_EXPAND_FILL
	aim_body.add_theme_constant_override("separation", 20)
	_rule(aim_body)
	aim_box.add_child(aim_body)


# ================= DÙNG ĐAN: CHỌN NGƯỜI =================
func _bag_index(pid: String) -> int:
	for i in G.shop.bag.size():
		if G.shop.bag[i].id == pid:
			return i
	return -1


## Đang ở bước chọn người (bảng bắt buộc hoặc cảnh đột phá chen ngang thì tạm ngưng, xong lại tiếp).
func _aiming() -> bool:
	return aim_pill != "" and G != null and G.phase == "prep" and bview.battle == null and not rolling \
		and not PlayUI.must_pick(G) and not overlay.visible


## Vào bước chọn người cho đan pid; uid = người xem trước. Không ai dùng được thì chỉ mở túi tại viên đó.
func _aim_start(pid: String, uid := -1) -> void:
	_open_bag("dan:" + pid)
	var bi := _bag_index(pid)
	if bi < 0 or PlayUI.pill_block(G, bi) != "":
		return
	aim_pill = pid
	aim_bad = false
	aim_hover = uid


func _aim_cancel() -> void:
	_open_bag("dan:" + aim_pill)
	render_play()


## Bấm một đệ tử khi đang chọn người: dùng được thì dùng ngay, không thì báo lý do và giữ đan.
func _aim_pick(uid: int) -> void:
	for t in PlayUI.pill_targets(G, _bag_index(aim_pill)):
		if t.uid == uid and t.ok:
			_use_pill(_bag_index(aim_pill), uid)
			return
	aim_hover = uid
	aim_bad = true
	_render_aim()


func _aim_show(uid: int) -> void:
	if not _aiming() or uid < 0 or uid == aim_hover:
		return
	aim_hover = uid
	aim_bad = false
	_render_aim()


## Đồng bộ sân với bước chọn người. Hết đan loại đó hoặc hết người dùng được thì về túi.
func _sync_aim() -> void:
	if aim_pill != "" and not PlayUI.must_pick(G) and not overlay.visible:
		var bi := _bag_index(aim_pill)
		if bi < 0 or G.phase != "prep" or bview.battle != null or stage_tab != "bag" or PlayUI.pill_block(G, bi) != "":
			aim_pill = ""
	var marks := {}
	if _aiming():
		var first := -1
		for t in PlayUI.pill_targets(G, _bag_index(aim_pill)):
			marks[t.uid] = t.reason
			if t.ok and (first < 0 or t.uid == G.sel):
				first = t.uid
		if marks.get(aim_hover, "-") != "":
			aim_bad = false
			aim_hover = first
	bview.aim = marks
	_render_aim()


func _render_aim() -> void:
	if not _aiming():
		bview.aim_hover = -1
		return
	bview.aim_hover = aim_hover
	var bi := _bag_index(aim_pill)
	clear(aim_info)
	aim_info.add_child(_dia(aim_pill, 100))
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 2)
	col.size_flags_horizontal = SIZE_EXPAND_FILL
	aim_info.add_child(col)
	col.add_child(_ink(Shop.item_name(aim_pill), 24, Da.INK, true, true))
	col.add_child(_para(Shop.desc(aim_pill), 17, 0))
	var able := PlayUI.pill_targets(G, bi).filter(func(t): return t.ok).size()
	col.add_child(_ink(Txt.t("ui.aim.count", {"n": able, "pills": G.shop.bag.filter(func(p): return p.id == aim_pill).size()}), 17, Da.INK, true))
	clear(aim_body)
	var u = G.get_unit(aim_hover)
	if u == null:
		return
	var why: String = bview.aim.get(u.id, "")
	var face := Panel.new()
	face.custom_minimum_size = Vector2(150, 206)
	face.size_flags_vertical = SIZE_SHRINK_CENTER
	face.add_theme_stylebox_override("panel", box(Color("2c6157").lerp(VK.TONE[VK.sect_tone(u.sect)], 0.25), Color("a9843f"), 2, 0, 0))
	face.clip_contents = true
	aim_body.add_child(face)
	var pic := TextureRect.new()
	pic.texture = VK.portrait_texture(u)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.mouse_filter = MOUSE_FILTER_IGNORE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.add_child(full(pic))
	for s in [["left", 2], ["top", 2], ["right", -2], ["bottom", -2]]:
		pic.set("offset_" + s[0], s[1])
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	aim_body.add_child(v)
	v.add_child(_ink(VK.sect_name(u.sect), 26, Da.INK, true, true))
	if why != "":
		v.add_child(_para(Txt.t("ui.aim.no", {"why": why}), 18, 0, SON_CHU))
		if aim_bad:
			v.add_child(_para(Txt.t("ui.aim.kept"), 18, 0))
		return
	for line in PlayUI.pill_preview(G, bi, u):
		v.add_child(_para(line, 19, 0))


## Dùng viên đan bi (cho đệ tử uid; -1 = đan cả đội). Lên cảnh giới thì diễn cảnh đột phá rồi mới hiện bảng thẻ.
func _use_pill(bi: int, uid := -1) -> void:
	var u = G.get_unit(uid)
	var r0: int = int(u.realm) if u != null else -1
	if rolling or not G.shop.use_pill(G, bi, uid):
		return
	aim_bad = false
	if u != null:
		G.sel = uid
	if u != null and int(u.realm) > r0:
		_celebrate_breakthrough(u)
	else:
		sfx.play("unlock")
		render_play()


## Nhãn Viên Mãn / Đột phá trên thẻ hoặc trên sân: có đan thì sang bước chọn người, chưa có thì mở Phường Thị.
func _open_breakthrough(uid: int) -> void:
	if G == null or rolling or bview.battle != null or overlay.visible or pick_open:
		return
	var u = G.get_unit(uid)
	if u == null:
		return
	var state := PlayUI.realm_badge(G, u)
	if state != PlayUI.BREAK_BUY and state != PlayUI.BREAK_READY:
		return
	G.sel = uid
	if not G.trial("pills"):
		if state == PlayUI.BREAK_READY:
			_aim_start(Game.break_pill(u), uid)
		else:
			stage_tab = "shop"
			stage_folded = false
			side = ""
			shop_view = "counter"
	sfx.play("click")
	render_play()


# ================= BẢNG CHỌN BẮT BUỘC =================
## Dựng lại bảng đang chờ: nâng cấp và cổ vật thì giữa màn, còn lại trong cuộn lụa. Cảnh đột phá đang diễn thì chỉ chặn thao tác.
func _render_overlay() -> void:
	var reveal: bool = realm_reveal != null and realm_reveal.visible and screen == "play"
	clear(modal_box)
	clear(mid_box)
	var was := pick_open
	var ready: bool = G != null and screen == "play" and bview.battle == null and not rolling and not reveal
	if ready and not G.encounter.is_empty() and G.get_unit(G.encounter.uid) == null:
		G.encounter = {}
	mid.visible = ready and _render_mid()
	overlay.visible = reveal or mid.visible
	_place_stage()
	pick_open = ready and not mid.visible and _render_pick()
	bview.no_merge = pick_open # hợp hoặc mất người đang chờ chọn thì mất lượt
	if not pick_open and not mid.visible:
		pick_key = ""
	if G != null and screen == "play":
		var aimed: bool = bview.aim.is_empty()
		_sync_aim()
		_sync_stage()
		if was != pick_open or aimed != bview.aim.is_empty():
			_render_dock()


## Bảng giữa màn, theo thứ tự: cổ vật sau boss ở pha riêng → (Cơ Duyên, trong khung phải) → nâng cấp khi đột phá → cổ vật. false = không có thẻ nào chờ.
func _render_mid() -> bool:
	if G.phase == "relic_pick":
		return _render_relic_pick()
	if G.phase != "prep" or not G.encounter.is_empty():
		return false
	if G.pending_choice_ids().is_empty():
		return _render_relic_pick()
	var u = G.get_unit(G.pending_choice_ids()[0])
	if u.choice.is_empty():
		return false
	_focus_pick("the:%d:%d" % [u.id, Game.choice_ver(u)], u.id)
	var head: Dictionary = Game.boon_head(u)
	if String(head.get("kind", "")) == "tk":
		if pick_drop != "":
			_render_buff_replace(u, pick_drop, Game.choice_ver(u))
		else:
			_render_tk_boon(u, head)
		return true
	_render_passive_boon(u, not head.is_empty()) # còn lượt tuyệt kĩ đứng trước: đây là bước 2/2
	return true


## Bảng trong khung phải (riêng ngã rẽ: thẻ giữa màn), theo thứ tự: ngã rẽ ở pha riêng → Cơ Duyên → giữ/thay bị động.
func _render_pick() -> bool:
	if G.phase == "route_pick":
		_render_route_pick()
		return true
	if G.phase != "prep":
		return false
	if not G.encounter.is_empty():
		var candidate = G.get_unit(G.encounter.uid)
		_focus_pick("co_duyen", candidate.id)
		_render_encounter(candidate)
		return true
	var ids: Array = G.pending_choice_ids()
	if ids.is_empty():
		return false
	var u = G.get_unit(ids[0])
	if u.get("swap", []).is_empty(): # chỉ còn lượt chưa rút (không xảy ra trong luồng thường)
		return false
	_focus_pick("thay:%d:%d" % [u.id, Game.choice_ver(u)], u.id)
	_render_swap(u)
	return true


## Sang bảng khác: đóng Hồ sơ đang mở và chọn đệ tử của bảng để dock hiện đúng người.
func _focus_pick(key: String, uid: int) -> void:
	if key == pick_key:
		return
	pick_key = key
	pick_drop = ""
	side = ""
	if uid >= 0 and G.sel != uid:
		G.sel = uid
		_render_dock()


## Đầu bảng: tiêu đề, dòng phụ; trả về cột chứa thẻ (tự cuộn khi dài).
func _pick_list(title: String, sub: String) -> VBoxContainer:
	var h := _para(title, 26, 0, Da.INK)
	h.add_theme_font_override("font", serif_font)
	modal_box.add_child(h)
	modal_box.add_child(_para(sub, 16, 0, MUC2))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = SIZE_EXPAND_FILL
	modal_box.add_child(sc)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	sc.add_child(list)
	return list


func _unit_list(u, title: String, detail := "") -> VBoxContainer:
	var who: String = VK.sect_name(u.sect)
	return _pick_list(title, who + (". " + detail if detail != "" else ""))


func _pick_foot(text: String, cb: Callable) -> void:
	var b := _silk_btn(text, cb, false, 16)
	b.custom_minimum_size.y = 36
	b.size_flags_horizontal = SIZE_SHRINK_CENTER
	modal_box.add_child(b)


## Đổi màu số liệu của bbcode dựng cho nền tối sang màu đọc được trên lụa.
static func silk_bb(text: String) -> String:
	for c in SILK_COLORS:
		text = text.replace(c, SILK_COLORS[c])
	return text


## Một thẻ trên lụa: tranh trái, chữ phải; cả hàng là một nút. count = số thẻ trong bảng.
func _pick_card(cb: Callable, count: int, name_text: String, tag: String, tag_col: Color, art: Control, sub: String, desc: String, action: String) -> Control:
	var row := PanelContainer.new()
	row.custom_minimum_size.y = CARD_ROW_H if count < 4 else CARD_ROW_LOW
	var pad := StyleBoxEmpty.new()
	pad.content_margin_top = 12
	pad.content_margin_bottom = 5
	row.add_theme_stylebox_override("panel", pad)
	_rule(row)
	var pick := btn("", cb)
	pick.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	pick.accessibility_name = action + " · " + name_text
	pick.accessibility_description = _stat_tags.sub(sub + "\n" + desc, "", true)
	pick.tooltip_text = action
	pick.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	for st in ["hover", "focus", "pressed"]:
		var sb := box(Color(0.72, 0.8, 0.66, 0.55 if st != "pressed" else 0.8), Color("a9843f"), 1, 2, 0)
		sb.draw_center = st != "focus"
		pick.add_theme_stylebox_override(st, sb)
	row.add_child(pick)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(h)
	art.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(art)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(v)
	var nm := _para(name_text, 21, 0, Da.INK)
	nm.add_theme_font_override("font", serif_font)
	v.add_child(nm)
	var meta_line := "[color=#%s][b]%s[/b][/color]" % [tag_col.to_html(false), tag] + ("  " + silk_bb(sub) if sub != "" else "")
	for t in [[meta_line, MUC2], [silk_bb(desc), MUC]]:
		var r := rich("", 13)
		r.add_theme_font_size_override("normal_font_size", 15)
		r.add_theme_font_size_override("bold_font_size", 15)
		r.add_theme_color_override("default_color", t[1])
		r.add_theme_constant_override("line_separation", -1)
		r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		r.text = t[0]
		v.add_child(r)
	return row


## Tranh kĩ năng trong khung đồng của thẻ.
func _card_art(image: Texture2D, accent: Color, illustration: bool, count: int) -> Control:
	var p := Panel.new()
	p.custom_minimum_size = CARD_ART if count < 4 else CARD_ART * 0.76
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", box(Color("1b3d39"), Color("a9843f"), 2, 0, 0))
	var inner := Control.new()
	inner.clip_contents = true
	inner.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_child(full(inner))
	for s in [["left", 2], ["top", 2], ["right", -2], ["bottom", -2]]:
		inner.set("offset_" + s[0], s[1])
	_draw_skill_art(inner, image, accent, false, illustration)
	return p


## Khoá sau lần bấm đầu: luật còn tự chặn bằng Game.choice_ver, đây là để khỏi phát âm hai lần.
func _once(f: Callable) -> Callable:
	var done := [false]
	return func():
		if done[0]:
			return
		done[0] = true
		f.call()


## Đầu bảng nâng cấp của đệ tử u; trả về hàng chứa thẻ dọc.
func _mid_row(u, title: String, detail: String) -> HBoxContainer:
	return _mid_head(title, "%s. %s" % [VK.sect_name(u.sect), detail])


## Đầu bảng giữa màn; trả về hàng chứa thẻ dọc.
func _mid_head(title: String, sub: String) -> HBoxContainer:
	var h := heading(title, 26)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid_box.add_child(h)
	var info := label(sub, 15, Da.SILK2)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid_box.add_child(info)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	mid_box.add_child(row)
	return row


func _mid_foot(text: String, cb: Callable) -> void:
	var b := btn(text, cb)
	b.size_flags_horizontal = SIZE_SHRINK_CENTER
	b.add_theme_color_override("font_color", C_GOLD)
	mid_box.add_child(b)


const MID_W := 308.0 # bề ngang thẻ nâng cấp
const MID_ART := 148.0 # chiều cao tranh minh hoạ (tranh cảnh ra chiêu tự tính theo tỉ lệ)


## Một thẻ nâng cấp dọc: tranh, tên, số liệu, nhãn hành động ở đáy; cả thẻ là một nút.
func _mid_card(cb: Callable, name_text: String, tag: String, accent: Color, image: Texture2D, sub: String, desc: String, action: String, illustration: bool, width := MID_W) -> Control:
	var card: Control = _preview_card(name_text, tag, accent, image, sub, desc, illustration, width, MID_ART)
	card.add_theme_stylebox_override("panel", Da.nen_the(accent))
	var act_label := heading(action, 18)
	act_label.add_theme_color_override("font_color", Color("fff1c9"))
	act_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	act_label.add_theme_stylebox_override("normal", skin("btn_red", 20, 12, box(Color("742816"), C_GOLD, 1, 6, 12)))
	card.get_child(0).add_child(act_label)
	var pick := btn("", cb)
	pick.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	pick.accessibility_name = action + " · " + name_text
	pick.accessibility_description = _stat_tags.sub(sub + "\n" + desc, "", true)
	pick.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	for st in ["hover", "focus", "pressed"]:
		pick.add_theme_stylebox_override(st, box(Color(accent, 0.09 if st == "pressed" else 0.035), accent, 2, 4, 0))
	card.add_child(pick)
	return card


func _pick_reoffer(uid: int) -> void:
	if G.can_reroll_offer(uid): # ◇ Tái Ngộ: rút lại bảng chọn, 1 lần mỗi ván
		_mid_foot(Txt.t("ui.pick.reoffer"), func():
			G.reroll_offer(uid)
			render_play())


func _render_passive_boon(u, two_step: bool) -> void:
	var uid: int = u.id
	var ver: int = Game.choice_ver(u)
	var list := _mid_row(u, Txt.t("ui.pick.passive_title"), Txt.t("ui.pick.step2" if two_step else "ui.pick.step", {"realm": VK.realm_name(1)}))
	for sid in u.choice:
		var skill_id: String = sid
		var p: Dictionary = VK.PASSIVES[skill_id]
		var tag := Txt.t("ui.pick.tag_shared") if p.tier == "truc_co_chung" else Txt.t("ui.pick.tag_sect", {"sect": VK.sect_short(u.sect)})
		list.add_child(_mid_passive(u, _once(func():
			G.choose_passive(uid, skill_id, ver)
			sfx.play("unlock")
			render_play()), skill_id, tag))
	_pick_reoffer(uid)


func _mid_passive(u, cb: Callable, id: String, tag: String) -> Control:
	return _mid_card(cb, Game.skill_name(id), tag, Color("8ce0c2"), _skill_art(id), "", _skill_values(Passives.summary(id, Passives.realm_lv(int(u.realm)), true)), Txt.t("ui.pick.learn"), true)


## Lượt tuyệt kĩ của thẻ đột phá: Tăng lực / Hoá / Đổi chiêu (spec 2026-12-16-bi-dong-ba-canh-gioi-v2, giai đoạn 1).
func _render_tk_boon(u, head: Dictionary) -> void:
	var uid: int = u.id
	var realm := int(head.realm)
	var ver: int = Game.choice_ver(u) # gửi kèm khi chọn: bảng đã đổi (nhấn kép, thẻ cũ) thì Game từ chối
	var own: Array = Actives.unit_buffs(u)
	var can_switch: bool = u.choice.any(func(c): return String(c).begins_with("tks:"))
	var info := Txt.t("ui.pick.step1" if realm == 1 else "ui.pick.step", {"realm": VK.realm_name(realm)})
	if not own.is_empty():
		info += ". " + Txt.t("ui.pick.using", {"list": Txt.list(own.map(func(b): return Actives.buff_name(b)))})
	var list := _mid_row(u, Txt.t("ui.pick.upgrade_or_switch" if can_switch else "ui.pick.upgrade", {"skill": Actives.unit_tk_name(u)}), info)
	for c in u.choice:
		var card: String = c
		list.add_child(_boon_card(u, card, realm, _once(func():
			if Game.needs_replace(u, card): # đủ ô buff: chọn buff cũ để thay trước
				pick_drop = card
				_render_overlay()
				return
			G.pick_boon(uid, card, "", ver)
			sfx.play("unlock")
			render_play())))
	_pick_reoffer(uid)


func _boon_card(u, card: String, realm: int, cb: Callable) -> Control:
	var buff := card.begins_with("tkb:")
	var change := card.begins_with("tks:")
	var id := card.substr(4).get_slice("+", 0)
	var accent := C_GOLD if buff else Color("88d5ff" if change else "d7a4ff")
	var preview := _buff_comparison(u, id) if buff else _transform_comparison(u, card, realm)
	var detail: String = preview.detail
	var action := Txt.t("ui.pick.switch" if change else "ui.pick.transform")
	if buff:
		action = Txt.t("ui.pick.choose_drop" if Game.needs_replace(u, card) else "ui.pick.do_upgrade")
		if Game.needs_replace(u, card):
			detail += "\n\n" + Txt.t("ui.pick.estimate")
	var art := _skill_art(id) if buff else _cast_image(u, id if change else Actives.unit_tk(u), card == "tkh")
	return _mid_card(cb, preview.title, preview.badge, accent, art, preview.sub, detail, action, buff)


## Thẻ Tăng lực khi đã đủ ô buff: chọn buff cũ để thay (hoặc quay lại bảng thẻ).
func _render_buff_replace(u, card: String, ver: int) -> void:
	var uid: int = int(u.id)
	var nb := card.substr(4)
	var own: Array = Actives.unit_buffs(u)
	var list := _mid_row(u, Txt.t("ui.pick.drop_title", {"buff": Actives.buff_name(nb)}), "%s, %s" % [Actives.unit_tk_name(u), _buff_title(nb, Actives.unit_tk(u)).to_lower()])
	for ob in own:
		var old: String = ob
		var preview := _buff_comparison(u, nb, old)
		list.add_child(_mid_card(_once(func():
			G.pick_boon(uid, card, old, ver)
			sfx.play("unlock")
			render_play()), Txt.t("ui.pick.drop", {"buff": Actives.buff_name(old)}), Txt.t("ui.pick.in_use"), Color("ffa891"), _skill_art(old),
			preview.sub, preview.detail, Txt.t("ui.pick.trade_for", {"buff": Actives.buff_name(nb)}), true))
	_mid_foot(Txt.t("ui.pick.back"), func():
		pick_drop = ""
		_render_overlay())


## Thẻ bị động: hiệu ứng ở bậc theo cảnh giới hiện tại của u (kĩ năng không còn cấp riêng).
func _passive_card(u, cb: Callable, id: String, tag: String, action: String, count: int) -> Control:
	var realm := int(u.realm)
	var active: bool = Passives.stat_active(u, id) if u.skills.has(id) else true
	return _pick_card(cb, count, Game.skill_name(id), tag, Color("1c6a4f"), _card_art(_skill_art(id), Color("8ce0c2"), true, count),
		"", _skill_values(Passives.summary(id, Passives.realm_lv(realm), active)), action)


## Đã đủ Game.MAX_PASSIVES bị động mà có bị động mới: giữ nguyên, hoặc chọn 1 bị động cũ để thay.
func _render_swap(u) -> void:
	var uid: int = u.id
	var new_id: String = u.swap[0][0]
	var new_name := Game.skill_name(new_id)
	var list := _unit_list(u, Txt.t("ui.pick.swap_title", {"skill": new_name}), new_name + ": " + Passives.summary(new_id, Passives.realm_lv(int(u.realm)), true))
	for sid in u.skills:
		var old_id: String = sid
		list.add_child(_passive_card(u, _once(func():
			G.resolve_swap(uid, old_id)
			sfx.play("unlock")
			render_play()), old_id, Txt.t("ui.pick.owned" if Passives.stat_active(u, old_id) else "ui.pick.owned_inherited"), Txt.t("ui.pick.swap_this"), u.skills.size()))
	_pick_foot(Txt.t("ui.pick.swap_keep", {"skill": new_name}), _once(func():
		G.resolve_swap(uid, "")
		render_play()))


func _render_encounter(u: Dictionary) -> void:
	var list := _pick_list(Txt.t("ui.encounter.title"), Txt.t("ui.encounter.info", {"sect": VK.sect_name(u.sect), "quality": VK.unit_quality(u)}))
	for option in G.encounter.options:
		list.add_child(_encounter_card(u, option))


func _encounter_card(u: Dictionary, tk: String) -> Control:
	var run_g = G
	var uid: int = u.id
	var kind: String = VK.ACTIVES[tk].kind
	var accent := Color(ENCOUNTER_COLORS.get(kind, "efd695"))
	return _pick_card(_once(func():
		if G == run_g and G.choose_encounter(uid, tk):
			sfx.play("summon_win")
			render_play()
			bview.show_banner(Txt.t("ui.encounter.got", {"skill": Actives.tk_name(tk)}), C_GOLD, 1.4)),
		2, Actives.tk_name(tk), Txt.t_or("ui.encounter.type." + kind, "ui.encounter.type.default"), accent.darkened(0.5), _card_art(_cast_image(u, tk), accent, false, 2),
		Txt.t("ui.encounter.cd", {"n": Actives.num(Actives.cd(tk, 1))}), _skill_values(Actives.effect_text(tk, 1)), Txt.t("ui.encounter.pick"))


## Cổ vật thưởng boss hoặc thưởng chặng, thẻ dọc giữa màn: bấm một thẻ để nhận; không có nút bỏ qua.
func _render_relic_pick() -> bool:
	var offer: Array = G.shop.relic_offer
	var version: int = G.shop.offer_ver
	if offer.is_empty():
		return false
	_focus_pick("co_vat:%d" % version, -1)
	var sub := Txt.t("ui.loot.route_sub") if G.shop.relic_src == "route" else Txt.t("ui.loot.sub", {"n": int(G.wave - 1)})
	var list := _mid_head(Txt.t("ui.loot.title"), sub)
	var run_g = G
	for id in offer:
		var rid: String = id
		var at := list.get_child_count()
		list.add_child(_relic_card(rid, _once(func():
			var origin: Vector2 = list.get_child(at).get_global_rect().get_center()
			if G == run_g and G.choose_relic(rid, version):
				sfx.play("unlock")
				render_play()
				_fly_relic(rid, origin)
				bview.show_banner(Txt.t("ui.loot.got", {"item": Shop.item_name(rid)}), VK.RELIC_TIER[int(Shop.item(rid).tier)].color, 1.4))))
	return true


func _relic_card(id: String, cb: Callable) -> Control:
	var tier := int(Shop.item(id).tier)
	var card := _mid_card(cb, Shop.item_name(id), VK.tier_name(tier), VK.RELIC_TIER[tier].color, null, "", _skill_values(_relic_body(id)), Txt.t("ui.loot.pick"), true) # true: không lót tranh phong cảnh
	var art: Control = card.get_child(0).get_child(0)
	var cc := full(CenterContainer.new())
	cc.mouse_filter = MOUSE_FILTER_IGNORE
	cc.add_child(_dia(id, MID_ART * 0.92))
	art.add_child(cc)
	return card


const ROUTE_W := 372.0 # bề ngang thẻ đường


## Ngã rẽ: mỗi đường một thẻ dọc giữa màn. Thu bảng lại (nút dưới, phím H) để xem đội; nút Vào trận mở lại.
## Ẩn / hiện theo `stage_folded` và Hồ sơ / Thống kê đang mở ở `ui_stage._sync_stage`.
func _render_route_pick() -> void:
	var key := "duong:%d" % int(G.wave)
	if pick_key != key:
		stage_folded = false # ngã rẽ mới thì luôn mở bảng
		route_shown_ms = Time.get_ticks_msec()
	_focus_pick(key, -1)
	var row := _mid_head(Txt.t("ui.route.title"), Txt.t("ui.route.sub"))
	for id in G.route_offer:
		row.add_child(_route_card(id))
	_mid_foot(Txt.t("ui.route.view_team"), _toggle_fold)


func _route_card(id: String) -> Control:
	var run_g = G
	var info := PlayUI.route_info(G, id)
	var lines := [Game.Routes.desc(id)]
	var plain := [Game.Routes.desc(id)] # tooltip và trình đọc màn hình: tên yêu thay cho ảnh
	for w in info.waves:
		var pics := []
		var names := []
		for g in w.groups:
			var path := VK.enemy_tex(g.type)
			var chibi := VK.chibi_path(path)
			if chibi != "" and ResourceLoader.exists(chibi):
				path = chibi
			pics.append("[img=32x32]%s[/img] %d" % [path, g.count]) # chỉ ảnh + số: mỗi đợt gọn một dòng
			names.append("%d %s" % [g.count, g.name])
		lines.append(Txt.t("ui.route.wave", {"w": w.wave, "foes": "   ".join(pics)}))
		plain.append(Txt.t("ui.route.wave", {"w": w.wave, "foes": ", ".join(names)}))
	lines.append(Txt.t("ui.route.loss", {"n": info.loss}))
	plain.append(lines.back())
	var leg: Dictionary = Game.Routes.legs()[Game.Routes.leg_of(id)]
	var card := _mid_card(func():
		if Time.get_ticks_msec() - route_shown_ms < ROUTE_GUARD_MS:
			return
		if G == run_g and G.pick_route(id): # pick_route tự từ chối lần bấm thứ hai
			sfx.play("unlock")
			_save_run()
			bview.show_banner(Game.Routes.title(id), C_GOLD, 1.4) # trước render_play: thương nhân ghé cùng đợt thì băng của thương nhân thay chỗ
			render_play(),
		Game.Routes.title(id), Txt.t("ui.route.leg", {"from": int(leg.from), "to": int(leg.to)}), C_GOLD, VK.tex(VK.enemy_tex(Game.Routes.route(id).icon)),
		info.reward, "\n".join(lines), Txt.t("ui.route.pick"), false, ROUTE_W)
	for r in card.find_children("*", "RichTextLabel", true, false):
		r.add_theme_font_size_override("normal_font_size", 16)
	var b: Button = card.find_children("*", "Button", true, false)[0]
	b.name = "duong_" + id
	b.accessibility_description = "\n".join(plain)
	b.tooltip_text = "\n".join(plain)
	return card
