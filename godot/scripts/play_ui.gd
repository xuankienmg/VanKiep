extends RefCounted
## Hàm thuần cho giao diện màn chơi (không phụ thuộc Node) — kiểm thử ở tests/ui_test.gd.

const VK = preload("res://scripts/data.gd")
const Txt = preload("res://scripts/text.gd")
const Game = preload("res://scripts/game.gd")
const Kiep = preload("res://scripts/kiep.gd")
const Shop = preload("res://scripts/shop.gd")
const Passives = preload("res://scripts/passives.gd")
const Routes = preload("res://scripts/routes.gd")


## Thẻ tooltip cổ vật (ui/tip_card.gd): tên, phẩm, hiệu ứng, các cặp cộng hưởng.
static func relic_card(relics, id: String, seen: Array) -> Dictionary:
	var tier := int(Shop.item(id).tier)
	var col: Color = VK.RELIC_TIER[tier].color
	var bands := []
	var hidden := 0 # số cặp cộng hưởng chưa khám phá
	for p in Shop.Relics.pairs_of(id):
		var other: String = p.b if p.a == id else p.a
		var active: bool = relics.has(id) and relics.has(other)
		if not active and not seen.has(p.id):
			hidden += 1
		else:
			bands.append({"head": Txt.t("relic_tip.active" if active else "relic_tip.possible", {"item": Shop.item_name(other), "pair": Shop.Relics.pair_name(p.id)}),
				"text": Shop.Relics.pair_desc(p.id), "col": Color("ffc83d") if active else Color("8fa79c")})
	return {"title": Shop.item_name(id), "tag": VK.tier_name(tier), "tag_col": col, "accent": col, "lines": [Shop.desc(id)], "bands": bands,
		"note": Txt.t("relic_tip.hidden", {"n": hidden}) if hidden > 0 else ""}


## Thẻ tooltip một nhóm yêu của đợt (grp: phần tử wave_groups; hp, dmg đã theo đợt).
static func foe_card(grp: Dictionary, hp: float, dmg: float) -> Dictionary:
	return {"title": grp.name, "accent": VK.TONE[grp.tone],
		"stats": [{"label": Txt.t("ui.char.hp"), "num": str(int(hp))}, {"label": Txt.t("ui.roster.dmg"), "num": str(int(dmg))},
			{"label": Txt.t("ui.wave.speed"), "num": _vn_num(float(VK.ENEMY[grp.type].sp))}],
		"lines": [Txt.t_or("enemy." + String(grp.type), "enemy.default")], "note": Txt.t("ui.wave.follow_tip") if grp.phase == 1 else "", "note_col": BREAK_BUY}


## Mọi thứ trong túi trữ vật, theo thứ tự đan → bùa (và đan đang có tác dụng) → cổ vật. filter: "all" hoặc một kind.
## Đan gộp theo loại (n viên, bag_idx = viên đầu trong Shop.bag); "act" = mục Shop.active, chỉ có ở kind "bua".
static func bag_items(g, filter := "all") -> Array:
	var out := []
	var seen := {}
	for i in g.shop.bag.size():
		var id: String = g.shop.bag[i].id
		if seen.has(id):
			seen[id].n += 1
			continue
		seen[id] = {"key": "dan:" + id, "id": id, "kind": "dan", "n": 1, "left": -1, "bag_idx": i, "act": {}}
		out.append(seen[id])
	for i in g.shop.active.size():
		var a: Dictionary = g.shop.active[i]
		out.append({"key": "bua:%d:%s" % [i, a.id], "id": a.id, "kind": "bua", "n": 1, "left": int(a.left), "bag_idx": -1, "act": a})
	for id in g.shop.relics.owned:
		out.append({"key": "co_vat:" + id, "id": id, "kind": "co_vat", "n": 1, "left": -1, "bag_idx": -1, "act": {}})
	return out if filter == "all" else out.filter(func(it): return it.kind == filter)


## Đan bi dùng được cho ai: [{uid, ok, reason}] theo thứ tự đội. Quyền dùng luôn do Shop quyết, ở đây chỉ dịch ra chữ.
static func pill_targets(g, bi: int) -> Array:
	var out := []
	var id: String = g.shop.bag[bi].id
	var need: int = Game.BREAK_PILL.find(id) # cảnh giới phải đang ở để dùng đan đột phá; -1 = đan khác
	var shut := pill_shut(g, bi)
	for u in g.units:
		var ok: bool = shut == "" and g.shop.pill_fits(g, bi, u)
		var why := ""
		if shut != "":
			why = shut
		elif not ok and need >= 0 and int(u.realm) == need and Game.bottleneck(u) and g.kiep_block(u) != "":
			why = g.kiep_block(u)
		elif not ok and need < 0:
			why = Txt.t("ui.aim.is_full")
		elif not ok and int(u.realm) != need:
			why = Txt.t("ui.aim.past", {"realm": VK.realm_name(need + 1)}) if int(u.realm) > need else Txt.t("ui.aim.early", {"realm": VK.realm_name(need)})
		elif not ok:
			why = Txt.t("ui.aim.need", {"n": int(Game.unit_threshold(u)) - int(u.pts)})
		out.append({"uid": u.id, "ok": ok, "reason": why})
	return out


## Đan bị cấm hoặc vô ích với cả tông môn; "" = không.
static func pill_shut(g, bi: int) -> String:
	if not g.shop.pill_blocked(g, bi):
		return ""
	return Txt.t("ui.bag.block_trial" if g.trial("pills") else ("ui.bag.block_war" if g.way == "war" else "ui.bag.block_full"))


## Vì sao nút dùng đan bị khoá; "" = dùng được (đan cần người thì có ít nhất một người hợp).
static func pill_block(g, bi: int) -> String:
	var shut := pill_shut(g, bi)
	if shut != "" or not g.shop.pill_needs_target(bi) or pill_targets(g, bi).any(func(t): return t.ok):
		return shut
	if g.units.is_empty():
		return Txt.t("ui.bag.no_unit")
	var need: int = Game.BREAK_PILL.find(g.shop.bag[bi].id)
	return Txt.t("ui.bag.no_full", {"realm": VK.realm_name(need)}) if need >= 0 else Txt.t("ui.bag.all_full")


## Xem trước dùng đan bi cho u: các dòng "cũ → mới" (cảnh giới, máu, công) và việc xảy ra tiếp. Không đổi trạng thái.
static func pill_preview(g, bi: int, u) -> Array:
	var v: Dictionary = u.duplicate(true)
	var out := []
	for e in Shop.item(g.shop.bag[bi].id).effects:
		if e.stat == "breakthrough":
			v.realm = int(u.realm) + 1
			out.append(Txt.t("ui.aim.change", {"what": Txt.t("ui.aim.realm"), "from": VK.realm_name(int(u.realm)), "to": VK.realm_name(int(v.realm))}))
		elif e.stat == "pts_add":
			v.pts = mini(int(u.pts) + int(e.value), Game.unit_threshold(u))
			var a := realm_pips(u)
			var b := realm_pips(v)
			out.append(Txt.t("ui.aim.change", {"what": VK.realm_name(int(u.realm)), "from": "%d/%d" % [a.x, a.y], "to": "%d/%d" % [b.x, b.y]}))
	var stacks: int = g.pill_stacks
	var old := [ceili(g.u_max_hp(u)), snappedf(g.u_dmg(u), 0.1)]
	if g.shop.mods.get("alchemy", false): # mỗi viên đan đã dùng còn tăng chỉ số cả đội
		g.pill_stacks = mini(5, stacks + 1)
	var now := [ceili(g.u_max_hp(v)), snappedf(g.u_dmg(v), 0.1)]
	g.pill_stacks = stacks
	for i in 2:
		if old[i] != now[i]:
			out.append(Txt.t("ui.aim.change", {"what": Txt.t("ui.char.hp" if i == 0 else "ui.char.atk"), "from": _vn_num(old[i]), "to": _vn_num(now[i])}))
	if int(v.realm) > int(u.realm):
		if Game.KIEP_ON and int(v.realm) >= 2:
			out.append(Txt.t("ui.kiep.preview", {"n": Kiep.TIMES[int(v.realm)].size(), "pct": roundi(100.0 * float(Kiep.PCT[int(v.realm)])), "r": Txt.num(Kiep.SPLASH_R)}))
			out.append(Txt.t("ui.kiep.preview_fail"))
		out.append(Txt.t("ui.aim.then_passive" if int(v.realm) == 1 else "ui.aim.then_tk"))
	elif Game.bottleneck(v):
		out.append(Txt.t("ui.aim.then_full"))
	return out


## Lý do chưa mua được ô idx của kệ shelf ("counter" | "merch"); "" = mua được. Khớp Shop.can_buy.
static func buy_block(g, idx: int, shelf: String) -> String:
	var sh = g.shop
	var s: Dictionary = sh.shelf(shelf)[idx]
	if s.sold:
		return Txt.t("ui.shop.sold")
	if g.phase != "prep":
		return Txt.t("ui.shop.wait")
	var it: Dictionary = Shop.item(s.id)
	if it.kind == "co_vat" and sh.relics.has(it.id):
		return Txt.t("ui.shop.owned")
	var lack: int = sh.price(idx, shelf) - int(g.stones)
	if lack > 0:
		return Txt.t("ui.shop.lack", {"n": lack})
	if it.kind == "dan" and sh.bag.size() >= sh.bag_max():
		return Txt.t("ui.shop.bag_full")
	return ""


## Hệ toạ độ vẽ của sân (battle_view.gd): giữ nguyên, chỉ phóng cả khung.
const FIELD_W := 900.0
const FIELD_H := 380.0


## Màn chơi: sân phủ hết bề ngang, đáy sân neo cách đáy màn DOCK_TOP + 6 (dải núi của dock che mép dưới).
const DOCK_TOP := 196.0
## Bề rộng khung phải (bàn chiêu mộ, Phường Thị, túi) tính từ mép phải màn.
const STAGE_W := 700.0


## Hệ số phóng và vị trí sân trong màn cỡ view. Màn rộng hơn 16:9 thì phần trời phía trên bị cắt.
static func field_fit(view: Vector2) -> Dictionary:
	var k := view.x / FIELD_W
	return {"k": k, "pos": Vector2(0.0, view.y - DOCK_TOP - 6.0 - FIELD_H * k)}


## Khung tooltip đệ tử: bên phải người (head = giữa người, ngang đầu; half = nửa bề ngang thân), tràn vùng trống
## area (0,0 → mép trái khung phải, đáy màn) thì lật sang trái; luôn nằm trọn trong vùng đó.
static func tip_rect(head: Vector2, half: float, size: Vector2, area: Vector2) -> Rect2:
	var x := head.x + half
	if x + size.x > area.x - 6.0:
		x = head.x - half - size.x
	return Rect2(Vector2(maxf(6.0, minf(x, area.x - 6.0 - size.x)), maxf(6.0, minf(head.y, area.y - 6.0 - size.y))).round(), size)


## Câu bên phải lộ trình: còn mấy đợt tới boss kế.
static func road_note(wave: int) -> String:
	var bw := next_boss_wave(wave)
	if bw <= 0:
		return ""
	var boss: Dictionary = wave_groups(bw).filter(func(x): return x.boss)[0]
	return Txt.t("ui.wave.boss_here" if bw == wave else "ui.wave.boss_left", {"enemy": boss.name, "n": bw - wave})


## Các nhóm yêu của đợt: [{type, tone, count, alive, boss, name, phase}] (phase 1 = ra sau khi pha 0 ra hết; tone = màu của loài).
## Khi có battle: alive = yêu cùng loại + pha đang sống trên sân + còn chờ xuất hiện (battle.q).
## surge = Game.surge (yêu triều cảm ứng); khi có battle thì lấy theo ván của battle.
## waves = Game.waves của ván; khi có battle thì lấy theo ván của battle.
static func wave_groups(wave: int, battle = null, surge := 1.0, waves: Array = VK.WAVES) -> Array:
	if battle != null:
		surge = battle.g.surge
		waves = battle.g.waves
	var out := []
	for g in waves[wave - 1]:
		var n: int = VK.group_count(g, wave, surge)
		var alive := n
		if battle != null:
			alive = 0
			for e in battle.enemies:
				if e.alive and e.type == g[0] and int(e.phase) == VK.group_phase(g):
					alive += 1
			for sp in battle.q:
				if sp.type == g[0] and int(sp.phase) == VK.group_phase(g):
					alive += 1
		out.append({"type": g[0], "tone": VK.enemy_tone(g[0]), "count": n, "alive": mini(alive, n), "boss": VK.is_boss(g[0]), "name": VK.enemy_name(g[0]), "phase": VK.group_phase(g)})
	if battle != null: # nhện con Chu Mẫu gọi thêm: không có trong waves, count = số đang sống
		var called := {}
		for e in battle.enemies:
			if e.alive and int(e.get("mom", -1)) >= 0:
				var k: String = e.type
				if not called.has(k):
					called[k] = {"type": e.type, "tone": e.tone, "count": 0, "alive": 0, "boss": false, "name": VK.enemy_name(e.type), "phase": 0, "called": true}
				called[k].count += 1
				called[k].alive += 1
		out.append_array(called.values())
	return out


## Một thẻ đường: {waves: [{wave, groups}], loss, reward}. loss = số yêu của đợt đông nhất (thua mất 1 linh mạch mỗi con).
static func route_info(g, id: String) -> Dictionary:
	var leg: Dictionary = Routes.legs()[Routes.leg_of(id)]
	var ws := Routes.with_route(g.waves, id)
	var out := {"waves": [], "loss": 0, "reward": route_reward(g, id)}
	for w in range(int(leg.from), int(leg.to) + 1):
		var groups := wave_groups(w, null, g.surge, ws)
		out.waves.append({"wave": w, "groups": groups})
		out.loss = maxi(out.loss, groups.reduce(func(s, x): return s + int(x.count), 0))
	return out


static func route_reward(g, id: String) -> String:
	var rw: Dictionary = Routes.route(id).reward
	if rw.type == "relic":
		return Txt.t("ui.route.reward_relic", {"n": int(rw.n), "tier": VK.tier_name(int(rw.tier))})
	if g.trial("pills"):
		return Txt.t("ui.route.reward_cash", {"n": int(rw.n) * int(Shop.item(rw.item).price)})
	return Txt.t("ui.route.reward_pill", {"n": int(rw.n), "item": Shop.item_name(rw.item)})


## Nhãn trên cùng "Đợt x/30  ●○○": mỗi chấm là một chương (boss đợt 10/20/30), đầy khi đã hạ boss chương đó.
static func wave_label(wave: int, bosses_slain: Array) -> String:
	var dots := ""
	for w in VK.boss_waves():
		dots += "●" if bosses_slain.has(w) else "○"
	return Txt.t("ui.wave.dots", {"n": wave, "max": Game.WAVE_COUNT, "dots": dots})


## "X/Y đệ tử trên sân".
static func team_summary(game) -> String:
	return Txt.t("ui.roster.summary", {"n": game.on_field().size(), "max": int(game.unit_cap())})


## "còn N tu vi → Viên Mãn" / "Viên Mãn: dùng Trúc Cơ Đan để đột phá Trúc Cơ" / Txt.t("ui.unit.cap"). u chỉ cần realm và pts.
static func next_realm_text(u) -> String:
	if not Game.bottleneck(u):
		return Txt.t("ui.unit.left", {"n": int(Game.unit_threshold(u) - int(u.pts))})
	if u.get("kiep", false):
		return Txt.t("ui.kiep.hint")
	if u.get("no_pills",false) and u.realm < VK.REALM_COUNT - 1:
		return Txt.t("ui.unit.free_break")
	var pill := Game.break_pill(u)
	if pill == "":
		return Txt.t("ui.unit.cap")
	return Txt.t("ui.unit.full_pill", {"pill": Shop.item_name(pill), "realm": VK.realm_name(int(u.realm) + 1)})


const BREAK_BUY := Color("ffca54")
const BREAK_READY := Color("5cface")
const BREAK_CAP := Color("c3c0b9")
const BREAK_WAIT := Color("c79bff") # đang chờ độ kiếp
const BADGE_FONT = preload("res://assets/fonts/AlegreyaSans-Bold.ttf")


static func realm_badge(game, u) -> Color:
	if game.phase != "prep" or not Game.bottleneck(u):
		return Color.TRANSPARENT
	if u.get("kiep", false):
		return BREAK_WAIT
	var pid := Game.break_pill(u)
	if pid.is_empty() or Game.has_pending(u):
		return BREAK_CAP
	if game.trial("pills") or game.shop.bag.any(func(p): return p.id == pid):
		return BREAK_READY
	return BREAK_BUY


static func badge_style(col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("102e29") if col == BREAK_READY else (Color("41240d") if col == BREAK_BUY else Color("222126"))
	sb.border_color = col
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(11)
	sb.shadow_size = 3 if col != BREAK_CAP else 0
	sb.shadow_color = Color(col, 0.45)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	return sb


static func tier_color(u, key: String) -> Color:
	return VK.STAT_TIER[Game.stat_tier(u, key) - 1]


## Con số chỉ số bọc BBCode màu theo bậc bẩm sinh (panel Nhân vật).
static func stat_bb(u, key: String, num: String) -> String:
	return "[color=#%s]%s[/color]" % [tier_color(u, key).to_html(false), num]


## Giải thích bậc từng chỉ số: bậc và khoảng dao động của môn (chưa tính tu vi, phẩm, bị động).
static func roll_card(u) -> Dictionary:
	var lines := []
	for key in Game.STAT_KEYS:
		var fm: String = {"hp": "%.0f", "atk": "%.1f"}.get(key, "%.2f")
		lines.append({"text": Txt.t("ui.unit.roll_line", {"stat": Txt.t("ui.unit." + key, {"n": fm % Game.base_stat(u, key)}), "tier": Game.stat_tier(u, key),
			"lo": fm % Game.stat_at(u.sect, key, -1.0), "hi": fm % Game.stat_at(u.sect, key, 1.0)}), "col": tier_color(u, key)})
	return {"head": Txt.t("ui.unit.roll_head"), "lines": lines}


## Dữ liệu thẻ tooltip đệ tử trên sân (ui/unit_tip.gd vẽ). f như unit_tip: bản ghi trong trận, máu thành "còn/tối đa".
static func unit_card(game, u, f = null) -> Dictionary:
	var hp := str(ceili(game.u_max_hp(u))) if f == null else "%d/%d" % [ceili(maxf(f.hp, 0.0)), ceili(f.max_hp)]
	var stats := []
	for s in [["hp", hp, "♥", "ff6b6b"], ["atk", _vn_num(snappedf(game.u_dmg(u) if f == null else f.dmg, 0.1)), "†", "ffb347"],
			["aspd", _vn_num(snappedf(game.u_aspd(u) if f == null else f.aspd, 0.01)) + "/s", "»", "6cc4ff"],
			["range", _vn_num(snappedf(game.u_range(u) if f == null else f.range, 0.01)), "➶", "4fd6c0"]]:
		stats.append({"label": Txt.t("ui.char." + s[0]), "num": s[1], "col": tier_color(u, s[0]), "icon": s[2], "icon_col": Color(s[3])})
	if u.sect == "dan" and game.u_heal(u) > 0.0:
		stats.append({"label": Txt.t("ui.char.heal"), "num": _vn_num(snappedf(game.u_heal(u), 0.1)), "col": Color.WHITE, "icon": "✚", "icon_col": Color("7ee07e")})
	var q := int(u.get("q", 0))
	var badge := realm_badge(game, u) if f == null else Color.TRANSPARENT
	return {"name": VK.sect_name(u.sect), "tone": VK.sect_tone(u.sect), "quality": VK.quality_name(q) if q > 0 else "", "quality_col": VK.QUALITY[q].color,
		"realm": Game.realm_name(u), "realm_col": VK.REALM_COLOR[int(u.realm)], "pips": realm_pips(u), "stats": stats,
		"bonus": quality_bonus_text(q).replace(" ", "\u00a0").replace("·\u00a0", "· "), # chỉ xuống dòng sau dấu ·, không cắt giữa cụm
		"hint": break_hint(game, u, badge), "hint_col": badge}


## Câu nhắc đột phá theo màu huy hiệu realm_badge; rỗng nếu chưa Viên Mãn hoặc đã tới trần.
static func break_hint(game, u, badge: Color) -> String:
	if badge == BREAK_WAIT:
		return Txt.t("ui.kiep.hint")
	if badge == BREAK_BUY:
		return Txt.t("ui.unit.full_buy", {"pill": Shop.item_name(Game.break_pill(u))})
	if badge == BREAK_READY:
		return Txt.t("ui.unit.full_free" if game.trial("pills") else "ui.unit.full_use", {"pill": Shop.item_name(Game.break_pill(u))})
	return ""


## Các dòng tooltip chữ của thẻ đệ tử ở dock: môn · phẩm, cảnh giới · tu vi, chỉ số kèm bậc "(n/5)".
## f (tuỳ chọn) là bản ghi trong trận (battle.units): khi có thì máu hiện "còn/tối đa" và chỉ số lấy từ trận.
static func unit_tip(game, u, f = null) -> Array:
	var st := func(key: String, num: String, now := "") -> String: # now: máu còn lại trong trận ("còn/tối đa")
		var text := Txt.t("ui.unit." + key, {"n": num}) if now == "" else Txt.t("ui.unit.hp_now", {"n": now, "max": num})
		return "%s (%d/5)" % [text, Game.stat_tier(u, key)]
	var q := int(u.get("q", 0))
	var lines := [
		"%s%s" % [VK.sect_name(u.sect), (" · " + VK.quality_name(q)) if q > 0 else ""],
		"%s · %s" % [Game.realm_name(u), Txt.t("ui.unit.pts", {"n": int(u.pts)})],
	]
	if f != null:
		lines.append("♥ %s · ⚔ %s" % [st.call("hp", str(ceili(f.max_hp)), str(ceili(maxf(f.hp, 0.0)))), st.call("atk", "%.1f" % f.dmg)])
		lines.append("⚡ %s · ➶ %s" % [st.call("aspd", "%.2f" % f.aspd), st.call("range", "%.2f" % f.range)])
	else:
		lines.append("♥ %s · ⚔ %s" % [st.call("hp", str(ceili(game.u_max_hp(u)))), st.call("atk", "%.1f" % game.u_dmg(u))])
		lines.append("⚡ %s · ➶ %s" % [st.call("aspd", "%.2f" % game.u_aspd(u)), st.call("range", "%.2f" % game.u_range(u))])
	if u.sect == "dan" and game.u_heal(u) > 0.0:
		lines[3] += " · ✚ " + Txt.t("ui.unit.heal", {"n": "%.1f" % game.u_heal(u)})
	if q > 0:
		lines.append("✦ %s: %s" % [VK.quality_name(q), quality_bonus_text(q)])
	if f == null:
		var hint := break_hint(game, u, realm_badge(game, u))
		if hint != "":
			lines.append(hint)
	return lines


## Thưởng của phẩm q (Game.Q_MULT/Q_ASPD/Q_RANGE, Passives.Q_SKILL),
## vd "Công/máu/hồi ×1,45 · tốc đánh +10% · tầm +0,25 · bị động mạnh +20%"; Ngoại môn → "".
static func quality_bonus_text(q: int) -> String:
	if q <= 0:
		return ""
	var t := Txt.t("ui.quality.stats", {"n": _vn_num(float(Game.Q_MULT[q]))})
	var asp := float(Game.Q_ASPD[q])
	if asp > 1.0:
		t += Txt.t("ui.quality.aspd", {"n": roundi((asp - 1.0) * 100.0)})
	var rg := float(Game.Q_RANGE[q])
	if rg > 0.0:
		t += Txt.t("ui.quality.range", {"n": _vn_num(rg)})
	var sk := float(Passives.Q_SKILL[q])
	if sk > 1.0:
		t += Txt.t("ui.quality.passive", {"n": roundi((sk - 1.0) * 100.0)})
	return t


## Số thập phân theo dấu của ngôn ngữ (fmt.decimal), bỏ số 0 thừa: 1.45 → "1,45", 1.9 → "1,9".
static func _vn_num(x: float) -> String:
	var s := ("%.2f" % x).rstrip("0").rstrip(".")
	return s.replace(".", Txt.t("fmt.decimal"))


## Linh mạch dưới 30% tối đa.
static func low_veins(veins: int, vein_max: int) -> bool:
	return float(veins) < 0.3 * float(vein_max)


## Tỉ lệ (0..1) mỗi ô ra từng biểu tượng, từ bảng trọng số Game.sym_weights().
static func roll_odds(w: Dictionary) -> Dictionary:
	var total := 0.0
	for k in w:
		total += float(w[k])
	var out := {}
	for k in w:
		out[k] = float(w.get(k, 0)) / total
	return out


static var _hit_cache := {}


## Xác suất một lần chiêu mộ (bàn mới, chưa tính combo/Khí vận) trúng ít nhất một đường.
## Ước lượng Monte Carlo với luồng ngẫu nhiên riêng (không đụng luồng của bàn), seed cố định, có cache.
static func hit_chance(w: Dictionary, trials := 20000) -> float:
	var key := "%s|%d|%s" % [JSON.stringify(w), trials, Game.ONLY_ROWS]
	if _hit_cache.has(key):
		return _hit_cache[key]
	var odds := roll_odds(w)
	var syms: Array = odds.keys()
	var cum: Array = []
	var acc := 0.0
	for k in syms:
		acc += float(odds[k])
		cum.append(acc)
	var r := RandomNumberGenerator.new()
	r.seed = 12345
	var hit := 0
	var g := []
	g.resize(9)
	var nlines: int = 3 if Game.ONLY_ROWS else Game.LINES.size()
	for t in trials:
		for i in 9:
			var x := r.randf()
			var j := 0
			while j < cum.size() - 1 and x >= float(cum[j]):
				j += 1
			g[i] = syms[j]
		for li in nlines:
			var l: Array = Game.LINES[li]
			if g[l[0]] != "tap" and g[l[0]] == g[l[1]] and g[l[0]] == g[l[2]]:
				hit += 1
				break
	var p := float(hit) / float(trials)
	_hit_cache[key] = p
	return p


## Đợt boss gần nhất tính từ `wave` (kể cả chính nó); 0 nếu không còn boss.
static func next_boss_wave(wave: int) -> int:
	for w in VK.boss_waves():
		if int(w) >= wave:
			return int(w)
	return 0


## Thanh tiến độ trên cùng: mỗi đợt một ô {w, state: done|cur|todo, boss, slain}.
static func wave_track(wave: int, bosses_slain: Array) -> Array:
	var bw: Array = VK.boss_waves()
	var out := []
	for w in range(1, Game.WAVE_COUNT + 1):
		var st := "done" if w < wave else ("cur" if w == wave else "todo")
		out.append({"w": w, "state": st, "boss": bw.has(w), "slain": bosses_slain.has(w)})
	return out


## ---------- Dock ----------
## Lưới thẻ đội cho n người: {cols, rows, scroll}. Chuẩn bị: tới 7 người một hàng, 8–10 người hai hàng × 5,
## đông hơn thì hai hàng và cuộn ngang. Giao chiến: luôn một hàng.
static func roster_layout(n: int, in_battle: bool) -> Dictionary:
	if in_battle or n <= 7:
		return {"cols": maxi(n, 1), "rows": 1, "scroll": false}
	return {"cols": maxi(5, ceili(n / 2.0)), "rows": 2, "scroll": n > 10}


## Các ô kĩ năng của đệ tử trong dock: bị động cùng môn / công pháp chung, bị động kế thừa,
## rồi ô trống tới Game.MAX_PASSIVES. [{id, kind: "own" | "inherit" | "empty"}]
static func skill_strip(u) -> Array:
	var out := []
	for id in passive_order(u):
		out.append({"id": id, "kind": "own" if Passives.stat_active(u, id) else "inherit"})
	for i in Game.MAX_PASSIVES - u.skills.size():
		out.append({"id": "", "kind": "empty"})
	return out


## Bị động của u: cùng môn / công pháp chung trước, rồi kế thừa từ môn khác (chỉ hiệu ứng, không cộng chỉ số).
static func passive_order(u) -> Array:
	var order: Array = VK.PASSIVES.keys()
	var ids: Array = u.skills.keys()
	ids.sort_custom(func(x, y):
		var ox: bool = Passives.stat_active(u, x)
		var oy: bool = Passives.stat_active(u, y)
		return ox if ox != oy else order.find(x) < order.find(y))
	return ids


## Cỡ biểu tượng để n ô vừa một hàng rộng width (30–42 px).
static func strip_icon(n: int, width: float, gap: float) -> float:
	return clampf(floorf((width - gap * (n - 1)) / maxi(n, 1)), 30.0, 42.0)


## Tu vi trong cảnh giới hiện tại: (đã có, cần để Viên Mãn).
static func realm_pips(u) -> Vector2i:
	var from: int = Game.realm_floor(int(u.realm)) + (1 if u.get("arts", false) and int(u.realm) > 0 else 0)
	var need: int = Game.unit_threshold(u) - from
	return Vector2i(clampi(int(u.pts) - from, 0, need), need)


## Còn lựa chọn bắt buộc: Cơ Duyên, thẻ đột phá, giữ/thay bị động, cổ vật sau boss, ngã rẽ.
static func must_pick(g) -> bool:
	return not g.encounter.is_empty() or not g.pending_choice_ids().is_empty() or not g.shop.relic_offer.is_empty() or not g.route_offer.is_empty()


## Nút Vào trận: {text, tip, enabled, fit}. fit = hiện nút phụ Tự sắp xếp.
static func go_state(g, rolling: bool) -> Dictionary:
	var out := {"text": Txt.t("ui.go"), "tip": Txt.t("ui.go"), "enabled": false, "fit": false}
	var over: int = g.over_cap()
	if g.phase == "route_pick": # nút mở lại bảng chọn khi đang thu
		out.text = Txt.t("ui.route.open")
		out.tip = Txt.t("ui.route.open_tip")
		out.enabled = true
		return out
	if must_pick(g):
		out.text = Txt.t("ui.go_pick")
		out.tip = Txt.t("ui.go_pick_tip")
	elif rolling:
		out.text = Txt.t("ui.go_rolling")
		out.tip = out.text
	elif over > 0:
		out.text = Txt.t("ui.go_extra", {"n": over})
		out.tip = Txt.t("ui.go_over", {"n": g.units.size(), "max": g.unit_cap(), "over": over})
		out.fit = true
	else:
		out.enabled = g.can_begin_battle()
	return out


## Hàng tab Thống kê: mỗi đệ tử trong units một hàng {id, dmg, pct}, kể cả chưa gây sát thương (0).
## Sắp giảm dần theo dmg, hoà thì giữ thứ tự trong units; pct = phần của tổng (tổng 0 → 0).
static func dmg_rows(units: Array, dmg: Dictionary) -> Array:
	var total := 0.0
	var rows := []
	for i in units.size():
		var d := float(dmg.get(units[i].id, 0.0))
		total += d
		rows.append({"id": units[i].id, "dmg": d, "pct": 0.0, "i": i})
	# sort_custom không ổn định → so thêm chỉ số gốc
	rows.sort_custom(func(a, b): return a.dmg > b.dmg if a.dmg != b.dmg else a.i < b.i)
	for r in rows:
		r.pct = r.dmg / total if total > 0.0 else 0.0
		r.erase("i")
	return rows


## Cộng hai bảng sát thương theo khoá (id đệ tử), trả dict mới.
static func dmg_merge(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := a.duplicate()
	for k in b:
		out[k] = float(out.get(k, 0.0)) + float(b[k])
	return out


## ---------- Ngân sách đóng băng khi ra tuyệt kĩ (spec 2026-12-16-bi-dong-ba-canh-gioi-v2 §5.5; chỉ phần hiển thị) ----------
static var TK_FREEZE_GAP := 6.0 # giây trận: cùng một đệ tử chỉ đóng băng nhiều nhất một lần trong khoảng này
static var TK_FREEZE_WINDOW := 10.0 # giây trận: cửa sổ tính ngân sách toàn sân
static var TK_FREEZE_BUDGET := 3.0 # giây thật: tổng thời gian đóng băng tối đa trong cửa sổ


## Lần ra chiêu của đệ tử ord lúc t (giờ trận) có được đóng băng không. log: các lần đã đóng băng trong đợt,
## mỗi phần tử [ord, t, giây thật đã/sẽ đứng]; est = giây thật ước tính của lần này. Lần đầu của mỗi đệ tử trong đợt
## tự qua điều kiện theo người, vẫn phải còn ngân sách toàn sân.
static func tk_freeze_ok(log: Array, ord: int, t: float, est: float) -> bool:
	var used := 0.0
	for e in log:
		if int(e[0]) == ord and t - float(e[1]) < TK_FREEZE_GAP - 1e-6:
			return false
		if t - float(e[1]) < TK_FREEZE_WINDOW - 1e-6:
			used += float(e[2])
	return used + est <= TK_FREEZE_BUDGET + 1e-6
