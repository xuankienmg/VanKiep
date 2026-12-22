extends RefCounted
## Hàm thuần cho giao diện màn chơi (không phụ thuộc Node) — kiểm thử ở tests/ui_test.gd.

const VK = preload("res://scripts/data.gd")
const Txt = preload("res://scripts/text.gd")
const Game = preload("res://scripts/game.gd")
const Shop = preload("res://scripts/shop.gd")
const Passives = preload("res://scripts/passives.gd")


static func relic_tip(relics, id: String, seen: Array) -> String:
	var it: Dictionary = Shop.item(id)
	var tip := "%s · %s\n%s" % [Shop.item_name(id), VK.tier_name(int(it.tier)), Shop.desc(id)]
	var hidden := 0 # số cặp cộng hưởng chưa khám phá
	for p in Shop.Relics.pairs_of(id):
		var other: String = p.b if p.a == id else p.a
		var active: bool = relics.has(id) and relics.has(other)
		if not active and not seen.has(p.id):
			hidden += 1
		else:
			var head := Txt.t("relic_tip.active" if active else "relic_tip.possible", {"item": Shop.item_name(other), "pair": Shop.Relics.pair_name(p.id)})
			tip += "\n%s\n%s" % [head, Shop.Relics.pair_desc(p.id)]
	if hidden > 0:
		tip += "\n" + Txt.t("relic_tip.hidden", {"n": hidden})
	return tip

## Hệ toạ độ vẽ của sân (battle_view.gd): giữ nguyên, chỉ phóng cả khung.
const FIELD_W := 900.0
const FIELD_H := 380.0


## Hệ số phóng sân để vừa khung avail, giữ tỉ lệ 900:380, không nhỏ hơn 0,5.
static func field_scale(avail: Vector2) -> float:
	return maxf(0.5, minf(avail.x / FIELD_W, avail.y / FIELD_H))


## Các nhóm yêu của đợt: [{type, el, count, alive, boss, name, phase}] (phase 1 = ra sau khi pha 0 ra hết).
## Khi có battle: alive = yêu cùng loại + hành đang sống trên sân + còn chờ xuất hiện (battle.q).
## surge = Game.surge (yêu triều cảm ứng); khi có battle thì lấy theo ván của battle.
static func wave_groups(wave: int, battle = null, surge := 1.0) -> Array:
	if battle != null:
		surge = battle.g.surge
	var out := []
	for g in VK.WAVES[wave - 1]:
		var n: int = VK.group_count(g, wave, surge)
		var alive := n
		if battle != null:
			alive = 0
			for e in battle.enemies:
				if e.alive and e.type == g[0] and e.el == g[1]:
					alive += 1
			for sp in battle.q:
				if sp.type == g[0] and sp.el == g[1]:
					alive += 1
		out.append({"type": g[0], "el": g[1], "count": n, "alive": mini(alive, n), "boss": VK.is_boss(g[0]), "name": VK.enemy_name(g[0]), "phase": VK.group_phase(g)})
	return out


## Nhãn trên cùng "Đợt x/30  ●○○": mỗi chấm là một chương (boss đợt 10/20/30), đầy khi đã hạ boss chương đó.
static func wave_label(wave: int, bosses_slain: Array) -> String:
	var dots := ""
	for w in VK.boss_waves():
		dots += "●" if bosses_slain.has(w) else "○"
	return Txt.t("ui.wave.dots", {"n": wave, "max": Game.WAVE_COUNT, "dots": dots})


## 1 nếu hành u_el khắc g_el, -1 nếu bị g_el khắc, 0 nếu không liên quan.
static func khac_mark(u_el: String, g_el: String) -> int:
	if VK.KHAC[u_el] == g_el:
		return 1
	if VK.KHAC[g_el] == u_el:
		return -1
	return 0


## "X đệ tử trên sân · khắc A/B nhóm yêu".
static func team_summary(game) -> String:
	var groups := wave_groups(game.wave, null, game.surge)
	var khac := 0
	for g in groups:
		for u in game.on_field():
			if khac_mark(u.el, g.el) == 1:
				khac += 1
				break
	return Txt.t("ui.roster.summary", {"n": game.on_field().size(), "max": int(game.unit_cap()), "khac": int(khac), "groups": groups.size()})


## "còn N tu vi → Viên Mãn" / "Viên Mãn: dùng Trúc Cơ Đan để đột phá Trúc Cơ" / Txt.t("ui.unit.cap"). u chỉ cần realm và pts.
static func next_realm_text(u) -> String:
	if not Game.bottleneck(u):
		return Txt.t("ui.unit.left", {"n": int(Game.unit_threshold(u) - int(u.pts))})
	if u.get("no_pills",false) and u.realm < 2:
		return Txt.t("ui.unit.free_break")
	var pill := Game.break_pill(u)
	if pill == "":
		return Txt.t("ui.unit.cap")
	return Txt.t("ui.unit.full_pill", {"pill": Shop.item_name(pill), "realm": VK.realm_name(int(u.realm) + 1)})


const BREAK_BUY := Color("ffca54")
const BREAK_READY := Color("5cface")
const BREAK_CAP := Color("c3c0b9")
const BADGE_FONT = preload("res://assets/fonts/AlegreyaSans-Bold.ttf")


static func realm_badge(game, u) -> Color:
	if game.phase != "prep" or not Game.bottleneck(u):
		return Color.TRANSPARENT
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


## Các dòng tooltip khi rê chuột lên đệ tử trên sân: môn · hành, cảnh giới · tu vi, chỉ số.
## f (tuỳ chọn) là bản ghi trong trận (battle.units): khi có thì máu hiện "còn/tối đa" và chỉ số lấy từ trận.
static func unit_tip(game, u, f = null) -> Array:
	var q := int(u.get("q", 0))
	var lines := [
		"%s · %s%s" % [VK.sect_name(u.sect), VK.el_name(u.el), (" · " + VK.quality_name(q)) if q > 0 else ""],
		"%s · %s" % [Game.realm_name(u), Txt.t("ui.unit.pts", {"n": int(u.pts)})],
	]
	if f != null:
		lines.append("♥ %s · ⚔ %s" % [Txt.t("ui.unit.hp_now", {"n": ceili(maxf(f.hp, 0.0)), "max": ceili(f.max_hp)}), Txt.t("ui.unit.atk", {"n": "%.1f" % f.dmg})])
		lines.append("⚡ %s · ➶ %s" % [Txt.t("ui.unit.aspd", {"n": "%.1f" % f.aspd}), Txt.t("ui.unit.range", {"n": "%.1f" % f.range})])
	else:
		lines.append("♥ %s · ⚔ %s" % [Txt.t("ui.unit.hp", {"n": ceili(game.u_max_hp(u))}), Txt.t("ui.unit.atk", {"n": "%.1f" % game.u_dmg(u)})])
		lines.append("⚡ %s · ➶ %s" % [Txt.t("ui.unit.aspd", {"n": "%.1f" % game.u_aspd(u)}), Txt.t("ui.unit.range", {"n": "%.1f" % game.u_range(u)})])
	if u.sect == "dan" and game.u_heal(u) > 0.0:
		lines[3] += " · ✚ " + Txt.t("ui.unit.heal", {"n": "%.1f" % game.u_heal(u)})
	if q > 0:
		lines.append("✦ %s: %s" % [VK.quality_name(q), quality_bonus_text(q)])
	if f == null:
		var badge := realm_badge(game, u)
		if badge == BREAK_BUY:
			lines.append(Txt.t("ui.unit.full_buy", {"pill": Shop.item_name(Game.break_pill(u))}))
		elif badge == BREAK_READY:
			lines.append(Txt.t("ui.unit.full_free" if game.trial("pills") else "ui.unit.full_use", {"pill": Shop.item_name(Game.break_pill(u))}))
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


## Số thập phân kiểu Việt (dấu phẩy), bỏ số 0 thừa: 1.45 → "1,45", 1.9 → "1,9".
static func _vn_num(x: float) -> String:
	var s := ("%.2f" % x).rstrip("0").rstrip(".")
	return s.replace(".", ",")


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


## Tóm tắt một đợt cho thẻ "Đợt sau": "4× Phong hồ" và hành nhóm đầu; nhiều nhóm thì thêm " +n nhóm".
static func wave_brief(wave: int, surge := 1.0) -> Dictionary:
	if wave < 1 or wave > Game.WAVE_COUNT:
		return {}
	var gs: Array = wave_groups(wave, null, surge)
	var t := "%d× %s" % [gs[0].count, gs[0].name]
	if gs.size() > 1:
		t += Txt.t("ui.wave.more_groups", {"n": int(gs.size() - 1)})
	return {"text": t, "el": gs[0].el, "type": gs[0].type, "boss": gs.any(func(x): return x.boss)}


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
