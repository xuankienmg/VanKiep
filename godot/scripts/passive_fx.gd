extends RefCounted
## Hiệu ứng bị động trong trận (đặc tả 2026-12-02-passive-skills-design.md mục 2–5).
## Tất định: xác suất dùng bộ tích lũy (proc), không random. battle.gd gọi các điểm móc ở đây;
## chỉ phát sự kiện vfx cho lớp hiển thị (skill_vfx.gd), mô phỏng không đọc kết quả hình ảnh.

const VK = preload("res://scripts/data.gd")
const EPS := 1e-6
const VFX_MAX := 300 # trần số sự kiện vfx tồn đọng (bot chạy nhanh không có lớp hiển thị tiêu thụ)
const C_YEL := Color(1.0, 0.84, 0.42)
const C_BLUE := Color(0.5, 0.83, 1.0)
const C_GOOD := Color(0.37, 0.78, 0.48)


## Gắn trạng thái hiệu ứng vào một đệ tử trong trận. effects = Passives.effects(u).
static func setup(f, effects: Array) -> void:
	var by := {}
	for e in effects:
		if not by.has(e.type):
			by[e.type] = []
		by[e.type].append(e)
	f["fxt"] = by
	f["acc"] = {}      # bộ tích lũy xác suất theo "<skill>:<kiểu>"
	f["cnt"] = {}      # bộ đếm đòn cho hiệu ứng "mỗi N đòn"
	f["atks"] = 0      # số đòn thường đã đánh trong đợt
	f["shield"] = 0.0  # giáp (hấp thụ sát thương trước máu)
	f["buff_pct"] = 0.0 # buff công và hồi máu đầu đợt
	f["buff_t"] = 0.0
	f["aura_aspd"] = 0.0
	f["aura_pow"] = 0.0
	f["dr_pct"] = 0.0  # giảm sát thương nhận tạm thời (từ Thanh Tâm Chú)
	f["dr_t"] = 0.0
	f["hot"] = 0.0     # hồi dần mỗi giây (từ Bồ Đề Cam Lộ)
	f["hot_t"] = 0.0
	f["pulse_next"] = 5.0


## Danh sách hiệu ứng kiểu type của f (rỗng nếu không có).
static func fx(f, type: String) -> Array:
	return f.get("fxt", {}).get(type, [])


## Bộ tích lũy: mỗi cơ hội cộng rate; đủ 1.0 thì kích hoạt và trừ 1.0.
static func proc(f, key: String, rate: float) -> bool:
	if rate <= 0.0:
		return false
	var a: float = float(f.acc.get(key, 0.0)) + rate
	if a >= 1.0 - 1e-9:
		f.acc[key] = a - 1.0
		return true
	f.acc[key] = a
	return false


## Bộ đếm "mỗi N lần": true ở lần thứ N rồi đếm lại từ 0.
static func count(f, key: String, every: int) -> bool:
	var c: int = int(f.cnt.get(key, 0)) + 1
	if c >= every:
		f.cnt[key] = 0
		return true
	f.cnt[key] = c
	return false


## Tỉ lệ thực của hiệu ứng e sau khi áp trần cộng dồn của kiểu đó (FX_CAPS): các nguồn cùng kiểu bị co theo tỉ lệ.
static func eff_rate(f, e) -> float:
	var r: float = float(e.get("rate", 0.0))
	var cap: float = float(VK.FX_CAPS.get(e.type, 0.0))
	if cap > 0.0:
		var tot := 0.0
		for o in fx(f, e.type):
			tot += float(o.get("rate", 0.0))
		if tot > cap:
			r *= cap / tot
	return r


## Hệ số công/hồi máu: buff đầu đợt (còn hạn) + aura Ly Hỏa.
static func power(f) -> float:
	var buff: float = float(f.get("buff_pct", 0.0)) if float(f.get("buff_t", 0.0)) > 0.0 else 0.0
	return 1.0 + buff + float(f.get("aura_pow", 0.0))


## Phát sự kiện vfx pixelfx cho lớp hiển thị. type = kiểu hiệu ứng (tra FX_VFX).
## cd > 0: mỗi cặp nguồn-đích chỉ phát lại sau cd giây. Trong một bước, cùng kind lên cùng mục tiêu chỉ phát một lần.
static func emit(b, type: String, src, tgt, cd := 0.0) -> void:
	var kind: String = VK.FX_VFX.get(type, "")
	if kind == "" or b.vfx.size() >= VFX_MAX:
		return
	var key := "%s:%d:%d" % [kind, int(src.ord), int(tgt.ord)]
	if b.fxdup.has(key):
		return
	if cd > 0.0:
		var last: float = float(b.fxlast.get(key, -999.0))
		if b.t < last + cd:
			return
		b.fxlast[key] = b.t
	b.fxdup[key] = true
	b.add_vfx(kind, src.pos, tgt.pos, VK.EL_COLOR[src.el], 0.8, src.row, tgt.row)
	var v: Dictionary = b.vfx[b.vfx.size() - 1]
	v["el"] = src.el
	v["on_enemy"] = not tgt.is_unit


## Làm chậm khi đánh của Lôi phù sư: mặc định 25%, Định Thân Phù mở mốc thì lấy giá trị cao nhất.
static func slow_amount(u) -> float:
	var a := 0.25
	for e in fx(u, "slow_override"):
		a = maxf(a, float(e.amt))
	return a


## Sát thương một đòn của u lên tgt: base × (buff + aura) × (bonus trạng thái, kết liễu) × (bạo kích).
## Trả [sát thương, có bạo kích không].
static func strike(b, u, tgt, base: float) -> Array:
	var d: float = base * power(u)
	var mul := 1.0
	for e in fx(u, "bonus_vs_status"):
		if tgt.stun_t > 0.0 or tgt.slow_t > 0.0:
			mul += float(e.pct)
	var executed := false
	for e in fx(u, "execute"):
		if tgt.hp < tgt.max_hp * float(e.threshold):
			mul += float(e.pct)
			executed = true
	d *= mul
	if executed:
		emit(b, "execute", u, tgt, 1.0)
	var crit := false
	for e in fx(u, "crit"):
		if not crit and proc(u, e.src + ":crit", eff_rate(u, e)):
			d *= float(e.mult)
			crit = true
	return [d, crit]


## Gọi ngay sau đòn thường của u lên in_r[0] (đòn chính đã được thêm vào ev). in_r: yêu trong tầm, gần nhất trước.
## Các đòn phụ được thêm vào ev để battle.gd áp dụng bằng hit() (chịu ngũ hành như đòn thường).
static func after_attack(b, u, in_r: Array, ev: Array) -> void:
	u.atks += 1
	var tg = in_r[0]
	var base: float = u.dmg
	for e in fx(u, "extra_strike"):
		if proc(u, e.src + ":extra", eff_rate(u, e)):
			ev.append([u, tg, strike(b, u, tg, base * float(e.dmg_pct))[0]])
			emit(b, "extra_strike", u, tg)
	for e in fx(u, "bounce"):
		for i in mini(int(e.n), in_r.size() - 1):
			var o = in_r[i + 1]
			ev.append([u, o, strike(b, u, o, base * float(e.dmg_pct))[0]])
			emit(b, "bounce", u, o)
	for e in fx(u, "chain"):
		var near: Array = b.enemies.filter(func(o): return o.alive and o != tg and b.dist(o, tg) <= float(e.radius) + EPS)
		near.sort_custom(func(x, y):
			var dx: float = b.dist(x, tg)
			var dy: float = b.dist(y, tg)
			return dx < dy if absf(dx - dy) > EPS else x.ord < y.ord)
		for i in mini(int(e.n), near.size()):
			ev.append([u, near[i], strike(b, u, near[i], base * float(e.dmg_pct))[0]])
			emit(b, "chain", u, near[i])
	for e in fx(u, "pierce"):
		if count(u, e.src + ":pierce", int(e.every)):
			for o in in_r:
				if o != tg and absf(float(o.row) - float(tg.row)) <= 0.45:
					ev.append([u, o, strike(b, u, o, base * float(e.dmg_pct))[0]])
					emit(b, "pierce", u, o)
	for e in fx(u, "blast"):
		if count(u, e.src + ":blast", int(e.every)):
			for o in b.enemies:
				if o.alive and b.dist(o, tg) <= float(e.radius) + EPS:
					ev.append([u, o, strike(b, u, o, base * float(e.dmg_pct))[0]])
			emit(b, "blast", u, tg)
	for e in fx(u, "stun_on_hit"):
		if proc(u, e.src + ":stun", eff_rate(u, e)):
			tg.stun_t = maxf(tg.stun_t, float(e.boss_dur) if tg.boss else float(e.dur))
			emit(b, "stun_on_hit", u, tg)
	for e in fx(u, "on_hit_heal"):
		var amt := minf(float(e.flat), u.max_hp - u.hp)
		if amt > 0.0:
			u.hp += amt
			emit(b, "on_hit_heal", u, u, 3.0)
