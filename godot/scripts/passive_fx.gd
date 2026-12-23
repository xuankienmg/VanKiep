extends RefCounted
## Hiệu ứng bị động trong trận (đặc tả 2026-12-02-passive-skills-design.md mục 2–5).
## Tất định: xác suất dùng bộ tích lũy (proc), không random. battle.gd gọi các điểm móc ở đây;
## chỉ phát sự kiện vfx cho lớp hiển thị (skill_vfx.gd), mô phỏng không đọc kết quả hình ảnh.

const VK = preload("res://scripts/data.gd")
const Txt = preload("res://scripts/text.gd")
const EPS := 1e-6
const VFX_MAX := 300 # trần số sự kiện vfx tồn đọng (bot chạy nhanh không có lớp hiển thị tiêu thụ)
const C_YEL := Color(1.0, 0.84, 0.42)
const C_BLUE := Color(0.5, 0.83, 1.0)
const C_GOOD := Color(0.37, 0.78, 0.48)
const C_HEAL := Color(0.45, 1.0, 0.6) # = Battle.C_HEAL
const C_DMG := Color(1.0, 1.0, 1.0) # = Battle.C_DMG (số sát thương trắng)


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
	f["buff_pct"] = 0.0 # buff công và hồi máu đầu trận
	f["buff_t"] = 0.0
	f["aura_aspd"] = 0.0
	f["aura_pow"] = 0.0
	f["lo_pow"] = 0.0  # buff công khi đứng trong hương Bạo Khí Đan Hương (sau tuyệt kĩ của Đan sư)
	f["lo_t"] = 0.0    # hương Bạo Khí / Tụ Linh Trận của chính f còn bao lâu (đặt ở Actives.cast, _heal_array)
	f["dr_pct"] = 0.0  # giảm sát thương nhận tạm thời (từ Thanh Tâm Chú)
	f["dr_t"] = 0.0
	f["hot"] = 0.0     # hồi dần mỗi giây (Cam Lộ Ngọc Dịch)
	f["hot_t"] = 0.0
	f["pulse_next"] = 5.0
	f["lt_st"] = 0      # Chưởng Tâm Lôi: lôi ấn đang nạp
	f["hurt_acc"] = 0.0 # Hộ Pháp Kim Thân: máu thực đã mất chưa đủ một nấc
	f["tk_mul"] = 1.0   # hệ số sát thương của lần tuyệt kĩ hiện tại (lôi ấn), Battle._tag_tk nhân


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


## Hệ số công/hồi máu: buff đầu trận (còn hạn) + aura Ly Hỏa. (Lò đan Bạo Khí Đan Hương chỉ cộng công: xem strike.)
static func power(f) -> float:
	var buff: float = float(f.get("buff_pct", 0.0)) if float(f.get("buff_t", 0.0)) > 0.0 else 0.0
	return 1.0 + buff + float(f.get("aura_pow", 0.0))


## Phát sự kiện vfx pixelfx cho lớp hiển thị. type = kiểu hiệu ứng (tra FX_VFX).
## cd > 0: mỗi cặp nguồn-đích chỉ phát lại sau cd giây. Trong một bước, cùng kind lên cùng mục tiêu chỉ phát một lần.
## origin (tuỳ chọn): điểm xuất phát của hiệu ứng nối (nảy đòn / sét lan đi từ mục tiêu chính tới mục tiêu phụ).
static func emit(b, type: String, src, tgt, cd := 0.0, origin = null) -> void:
	callout(b, type, src)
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
	var o = src if origin == null else origin
	b.add_vfx(kind, o.pos, tgt.pos, VK.EL_COLOR[src.el], 0.8, o.row, tgt.row)
	var v: Dictionary = b.vfx[b.vfx.size() - 1]
	v["el"] = src.el
	v["on_enemy"] = not tgt.is_unit
	if origin != null:
		v["link"] = true # vẽ nối từ v.from (mục tiêu chính) tới v.to


## Tên chiêu nổi trên đầu đệ tử khi bị động kiểu type của src kích hoạt (chỉ hiển thị, sim không đọc).
## Mỗi skill của mỗi đệ tử hiện lại sau CALLOUT_CD giây để đòn dồn dập không phủ kín sân.
const CALLOUT_CD := 3.0
static func callout(b, type: String, src) -> void:
	var es: Array = fx(src, type)
	if es.is_empty() or not es[0].has("src"):
		return
	var sid: String = es[0].src
	if not VK.PASSIVES.has(sid): # hiệu ứng gắn tay (test) không có bị động thật: không có tên để hiện
		return
	var key := "nm:%d:%s" % [int(src.ord), sid]
	if b.t < float(b.fxlast.get(key, -999.0)) + CALLOUT_CD:
		return
	b.fxlast[key] = b.t
	b.add_fx(src.pos, VK.passive_name(sid), VK.EL_COLOR[src.el], -6.0, true, src.is_unit, src.row)
	var f: Dictionary = b.fx[b.fx.size() - 1]
	# nhiều bị động cùng lúc trên một đệ tử: xếp tầng theo chiều cao nét bút (battle_view._draw_callout), không so le
	var n := 0
	for o in b.fx:
		if not is_same(o, f) and o.get("skill", false) and o.life > 0.6 and absf(float(o.pos) - float(src.pos)) < 0.5 and absf(float(o.row) - float(src.row)) < 0.5:
			n += 1
	f.skill = true
	f.life = 1.5
	f.jx = 0.0
	f.dy = -6.0 - 40.0 * n
	f.dy0 = f.dy


## Làm chậm khi đánh của Lôi phù sư: mặc định 25% (Passives.BASE_SLOW), Định Thân Phù tăng dần theo cấp → lấy giá trị cao nhất.
static func slow_amount(u) -> float:
	var a := 0.25
	for e in fx(u, "slow_override"):
		a = maxf(a, float(e.amt))
	return a

## Tổng cộng thêm vào nổ lan bẩm sinh của Lôi phù sư từ Chưởng Tâm Lôi (splash_up): key = "r" (bán kính) hoặc "pct" (% sát thương).
static func splash_bonus(u, key: String) -> float:
	var s := 0.0
	for e in fx(u, "splash_up"):
		s += float(e.get(key, 0.0))
	return s


## Sát thương một đòn của u lên tgt: base × (buff + aura + lò đan) × (bonus trạng thái, kết liễu) × (bạo kích).
## Trả [sát thương, có bạo kích không].
## Đòn [u, tgt, sát thương, bạo kích] để đẩy vào ev (hit() tô số đỏ khi bạo kích).
static func strike_ev(b, u, tgt, base: float) -> Array:
	var s: Array = strike(b, u, tgt, base)
	return [u, tgt, s[0], s[1]]


## % công cộng thêm từ tuyệt kĩ: Đại Hoàn Đan, Nhân Thú Hợp Nhất (đang hợp thể), tầng Phệ Linh.
static func might(u) -> float:
	var m := float(u.get("pl_atk", 0.0))
	if float(u.get("dh_t", 0.0)) > 0.0:
		m += float(u.get("dh_atk", 0.0))
	if float(u.get("hn_t", 0.0)) > 0.0:
		m += float(u.get("hn_atk", 0.0))
	return m


static func strike(b, u, tgt, base: float) -> Array:
	var d: float = base * (power(u) + float(u.get("lo_pow", 0.0)) + might(u)) # + Đại Hoàn Đan, Hợp Nhất, Phệ Linh
	var mul := 1.0
	for e in fx(u, "bonus_vs_status"):
		if tgt.stun_t > 0.0 or tgt.slow_t > 0.0:
			mul += float(e.pct)
	var first_hit := false
	if not fx(u, "first_strike").is_empty():
		# Nhất Kiếm Phá: đòn đầu tiên (đòn thường hoặc đòn phụ) của u lên mỗi yêu; ghi dấu trên yêu theo ord của u
		var seen: Dictionary = tgt.get("fs_by", {})
		if not seen.has(u.ord):
			seen[u.ord] = true
			tgt["fs_by"] = seen
			first_hit = true
			for e in fx(u, "first_strike"):
				mul += float(e.pct)
	for e in fx(u, "kin_bond"):
		if e.has("atk"):
			var kn := kin_count(b, u, e)
			mul += float(e.atk) * kn
			if kn > 0: # Phục Ma: tên chiêu + hình riêng (battle_view._pm_update, bám theo Thể tu; đồng môn tính lúc vẽ)
				callout(b, "kin_bond", u)
				if b.show_fx("phuc_ma", u, u, 3.0, 1.62):
					var pv: Dictionary = b.vfx[b.vfx.size() - 1]
					pv.ent = u
					pv.r = float(e.r)
	var executed := false
	for e in fx(u, "execute"):
		if tgt.hp < tgt.max_hp * float(e.threshold):
			mul += float(e.pct)
			executed = true
	d *= mul
	if executed:
		emit(b, "execute", u, tgt, 1.0)
	if first_hit:
		emit(b, "first_strike", u, tgt)
	var crit := false
	for e in fx(u, "crit"):
		if not crit and proc(u, e.src + ":crit", eff_rate(u, e)):
			d *= float(e.mult)
			crit = true
	for e in fx(u, "kin_bond"): # Vạn Hoa Kiếm Trận: bạo kích theo số đồng môn quanh mình
		if not crit and e.has("crit"):
			var n := kin_count(b, u, e)
			if n > 0 and proc(u, e.src + ":kcrit", minf(float(VK.FX_CAPS.crit), float(e.crit) * n)):
				d *= float(e.mult)
				crit = true
	return [d, crit]


## Số đồng môn khác (cùng môn với u) còn sống trong bán kính e.r quanh u, tối đa e.max.
static func kin_count(b, u, e) -> int:
	var n := 0
	for o in b.units:
		if o != u and o.alive and o.sect == u.sect and b.dist(o, u) <= float(e.r) + EPS:
			n += 1
	return mini(n, int(e.max))


## Lăng Ba Vi Bộ: u không có đồng đội còn sống nào trong bán kính r.
static func is_alone(b, u, r: float) -> bool:
	for o in b.units:
		if o != u and o.alive and b.dist(o, u) <= r + EPS:
			return false
	return true


## Lăng Ba Vi Bộ kích hoạt (đứng một mình / né): tên chiêu + hình riêng vfx "lang_ba" (battle_view._lv_update, bám theo u).
static func lang_ba(b, u, cd: float, dodge := false) -> void:
	callout(b, "alone_bonus", u)
	if b.show_fx("lang_ba", u, u, cd, 1.52):
		b.vfx[b.vfx.size() - 1].ent = u
		b.vfx[b.vfx.size() - 1].dodge = dodge # né: bóng mờ lướt xa hơn (battle_view._lv_update)


## % tốc đánh cộng thêm từ công pháp theo vị trí (Lăng Ba Vi Bộ khi đứng một mình).
static func aspd_bonus(b, u) -> float:
	var a := 0.0
	for e in fx(u, "alone_bonus"):
		if is_alone(b, u, float(e.r)):
			a += float(e.aspd)
			lang_ba(b, u, 4.0)
	return a


## Gọi ngay sau đòn thường của u lên in_r[0] (đòn chính đã được thêm vào ev). in_r: yêu trong tầm, gần nhất trước.
## Các đòn phụ được thêm vào ev để battle.gd áp dụng bằng hit() (chịu ngũ hành như đòn thường).
static func after_attack(b, u, in_r: Array, ev: Array) -> void:
	u.atks += 1
	for e in fx(u, "tk_charge_stacks"):
		u.lt_st = mini(int(e.max), int(u.get("lt_st", 0)) + 1)
	var tg = in_r[0]
	var base: float = u.dmg
	for e in fx(u, "extra_strike"):
		if proc(u, e.src + ":extra", eff_rate(u, e)):
			ev.append(strike_ev(b, u, tg, base * float(e.dmg_pct)))
			emit(b, "extra_strike", u, tg)
	for e in fx(u, "bounce"):
		for i in mini(int(e.n), in_r.size() - 1):
			var o = in_r[i + 1]
			ev.append(strike_ev(b, u, o, base * float(e.dmg_pct)))
			emit(b, "bounce", u, o, 0.0, tg)
	for e in fx(u, "chain"):
		var near: Array = b.enemies.filter(func(o): return o.alive and o != tg and b.dist(o, tg) <= float(e.radius) + EPS)
		near.sort_custom(func(x, y):
			var dx: float = b.dist(x, tg)
			var dy: float = b.dist(y, tg)
			return dx < dy if absf(dx - dy) > EPS else x.ord < y.ord)
		for i in mini(int(e.n), near.size()):
			ev.append(strike_ev(b, u, near[i], base * float(e.dmg_pct)))
			if e.src == "tran.lien_hoan":
				callout(b, "chain", u)
				b.tran_fx(e.src, u, near[i], 0.0, 0.68, [near[i]], 0.0, 0.28 * i)
			else:
				emit(b, "chain", u, near[i], 0.0, tg)
	for e in fx(u, "pierce"):
		if count(u, e.src + ":pierce", int(e.every)):
			for o in in_r:
				if o != tg and absf(float(o.row) - float(tg.row)) <= 0.45:
					ev.append(strike_ev(b, u, o, base * float(e.dmg_pct)))
					emit(b, "pierce", u, o)
	for e in fx(u, "blast"):
		if count(u, e.src + ":blast", int(e.every)):
			for o in b.enemies:
				if o.alive and b.dist(o, tg) <= float(e.radius) + EPS:
					ev.append(strike_ev(b, u, o, base * float(e.dmg_pct)))
			if e.src == "tran.phuc_hy":
				callout(b, "blast", u)
				b.tran_fx(e.src, u, tg, e.radius, 1.0, b.in_range(tg, b.enemies, e.radius))
			else:
				emit(b, "blast", u, tg)
	for e in fx(u, "stun_on_hit"):
		if proc(u, e.src + ":stun", eff_rate(u, e)):
			tg.stun_t = maxf(tg.stun_t, float(e.boss_dur) if tg.boss else float(e.dur))
			if e.src == "tran.dinh_an":
				callout(b, "stun_on_hit", u)
				b.tran_fx(e.src, u, tg, 0.56, e.boss_dur if tg.boss else e.dur, [tg])
			else:
				emit(b, "stun_on_hit", u, tg)
	# độc: Đan sư có độc bẩm sinh (VK.DAN_POISON_PS); Mộc Linh Độc Đan cộng thêm (kế thừa sang môn khác: chỉ phần bị động)
	var psn := 0.0
	var pdur := 0.0
	if u.sect == "dan":
		psn = VK.DAN_POISON_PS
		pdur = VK.DAN_POISON_DUR
	for e in fx(u, "poison_on_hit"):
		psn += float(e.per_sec)
		pdur = maxf(pdur, float(e.dur))
	if psn > 0.0:
		if String(u.get("ult", "")) == "doc_kinh":
			apply_dk(tg, u, psn * float(u.pm), pdur)
		else:
			apply_poison(tg, u, psn * float(u.pm), pdur)
		emit(b, "poison_on_hit", u, tg, 1.0)
	for e in fx(u, "on_hit_heal"):
		var amt := minf(float(e.flat), u.max_hp - u.hp)
		if amt > 0.0:
			u.hp += amt
			emit(b, "on_hit_heal", u, u, 3.0)


## Sát thương unit tgt nhận từ src: né → 0; giảm theo máu thấp / buff Thanh Tâm Chú (tổng giảm ≤ FX_CAPS.dr);
## rồi giáp hấp thụ trước máu. Trả [sát thương còn trừ vào máu, sát thương sau giảm nhưng trước giáp];
## mảng rỗng nghĩa là đòn bị né.
## transfer = phần sát thương Hộ Giáo chuyển sang (không né được, spec v2 §5.4).
static func incoming(b, src, tgt, d: float, transfer := false) -> Array:
	if not transfer:
		for e in fx(tgt, "dodge"):
			if proc(tgt, e.src + ":dodge", eff_rate(tgt, e)):
				b.add_fx(tgt.pos, Txt.t("fx.dodge"), C_YEL, 0.0, false, true, tgt.row)
				emit(b, "dodge", tgt, tgt, 1.0)
				return []
		for e in fx(tgt, "alone_bonus"):
			if is_alone(b, tgt, float(e.r)) and proc(tgt, e.src + ":alone", minf(float(VK.FX_CAPS.dodge), float(e.dodge))):
				b.add_fx(tgt.pos, Txt.t("fx.dodge"), C_YEL, 0.0, false, true, tgt.row)
				lang_ba(b, tgt, 1.0, true)
				return []
	var dr := 0.0
	for e in fx(tgt, "kin_bond"):
		if e.has("dr"):
			dr += float(e.dr) * kin_count(b, tgt, e)
	var gdr := guard_dr(b, tgt)
	if gdr > 0.0:
		dr += gdr
		if b.show_fx("long_tuong", tgt, tgt, 1.0): # chỉ hình (battle_view._lt_update): khiên trên người được che, bám theo người
			b.vfx[b.vfx.size() - 1].ent = tgt
	if String(tgt.get("ult", "")) == "ho_giao":
		dr += float(VK.ULTS.ho_giao.dr)
	if b.m.get("low_guard",false) and tgt.sect == "the" and tgt.hp < tgt.max_hp * 0.3:
		dr += 0.1
	dr += float(tgt.get("dr_base", 0.0)) # giảm sát thương thường trực từ cây (Kim Cốt)
	for e in fx(tgt, "low_hp_dr"):
		if tgt.hp < tgt.max_hp * float(e.threshold):
			dr += float(e.pct)
	if float(tgt.get("dr_t", 0.0)) > 0.0:
		dr += float(tgt.get("dr_pct", 0.0))
	if dr > 0.0:
		d *= 1.0 - minf(dr, float(VK.FX_CAPS.dr))
	var pre := d
	var sh: float = float(tgt.get("shield", 0.0))
	if sh > 0.0 and d > 0.0:
		var ab := minf(sh, d)
		tgt["shield"] = sh - ab
		tgt["tk_sh"] = maxf(0.0, float(tgt.get("tk_sh", 0.0)) - ab) # giáp Minh Vương hấp thụ trước
		d -= ab
		# Khiên nuốt đòn: chỉ hiện tên bị động; hình là khiên lục giác của battle_view (react "armor").
		# Sheet pixelfx sk_shield chồng lên thân trông như tấm lưới thô nên bỏ (2026-12-19).
		callout(b, "shield_start", tgt)
	return [d, pre]


## Long Tượng Bát Nhã Công: giảm sát thương cho tgt từ đồng đội đứng trước (pos lớn hơn, lệch hàng ≤ depth, trong r).
## Nhiều người che: lấy mức cao nhất.
static func guard_dr(b, tgt) -> float:
	var g := 0.0
	for s in b.units:
		if s == tgt or not s.alive or float(s.pos) <= float(tgt.pos) + EPS:
			continue
		for e in fx(s, "guard_behind"):
			if absf(float(s.row) - float(tgt.row)) <= float(e.depth) + EPS and b.dist(s, tgt) <= float(e.r) + EPS:
				g = maxf(g, float(e.pct))
	return g


## Sau khi unit u mất `lost` máu thực: Hộ Pháp Kim Thân — mỗi đủ `step` máu tối đa giảm hồi chiêu tuyệt kĩ, giữ phần dư.
static func on_hurt(b, u, lost: float) -> void:
	var es: Array = fx(u, "tk_charge_on_hurt")
	if es.is_empty() or lost <= 0.0:
		return
	var e: Dictionary = es[0]
	var stepv: float = float(e.step) * float(u.max_hp)
	u.hurt_acc = float(u.get("hurt_acc", 0.0)) + lost
	while stepv > 0.0 and float(u.hurt_acc) >= stepv - EPS:
		u.hurt_acc = float(u.hurt_acc) - stepv
		for x in es:
			b.tk_cdr(u, float(x.secs))
		callout(b, "tk_charge_on_hurt", u)
		if b.show_fx("ho_phap", u, u, 0.25, 0.8): # chỉ hình (battle_view._hp_update): loé dọc thanh hồi chiêu + vòng vàng dưới chân
			b.vfx[-1]["ent"] = u


## Ngay sau khi u ra tuyệt kĩ thành công (Actives.cast): Dịch Cân Kinh hồi + giáp, Bạo Khí Đan Hương giảm hồi chiêu
## đồng đội quanh mình, Chưởng Tâm Lôi dùng hết lôi ấn cho lần này.
static func on_tk_cast(b, u) -> void:
	for e in fx(u, "tk_cast_heal"):
		var amt: float = float(u.max_hp) * float(e.pct)
		u.hp = minf(float(u.max_hp), float(u.hp) + amt)
		u.shield = float(u.shield) + amt
		b.add_num(u, amt, "heal", C_HEAL, -12.0)
		callout(b, "tk_cast_heal", u)
		if b.show_fx("dich_can", u, u, 0.0, 1.75): # chỉ hình (battle_view._dc_update): vòng hồi + giáp vàng tới khi giáp hết
			b.vfx[b.vfx.size() - 1].ent = u
			b.vfx[b.vfx.size() - 1].amt = amt
	for e in fx(u, "tk_ally_cdr"):
		var got := false
		for o in b.units:
			if o != u and o.alive and b.dist(o, u) <= float(e.r) + EPS:
				b.tk_cdr(o, float(e.secs))
				b.add_fx(o.pos, Txt.t("fx.cdr", {"n": Txt.num(float(e.secs))}), Color("acffdd"), -8.0, false, true, o.row)
				got = true
		if got: # chỉ hình (battle_view._bk_update): hương đan toả quanh Đan sư
			callout(b, "tk_ally_cdr", u)
			if b.show_fx("bao_khi", u, u, 0.0, 2.82):
				b.vfx[b.vfx.size() - 1].ent = u
	var mul := 1.0
	for e in fx(u, "tk_charge_stacks"):
		mul += float(e.pct) * int(u.get("lt_st", 0))
	if mul > 1.0: # tên chiêu + chữ "Lôi ấn ×N" kèm cánh sét (battle_view._ct_update, bám theo u)
		callout(b, "tk_charge_stacks", u)
		if b.show_fx("chuong_tam_loi", u, u, 0.0, 1.4):
			var cv: Dictionary = b.vfx[b.vfx.size() - 1]
			cv.ent = u
			cv.n = int(u.get("lt_st", 0))
	u.lt_st = 0
	u.tk_mul = mul


## Cửu Thiên Lôi Ngục: mỗi nhịp, sét nối giữa từng cặp Lôi phù sư (ít nhất một đầu có kin_link, cách ≤ r).
## Cặp xếp theo khoảng cách rồi cặp ord tăng dần; mỗi người tối đa 2 liên kết. Mỗi cặp đánh một lần mọi yêu cách
## đoạn nối ≤ w, sát thương theo đầu có công tính được cao hơn (hoà: ord nhỏ). Ghi b.links cho lớp hiển thị.
static func links(b, ev: Array) -> void:
	if b.t < float(b.link_next) - EPS:
		return
	b.link_next = float(b.link_next) + 1.0
	var lo: Array = b.units.filter(func(o): return o.alive and o.sect == "loi")
	var pairs: Array = []
	for i in lo.size():
		for j in range(i + 1, lo.size()):
			var a = lo[i]
			var c = lo[j]
			var r := -1.0
			for e in fx(a, "kin_link") + fx(c, "kin_link"):
				r = maxf(r, float(e.r))
			var d: float = b.dist(a, c)
			if r >= 0.0 and d <= r + EPS:
				pairs.append([d, mini(a.ord, c.ord), maxi(a.ord, c.ord), a, c])
	pairs.sort_custom(func(x, y):
		if absf(float(x[0]) - float(y[0])) > EPS:
			return x[0] < y[0]
		return x[1] < y[1] if x[1] != y[1] else x[2] < y[2])
	var deg := {}
	for p in pairs:
		var a = p[3]
		var c = p[4]
		if int(deg.get(a.ord, 0)) >= 2 or int(deg.get(c.ord, 0)) >= 2:
			continue
		deg[a.ord] = int(deg.get(a.ord, 0)) + 1
		deg[c.ord] = int(deg.get(c.ord, 0)) + 1
		var src = null
		var best := -1.0
		var w := 0.0
		for o in [a, c] if a.ord < c.ord else [c, a]:
			for e in fx(o, "kin_link"):
				var v: float = float(o.dmg) * float(e.pct)
				if v > best + EPS:
					best = v
					src = o
					w = float(e.w)
		var other = c if src == a else a
		var hit: Array = []
		for e in b.enemies:
			if e.alive and seg_dist(e, a, c) <= w + EPS:
				ev.append(strike_ev(b, src, e, best))
				hit.append(e)
		callout(b, "kin_link", src)
		if b.show_fx("loi_nguc", src, other, 0.0, 0.68): # chỉ hình (battle_view._ln_update): ấn sét ở hai đầu, sét giáng yêu bị đánh — không vẽ dây nối
			var lv: Dictionary = b.vfx[b.vfx.size() - 1]
			lv.ent = src
			lv.ent2 = other
			lv.hits = hit


## Khoảng cách từ điểm e tới đoạn a–c trên mặt sân (pos, row) — cùng thước với Battle.dist.
static func seg_dist(e, a, c) -> float:
	var p := Vector2(float(e.pos), float(e.row))
	var pa := Vector2(float(a.pos), float(a.row))
	var pc := Vector2(float(c.pos), float(c.row))
	var ab := pc - pa
	var l2 := ab.length_squared()
	var k := 0.0 if l2 < EPS else clampf((p - pa).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(pa + ab * k)


## Gây chậm amt trong dur giây lên yêu src: hết chậm thì đặt mới (không giữ mức cũ đã hết hạn), đang chậm thì lấy mức mạnh hơn; luôn ≤ FX_CAPS.slow.
static func apply_slow(src, amt: float, dur: float) -> void:
	var cur: float = float(src.slow_amt) if src.slow_t > 0.0 else 0.0
	src.slow_amt = minf(maxf(cur, amt), float(VK.FX_CAPS.slow))
	src.slow_t = maxf(src.slow_t, dur)


## Sau khi unit tgt nhận d sát thương từ src (kẻ địch): phản sát thương, làm chậm kẻ đánh.
static func on_hit_taken(b, src, tgt, d: float) -> void:
	if src.get("is_unit", true) or not src.has("hp"):
		return
	for e in fx(tgt, "thorns"):
		if proc(tgt, e.src + ":thorns", float(e.get("rate", 1.0))):
			var dmg: float = b.enemy_dmg(src, float(e.pct) * d if e.has("pct") else float(e.flat)) # Huyền Giáp
			b.credit(tgt, src, dmg)
			src.hp -= dmg
			b.add_fx(src.pos, b.dmg_text(dmg), C_DMG, 0.0, false, false, src.row)
			if e.has("slow"):
				apply_slow(src, float(e.slow), float(e.get("dur", 1.0)))
			emit(b, "thorns", tgt, src, 0.5)
	for e in fx(tgt, "hit_slow_attacker"):
		apply_slow(src, float(e.amt), float(e.dur))
		emit(b, "hit_slow_attacker", tgt, src, 1.0)


## Hệ số sát thương của yêu src khi đánh đệ tử: Bách Hoa Mê Hương của Đan sư còn sống gần src làm yếu đi
## (lấy nguồn mạnh nhất, không cộng dồn, trần FX_CAPS.weaken).
static func weaken_mult(b, src) -> float:
	var w := 0.0
	for s in b.units:
		if not s.alive:
			continue
		for e in fx(s, "weaken_aura"):
			if b.dist(s, src) <= float(e.radius) + EPS:
				w = maxf(w, float(e.pct))
	return 1.0 - minf(w, float(VK.FX_CAPS.weaken)) * VK.effect_k(src)


## Gây độc per_sec/giây trong dur giây lên yêu tg: làm mới thời gian, lấy mức mạnh hơn (mức cũ đã hết hạn thì bỏ), không cộng dồn.
## Độc mạnh hơn (hoặc bằng) thì ghi công cho src (thống kê sát thương).
static func apply_poison(tg, src, per_sec: float, dur: float) -> void:
	if tg.get("dk", []).size() >= int(VK.ULTS.doc_kinh.layers) and float(tg.get("psn_t", 0.0)) <= 0.0:
		return # đã đủ lớp Độc Kinh: độc thường mới không chen vào
	var cur: float = float(tg.get("psn", 0.0)) if float(tg.get("psn_t", 0.0)) > 0.0 else 0.0
	if per_sec >= cur:
		tg["psn_src"] = src
	tg["psn"] = maxf(cur, per_sec)
	tg["psn_t"] = maxf(float(tg.get("psn_t", 0.0)), dur)


## Độc Kinh (thần thông Đan sư): thêm một lớp {src, ps, t} lên yêu tg. Trần lớp tính cả lớp độc thường đang có.
## Đầy thì giữ các lớp mạnh nhất (hoà: còn lâu hơn, rồi ord nguồn nhỏ hơn) — lớp mới chỉ thay lớp Độc Kinh yếu nhất.
static func apply_dk(tg, src, per_sec: float, dur: float) -> void:
	var dk: Array = tg.get("dk", [])
	tg["dk"] = dk
	var cap: int = int(VK.ULTS.doc_kinh.layers) - (1 if float(tg.get("psn_t", 0.0)) > 0.0 else 0)
	var nl := {"src": src, "ps": per_sec, "t": dur}
	if dk.size() < cap:
		dk.append(nl)
		return
	if dk.is_empty():
		return
	var wi := 0
	for i in range(1, dk.size()):
		if _dk_weaker(dk[i], dk[wi]):
			wi = i
	if _dk_weaker(dk[wi], nl):
		dk[wi] = nl


## Lớp x yếu hơn lớp y: sát thương/giây thấp hơn, hoà thì còn ít thời gian hơn, hoà nữa thì ord nguồn lớn hơn.
static func _dk_weaker(x, y) -> bool:
	if absf(float(x.ps) - float(y.ps)) > EPS:
		return float(x.ps) < float(y.ps)
	if absf(float(x.t) - float(y.t)) > EPS:
		return float(x.t) < float(y.t)
	return int(x.src.ord) > int(y.src.ord)


## Độc trên yêu (độc đan bẩm sinh + Mộc Linh Độc Đan): trừ máu theo giây, gom số hiện mỗi giây (chữ trắng như mọi sát thương).
## Không tính ngũ hành, không gây hiệu ứng "khi đánh trúng"; vẫn qua enemy_dmg (giáp Huyền Quy).
static func tick_poison(b, dt: float) -> void:
	for en in b.enemies:
		var dk: Array = en.get("dk", [])
		if not en.alive or (float(en.get("psn_t", 0.0)) <= 0.0 and dk.is_empty()):
			continue
		var acc := 0.0
		if float(en.get("psn_t", 0.0)) > 0.0:
			var step: float = minf(dt, float(en.psn_t))
			var dmg: float = b.enemy_dmg(en, float(en.psn) * step * VK.effect_k(en))
			b.credit(en.get("psn_src"), en, dmg)
			en.hp -= dmg
			acc += dmg
			en["psn_t"] = maxf(0.0, float(en.psn_t) - dt)
		var keep: Array = []
		for l in dk: # lớp Độc Kinh: mỗi lớp ghi công cho nguồn của nó
			var st: float = minf(dt, float(l.t))
			var dl: float = b.enemy_dmg(en, float(l.ps) * st * VK.effect_k(en))
			b.credit(l.src, en, dl)
			en.hp -= dl
			acc += dl
			l.t = float(l.t) - dt
			if float(l.t) > EPS:
				keep.append(l)
		en["dk"] = keep
		en["psn_acc"] = float(en.get("psn_acc", 0.0)) + acc
		en["psn_show"] = float(en.get("psn_show", 0.0)) + dt
		if float(en.psn_show) >= 1.0 - EPS or (float(en.get("psn_t", 0.0)) <= 0.0 and keep.is_empty()):
			b.add_fx(en.pos, b.dmg_text(float(en.psn_acc)), C_DMG, 0.0, false, false, en.row)
			en["psn_acc"] = 0.0
			en["psn_show"] = 0.0


## Đầu trận (bước đầu tiên): giáp đầu trận, buff công/hồi máu.
static func wave_start(b) -> void:
	for u in b.units:
		for e in fx(u, "shield_start"):
			u.shield += u.max_hp * float(e.pct)
			if e.get("src") == "tran.ho_phu":
				callout(b, "shield_start", u)
				b.tran_fx(e.src, u, u, 0.64, 1.8, [u])
			else:
				emit(b, "shield_start", u, u)
		for e in fx(u, "wave_buff"):
			u.buff_pct = maxf(float(u.buff_pct), float(e.pct))
			u.buff_t = maxf(float(u.buff_t), float(e.dur))
			emit(b, "wave_buff", u, u)


## Mỗi bước (dt giây): hạn buff/giảm sát thương, hồi dần, aura, giáp cả đội theo nhịp.
static func tick(b, dt: float) -> void:
	var alive: Array = b.units.filter(func(o): return o.alive)
	for u in alive:
		u.buff_t = maxf(0.0, u.buff_t - dt)
		u.dr_t = maxf(0.0, u.dr_t - dt)
		for e in fx(u, "regen"):
			u.hp = minf(u.max_hp, u.hp + u.max_hp * float(e.pct) * dt)
			emit(b, "regen", u, u, 4.0)
		if u.hot_t > 0.0:
			u.hot_t = maxf(0.0, u.hot_t - dt)
			u.hp = minf(u.max_hp, u.hp + float(u.hot) * dt)
	# aura: mỗi đồng đội nhận nguồn mạnh nhất cùng kiểu (kể cả từ chính mình)
	for u in alive:
		u.aura_aspd = 0.0
		u.aura_pow = 0.0
		u.lo_pow = 0.0
	# hương đan (Bạo Khí Đan Hương): hết thời hạn kể cả khi người dùng tuyệt kĩ đã ngã
	for s in b.units:
		if float(s.lo_t) <= 0.0:
			continue
		s.lo_t = maxf(0.0, float(s.lo_t) - dt)
		var lo := {"pos": s.lo_pos, "row": s.lo_row}
		for e in fx(s, "lo_power"):
			for o in alive:
				if b.dist(lo, o) <= VK.DAN_LO_RADIUS + EPS:
					o.lo_pow = minf(float(VK.FX_CAPS.lo_power), float(o.lo_pow) + float(e.pct))
			if s.alive:
				emit(b, "lo_power", s, s, 3.0)
	for s in alive:
		for e in fx(s, "aura_aspd"):
			for o in alive:
				if o.sect == s.sect and b.dist(s, o) <= float(e.radius) + EPS:
					o.aura_aspd = maxf(float(o.aura_aspd), float(e.pct))
			if e.get("src") == "tran.sinh_khi":
				callout(b, "aura_aspd", s)
				b.tran_fx(e.src, s, s, e.radius, 2.5, [], 3.0)
			else:
				emit(b, "aura_aspd", s, s, 3.0)
		for e in fx(s, "aura_power"):
			for o in alive:
				if b.dist(s, o) <= float(e.radius) + EPS:
					o.aura_pow = maxf(float(o.aura_pow), float(e.pct))
			emit(b, "aura_power", s, s, 3.0)
		for e in fx(s, "weaken_aura"):
			emit(b, "weaken_aura", s, s, 3.0)
		for e in fx(s, "team_shield_pulse"):
			if b.t >= float(s.pulse_next) - EPS:
				s.pulse_next = maxf(float(s.pulse_next) + float(e.every), b.t + float(e.every)) # sống lại không bắt nhịp bù
				for o in alive:
					if b.dist(s, o) <= float(s.range) + EPS:
						o.shield += float(e.amt) * float(s.pm)
						emit(b, "team_shield_pulse", s, o, 1.0)


## Mỗi khi một yêu bị diệt: đệ tử còn sống có Ất Mộc hồi máu.
static func on_kill(b) -> void:
	for u in b.units:
		if not u.alive:
			continue
		for e in fx(u, "on_kill_heal"):
			u.hp = minf(u.max_hp, u.hp + u.max_hp * float(e.pct))
			emit(b, "on_kill_heal", u, u, 1.0)


## Tổng % nhịp hồi nhanh hơn của Đan sư u.
static func heal_speed(u) -> float:
	var s := 0.0
	for e in fx(u, "heal_speed"):
		s += float(e.pct)
	return s


## Một nhịp hồi của Đan sư u lên danh sách c (đã xếp: tỉ lệ máu thấp nhất trước). Số người = Hộ Tâm Đan (mặc định 1).
static func heal_round(b, u, c: Array, low_mul: float) -> void:
	var n := 1
	for e in fx(u, "heal_targets"):
		n = maxi(n, int(e.n))
	for o in c.slice(0, n):
		var base: float = b.g.u_heal(u.u) * power(u)
		if o.hp < o.max_hp * 0.3:
			base *= low_mul
		for e in fx(u, "heal_crit"):
			if proc(u, e.src + ":hcrit", eff_rate(u, e)):
				base *= float(e.mult)
				b.add_fx(o.pos, Txt.t("fx.crit"), C_YEL, -20.0, true, true, o.row)
				emit(b, "heal_crit", u, o, 1.0)
				break
		var amt: float = minf(base, o.max_hp - o.hp)
		o.hp += amt
		if b.m.get("overheal",false) and base > amt:
			o.shield += minf(base - amt, maxf(0.0,0.15 * o.max_hp - o.shield))
		b.add_vfx("heal", u.pos, o.pos, Color(0.5, 0.95, 0.75), 0.45, u.row, o.row, u.el)
		if amt >= 0.5:
			b.add_num(o, amt, "heal", C_HEAL, -12.0)
		for e in fx(u, "heal_hot"):
			o.hot = maxf(float(o.hot), float(e.per_sec))
			o.hot_t = maxf(float(o.hot_t), float(e.dur))
		for e in fx(u, "heal_dr"):
			o.dr_pct = maxf(float(o.dr_pct), float(e.pct))
			o.dr_t = maxf(float(o.dr_t), float(e.dur))
	if n > 1 and not c.is_empty():
		emit(b, "heal_targets", u, c[0], 1.0)
