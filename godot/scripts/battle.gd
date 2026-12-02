extends RefCounted
## Mô phỏng một đợt trên một sơn môn, bước 0,1 giây. Tất định (không dùng ngẫu nhiên).
## Thứ tự mỗi bước: yêu xuất hiện → di chuyển → đánh & thần thông → hồi máu → hồi sinh → kiểm tra kết thúc.

const VK = preload("res://scripts/data.gd")
const DT := 0.1
const ROW_CYCLE := [1, 0, 2]
static var ENEMY_HP_MULT := 1.0 # chỉnh thử cân bằng
static var ENEMY_DMG_MULT := 1.0
const EPS := 1e-6
const C_GOOD := Color(0.37, 0.78, 0.48)
const C_BAD := Color(0.95, 0.45, 0.4)
const C_YEL := Color(1.0, 0.84, 0.42)
const C_BLUE := Color(0.5, 0.83, 1.0)
const C_LEAK := Color(1.0, 0.5, 0.38)

var g # game
var m: Dictionary
var n := 0
var t := 0.0
var units: Array = []
var enemies: Array = []
var q: Array = []
var ord := 0
var leaked := 0
var veins_lost := 0
var boss_leak := false
var split := false
var revive_first_used := false
var over := "" # "" | win | lose
var fx: Array = [] # số bay, tách khỏi mô phỏng
var vfx: Array = [] # hiệu ứng đòn đánh/âm thanh cho lớp hiển thị (không ảnh hưởng mô phỏng)
var sfx_q: Array = [] # tên âm phụ (khắc hệ, ma quân xuất hiện) cho lớp hiển thị phát; không ảnh hưởng mô phỏng
const KHAC_SFX := {"Kim": "khac_kim", "Mộc": "khac_moc", "Thủy": "khac_thuy", "Hỏa": "khac_hoa", "Thổ": "khac_tho"}


func queue_sfx(name: String) -> void:
	if sfx_q.size() < 8:
		sfx_q.append(name)
var log_lines: Array = []


func _init(game) -> void:
	g = game
	m = game.mods
	for u in g.on_field():
		var mh: float = g.u_max_hp(u)
		units.append({
			"is_unit": true, "u": u, "sect": u.sect, "el": u.el, "pos": float(u.pos), "row": float(u.row),
			"hp": mh, "max_hp": mh, "dmg": g.u_dmg(u), "range": VK.SECT[u.sect].range,
			"cd": 0.0, "inv_t": 0.0, "alive": true,
			"armor": g.u_armor(u), # thủ: trừ thẳng vào mỗi lần chịu sát thương (tối thiểu 1)
			"kt_used": false, "rev_used": false, "ult": u.realm == 2,
			"next_ult": 5.0 if u.sect == "kiem" else 3.0, "ord": ord, "hit_t": 0.0, "atk_t": 0.0,
			"act": u.realm >= 1, "act_next": float(VK.SECT[u.sect].active.first), "pm": g.pts_mult(u),
		})
		ord += 1
	var idx := 0
	for grp in VK.WAVES[g.wave - 1]:
		var i := 0
		for c in grp[2]:
			q.append({"t": 2.0 if grp[0] == "boss" else float(i), "type": grp[0], "el": grp[1], "i": idx})
			i += 1
			idx += 1
	q.sort_custom(func(a, b): return a.t < b.t if a.t != b.t else a.i < b.i)
	# chia yêu đều 3 hàng theo thứ tự xuất hiện: giữa → trên → dưới; Ma Quân đi hàng giữa
	for k in q.size():
		q[k].row = 1.0 if q[k].type == "boss" else float(ROW_CYCLE[k % 3])


func spawn(sp: Dictionary, pos: float) -> Dictionary:
	var d = VK.ENEMY[sp.type]
	var e := {
		"is_unit": false, "type": sp.type, "el": sp.el, "pos": pos,
		"hp": d.hp * ENEMY_HP_MULT, "max_hp": d.hp * ENEMY_HP_MULT, "sp": d.sp, "dmg": d.dmg * ENEMY_DMG_MULT, "boss": sp.type == "boss",
		"cd": 0.0, "slow_t": 0.0, "slow_amt": 0.0, "stun_t": 0.0, "alive": true, "ord": ord, "name": d.n,
		"last_khac": false, "hit_t": 0.0, "atk_t": 0.0, "death_t": 0.0, "prev_pos": pos, "row": float(sp.get("row", 1.0)),
	}
	ord += 1
	enemies.append(e)
	if e.boss:
		queue_sfx("boss_appear")
	return e


## Yêu ưu tiên đệ tử đứng trước nhất (gần yêu nhất) ở BẤT KỲ hàng nào, không đi thẳng theo hàng.
## Hoà vị trí: chọn người ở hàng gần yêu nhất, rồi theo thứ tự tạo.
func blocker(e):
	var best = null
	for u in units:
		if not u.alive or u.pos > e.pos + EPS:
			continue
		if best == null or u.pos > best.pos + EPS:
			best = u
		elif absf(u.pos - best.pos) <= EPS:
			var du: float = absf(float(u.row) - float(e.row))
			var db: float = absf(float(best.row) - float(e.row))
			if du < db or (du == db and u.ord < best.ord):
				best = u
	return best


func add_fx(pos: float, text: String, col: Color, dy := 0.0, big := false, on_unit := false, row := 1.0) -> void:
	fx.append({"pos": pos, "text": text, "col": col, "life": 0.9, "dy": dy, "jx": randf_range(-10.0, 10.0), "big": big, "on_unit": on_unit, "row": row})


func add_vfx(kind: String, from: float, to: float, col := Color.WHITE, dur := 0.3, fr := 1.0, tr := 1.0) -> void:
	vfx.append({"kind": kind, "from": from, "to": to, "col": col, "life": dur, "max": dur, "new": true, "fr": fr, "tr": tr})


## Tầm theo độ sâu (0 xa → 2 gần): cận chiến (Thể tu) lệch ≤ 0,5; đánh xa & hồi máu lệch ≤ 1,5.
func row_ok(u, other_row: float) -> bool:
	var d: float = absf(float(u.row) - other_row)
	return d <= 0.5 + EPS if u.sect == "the" else d <= 1.5 + EPS


func note(s: String) -> void:
	log_lines.push_front("%04.1fs · %s" % [t, s])
	if log_lines.size() > 30:
		log_lines.pop_back()


func hit(src, tgt, base: float) -> void:
	var mul: float = VK.mult(src.el, tgt.el)
	if src.is_unit and mul > 1.0:
		mul = minf(1.6, mul + float(m.get("khac_add", 0.0)))
	var d: float = base * mul
	if src.is_unit:
		if mul > 1.0:
			g.stats.khac += 1
			queue_sfx(KHAC_SFX.get(src.el, ""))
		elif mul < 1.0:
			g.stats.bi += 1
		else:
			g.stats.neu += 1
	var col: Color = C_GOOD if mul > 1.0 else (C_BAD if mul < 1.0 else Color.WHITE)
	tgt.hit_t = 0.15
	if tgt.is_unit:
		if tgt.inv_t > 0.0:
			add_fx(tgt.pos, "miễn", C_YEL, 0.0, false, true, tgt.row)
			return
		d = maxf(1.0, d - float(tgt.get("armor", 0.0)))
		tgt.hp -= d
		if tgt.hp <= 0.0 and tgt.ult and tgt.sect == "the" and not tgt.kt_used:
			tgt.hp = 1.0
			tgt.inv_t = 2.0
			tgt.kt_used = true
			add_fx(tgt.pos, "Kim Thân!", C_YEL, -18.0, true, true, tgt.row)
	else:
		tgt.hp -= d
		tgt.last_khac = src.is_unit and mul > 1.0
	add_fx(tgt.pos, str(snappedf(d, 0.1)), col, 0.0, false, tgt.is_unit, tgt.row)


func step() -> void:
	if over != "":
		return
	t = n / 10.0
	while not q.is_empty() and q[0].t <= t + EPS:
		spawn(q.pop_front(), 10.0)
	var alive_u := units.filter(func(u): return u.alive)
	var alive_e := enemies.filter(func(e): return e.alive)
	for e in enemies:
		e.prev_pos = e.pos # cho lớp hiển thị nội suy giữa hai bước
	for e in alive_e:
		e.slow_t = maxf(0.0, e.slow_t - DT)
		e.stun_t = maxf(0.0, e.stun_t - DT)

	# di chuyển
	for e in alive_e:
		if e.stun_t > 0.0:
			continue
		var b = blocker(e)
		var factor: float = (1.0 - e.slow_amt) if e.slow_t > 0.0 else 1.0
		var np: float = e.pos - e.sp * factor * DT
		if b != null:
			e.row = b.row # chuyển sang hàng của người đứng trước để giao chiến
			e.pos = maxf(np, b.pos)
		else:
			e.pos = np
			if e.pos <= 0.0:
				e.alive = false
				leaked += 1
				if e.boss:
					boss_leak = true
					add_vfx("leak", 0.0, 0.0, Color(1, 0.1, 0.1), 0.8, e.row, e.row)
					add_fx(0.6, "MA QUÂN LỌT QUA!", Color.RED, 0.0, true, true, e.row)
					note("Huyết Ảnh Ma Quân lọt qua tông môn!")
				elif bool(m.get("block_first_leak", false)) and not g.leak_block_used:
					g.leak_block_used = true
					add_fx(0.6, "Hộ Sơn Trận chặn!", C_BLUE, 0.0, true, true, e.row)
					note("Hộ Sơn Trận chặn một %s." % e.name)
				else:
					g.veins -= 2
					veins_lost += 2
					add_vfx("leak", 0.0, 0.0, Color(1, 0.3, 0.2), 0.5, e.row, e.row)
					add_fx(0.6, "−2 linh mạch", C_LEAK, 0.0, true, true, e.row)
					note("%s lọt qua sơn môn, −2 linh mạch." % e.name)

	# đánh & thần thông
	var ev: Array = []
	for u in alive_u:
		if u.sect != "dan":
			u.cd = maxf(0.0, u.cd - DT)
		var in_r := enemies.filter(func(e): return e.alive and row_ok(u, e.row) and absf(e.pos - u.pos) <= u.range + EPS)
		in_r.sort_custom(func(a, b): return a.pos < b.pos if a.pos != b.pos else a.ord < b.ord)
		if u.sect != "dan" and u.cd <= EPS and not in_r.is_empty():
			ev.append([u, in_r[0], u.dmg])
			u.cd = 1.0
			u.atk_t = 0.28
			add_vfx(u.sect, u.pos, in_r[0].pos, VK.EL_COLOR[u.el], 0.28, u.row, in_r[0].row)
			if u.sect == "kiem" and g.has_skill(u.u, "b") and in_r.size() > 1:
				ev.append([u, in_r[1], 4.0])
				add_vfx("kiem", u.pos, in_r[1].pos, VK.EL_COLOR[u.el], 0.28, u.row, in_r[1].row)
			if u.sect == "loi":
				in_r[0].slow_t = 1.0
				in_r[0].slow_amt = minf(0.9, (0.45 if g.has_skill(u.u, "a") else 0.25) + float(m.get("loi_slow", 0.0)))
		if u.act and t >= u.act_next - EPS:
			u.act_next += float(VK.SECT[u.sect].active.cd)
			_cast_active(u, ev)
		if u.ult and u.sect == "kiem" and t >= u.next_ult - EPS:
			u.next_ult += 5.0
			for e in in_r:
				ev.append([u, e, 12.0])
				add_vfx("van_kiem", u.pos, e.pos, VK.EL_COLOR[u.el], 0.6, u.row, e.row)
			if not in_r.is_empty():
				add_fx(u.pos, "Vạn Kiếm!", C_YEL, -20.0, true, true, u.row)
		if u.ult and u.sect == "loi" and t >= u.next_ult - EPS:
			u.next_ult += 6.0
			if not in_r.is_empty():
				var e0 = in_r[0]
				e0.stun_t = maxf(e0.stun_t, 0.75 if e0.boss else 1.5)
				add_vfx("thien_loi", e0.pos, e0.pos, Color(1, 0.9, 0.5), 0.5, e0.row, e0.row)
				add_fx(e0.pos, "Choáng!", C_YEL, -20.0, true, false, e0.row)
	for e in alive_e:
		if not e.alive or e.stun_t > 0.0:
			continue
		e.cd = maxf(0.0, e.cd - DT)
		var b = blocker(e)
		if b != null and absf(e.pos - b.pos) < EPS and e.cd <= EPS:
			ev.append([e, b, e.dmg])
			e.cd = 1.0
			e.atk_t = 0.28
			add_vfx("claw", e.pos, b.pos, VK.EL_COLOR[e.el], 0.25, e.row, b.row)
	for x in ev:
		hit(x[0], x[1], x[2])
	for u in units:
		u.inv_t = maxf(0.0, u.inv_t - DT)
	var died: Array = []
	for u in alive_u:
		if u.hp <= 0.0:
			u.alive = false
			u.hp = 0.0
			died.append(u)
			add_vfx("unit_die", u.pos, u.pos, Color.WHITE, 0.3, u.row, u.row)
			add_fx(u.pos, "bị hạ", C_LEAK, -16.0, false, true, u.row)
			note("%s bị hạ." % VK.SECT[u.sect].name)
	var burst: float = float(m.get("khac_burst", 0.0))
	var killed: Array = []
	for e in alive_e:
		if e.alive and e.hp <= 0.0:
			e.alive = false
			e.death_t = 0.6
			killed.append(e)
			add_vfx("enemy_die", e.pos, e.pos, Color.WHITE, 0.3, e.row, e.row)
			note("Diệt %s%s." % [e.name, " bằng đòn khắc" if e.last_khac else ""])
	# Phần Thiên: yêu bị hạ bằng đòn khắc nổ lan
	if burst > 0.0:
		for k in killed:
			if not k.last_khac:
				continue
			add_fx(k.pos, "Phần Thiên!", C_BAD, -20.0, true, false, k.row)
			for o in enemies:
				if o.alive and absf(float(o.row) - float(k.row)) <= 0.75 and absf(o.pos - k.pos) <= 1.0 + EPS:
					o.hp -= burst
					add_fx(o.pos, str(int(burst)), C_BAD, 0.0, false, false, o.row)
					if o.hp <= 0.0:
						o.alive = false

	# Huyết ảnh phân thân
	for e in enemies:
		if e.boss and e.alive and e.hp <= 55.0 and not split:
			split = true
			for cr in [0.0, 2.0]:
				spawn({"type": "clone", "el": "Hỏa", "row": cr}, 10.0)
			add_fx(9.0, "Huyết ảnh phân thân!", Color.RED, -20.0, true, false, 1)
			note("Ma Quân sinh 2 phân thân.")

	# hồi máu
	var low_mul: float = float(m.get("low_hp_heal_mult", 1.0))
	for u in alive_u:
		if u.sect != "dan":
			continue
		u.cd = maxf(0.0, u.cd - DT)
		if u.cd > EPS:
			continue
		var c := units.filter(func(o): return o != u and o.alive and row_ok(u, o.row) and absf(o.pos - u.pos) <= u.range + EPS and o.max_hp - o.hp > EPS)
		if c.is_empty():
			continue
		c.sort_custom(func(a, b):
			var ma: float = a.max_hp - a.hp
			var mb: float = b.max_hp - b.hp
			return ma > mb if ma != mb else a.ord < b.ord)
		# Hộ Tâm Đan: mỗi lần hồi cho 2 người (hai người mất máu nhiều nhất)
		for o in c.slice(0, 2 if g.has_skill(u.u, "b") else 1):
			var base: float = g.u_heal(u.u)
			if o.hp < o.max_hp * 0.3:
				base *= low_mul
			var amt: float = minf(base, o.max_hp - o.hp)
			o.hp += amt
			add_vfx("heal", u.pos, o.pos, Color(0.5, 0.95, 0.75), 0.45, u.row, o.row)
			add_fx(o.pos, "+%d" % roundi(amt), C_BLUE, -12.0, false, true, o.row)
		u.cd = 1.0
		u.atk_t = 0.28

	# hồi sinh: Cửu Chuyển (Đan sư) trước, rồi Bất Diệt Đan
	for d in units:
		if not (d.sect == "dan" and d.ult and d.alive and not d.rev_used):
			continue
		var cand := died.filter(func(o): return o != d and not o.alive)
		if cand.is_empty():
			continue
		cand.sort_custom(func(a, b): return a.ord < b.ord)
		var c0 = cand[0]
		c0.alive = true
		c0.hp = c0.max_hp * 0.5
		d.rev_used = true
		add_fx(c0.pos, "Hoàn Hồn!", C_BLUE, -24.0, true, true, c0.row)
	var rf: float = float(m.get("revive_first", 0.0))
	if rf > 0.0 and not revive_first_used:
		var cand2 := died.filter(func(o): return not o.alive)
		if not cand2.is_empty():
			cand2.sort_custom(func(a, b): return a.ord < b.ord)
			var c1 = cand2[0]
			c1.alive = true
			c1.hp = c1.max_hp * rf
			revive_first_used = true
			add_fx(c1.pos, "Bất Diệt Đan!", C_BLUE, -24.0, true, true, c1.row)

	for u in units:
		u.hit_t = maxf(0.0, u.hit_t - DT)
	for e in enemies:
		e.hit_t = maxf(0.0, e.hit_t - DT)

	n += 1
	t = n / 10.0
	if g.veins <= 0 or boss_leak:
		over = "lose"
	elif q.is_empty() and enemies.all(func(e): return not e.alive):
		over = "win"


## Kĩ năng chủ động (từ Trúc Cơ). Sát thương đi qua hit() nên vẫn chịu ngũ hành & giảm sát thương.
func _cast_active(u, ev: Array) -> void:
	var col: Color = VK.EL_COLOR[u.el]
	match u.sect:
		"the":
			var any := false
			for e in enemies:
				if e.alive and absf(float(e.row) - float(u.row)) <= 1.0 + EPS and absf(e.pos - u.pos) <= 1.5 + EPS:
					ev.append([u, e, 10.0 * u.pm])
					e.stun_t = maxf(e.stun_t, 0.4 if e.boss else 0.8)
					any = true
			add_vfx("act_the", u.pos, u.pos, col, 0.6, u.row, u.row)
			add_fx(u.pos, "Kim Cương Chấn!", C_YEL, -30.0, true, true, u.row)
			u.atk_t = 0.28
		"kiem":
			var tg = null
			for e in enemies:
				if e.alive and (tg == null or e.pos < tg.pos):
					tg = e
			if tg != null:
				ev.append([u, tg, u.dmg * 3.0])
				add_vfx("act_kiem", u.pos, tg.pos, col, 0.55, u.row, tg.row)
				add_fx(u.pos, "Ngự Kiếm!", C_YEL, -30.0, true, true, u.row)
		"loi":
			var in_r := enemies.filter(func(e): return e.alive and row_ok(u, e.row) and absf(e.pos - u.pos) <= u.range + EPS)
			in_r.sort_custom(func(a, b): return a.pos < b.pos if a.pos != b.pos else a.ord < b.ord)
			for i in mini(3, in_r.size()):
				var e = in_r[i]
				ev.append([u, e, 12.0 * u.pm])
				e.slow_t = maxf(e.slow_t, 2.0)
				e.slow_amt = maxf(e.slow_amt, 0.5)
				add_vfx("act_loi", u.pos, e.pos, Color(0.7, 0.85, 1.0), 0.5, u.row, e.row)
			if not in_r.is_empty():
				add_fx(u.pos, "Lôi Võng!", C_YEL, -30.0, true, true, u.row)
		"dan":
			for o in units:
				if o.alive:
					o.hp = minf(o.max_hp, o.hp + 18.0 * u.pm)
					add_vfx("heal", u.pos, o.pos, Color(0.5, 0.95, 0.75), 0.6, u.row, o.row)
			add_vfx("act_dan", u.pos, u.pos, Color(0.5, 0.95, 0.75), 0.7, u.row, u.row)
			add_fx(u.pos, "Linh Đan Phổ Tế!", C_BLUE, -30.0, true, true, u.row)


func run_to_end() -> void:
	var guard := 0
	while over == "" and guard < 20000:
		step()
		guard += 1
