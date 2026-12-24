extends RefCounted
## Luật riêng của Ảnh Báo (nhảy ra sau), Chu Mẫu (gọi nhện con), U Minh Lộc (trận chậm hồi tuyệt kĩ), nhện con.
## Hàm static nhận b = Battle; trạng thái giữ trên dict yêu / đệ tử. Tất định.

const VK = preload("res://scripts/data.gd")
const Txt = preload("res://scripts/text.gd")
const Actives = preload("res://scripts/actives.gd")
const EPS := 1e-6

## Ảnh Báo
static var LEAP_TRIGGER := 2.5
static var LEAP_WINDUP := 0.5
static var LEAP_AIR := 0.4
static var LEAP_MULT := 1.5

## Chu Mẫu
static var BROOD_FIRST := 3.0
static var BROOD_EVERY := 6.0
static var BROOD_WINDUP := 1.0
static var BROOD_N := 2
static var BROOD_CAP := 4

## U Minh Lộc
static var ARRAY_FIRST := 3.0
static var ARRAY_EVERY := 8.0
static var ARRAY_WINDUP := 1.0
static var ARRAY_R := 1.8
static var ARRAY_SLOW := 0.4 # mỗi giây trong trận, tuyệt kĩ đang hồi lùi thêm chừng này giây

## Hiệu ứng kèm đòn thường
static var CLAW_GAP := 0.1 # giây giữa hai nhát Song Ảnh Trảo
static var WEB_SLOW := 0.15 # Triền Ti: giảm tốc đánh
static var WEB_DUR := 2.0
static var FLAME_DELAY := 0.3 # U Hỏa: tuyệt kĩ đang hồi lùi thêm (giây)
static var FLAME_CD := 1.0 # mỗi đệ tử chỉ bị lùi một lần trong chừng này giây
static var VEN_PCT := 0.2 # Độc Nha: phần công mỗi giây
static var VEN_DUR := 2.0


## Trường trạng thái cho mọi yêu, battle.spawn gọi. leap: 0 chờ · 1 thu mình · 2 đang bay · 3 hết lượt / loài khác.
static func init_enemy(e: Dictionary) -> void:
	var d: Dictionary = VK.ENEMY[e.type]
	e.leap = 0 if d.get("leap", false) else 3
	e.leap_t = 0.0
	e.leap_tg = -1 # ord đệ tử đang nhắm
	e.leap_from = Vector2.ZERO
	e.leap_to = Vector2.ZERO
	e.leap_hit = false
	e.leap_n = -1 # bước vừa đáp (chỉ để vẽ nốt cung)
	e.face = -1.0 # hướng mặt, chỉ để vẽ
	e.mom = -1 # ord của Chu Mẫu đã gọi con này
	e.brood = bool(d.get("brood", false))
	e.brood_t = BROOD_FIRST # còn bao lâu tới lượt gọi kế
	e.brood_c = 0.0 # > 0: đang gọi
	e.brood_at = Vector2.ZERO
	e.array = bool(d.get("array", false))
	e.array_t = ARRAY_FIRST # còn bao lâu tới lượt lập trận kế
	e.array_c = 0.0 # > 0: đang giậm móng
	e.array_at = Vector2.ZERO # chỗ sắp mở
	e.array_pos = Vector2.ZERO # tâm trận đang mở
	e.array_on = false
	e.claw2 = -1 # ord mục tiêu nhát hai của Song Ảnh Trảo
	e.claw2_t = 0.0


## Đứng yên, không đánh: thu mình, đang bay, đang gọi con, đang giậm móng.
static func busy(e) -> bool:
	return int(e.get("leap", 3)) in [1, 2] or float(e.get("brood_c", 0.0)) > 0.0 or float(e.get("array_c", 0.0)) > 0.0


static func airborne(e) -> bool:
	return int(e.get("leap", 3)) == 2


## Tiến độ 0..1 của cú nhảy để vẽ, −1 = đứng đất; bn = battle.n (đã tăng sau step), alpha = nội suy giữa hai bước.
static func air_f(e, bn: int, alpha: float) -> float:
	if int(e.get("leap", 3)) != 2 and int(e.get("leap_n", -1)) != bn - 1:
		return -1.0
	return clampf((LEAP_AIR - float(e.leap_t) - 0.1 * (1.0 - alpha)) / LEAP_AIR, 0.0, 1.0)


## Bỏ mọi chiêu đang dở (bị thuần phục).
static func interrupt(e) -> void:
	e.leap = 3
	e.leap_tg = -1
	e.leap_hit = false
	e.brood_c = 0.0
	e.array_c = 0.0
	e.array_on = false
	e.claw2 = -1


static func by_ord(pool: Array, o: int):
	for u in pool:
		if u.alive and int(u.ord) == o:
			return u
	return null


## Đệ tử còn sống đứng sau cùng (pos nhỏ nhất; hoà: ord nhỏ).
static func rearmost(pool: Array):
	var best = null
	for u in pool:
		if not u.alive:
			continue
		if best == null or float(u.pos) < float(best.pos) - EPS or (absf(float(u.pos) - float(best.pos)) <= EPS and u.ord < best.ord):
			best = u
	return best


static func confined(b, e) -> bool:
	for z in b.zones:
		if z.get("confine", false) and Vector2(float(e.pos) - float(z.pos), float(e.row) - float(z.row)).length() <= float(z.r) + EPS:
			return true
	return false


## Mỗi bước, trước khi yêu di chuyển.
static func tick_leap(b, pool: Array, foes: Array) -> void:
	for e in foes:
		match int(e.get("leap", 3)):
			0, 1:
				if e.stun_t > 0.0 or Actives.taunter(b, e, pool) != null or confined(b, e):
					e.leap = 3
					continue
				if int(e.leap) == 0:
					var near = b.nearest(e, pool)
					if near != null and b.dist(e, near) <= LEAP_TRIGGER + EPS:
						e.leap = 1
						e.leap_t = LEAP_WINDUP
					continue
				e.leap_t -= b.DT
				if e.leap_t > EPS:
					continue
				var tg = rearmost(pool)
				if tg == null:
					e.leap = 3
					continue
				e.leap = 2
				e.leap_t = LEAP_AIR
				e.leap_tg = int(tg.ord)
				e.leap_from = Vector2(e.pos, e.row)
				e.leap_to = e.leap_from
				b.add_vfx("anh_leap", e.pos, tg.pos, VK.EL_COLOR[e.el], 0.4, e.row, tg.row, e.el)
				b.note(Txt.t("log.anh_leap", {"enemy": e.name}))
			2:
				var tg = by_ord(pool, int(e.leap_tg))
				if tg != null: # bám theo mục tiêu; mục tiêu gục giữa chừng thì đáp ở chỗ cuối cùng
					e.leap_to = Vector2(maxf(0.0, float(tg.pos) - b.eff_gap(e)), float(tg.row))
				e.leap_t -= b.DT
				var k := clampf(1.0 - e.leap_t / LEAP_AIR, 0.0, 1.0)
				var p: Vector2 = (e.leap_from as Vector2).lerp(e.leap_to, k)
				e.pos = p.x
				e.row = p.y
				if e.leap_t <= EPS:
					e.leap = 3
					e.leap_hit = true
					e.leap_n = b.n
					b.add_vfx("anh_land", e.pos, e.pos, VK.EL_COLOR[e.el], 0.4, e.row, e.row, e.el)
			3:
				if int(e.get("leap_tg", -1)) >= 0 and by_ord(pool, int(e.leap_tg)) == null:
					e.leap_tg = -1


## Đầu lượt đánh của yêu: đòn chờ sẵn (nhát hai Song Ảnh Trảo, đáp đất).
static func tick_ev(b, ev: Array) -> void:
	for e in b.enemies:
		if int(e.get("claw2", -1)) >= 0:
			e.claw2_t -= b.DT
			if e.claw2_t <= EPS:
				var c = by_ord(b.units + b.companions, int(e.claw2))
				if e.alive and e.stun_t <= 0.0 and c != null:
					ev.append([e, c, e.dmg * 0.5, false, -1, true])
				e.claw2 = -1
		if e.get("leap_hit", false):
			e.leap_hit = false
			var tg = by_ord(b.units, int(e.leap_tg))
			if e.alive and tg != null and b.dist(e, tg) <= float(e.range) + EPS:
				ev.append([e, tg, e.dmg * LEAP_MULT])
				e.cd = 1.0 / (float(e.aspd) * (1.0 - Actives.weak(e))) # như đòn thường


## Đòn thường của yêu e lên tgt (battle.step). Ảnh Báo tách làm hai nhát 50%.
static func basic(e, tgt, ev: Array) -> void:
	if e.type == "anh_bao":
		ev.append([e, tgt, e.dmg * 0.5, false, -1, true])
		e.claw2 = int(tgt.ord)
		e.claw2_t = CLAW_GAP
	else:
		ev.append([e, tgt, e.dmg, false, -1, true])


## Đòn thường trúng thật đệ tử u (đã qua né, miễn, giáp), battle.hit gọi.
static func on_basic_hit(b, e, u) -> void:
	match String(e.type):
		"chu_mau":
			u.web_t = WEB_DUR
		"u_minh_loc":
			if float(u.get("act_next", -1.0)) > b.t + EPS and b.t - float(u.get("uh_last", -9.0)) >= FLAME_CD - EPS:
				u.act_next = float(u.act_next) + FLAME_DELAY
				u.uh_last = b.t
		"nhen_con":
			if float(u.get("ven_t", 0.0)) <= EPS:
				u.ven_next = 1.0 # đang độc thì chỉ tính lại giờ, giữ nhịp trừ máu
			u.ven_t = VEN_DUR
			u.ven_ps = e.dmg * VEN_PCT
			u.ven_el = e.el


## Hệ số tốc đánh của đệ tử u do Triền Ti.
static func web_k(u) -> float:
	return 1.0 - WEB_SLOW if float(u.get("web_t", 0.0)) > EPS else 1.0


## Mỗi bước: đếm giờ tơ, trừ máu độc theo nhịp 1 giây (không hiện số).
static func tick_status(b) -> void:
	for u in b.units:
		if not u.alive:
			continue
		u.web_t = maxf(0.0, float(u.get("web_t", 0.0)) - b.DT)
		if float(u.get("ven_t", 0.0)) <= EPS:
			continue
		u.ven_next = float(u.ven_next) - b.DT
		if u.ven_next <= EPS:
			u.ven_next += 1.0
			# nguồn là "chất độc", không phải con nhện: không phản đòn / làm chậm con đã cắn (có thể đã chết hoặc ở xa)
			b._unit_take({"is_unit": false, "alive": false, "el": u.ven_el}, u, float(u.ven_ps))
		u.ven_t = maxf(0.0, float(u.ven_t) - b.DT)


## Trung bình pos / row của đệ tử còn sống.
static func center(pool: Array) -> Vector2:
	var s := Vector2.ZERO
	var k := 0
	for u in pool:
		if u.alive:
			s += Vector2(float(u.pos), float(u.row))
			k += 1
	return s / k if k > 0 else Vector2(2.5, 1.0)


## Cuối mỗi bước (sau khi xử lý chết): gọi con, lập trận.
static func tick_elite(b) -> void:
	for e in b.enemies.duplicate():
		if e.alive and e.get("brood", false):
			_brood(b, e)
		if e.alive and e.get("array", false):
			_array(b, e)
	slow_tk(b)


static func _brood(b, e) -> void:
	if e.stun_t > 0.0:
		if e.brood_c > 0.0:
			e.brood_c = 0.0
			e.brood_t = BROOD_EVERY
		return
	e.brood_t -= b.DT
	# con đang bị thuần phục vẫn tính vào trần: hết giờ nó quay lại phe yêu
	var alive: int = b.enemies.filter(func(o): return (o.alive or o.get("tamed", false)) and int(o.get("mom", -1)) == int(e.ord)).size()
	if e.brood_c > 0.0:
		e.brood_c -= b.DT
		if e.brood_c > EPS:
			return
		e.brood_c = 0.0
		var num := mini(BROOD_N, BROOD_CAP - alive)
		for i in num:
			var side := 0.0 if num == 1 else lerpf(-0.4, 0.4, float(i) / (num - 1))
			var kid = b.spawn({"type": "nhen_con", "el": e.el, "row": clampf(e.brood_at.y + side, 0.0, 2.0)}, e.brood_at.x)
			kid.mom = int(e.ord)
		b.add_vfx("brood_out", e.brood_at.x, e.brood_at.x, VK.EL_COLOR[e.el], 0.5, e.brood_at.y, e.brood_at.y, e.el)
		return
	if e.brood_t > EPS or alive >= BROOD_CAP or not b.units.any(func(u): return u.alive):
		return
	e.brood_t = BROOD_EVERY
	e.brood_c = BROOD_WINDUP
	e.brood_at = center(b.units)
	b.add_vfx("brood_dig", e.brood_at.x, e.brood_at.x, VK.EL_COLOR[e.el], BROOD_WINDUP, e.brood_at.y, e.brood_at.y, e.el)
	b.note(Txt.t("log.chu_mau_brood", {"enemy": e.name}))


static func _array(b, e) -> void:
	if e.stun_t > 0.0:
		if e.array_c > 0.0:
			e.array_c = 0.0
			e.array_t = ARRAY_EVERY
		return
	e.array_t -= b.DT
	if e.array_c > 0.0:
		e.array_c -= b.DT
		if e.array_c <= EPS:
			e.array_c = 0.0
			e.array_on = true
			e.array_pos = e.array_at # trận mới thay trận cũ
			b.add_vfx("minh_tran", e.array_at.x, e.array_at.x, VK.EL_COLOR[e.el], 0.5, e.array_at.y, e.array_at.y, e.el)
			b.note(Txt.t("log.minh_tran", {"enemy": e.name}))
		return
	if e.array_t > EPS or not b.units.any(func(u): return u.alive):
		return
	e.array_t = ARRAY_EVERY
	e.array_c = ARRAY_WINDUP
	e.array_at = center(b.units)


## Trận của e đang có tác dụng.
static func array_live(e) -> bool:
	return e.alive and e.get("array_on", false) and e.stun_t <= 0.0


static func in_array(b, u) -> bool:
	for e in b.enemies:
		if array_live(e) and Vector2(float(u.pos), float(u.row)).distance_to(e.array_pos) <= ARRAY_R + EPS:
			return true
	return false


static func slow_tk(b) -> void:
	for u in b.units:
		if u.alive and float(u.get("act_next", -1.0)) > b.t + EPS and in_array(b, u):
			u.act_next = float(u.act_next) + b.DT * ARRAY_SLOW


## Yêu vừa gục (battle._enemy_dead) hoặc bị thuần phục: hủy lượt đang gọi / giậm móng, trận tan.
static func on_dead(b, e) -> void:
	e.brood_c = 0.0
	e.array_c = 0.0
	if e.get("array_on", false):
		e.array_on = false
		b.add_vfx("minh_tan", e.array_pos.x, e.array_pos.x, VK.EL_COLOR[e.el], 0.6, e.array_pos.y, e.array_pos.y, e.el)
