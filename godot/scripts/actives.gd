extends RefCounted
## Tuyệt kĩ chủ động (spec docs/superpowers/specs/2026-12-14-tuyet-ky-chu-dong-design.md).
## Phần thuần: kho chiêu, cấp, hợp thành, chữ mô tả. Phần trong trận (cast / tick) ở cuối file — battle.gd chỉ gọi.

const VK = preload("res://scripts/data.gd")
const PassiveFx = preload("res://scripts/passive_fx.gd")
const EPS := 1e-6
const C_HEAL := Color(0.45, 1.0, 0.6) # = Battle.C_HEAL


## Người đang thi triển / chủ vùng đang chạy (chỉ để _vfx gắn v.src cho lớp hiển thị).
static var _caster = null

## Id tuyệt kĩ của môn, đúng thứ tự khai báo trong VK.ACTIVES.
static func pool(sect: String) -> Array:
	var out: Array = []
	for id in VK.ACTIVES:
		if VK.ACTIVES[id].sect == sect:
			out.append(id)
	return out


## Rút 1 tuyệt kĩ của môn bằng luồng r (Game.tk_rng — không đụng luồng bàn quay).
static func roll(sect: String, r: RandomNumberGenerator) -> String:
	var p: Array = pool(sect)
	return p[r.randi_range(0, p.size() - 1)]


## Tuyệt kĩ của đệ tử u; đệ tử dựng tay (test) không có "tk" thì lấy chiêu đầu kho của môn.
static func unit_tk(u) -> String:
	var id := String(u.get("tk", ""))
	return id if VK.ACTIVES.has(id) else String(pool(String(u.sect))[0])


static func unit_lv(u) -> int:
	return clampi(int(u.get("tk_lv", 1)), 1, VK.TK_MAX_LV)


static func tk_name(id: String) -> String:
	return String(VK.ACTIVES[id].name)


## Hệ số sức mạnh theo cấp: +20% mỗi cấp trên 1.
static func power(lv: int) -> float:
	return 1.0 + 0.2 * float(clampi(lv, 1, VK.TK_MAX_LV) - 1)


## Hồi chiêu theo cấp: −5% mỗi cấp trên 1.
static func cd(id: String, lv: int) -> float:
	return float(VK.ACTIVES[id].cd) * (1.0 - 0.05 * float(clampi(lv, 1, VK.TK_MAX_LV) - 1))


## Tuyệt kĩ sau khi d hợp vào t: [id, cấp]. Cùng chiêu → lên 1 cấp từ cấp cao hơn (trần TK_MAX_LV);
## khác chiêu → giữ chiêu cấp cao hơn, bằng cấp giữ của người nhận t.
static func merged(t, d) -> Array:
	var ta: String = unit_tk(t)
	var la: int = unit_lv(t)
	var tb: String = unit_tk(d)
	var lb: int = unit_lv(d)
	if ta == tb:
		return [ta, mini(VK.TK_MAX_LV, maxi(la, lb) + 1)]
	if lb > la:
		return [tb, lb]
	return [ta, la]


## Số gọn kiểu Việt: 3.0 → "3", 5.4 → "5,4".
static func num(x: float) -> String:
	if is_equal_approx(x, round(x)):
		return str(int(round(x)))
	return str(snappedf(x, 0.01)).replace(".", ",")


static func _pct(x: float) -> String:
	return "%d%%" % roundi(x * 100.0)


## Hiệu ứng của tuyệt kĩ id ở cấp lv (một câu, số đã nhân sức mạnh).
static func effect_text(id: String, lv: int) -> String:
	var a: Dictionary = VK.ACTIVES[id]
	var pw := power(lv)
	match String(a.kind):
		"roar":
			return "Gầm vang: yêu trong bán kính %s chịu %s sát thương (× hệ số tu vi), choáng %ss (boss nửa), đẩy lùi yêu thường" % [num(a.r), num(a.dmg * pw), num(a.stun)]
		"guard":
			return "Pháp tướng %ss: giáp %s máu tối đa, giảm %s sát thương nhận, yêu trong bán kính %s buộc đánh mình" % [num(a.dur), _pct(a.shield * pw), _pct(a.dr), num(a.r)]
		"dash":
			return "Lao tới yêu gần nhất trong %s ô: %s× công, đẩy lùi; yêu cùng hàng ngay phía sau chịu %s" % [num(a.reach), num(a.mult * pw), _pct(a.pierce)]
		"sky_strike":
			return "Một kiếm từ trời giáng xuống yêu gần tông môn nhất toàn sân: %s× công" % num(a.mult * pw)
		"sword_array":
			return "Kiếm trận bán kính %s trong %ss: mỗi %ss chém 1 yêu %s× công, yêu trong trận chậm %s" % [num(a.r), num(a.dur), num(a.every), num(a.mult * pw), _pct(a.slow)]
		"six_beams":
			return "%d đạo kiếm khí liên tiếp vào yêu trong tầm + %s, mỗi đạo %s× công, xuyên thêm 1 yêu phía sau (%s)" % [int(a.n), num(a.extra), num(a.mult * pw), _pct(a.pierce)]
		"net":
			return "Kim lôi đánh tối đa %d yêu trong tầm: %s sát thương (× hệ số tu vi), chậm %s trong %ss; yêu đánh xa chịu ×%s" % [int(a.n), num(a.dmg * pw), _pct(a.slow), num(a.slow_dur), num(a.ranged)]
		"field":
			return "Trận sét bán kính %s trong %ss: mỗi %ss %s sát thương (× hệ số tu vi), chậm %s" % [num(a.r), num(a.dur), num(a.every), num(a.dmg * pw), _pct(a.slow)]
		"smite":
			return "Dẫn lôi %ss rồi giáng yêu nhiều máu nhất trong tầm + %s: %s× công, choáng %ss (boss nửa), lan %s sang yêu kề bên" % [num(a.windup), num(a.extra), num(a.mult * pw), num(a.stun), _pct(a.splash)]
		"buff":
			return "Đan cho %d đồng đội công cao nhất trong bán kính %s: +%s công, +%s tốc đánh trong %ss" % [int(a.n), num(a.r), _pct(a.atk * pw), _pct(a.aspd * pw), num(a.dur)]
		"heal_array":
			return "Trận bán kính %s trong %ss: đồng đội đứng trong trận hồi %s máu/giây (× hệ số tu vi)" % [num(a.r), num(a.dur), num(a.hps * pw)]
		"debuff":
			return "Hương mê bán kính %s: yêu −%s công, tốc chạy, tốc đánh trong %ss (boss nửa)" % [num(a.r), _pct(minf(float(a.cap), a.amt * pw)), num(a.dur)]
	return ""


## "CD 7,6s · <hiệu ứng>".
static func text(id: String, lv: int) -> String:
	return "CD %ss · %s" % [num(cd(id, lv)), effect_text(id, lv)]


## Tooltip: tên, rồi từng cấp Lv1–5 (▸ đánh dấu cấp hiện tại).
static func tooltip(id: String, lv: int) -> String:
	var lines := [tk_name(id)]
	for l in range(1, VK.TK_MAX_LV + 1):
		lines.append("%s Lv%d: %s" % ["▸" if l == lv else "  ", l, text(id, l)])
	return "\n".join(lines)


# ======================================================================
# Trong trận. b = Battle (RefCounted), u = đệ tử trong trận (dict), ev = [[nguồn, đích, sát thương], ...]
# (battle.step áp qua hit(): ngũ hành, né, giáp, credit đều tính). Tất định: không dùng ngẫu nhiên.
# ======================================================================

## Gắn trạng thái tuyệt kĩ vào đệ tử f khi vào trận (battle._init).
static func setup_unit(f, u) -> void:
	f["tk"] = unit_tk(u)
	f["tk_lv"] = unit_lv(u)
	f["act_next"] = float(VK.ACTIVES[f.tk].first) # thời điểm dùng kế tiếp
	f["taunt_t"] = 0.0  # Bất Động Minh Vương: khiêu khích còn bao lâu
	f["taunt_r"] = 0.0
	f["tk_sh"] = 0.0    # phần giáp do Minh Vương cấp (hết giờ thì mất phần còn lại)
	f["tk_sh_t"] = 0.0
	f["dh_t"] = 0.0     # Đại Hoàn Đan: buff công / tốc đánh
	f["dh_atk"] = 0.0
	f["dh_aspd"] = 0.0


## Mức debuff Nhuyễn Cân đang có trên yêu e (0 nếu hết hạn).
static func weak(e) -> float:
	return float(e.get("nc_amt", 0.0)) if float(e.get("nc_t", 0.0)) > 0.0 else 0.0


## % tốc đánh cộng thêm từ Đại Hoàn Đan.
static func haste(u) -> float:
	return float(u.get("dh_aspd", 0.0)) if float(u.get("dh_t", 0.0)) > 0.0 else 0.0


## % công cộng thêm từ Đại Hoàn Đan (PassiveFx.strike đọc).
static func might(u) -> float:
	return float(u.get("dh_atk", 0.0)) if float(u.get("dh_t", 0.0)) > 0.0 else 0.0


## Đệ tử đang khiêu khích yêu e (Minh Vương còn hạn, e trong bán kính), gần nhất; null nếu không có.
static func taunter(b, e, pool: Array):
	var best = null
	var bd := INF
	for u in pool:
		if not u.alive or float(u.get("taunt_t", 0.0)) <= 0.0:
			continue
		var d: float = b.dist(u, e)
		if d - float(e.get("body", 0.0)) > float(u.taunt_r) + EPS: # trừ thân boss to như _roar
			continue
		if d < bd - EPS or (absf(d - bd) <= EPS and best != null and u.ord < best.ord):
			best = u
			bd = d
	return best


## Tới lượt thì dùng tuyệt kĩ (battle.step gọi cho mỗi đệ tử còn sống, sau đòn thường). Không có mục tiêu: mất lượt.
static func try_cast(b, u, ev: Array) -> void:
	if b.t < float(u.act_next) - EPS:
		return
	u.act_next = float(u.act_next) + cd(String(u.tk), int(u.tk_lv))
	cast(b, u, ev)


## Thi triển tuyệt kĩ của u ngay. Trả false nếu không có mục tiêu (không hình, không tác dụng).
static func cast(b, u, ev: Array) -> bool:
	var a: Dictionary = VK.ACTIVES[String(u.tk)]
	var pw: float = power(int(u.tk_lv))
	var ok := false
	_caster = u
	match String(a.kind):
		"roar": ok = _roar(b, u, a, pw, ev)
		"guard": ok = _guard(b, u, a, pw, ev)
		"dash": ok = _dash(b, u, a, pw, ev)
		"sky_strike": ok = _sky_strike(b, u, a, pw, ev)
		"sword_array": ok = _sword_array(b, u, a, pw, ev)
		"six_beams": ok = _six_beams(b, u, a, pw, ev)
		"net": ok = _net(b, u, a, pw, ev)
		"field": ok = _field(b, u, a, pw, ev)
		"smite": ok = _smite(b, u, a, pw, ev)
		"buff": ok = _buff(b, u, a, pw, ev)
		"heal_array": ok = _heal_array(b, u, a, pw, ev)
		"debuff": ok = _debuff(b, u, a, pw, ev)
	if ok:
		if String(a.kind) != "heal_array": # Bạo Khí Đan Hương: mọi tuyệt kĩ đều tạo hương quanh người dùng (Tụ Linh Trận tự ghi quanh tâm trận)
			u.lo_t = VK.BAO_KHI_DUR
			u.lo_pos = float(u.pos)
			u.lo_row = float(u.row)
		_vfx(b, "charge", u, u, String(u.el), 0.3)
		_callout(b, u, String(a.name))
		u.atk_t = 0.28
	_caster = null
	return ok


## Mỗi bước: đếm giờ trạng thái, chạy các vùng / hàng đợi trong b.zones (sát thương thêm vào ev).
static func tick(b, ev: Array, dt: float) -> void:
	for u in b.units:
		u.taunt_t = maxf(0.0, float(u.get("taunt_t", 0.0)) - dt)
		u.dh_t = maxf(0.0, float(u.get("dh_t", 0.0)) - dt)
		if float(u.get("tk_sh_t", 0.0)) > 0.0:
			u.tk_sh_t = maxf(0.0, float(u.tk_sh_t) - dt)
			if u.tk_sh_t <= 0.0: # hết pháp tướng: mất phần giáp Minh Vương còn lại
				u.shield = maxf(0.0, float(u.shield) - minf(float(u.tk_sh), float(u.shield)))
				u.tk_sh = 0.0
	for e in b.enemies:
		e.nc_t = maxf(0.0, float(e.get("nc_t", 0.0)) - dt)
	var keep: Array = []
	for z in b.zones:
		if _zone(b, z, ev, dt):
			keep.append(z)
	b.zones = keep


## Một mục trong b.zones; trả true nếu còn giữ.
static func _zone(b, z: Dictionary, ev: Array, dt: float) -> bool:
	var u = z.src
	_caster = u
	var keep := _zone_step(b, z, ev, dt, u)
	_caster = null
	return keep


static func _zone_step(b, z: Dictionary, ev: Array, dt: float, u) -> bool:
	match String(z.kind):
		"beams": # Lục Mạch Thần Kiếm: mỗi `every` giây một đạo
			if not u.alive:
				return false
			if b.t >= float(z.next) - EPS:
				z.next = float(z.next) + float(z.every)
				_beam_shot(b, z, ev)
				z.shots = int(z.shots) - 1
			return int(z.shots) > 0
		"smite": # Ngự Lôi Chân Quyết: tụ lôi rồi giáng
			z.left = float(z.left) - dt
			if float(z.left) > EPS:
				return true
			if u.alive:
				_smite_fire(b, u, z.a, float(z.pw), ev)
			return false
	# vùng có nhịp: Đại Canh Kiếm Trận, Lôi Trận, Tụ Linh Trận
	if b.t >= float(z.next) - EPS:
		z.next = float(z.next) + float(z.every)
		_pulse(b, z, ev)
	z.left = float(z.left) - dt
	return float(z.left) > EPS


## Yêu (trong tầm reach của u) có nhiều yêu còn sống trong bán kính r quanh nó nhất; hoà: gần u hơn. null nếu không có.
static func _crowd(b, u, reach: float, r: float):
	var best = null
	var bn := -1
	for e in b.in_range(u, b.enemies, reach):
		var n := 0
		for o in b.enemies:
			if o.alive and b.dist(o, e) <= r + EPS:
				n += 1
		if n > bn:
			best = e
			bn = n
	return best


## Yêu cùng hàng (lệch độ sâu ≤ 0,5) ngay phía sau tg (xa tông môn hơn) trong khoảng r; null nếu không có.
static func _behind(b, tg, r: float):
	var best = null
	for o in b.enemies:
		if not o.alive or o == tg or absf(float(o.row) - float(tg.row)) > 0.5 + EPS:
			continue
		var dx: float = float(o.pos) - float(tg.pos)
		if dx < -EPS or dx > r + EPS:
			continue
		if best == null or float(o.pos) < float(best.pos) - EPS or (absf(float(o.pos) - float(best.pos)) <= EPS and o.ord < best.ord):
			best = o
	return best


static func _stun(e, s: float) -> void:
	e.stun_t = maxf(float(e.stun_t), s * (0.5 if e.boss else 1.0))


## Phát vfx "tk_<kind>" cho lớp hiển thị (from/to: người, yêu hoặc tâm vùng {pos,row}). hold: lặp suốt dur; ent: bám theo người này.
static func _vfx(b, kind: String, from, to, el: String, dur: float, hold := false, ent = null) -> Dictionary:
	b.add_vfx("tk_" + kind, float(from.pos), float(to.pos), VK.EL_COLOR.get(el, Color.WHITE), dur, float(from.row), float(to.row), el)
	var v: Dictionary = b.vfx[b.vfx.size() - 1]
	if _caster != null: # chỉ cho lớp hiển thị: ghép vfx đúng người ra chiêu khi hai đệ tử cùng chiêu (luật không đọc)
		v["src"] = int(_caster.ord)
	v["on_enemy"] = not bool(to.get("is_unit", false))
	if hold:
		v["hold"] = dur
	if ent != null:
		v["ent"] = ent
	return v


## Tên tuyệt kĩ nổi trên đầu người ra chiêu (nét bút như bị động: battle_view._draw_callout đọc f.skill).
static func _callout(b, u, name: String) -> void:
	b.add_fx(u.pos, name, VK.EL_COLOR[u.el], -6.0, true, true, u.row)
	var f: Dictionary = b.fx[b.fx.size() - 1]
	var n := 0 # trùng lúc với tên bị động: xếp tầng như PassiveFx.callout
	for o in b.fx:
		if not is_same(o, f) and o.get("skill", false) and o.life > 0.6 and absf(float(o.pos) - float(u.pos)) < 0.5 and absf(float(o.row) - float(u.row)) < 0.5:
			n += 1
	f.skill = true
	f.life = 1.5
	f.jx = 0.0
	f.dy = -6.0 - 40.0 * n
	f.dy0 = f.dy


# ---- từng kiểu chiêu (Task 4–7 viết thân hàm) ----
## Sư Tử Hống: yêu trong bán kính r (tới mép thân) chịu dmg × tu vi, choáng (boss nửa), yêu thường bị đẩy lùi.
static func _roar(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var hit: Array = []
	for e in b.enemies:
		if e.alive and float(b.dist(u, e)) - float(e.get("body", 0.0)) <= float(a.r) + EPS:
			hit.append(e)
	if hit.is_empty():
		return false
	for e in hit:
		ev.append([u, e, float(a.dmg) * float(u.pm) * pw])
		_stun(e, float(a.stun))
		if not e.boss:
			e.pos = minf(10.0, float(e.pos) + float(a.push))
	_vfx(b, "su_tu_hong", u, u, String(u.el), 0.7)
	return true


## Bất Động Minh Vương: giáp + giảm sát thương nhận + khiêu khích trong dur giây.
static func _guard(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var sh: float = float(a.shield) * float(u.max_hp) * pw
	u.shield = float(u.shield) + sh
	u.tk_sh = float(u.tk_sh) + sh
	u.tk_sh_t = float(a.dur)
	u.taunt_t = float(a.dur)
	u.taunt_r = float(a.r)
	var cur: float = float(u.dr_pct) if float(u.dr_t) > 0.0 else 0.0
	u.dr_pct = maxf(cur, float(a.dr))
	u.dr_t = maxf(float(u.dr_t), float(a.dur))
	_vfx(b, "minh_vuong_halo", u, u, String(u.el), float(a.dur), true, u)
	_vfx(b, "minh_vuong_giap", u, u, String(u.el), float(a.dur), true, u)
	return true


## Long Trảo (id the.khang_long): lao tới yêu gần nhất trong reach, mult × công, đẩy lùi; yêu cùng hàng ngay sau chịu pierce.
static func _dash(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var cand: Array = b.in_range(u, b.enemies, float(a.reach))
	if cand.is_empty():
		return false
	var tg = cand[0]
	var bh = _behind(b, tg, float(a.pierce_r))
	var from := {"pos": float(u.pos), "row": float(u.row), "is_unit": true}
	u.pos = clampf(float(tg.pos) - 0.6 - float(tg.get("body", 0.0)), 0.0, 10.0)
	u.row = float(tg.row)
	var d: float = float(u.dmg) * float(a.mult) * pw
	ev.append([u, tg, d])
	if bh != null:
		ev.append([u, bh, d * float(a.pierce)])
	tg.pos = minf(10.0, float(tg.pos) + float(a.boss_push if tg.boss else a.push))
	_vfx(b, "khang_long_dash", from, u, String(u.el), 0.35)
	_vfx(b, "khang_long_hit", u, tg, String(u.el), 0.6)
	return true


## Đại Canh Kiếm Trận: trận bán kính r tại yêu đông nhất trong tầm, dur giây; nhịp chém ở _pulse.
static func _sword_array(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var c = _crowd(b, u, float(u.range), float(a.r))
	if c == null:
		return false
	var z := {"kind": "sword_array", "src": u, "pos": float(c.pos), "row": float(c.row), "r": float(a.r),
		"left": float(a.dur), "next": float(b.t), "every": float(a.every), "i": 0,
		"dmg": float(u.dmg) * float(a.mult) * pw, "slow": float(a.slow)}
	b.zones.append(z)
	var v: Dictionary = _vfx(b, "dai_canh_tran", z, z, "Kim", float(a.dur), true) # trận đồ Canh Kim: luôn sắc Kim
	v["floor_r"] = float(a.r) # lớp vẽ: trận đồ dưới đất
	return true


## Lục Mạch Thần Kiếm: xếp n đạo vào hàng đợi (mỗi every giây), đạo đầu ngay bước này.
static func _six_beams(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var reach: float = float(u.range) + float(a.extra)
	if b.in_range(u, b.enemies, reach).is_empty():
		return false
	b.zones.append({"kind": "beams", "src": u, "shots": int(a.n), "next": float(b.t), "every": float(a.every), "i": 0,
		"reach": reach, "dmg": float(u.dmg) * float(a.mult) * pw, "pierce": float(a.pierce), "pierce_r": float(a.pierce_r)})
	return true


## Một đạo kiếm khí: xoay vòng yêu trong tầm (gần trước), xuyên sang yêu cùng hàng ngay phía sau.
static func _beam_shot(b, z: Dictionary, ev: Array) -> void:
	var u = z.src
	var tgs: Array = b.in_range(u, b.enemies, float(z.reach))
	if tgs.is_empty():
		return
	var tg = tgs[int(z.i) % tgs.size()]
	z.i = int(z.i) + 1
	ev.append([u, tg, float(z.dmg)])
	var bh = _behind(b, tg, float(z.pierce_r))
	if bh != null:
		ev.append([u, bh, float(z.dmg) * float(z.pierce)])
	var v: Dictionary = _vfx(b, "luc_mach", u, tg, String(u.el), 0.15)
	v["link"] = true # kéo giãn tia từ tay tới đích


## Tịch Tà Thần Lôi: tối đa n yêu trong tầm, dmg × tu vi (yêu đánh xa × ranged), chậm.
static func _net(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var in_r: Array = b.in_range(u, b.enemies, float(u.range))
	if in_r.is_empty():
		return false
	for i in mini(int(a.n), in_r.size()):
		var e = in_r[i]
		var mul: float = float(a.ranged) if String(e.get("ai", "")) != "" else 1.0
		ev.append([u, e, float(a.dmg) * float(u.pm) * pw * mul])
		PassiveFx.apply_slow(e, float(a.slow), float(a.slow_dur))
		_vfx(b, "tich_ta", u, e, "Kim", 0.6) # kim lôi trừ tà: luôn sắc Kim
	return true


## Lôi Trận: trận sét bán kính r tại yêu đông nhất trong tầm; nhịp ở _pulse.
static func _field(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var c = _crowd(b, u, float(u.range), float(a.r))
	if c == null:
		return false
	var z := {"kind": "field", "src": u, "pos": float(c.pos), "row": float(c.row), "r": float(a.r),
		"left": float(a.dur), "next": float(b.t), "every": float(a.every),
		"dmg": float(a.dmg) * float(u.pm) * pw, "slow": float(a.slow), "slow_dur": float(a.slow_dur)}
	b.zones.append(z)
	var v: Dictionary = _vfx(b, "loi_tran", z, z, String(u.el), float(a.dur), true)
	v["floor_r"] = float(a.r) # lớp vẽ: trận đồ sét dưới đất
	return true


## Ngự Lôi Chân Quyết: tụ lôi windup giây (hàng đợi "smite") rồi _smite_fire.
static func _smite(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	if b.in_range(u, b.enemies, float(u.range) + float(a.extra)).is_empty():
		return false
	b.zones.append({"kind": "smite", "src": u, "left": float(a.windup), "a": a, "pw": pw})
	_vfx(b, "ngu_loi_tu", u, u, String(u.el), float(a.windup))
	return true


## Thiên lôi giáng yêu nhiều máu nhất trong tầm + extra (hoà: gần hơn), choáng, lan sang yêu trong splash_r.
static func _smite_fire(b, u, a: Dictionary, pw: float, ev: Array) -> void:
	var cands: Array = b.in_range(u, b.enemies, float(u.range) + float(a.extra))
	if cands.is_empty():
		return
	var tg = cands[0]
	for e in cands:
		if float(e.hp) > float(tg.hp) + EPS:
			tg = e
	var d: float = float(u.dmg) * float(a.mult) * pw
	ev.append([u, tg, d])
	_stun(tg, float(a.stun))
	_vfx(b, "ngu_loi", u, tg, String(u.el), 0.7)
	for o in b.enemies:
		if o.alive and o != tg and float(b.dist(o, tg)) <= float(a.splash_r) + EPS:
			ev.append([u, o, d * float(a.splash)])
			var v: Dictionary = _vfx(b, "ngu_loi_lan", tg, o, String(u.el), 0.4)
			v["link"] = true


## Đại Hoàn Đan: n đồng đội có công cao nhất trong bán kính r (kể cả mình) được +% công, +% tốc đánh trong dur giây.
static func _buff(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var cand: Array = b.units.filter(func(o): return o.alive and float(b.dist(u, o)) <= float(a.r) + EPS)
	cand.sort_custom(func(x, y): return float(x.dmg) > float(y.dmg) if absf(float(x.dmg) - float(y.dmg)) > EPS else x.ord < y.ord)
	for i in mini(int(a.n), cand.size()):
		var o = cand[i]
		var fresh: bool = float(o.get("dh_t", 0.0)) <= 0.0 # đang có buff: giữ mức mạnh hơn, không để chiêu yếu đè
		o.dh_t = float(a.dur) if fresh else maxf(float(o.dh_t), float(a.dur))
		o.dh_atk = float(a.atk) * pw if fresh else maxf(float(o.get("dh_atk", 0.0)), float(a.atk) * pw)
		o.dh_aspd = float(a.aspd) * pw if fresh else maxf(float(o.get("dh_aspd", 0.0)), float(a.aspd) * pw)
		_vfx(b, "dai_hoan_orb", o, o, "Kim", 0.5)
		_vfx(b, "dai_hoan", o, o, "Kim", float(a.dur), true, o)
	return true


## Tụ Linh Trận: trận bán kính r tại đồng đội có nhiều đồng đội quanh nhất (hoà: thứ tự), dur giây; hồi ở _pulse.
## Ghi lo_t/lo_pos/lo_row quanh tâm trận cho Bạo Khí Đan Hương (PassiveFx.tick đọc, bán kính VK.DAN_LO_RADIUS; cast() ghi quanh người dùng cho các chiêu khác).
static func _heal_array(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var best = null
	var bn := -1
	for o in b.units:
		if not o.alive:
			continue
		var n := 0
		for p in b.units:
			if p.alive and float(b.dist(p, o)) <= float(a.r) + EPS:
				n += 1
		if n > bn:
			best = o
			bn = n
	if best == null:
		return false
	var z := {"kind": "heal_array", "src": u, "pos": float(best.pos), "row": float(best.row), "r": float(a.r),
		"left": float(a.dur), "next": float(b.t), "every": float(a.every),
		"heal": float(a.hps) * float(u.pm) * pw * float(a.every)}
	b.zones.append(z)
	u.lo_t = float(a.dur)
	u.lo_pos = z.pos
	u.lo_row = z.row
	var v1: Dictionary = _vfx(b, "tu_linh_lap", z, z, "Mộc", 0.8)
	v1.on_enemy = false
	var v2: Dictionary = _vfx(b, "tu_linh", z, z, "Mộc", float(a.dur), true)
	v2.on_enemy = false
	v2["floor_r"] = float(a.r) # lớp vẽ: trận đồ dưới đất
	return true


## Thập Hương Nhuyễn Cân Tán: yêu trong bán kính r quanh yêu đông nhất trong tầm bị −amt×power (trần cap; boss nửa).
static func _debuff(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var c = _crowd(b, u, float(u.range), float(a.r))
	if c == null:
		return false
	var amt: float = minf(float(a.cap), float(a.amt) * pw)
	_vfx(b, "nhuyen_can_rac", u, c, String(u.el), 0.6)
	for e in b.enemies:
		if e.alive and float(b.dist(e, c)) <= float(a.r) + EPS:
			e.nc_amt = maxf(weak(e), amt * (0.5 if e.boss else 1.0))
			e.nc_t = maxf(float(e.nc_t), float(a.dur))
			_vfx(b, "nhuyen_can", e, e, String(u.el), float(a.dur), true, e)
	return true


## Một nhịp của vùng z.
static func _pulse(b, z: Dictionary, ev: Array) -> void:
	var u = z.src
	match String(z.kind):
		"sword_array": # một tơ kiếm chém 1 yêu trong trận (gần tâm trước, xoay vòng); cả trận bị vây chậm
			var ins: Array = b.enemies.filter(func(o): return o.alive and float(b.dist(o, z)) <= float(z.r) + EPS)
			if ins.is_empty():
				return
			ins.sort_custom(func(x, y):
				var dx: float = b.dist(x, z)
				var dy: float = b.dist(y, z)
				return dx < dy if absf(dx - dy) > EPS else x.ord < y.ord)
			var tg = ins[int(z.i) % ins.size()]
			z.i = int(z.i) + 1
			ev.append([u, tg, float(z.dmg)])
			for o in ins:
				PassiveFx.apply_slow(o, float(z.slow), float(z.every) + 0.1)
			_vfx(b, "dai_canh_hit", tg, tg, "Kim", 0.4)
		"field": # Lôi Trận: mọi yêu trong trận
			for o in b.enemies:
				if o.alive and float(b.dist(o, z)) <= float(z.r) + EPS:
					ev.append([u, o, float(z.dmg)])
					PassiveFx.apply_slow(o, float(z.slow), float(z.slow_dur))
		"heal_array": # Tụ Linh Trận: đồng đội đứng trong trận hồi máu
			for o in b.units:
				if o.alive and float(b.dist(o, z)) <= float(z.r) + EPS and float(o.max_hp) - float(o.hp) > EPS:
					var amt: float = minf(float(z.heal), float(o.max_hp) - float(o.hp))
					o.hp = float(o.hp) + amt
					b.add_num(o, amt, "heal", C_HEAL)


## Lưu Tinh Nhất Kiếm: kiếm từ trời giáng xuống yêu gần tông môn nhất toàn sân (pos nhỏ nhất; hoà: thứ tự tạo).
static func _sky_strike(b, u, a: Dictionary, pw: float, ev: Array) -> bool:
	var tg = null
	for e in b.enemies:
		if e.alive and (tg == null or float(e.pos) < float(tg.pos) - EPS or (absf(float(e.pos) - float(tg.pos)) <= EPS and e.ord < tg.ord)):
			tg = e
	if tg == null:
		return false
	ev.append([u, tg, float(u.dmg) * float(a.mult) * pw])
	var v: Dictionary = _vfx(b, "luu_tinh", u, tg, String(u.el), 0.6)
	v["fall"] = true # lớp vẽ: kiếm rơi từ trên cao trước khi nổ
	return true
