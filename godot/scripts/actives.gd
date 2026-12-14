extends RefCounted
## Tuyệt kĩ chủ động (spec docs/superpowers/specs/2026-12-14-tuyet-ky-chu-dong-design.md).
## Phần thuần: kho chiêu, cấp, hợp thành, chữ mô tả. Phần trong trận (cast / tick) ở cuối file — battle.gd chỉ gọi.

const VK = preload("res://scripts/data.gd")
const PassiveFx = preload("res://scripts/passive_fx.gd")
const EPS := 1e-6
const C_HEAL := Color(0.45, 1.0, 0.6) # = Battle.C_HEAL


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
