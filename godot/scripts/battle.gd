extends RefCounted
## Mô phỏng một đợt trên một sơn môn, bước 0,1 giây. Tất định (không dùng ngẫu nhiên).
## Autobattle: đệ tử và yêu cùng lao vào nhau. Mỗi bên nhắm kẻ địch gần nhất, chạy tới khi vào tầm đánh rồi đánh.
## Chỉ số chính: máu, công, tốc đánh (đòn/giây), tầm đánh (đo thẳng theo cả vị trí lẫn độ sâu).
## Thua khi cả đội gục (hoặc hết giờ): mất 1 máu cho mỗi yêu còn sống / chưa xuất hiện, boss tính BOSS_LOSS.
## Thứ tự mỗi bước: yêu xuất hiện → di chuyển → đánh & thần thông → chiêu boss → hồi máu → hồi sinh → kiểm tra kết thúc.
## Máu/công yêu = chỉ số gốc × ENEMY_*_MULT × VK.wave_scale(đợt) (cả yêu do boss triệu); boss nhân thêm BOSS_*_MULT.

const VK = preload("res://scripts/data.gd")
const Passives = preload("res://scripts/passives.gd")
const PassiveFx = preload("res://scripts/passive_fx.gd")
const DT := 0.1
const ROW_CYCLE := [1, 0, 2]
static var ENEMY_HP_MULT := 3.25 # chỉnh thử cân bằng (2026-12-05: 3,5 → 3,25)
static var ENEMY_DMG_MULT := 1.0
## Hệ số riêng cho boss (nhân thêm sau ENEMY_*_MULT): boss không được nhân số lượng theo đợt nên tụt sau yêu thường.
static var BOSS_HP_MULT := 2.0 # 2026-12-07: 1 → 2
static var BOSS_DMG_MULT := 1.5 # 2026-12-07: 1 → 1,5
## Nhịp ra yêu: mỗi nhóm thả SPAWN_PACK con cùng lúc (rải 3 hàng), cách nhau SPAWN_EVERY giây.
## 2026-12-07: 1 con/1 s → 3 con/1,5 s (2 con/giây mỗi nhóm, ra thành từng đợt dồn).
static var SPAWN_PACK := 3
static var SPAWN_EVERY := 1.5
## Hồi chiêu nền giữa hai nhịp hồi máu của Đan sư (giây, ở tốc đánh 1,0). Tốc đánh / Hồi Xuân Đan / aura chia nhỏ mức này.
## 2026-12-07: trước là 1/tốc đánh (~1 s) → 2 s.
static var HEAL_CD := 2.0
const EPS := 1e-6
const C_GOOD := Color(0.37, 0.78, 0.48)
const C_BAD := Color(0.95, 0.45, 0.4)
const C_YEL := Color(1.0, 0.84, 0.42)
const C_BLUE := Color(0.5, 0.83, 1.0)
const C_LEAK := Color(1.0, 0.5, 0.38)
const C_HURT := Color(1.0, 0.38, 0.3)
const C_HEAL := Color(0.45, 1.0, 0.6)

var g # game
var m: Dictionary
var n := 0
var t := 0.0
var units: Array = []
var enemies: Array = []
var q: Array = []
var ord := 0
var veins_lost := 0
var survivors := 0 # số yêu còn sống/chưa ra khi thua trận
## Thống kê: id đệ tử → sát thương thực gây cho yêu trong trận này (chỉ ghi, không ảnh hưởng diễn biến).
var dmg_by := {}
const TIME_LIMIT := 90.0 # quá giờ mà chưa diệt hết yêu thì tính thua
const SEP := 0.45 # khoảng cách tối thiểu giữa hai người cùng phe (tránh chồng lên nhau)
## Chiêu boss: Cuồng hoá (×tốc), Hồ Vương triệu hồ (lần đầu / chu kỳ, giây), Huyền Giáp (giảm sát thương, giây).
const FRENZY_MULT := 1.5
const SUMMON_FIRST := 4.0
const SUMMON_EVERY := 6.0
const SHELL_CUT := 0.6
const SHELL_DUR := 4.0
var revive_first_used := false
var over := "" # "" | win | lose
var fx: Array = [] # số bay, tách khỏi mô phỏng
var vfx: Array = [] # hiệu ứng đòn đánh/âm thanh cho lớp hiển thị (không ảnh hưởng mô phỏng)
var fxdup := {} # khoá vfx đã phát trong bước hiện tại (gộp hiệu ứng trùng)
var fxlast := {} # lần phát vfx gần nhất theo khoá (cho hiệu ứng có thời gian chờ)
var sfx_q: Array = [] # tên âm phụ (khắc hệ, boss xuất hiện) cho lớp hiển thị phát; không ảnh hưởng mô phỏng
## Phản ứng nhận đòn cho lớp hiển thị (chớp, giật lùi, tia va chạm, ngưng khung…): {tgt, kind, el, heavy}.
## kind: "hit" (trúng, mất máu) | "dodge" (né) | "armor" (giáp/miễn nuốt hết) | "kill" (yêu bị hạ).
## heavy: đòn khắc hành lên yêu, đòn boss lên đệ tử, hạ yêu bằng đòn khắc. Chỉ ghi, không ảnh hưởng mô phỏng.
var hits: Array = []
const HITS_MAX := 128 # chạy headless (test/bot) không ai đọc: chặn trên để khỏi phình


func react(tgt, kind: String, el := "", heavy := false) -> void:
	if hits.size() < HITS_MAX:
		hits.append({"tgt": tgt, "kind": kind, "el": el, "heavy": heavy})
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
		var f := {
			"is_unit": true, "u": u, "sect": u.sect, "el": u.el, "pos": float(u.pos), "row": float(u.row),
			"hp": mh, "max_hp": mh, "dmg": g.u_dmg(u), "range": g.u_range(u), "aspd": g.u_aspd(u),
			"cd": 0.0, "acd": 0.0, "inv_t": 0.0, "alive": true, "prev_pos": float(u.pos), "prev_row": float(u.row),
			"kt_used": false, "rev_used": false, "ult": u.realm == 2,
			"next_ult": 5.0 if u.sect == "kiem" else 3.0, "ord": ord, "hit_t": 0.0, "atk_t": 0.0,
			"act": u.realm >= 1, "act_next": float(VK.SECT[u.sect].active.first), "pm": g.pts_mult(u),
			"dr_base": g.sect_stat(u, "dr"),
		}
		PassiveFx.setup(f, Passives.effects(u))
		units.append(f)
		ord += 1
	var idx := 0
	for grp in VK.WAVES[g.wave - 1]:
		var i := 0
		for c in VK.group_count(grp, g.wave, g.surge):
			var ts: float = 2.0 if VK.is_boss(grp[0]) else floorf(float(i) / SPAWN_PACK) * SPAWN_EVERY
			q.append({"t": ts, "type": grp[0], "el": grp[1], "i": idx})
			i += 1
			idx += 1
	q.sort_custom(func(a, b): return a.t < b.t if a.t != b.t else a.i < b.i)
	# chia yêu đều 3 hàng theo thứ tự xuất hiện: giữa → trên → dưới; boss đi hàng giữa
	for k in q.size():
		q[k].row = 1.0 if VK.is_boss(q[k].type) else float(ROW_CYCLE[k % 3])


## (máu, công) thật của một yêu loại `type` ở đợt `wave`: gốc × ENEMY_*_MULT × VK.wave_scale × (BOSS_*_MULT × surge nếu boss).
## surge = Game.surge (yêu triều cảm ứng): yêu thường nhận qua số lượng (VK.group_count), boss nhận qua máu/công.
static func enemy_stats(type: String, wave: int, surge := 1.0) -> Vector2:
	var d = VK.ENEMY[type]
	var ws: Vector2 = VK.wave_scale(wave)
	var hp: float = d.hp * ENEMY_HP_MULT * ws.x
	var dmg: float = d.dmg * ENEMY_DMG_MULT * ws.y
	if VK.is_boss(type):
		hp *= BOSS_HP_MULT * surge
		dmg *= BOSS_DMG_MULT * surge
	return Vector2(hp, dmg)


## Phần máu đội còn lại (0..1): tổng máu đệ tử còn sống / tổng máu tối đa. Dùng cho yêu triều cảm ứng.
func team_hp_ratio() -> float:
	var hp := 0.0
	var mx := 0.0
	for u in units:
		mx += u.max_hp
		if u.alive:
			hp += maxf(0.0, u.hp)
	return hp / mx if mx > 0.0 else 0.0


func spawn(sp: Dictionary, pos: float) -> Dictionary:
	var d = VK.ENEMY[sp.type]
	var st := enemy_stats(sp.type, g.wave, g.surge)
	var hp: float = st.x
	var e := {
		"is_unit": false, "type": sp.type, "el": sp.el, "pos": pos,
		"hp": hp, "max_hp": hp, "sp": d.sp, "dmg": st.y, "boss": VK.is_boss(sp.type),
		"aspd": float(d.aspd), "range": float(d.range),
		"cd": 0.0, "slow_t": 0.0, "slow_amt": 0.0, "stun_t": 0.0, "alive": true, "ord": ord, "name": d.n,
		"last_khac": false, "hit_t": 0.0, "atk_t": 0.0, "death_t": 0.0, "prev_pos": pos, "row": float(sp.get("row", 1.0)), "prev_row": float(sp.get("row", 1.0)),
		"skill": String(d.get("skill", "")), "skill_used": false, "shell_t": 0.0, "summon_t": t + SUMMON_FIRST,
	}
	ord += 1
	enemies.append(e)
	if e.boss:
		queue_sfx("boss_appear")
	return e


## Sát thương thật yêu e nhận từ d (Huyền Giáp giảm SHELL_CUT). Mọi nguồn gây sát thương lên yêu đi qua đây.
func enemy_dmg(e, d: float) -> float:
	return d * (1.0 - SHELL_CUT) if float(e.get("shell_t", 0.0)) > 0.0 else d


## Chiêu riêng của boss còn sống (sau lượt đánh, trước hồi máu).
func _boss_skills() -> void:
	for e in enemies.duplicate(): # summon thêm yêu vào enemies trong lúc duyệt
		if not e.boss or not e.alive:
			continue
		var low: bool = e.hp <= e.max_hp * 0.5 + EPS
		match e.skill:
			"frenzy":
				if low and not e.skill_used:
					e.skill_used = true
					e.aspd *= FRENZY_MULT
					e.sp *= FRENZY_MULT
					add_fx(e.pos, "Cuồng hoá!", Color.RED, -20.0, true, false, e.row)
					note("%s cuồng hoá." % e.name)
			"shell":
				if low and not e.skill_used:
					e.skill_used = true
					e.shell_t = SHELL_DUR
					add_fx(e.pos, "Huyền Giáp!", C_BLUE, -20.0, true, false, e.row)
					note("%s khoác Huyền Giáp." % e.name)
			"summon_fox":
				if t >= e.summon_t - EPS:
					e.summon_t += SUMMON_EVERY
					for r in [0.0, 2.0]:
						spawn({"type": "ho", "el": e.el, "row": r}, e.pos)
					add_fx(e.pos, "Cửu Vĩ Hô Phong!", C_BAD, -20.0, true, false, e.row)
					note("%s triệu 2 Phong hồ." % e.name)


## Khoảng cách giữa hai người trên sân (vị trí ngang và độ sâu cùng đơn vị).
static func dist(a, b) -> float:
	return Vector2(float(a.pos) - float(b.pos), float(a.row) - float(b.row)).length()


## Kẻ địch còn sống gần nhất trong danh sách (hoà: thứ tự tạo).
func nearest(src, pool: Array):
	var best = null
	var bd := INF
	for o in pool:
		if not o.alive:
			continue
		var d := dist(src, o)
		if d < bd - EPS or (absf(d - bd) <= EPS and best != null and o.ord < best.ord):
			best = o
			bd = d
	return best


## Những người còn sống trong tầm r của src, gần nhất trước.
func in_range(src, pool: Array, r: float) -> Array:
	var out := pool.filter(func(o): return o.alive and dist(src, o) <= r + EPS)
	out.sort_custom(func(x, y):
		var dx := dist(src, x)
		var dy := dist(src, y)
		return dx < dy if absf(dx - dy) > EPS else x.ord < y.ord)
	return out


## Chạy về phía tgt với tốc độ spd, dừng lại khi vừa vào tầm r.
func approach(f, tgt, spd: float, r: float) -> void:
	var d := dist(f, tgt)
	if d <= r + EPS:
		return
	var dir := Vector2(float(tgt.pos) - float(f.pos), float(tgt.row) - float(f.row)) / d
	var stepv := minf(spd * DT, d - r)
	f.pos = clampf(float(f.pos) + dir.x * stepv, 0.0, 10.0)
	f.row = clampf(float(f.row) + dir.y * stepv, 0.0, 2.0)


## Đẩy nhẹ những người cùng phe đứng quá sát nhau (tất định).
func separate(pool: Array) -> void:
	for i in pool.size():
		for j in range(i + 1, pool.size()):
			var a = pool[i]
			var b = pool[j]
			if not a.alive or not b.alive:
				continue
			var v := Vector2(float(b.pos) - float(a.pos), float(b.row) - float(a.row))
			var d := v.length()
			if d >= SEP:
				continue
			var dir := v / d if d > EPS else Vector2(0.0, 1.0)
			var push := (SEP - d) * 0.5
			a.pos = clampf(float(a.pos) - dir.x * push, 0.0, 10.0)
			a.row = clampf(float(a.row) - dir.y * push, 0.0, 2.0)
			b.pos = clampf(float(b.pos) + dir.x * push, 0.0, 10.0)
			b.row = clampf(float(b.row) + dir.y * push, 0.0, 2.0)


func add_fx(pos: float, text: String, col: Color, dy := 0.0, big := false, on_unit := false, row := 1.0) -> void:
	# nhiều chữ bật ra cùng lúc trên một mục tiêu: xếp tầng lên trên và so le trái/phải để không dính vào nhau
	var n := 0
	for i in range(fx.size() - 1, maxi(-1, fx.size() - 11), -1):
		var o: Dictionary = fx[i]
		if o.life > 0.65 and absf(float(o.pos) - pos) < 0.5 and absf(float(o.row) - row) < 0.5:
			n += 1
	var jx: float = randf_range(-8.0, 8.0) + (0.0 if n == 0 else (1.0 if n % 2 == 1 else -1.0) * (14.0 + 4.0 * n))
	fx.append({"pos": pos, "text": text, "col": col, "life": 0.9, "dy": dy - 22.0 * n, "dy0": dy - 22.0 * n, "jx": jx, "big": big, "on_unit": on_unit, "row": row})


## Số sát thương / hồi máu lên một mục tiêu. Đòn cùng loại dồn dập vào cùng mục tiêu (số cũ còn mới, life > 0,5)
## được cộng dồn vào số đang hiện thay vì bật thêm số mới — đỡ rối khi nhiều đệ tử đánh một yêu.
## kind: "khac" (khắc, to), "bi" (bị khắc, nhỏ), "" (thường), "hurt" (đệ tử bị đánh), "heal" (hồi máu, có dấu +).
func add_num(tgt, val: float, kind: String, col: Color, dy := 0.0) -> void:
	for i in range(fx.size() - 1, maxi(-1, fx.size() - 16), -1):
		var o: Dictionary = fx[i]
		if is_same(o.get("key"), tgt) and o.get("kind") == kind and o.life > 0.5:
			o.val += val
			o.text = ("+%d" % roundi(o.val)) if kind == "heal" else dmg_text(o.val)
			o.life = 0.9 # bật lại (phóng to) và giữ chỗ cũ
			o.dy = o.dy0
			return
	var text := ("+%d" % roundi(val)) if kind == "heal" else dmg_text(val)
	add_fx(tgt.pos, text, col, dy, false, tgt.is_unit, tgt.row)
	var f: Dictionary = fx[fx.size() - 1]
	f.key = tgt
	f.kind = kind
	f.val = val


func add_vfx(kind: String, from: float, to: float, col := Color.WHITE, dur := 0.3, fr := 1.0, tr := 1.0, el := "") -> void:
	vfx.append({"kind": kind, "from": from, "to": to, "col": col, "life": dur, "max": dur, "new": true, "fr": fr, "tr": tr, "el": el})




func note(s: String) -> void:
	log_lines.push_front("%04.1fs · %s" % [t, s])
	if log_lines.size() > 30:
		log_lines.pop_back()


## Ghi sát thương đệ tử f gây cho yêu e vào dmg_by — gọi TRƯỚC khi trừ e.hp; chỉ tính phần không vượt máu còn lại.
## Mọi chỗ đệ tử gây sát thương cho yêu (kể cả nguồn mới thêm sau này) phải gọi hàm này.
func credit(f, e, d: float) -> void:
	if f == null or not f.get("is_unit", false) or not f.has("u"):
		return
	var real := minf(d, maxf(float(e.hp), 0.0))
	if real <= 0.0:
		return
	var id: int = f.u.id
	dmg_by[id] = float(dmg_by.get(id, 0.0)) + real


func hit(src, tgt, base: float) -> void:
	var mul: float = VK.mult(src.el, tgt.el)
	if src.is_unit and mul > 1.0:
		mul = minf(1.6, mul + float(m.get("khac_add", 0.0)))
	var d: float = base * mul
	if not src.is_unit and tgt.is_unit:
		d *= PassiveFx.weaken_mult(self, src) # Bách Hoa Mê Hương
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
			react(tgt, "armor", src.el)
			return
		var inc: Array = PassiveFx.incoming(self, src, tgt, d) # né, giảm sát thương, giáp
		if inc.is_empty():
			react(tgt, "dodge", src.el)
			return # bị né: không mất máu
		d = inc[0]
		if d <= 0.0:
			react(tgt, "armor", src.el)
			PassiveFx.on_hit_taken(self, src, tgt, inc[1]) # giáp nuốt hết vẫn phản/làm chậm
			return
		react(tgt, "hit", src.el, src.get("boss", false))
		tgt.hp -= d
		if tgt.hp <= 0.0 and tgt.ult and tgt.sect == "the" and not tgt.kt_used:
			tgt.hp = 1.0
			tgt.inv_t = 2.0
			tgt.kt_used = true
			add_fx(tgt.pos, "Kim Thân!", C_YEL, -18.0, true, true, tgt.row)
		PassiveFx.on_hit_taken(self, src, tgt, inc[1])
	else:
		d = enemy_dmg(tgt, d)
		credit(src, tgt, d)
		if src.is_unit:
			tgt["last_src"] = src # Phần Thiên nổ lan ghi cho người hạ yêu
		tgt.hp -= d
		tgt.last_khac = src.is_unit and mul > 1.0
		react(tgt, "hit", src.el, tgt.last_khac)
	if tgt.is_unit:
		add_num(tgt, d, "hurt", C_HURT) # đệ tử mất máu: luôn đỏ cam, không dùng màu khắc (xanh trên đệ tử dễ hiểu nhầm)
	else:
		add_num(tgt, d, "khac" if mul > 1.0 else ("bi" if mul < 1.0 else ""), col)


## Chữ số sát thương nổi: số nguyên (làm tròn), dưới 1 thì một chữ số thập phân.
static func dmg_text(d: float) -> String:
	if d < 0.95:
		return "%.1f" % d
	return str(roundi(d))


func step() -> void:
	if over != "":
		return
	t = n / 10.0
	fxdup.clear()
	while not q.is_empty() and q[0].t <= t + EPS:
		spawn(q.pop_front(), 10.0)
	var alive_u := units.filter(func(u): return u.alive)
	var alive_e := enemies.filter(func(e): return e.alive)
	for f in units + enemies:
		f.prev_pos = f.pos # cho lớp hiển thị nội suy giữa hai bước
		f.prev_row = f.row
	for e in alive_e:
		e.slow_t = maxf(0.0, e.slow_t - DT)
		e.stun_t = maxf(0.0, e.stun_t - DT)
		e.shell_t = maxf(0.0, e.shell_t - DT)
	if n == 0:
		PassiveFx.wave_start(self)
	PassiveFx.tick(self, DT)
	PassiveFx.tick_poison(self, DT)

	# di chuyển: hai bên lao vào nhau
	for u in alive_u:
		var tg = nearest(u, alive_e)
		if tg != null:
			approach(u, tg, VK.UNIT_SPEED, u.range)
	for e in alive_e:
		if e.stun_t > 0.0:
			continue
		var tu = nearest(e, alive_u)
		if tu != null:
			var factor: float = (1.0 - e.slow_amt) if e.slow_t > 0.0 else 1.0
			approach(e, tu, e.sp * factor, e.range)
	separate(alive_u)
	separate(alive_e)

	# đánh & thần thông
	var ev: Array = []
	for u in alive_u:
		# Đan sư: "cd" dành cho hồi máu, đánh thường dùng "acd" riêng
		var ck := "acd" if u.sect == "dan" else "cd"
		u[ck] = maxf(0.0, float(u[ck]) - DT)
		var in_r := in_range(u, enemies, u.range)
		if u.dmg > 0.0 and u[ck] <= EPS and not in_r.is_empty():
			var s0: Array = PassiveFx.strike(self, u, in_r[0], u.dmg)
			ev.append([u, in_r[0], s0[0]])
			u[ck] = 1.0 / (u.aspd * (1.0 + float(u.aura_aspd)))
			u.atk_t = 0.28
			add_vfx(u.sect, u.pos, in_r[0].pos, VK.EL_COLOR[u.el], 0.28, u.row, in_r[0].row, u.el)
			if s0[1]:
				PassiveFx.emit(self, "crit", u, in_r[0])
			if u.sect == "loi":
				var sa: float = minf(float(VK.FX_CAPS.slow), PassiveFx.slow_amount(u) + g.sect_stat(u.u, "slow"))
				in_r[0].slow_t = 1.0
				in_r[0].slow_amt = sa
				_loi_splash(u, in_r[0], sa, ev)
			PassiveFx.after_attack(self, u, in_r, ev)
		if u.act and t >= u.act_next - EPS:
			u.act_next += float(VK.SECT[u.sect].active.cd)
			_cast_active(u, ev)
		if u.ult and u.sect == "kiem" and t >= u.next_ult - EPS:
			u.next_ult += 5.0
			for e in in_r:
				ev.append([u, e, 12.0])
				add_vfx("van_kiem", u.pos, e.pos, VK.EL_COLOR[u.el], 0.6, u.row, e.row, u.el)
			if not in_r.is_empty():
				add_fx(u.pos, "Vạn Kiếm!", C_YEL, -20.0, true, true, u.row)
		if u.ult and u.sect == "loi" and t >= u.next_ult - EPS:
			u.next_ult += 6.0
			if not in_r.is_empty():
				var e0 = in_r[0]
				e0.stun_t = maxf(e0.stun_t, 0.75 if e0.boss else 1.5)
				add_vfx("thien_loi", e0.pos, e0.pos, Color(1, 0.9, 0.5), 0.5, e0.row, e0.row, u.el)
				add_fx(e0.pos, "Choáng!", C_YEL, -20.0, true, false, e0.row)
	for e in alive_e:
		if not e.alive or e.stun_t > 0.0:
			continue
		e.cd = maxf(0.0, e.cd - DT)
		var b = nearest(e, units)
		if b != null and dist(e, b) <= e.range + EPS and e.cd <= EPS:
			ev.append([e, b, e.dmg])
			e.cd = 1.0 / e.aspd
			e.atk_t = 0.28
			add_vfx("claw", e.pos, b.pos, VK.EL_COLOR[e.el], 0.25, e.row, b.row, e.el)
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
			react(e, "kill", "", e.last_khac)
			add_vfx("enemy_die", e.pos, e.pos, Color.WHITE, 0.3, e.row, e.row)
			note("Diệt %s%s." % [e.name, " bằng đòn khắc" if e.last_khac else ""])
			PassiveFx.on_kill(self)
	# Phần Thiên: yêu bị hạ bằng đòn khắc nổ lan
	if burst > 0.0:
		for k in killed:
			if not k.last_khac:
				continue
			add_fx(k.pos, "Phần Thiên!", C_BAD, -20.0, true, false, k.row)
			for o in enemies:
				if o.alive and dist(o, k) <= 1.0 + EPS:
					var bd: float = enemy_dmg(o, burst)
					credit(k.get("last_src"), o, bd)
					o.hp -= bd
					add_fx(o.pos, str(int(bd)), C_BAD, 0.0, false, false, o.row)
					react(o, "hit", "Hỏa")
					if o.hp <= 0.0:
						o.alive = false
						react(o, "kill")
						PassiveFx.on_kill(self)

	_boss_skills()

	# hồi máu
	var low_mul: float = float(m.get("low_hp_heal_mult", 1.0))
	for u in alive_u:
		if u.sect != "dan" or g.u_heal(u.u) <= EPS: # Đan không có chỉ số hồi máu (chưa có bị động hồi) thì không hồi theo nhịp
			continue
		u.cd = maxf(0.0, u.cd - DT)
		if u.cd > EPS:
			continue
		var c := units.filter(func(o): return o != u and o.alive and dist(u, o) <= u.range + EPS and o.max_hp - o.hp > EPS)
		if c.is_empty():
			continue
		c.sort_custom(func(a, b):
			var ra: float = a.hp / a.max_hp
			var rb: float = b.hp / b.max_hp
			return ra < rb if absf(ra - rb) > EPS else a.ord < b.ord)
		PassiveFx.heal_round(self, u, c, low_mul)
		u.cd = HEAL_CD / (u.aspd * (1.0 + PassiveFx.heal_speed(u) + float(u.aura_aspd)))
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
		c0.inv_t = maxf(float(c0.inv_t), VK.DAN_REVIVE_INV)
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
	if q.is_empty() and enemies.all(func(e): return not e.alive):
		over = "win"
	elif units.all(func(u): return not u.alive) or t >= TIME_LIMIT - EPS:
		_lose()


## Thua trận: mất 1 máu cho mỗi yêu còn sống hoặc chưa xuất hiện (boss tính BOSS_LOSS).
## Hộ Sơn Trận (block_first_leak): lần thua đầu tiên của ván chỉ mất nửa máu (làm tròn lên).
func _lose() -> void:
	over = "lose"
	survivors = 0
	var loss := 0
	for e in enemies:
		if e.alive:
			survivors += 1
			loss += VK.BOSS_LOSS if e.boss else 1
	for sp in q:
		survivors += 1
		loss += VK.BOSS_LOSS if VK.is_boss(sp.type) else 1
	if loss > 0 and bool(m.get("block_first_leak", false)) and not g.leak_block_used:
		g.leak_block_used = true
		var saved := loss / 2 # giữ phần làm tròn xuống → mất phần làm tròn lên
		loss -= saved
		add_fx(1.0, "Hộ Sơn Trận chặn %d!" % saved, C_BLUE, 0.0, true, true, 1.0)
		note("Hộ Sơn Trận: lần thua này chỉ mất %d linh mạch (chặn %d)." % [loss, saved])
	g.veins -= loss
	veins_lost = loss
	if loss > 0:
		add_vfx("leak", 0.0, 0.0, Color(1, 0.3, 0.2), 0.6, 1.0, 1.0)
		add_fx(1.0, "−%d máu" % loss, C_LEAK, 0.0, true, true, 1.0)
		note("Đội hình gục ngã, còn %d yêu: −%d máu." % [survivors, loss])


## Lôi bạo (bẩm sinh): đòn thường của Lôi phù sư nổ lan lên yêu khác quanh mục tiêu; yêu bị lan cũng chậm.
## Bán kính / % cộng thêm từ Chưởng Tâm Lôi (splash_up), trần FX_CAPS. Đòn lan không gọi after_attack (không dây chuyền).
func _loi_splash(u, tg, slow_amt: float, ev: Array) -> void:
	var r: float = minf(float(VK.FX_CAPS.splash_r), VK.LOI_SPLASH_R + PassiveFx.splash_bonus(u, "r"))
	var pct: float = minf(float(VK.FX_CAPS.splash_pct), VK.LOI_SPLASH_PCT + PassiveFx.splash_bonus(u, "pct"))
	if pct <= 0.0:
		return
	var any := false
	for o in enemies:
		if o.alive and o != tg and dist(o, tg) <= r + EPS:
			ev.append([u, o, PassiveFx.strike(self, u, o, u.dmg * pct)[0]])
			PassiveFx.apply_slow(o, slow_amt, 1.0) # không hạ cấp chậm mạnh/lâu hơn đang có (Lôi Võng, Quý Thủy…)
			any = true
	if any:
		PassiveFx.emit(self, "blast", u, tg, 0.5)

## Kĩ năng chủ động (từ Trúc Cơ). Sát thương đi qua hit() nên vẫn chịu ngũ hành & giảm sát thương.
func _cast_active(u, ev: Array) -> void:
	var col: Color = VK.EL_COLOR[u.el]
	match u.sect:
		"the":
			var any := false
			for e in enemies:
				if e.alive and dist(u, e) <= 1.5 + EPS:
					ev.append([u, e, 10.0 * u.pm])
					e.stun_t = maxf(e.stun_t, 0.4 if e.boss else 0.8)
					any = true
			add_vfx("act_the", u.pos, u.pos, col, 0.6, u.row, u.row, u.el)
			add_fx(u.pos, "Kim Cương Chấn!", C_YEL, -30.0, true, true, u.row)
			u.atk_t = 0.28
		"kiem":
			var tg = null
			for e in enemies:
				if e.alive and (tg == null or e.pos < tg.pos):
					tg = e
			if tg != null:
				ev.append([u, tg, u.dmg * 3.0])
				add_vfx("act_kiem", u.pos, tg.pos, col, 0.55, u.row, tg.row, u.el)
				add_fx(u.pos, "Ngự Kiếm!", C_YEL, -30.0, true, true, u.row)
		"loi":
			var in_r := in_range(u, enemies, u.range)
			for i in mini(3, in_r.size()):
				var e = in_r[i]
				ev.append([u, e, 12.0 * u.pm])
				e.slow_t = maxf(e.slow_t, 2.0)
				e.slow_amt = maxf(e.slow_amt, 0.5)
				add_vfx("act_loi", u.pos, e.pos, Color(0.7, 0.85, 1.0), 0.5, u.row, e.row, u.el)
			if not in_r.is_empty():
				add_fx(u.pos, "Lôi Võng!", C_YEL, -30.0, true, true, u.row)
		"dan":
			# Thanh Mộc Đan Lô: đồng môn (kể cả mình) trong bán kính hồi dần (dùng chung ô hot với Cam Lộ: lấy mức lớn hơn)
			u["lo_t"] = VK.DAN_LO_DUR # lò đang cháy: Bạo Khí Đan Hương (lo_power) đọc vị trí lò
			u["lo_pos"] = u.pos
			u["lo_row"] = u.row
			for o in units:
				if o.alive and dist(u, o) <= VK.DAN_LO_RADIUS + EPS:
					o.hot = maxf(float(o.hot) if float(o.hot_t) > 0.0 else 0.0, VK.DAN_LO_HPS * u.pm)
					o.hot_t = maxf(float(o.hot_t), VK.DAN_LO_DUR)
					add_vfx("heal", u.pos, o.pos, Color(0.5, 0.95, 0.75), 0.6, u.row, o.row, u.el)
			add_vfx("act_dan", u.pos, u.pos, Color(0.5, 0.95, 0.75), 0.7, u.row, u.row, u.el)
			add_fx(u.pos, "Thanh Mộc Đan Lô!", C_BLUE, -30.0, true, true, u.row)


func run_to_end() -> void:
	var guard := 0
	while over == "" and guard < 20000:
		step()
		guard += 1
