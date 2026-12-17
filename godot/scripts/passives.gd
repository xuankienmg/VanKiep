extends RefCounted
## Truy vấn bảng bị động VK.PASSIVES: hiệu ứng đang hiệu lực, bảng chọn Trúc Cơ, chữ mô tả.
## Hàm thuần (static), không giữ trạng thái — dùng chung cho game.gd, battle.gd và giao diện.

const VK = preload("res://scripts/data.gd")
const ICON_ATLAS = preload("res://assets/skills/passive_icons.png")
const ICON_ROWS := [
	["the.a", "the.b", "the.thiet_bo", "the.long_tuong", "the.dich_can", "the.phuc_ma"],
	["kiem.a", "kiem.b", "kiem.doc_co", "kiem.thanh_lien", "kiem.lang_ba", "kiem.tru_tien"],
	["loi.a", "loi.b", "loi.tu_tieu", "loi.oanh_dinh", "loi.dan_loi", "-"], # ô 6 (Lôi Điện Hộ Thể cũ) bỏ: Chưởng Tâm Lôi mượn icon_of
	["dan.a", "dan.doc_dan", "dan.bo_de", "dan.b", "dan.hoa_huong", "dan.bach_thao"], # doc_dan, hoa_huong tạm dùng icon ô cũ tới khi có icon mới
	["hanh.kim", "hanh.moc", "hanh.thuy", "hanh.hoa", "hanh.tho"],
]
const ICON_X := [15, 219, 424, 629, 834, 1043]
const ICON_Y := [58, 289, 525, 753, 985]


## Thư mục icon rời (202×202) cho bị động không có ô trong atlas (bị động mở bằng cây Truyền Thừa).
const ICON_DIR := "res://assets/skills/passives/"


## Icon bị động: ô trong atlas; không có thì file rời ICON_DIR/<id>.png; không có nữa thì icon cùng môn ("icon_of").
static func icon(id: String) -> Texture2D:
	for row in ICON_ROWS.size():
		var column: int = ICON_ROWS[row].find(id)
		if column >= 0:
			var texture := AtlasTexture.new()
			texture.atlas = ICON_ATLAS
			texture.region = Rect2(ICON_X[column], ICON_Y[row], 202, 202)
			texture.filter_clip = true
			return texture
	var path := ICON_DIR + id + ".png"
	if ResourceLoader.exists(path):
		return load(path)
	var alt: String = VK.PASSIVES.get(id, {}).get("icon_of", "")
	if alt != "" and alt != id:
		return icon(alt)
	return null


## Skill id có hiệu ứng hoạt động với đệ tử u không (ngũ hành: mọi người; còn lại: cùng môn).
static func effect_active(u, id: String) -> bool:
	return VK.PASSIVES.has(id)


## Bị động có cộng chỉ số cơ bản (stats) cho u không: chỉ bị động cùng môn và bị động ngũ hành Trúc Cơ.
## Bị động kế thừa từ môn khác (hợp thành khác môn) chỉ có hiệu ứng, không cộng chỉ số (luật 2026-12-05).
static func stat_active(u, id: String) -> bool:
	var p: Dictionary = VK.PASSIVES.get(id, {})
	if p.is_empty():
		return false
	return p.tier == "truc_co_hanh" or p.get("sect", "") == String(u.get("sect", ""))


## Trường "sức mạnh chính" của mỗi kiểu hiệu ứng: Lv1/Lv2 lấy 1/3, 2/3 giá trị Lv3 của các trường này
## (trường khác giữ như Lv3). Kiểu không có ở đây (heal_targets: số người là số nguyên) thì Lv1–2 = Lv3.
const PRIMARY := {
	"regen": ["pct"], "shield_start": ["pct"], "extra_strike": ["rate"], "on_hit_heal": ["flat"],
	"bonus_vs_status": ["pct"], "crit": ["rate"], "bounce": ["dmg_pct"], "pierce": ["dmg_pct"], "dodge": ["rate"],
	"execute": ["pct"], "chain": ["dmg_pct"], "stun_on_hit": ["rate"], "blast": ["dmg_pct"], "aura_aspd": ["pct"],
	"heal_speed": ["pct"], "poison_on_hit": ["per_sec"], "heal_hot": ["per_sec"], "weaken_aura": ["pct"],
	"team_shield_pulse": ["amt"], "wave_buff": ["pct"], "on_kill_heal": ["pct"], "hit_slow_attacker": ["amt"],
	"aura_power": ["pct"], "low_hp_dr": ["pct"], "heal_crit": ["rate"], "heal_dr": ["pct"],
	"splash_up": ["r", "pct"], "lo_power": ["pct"], "first_strike": ["pct"],
	"guard_behind": ["pct"], "tk_cast_heal": ["pct"], "kin_bond": ["atk", "dr", "crit"], "tk_charge_on_hurt": ["secs"],
	"alone_bonus": ["dodge", "aspd"], "tk_execute": ["threshold", "refund"], "tk_charge_stacks": ["pct"],
	"kin_link": ["pct"], "tk_ally_cdr": ["secs"],
}
## Trường số nguyên (số mục tiêu, nhịp đòn): không nội suy, đổi thẳng ở Lv5.
const INT_KEYS := ["n", "every", "max"]
## Làm chậm gốc của Lôi phù sư (PassiveFx.slow_amount): Định Thân Phù Lv1–2 nội suy từ mức này lên Lv3.
const BASE_SLOW := 0.25


## Hiệu ứng của skill id ở cấp lv (1..5), mở từ Lv1 và mạnh dần theo cấp: Lv3 = fx3, Lv5 = fx5 (dữ liệu),
## Lv4 = trung bình Lv3–Lv5, Lv1/Lv2 = 1/3, 2/3 trường sức mạnh chính của Lv3 (PRIMARY). Trả bản sao.
static func fx_at(id: String, lv: int) -> Array:
	var p: Dictionary = VK.PASSIVES[id]
	lv = clampi(lv, 1, VK.MAX_LV)
	var out: Array = []
	for i in p.fx3.size():
		var a: Dictionary = p.fx3[i]
		var b: Dictionary = p.fx5[i] if i < p.fx5.size() else a
		var c: Dictionary = (b if lv >= 5 else a).duplicate()
		if lv == 4:
			for k in a:
				if INT_KEYS.has(k) or not (a[k] is float or a[k] is int) or not b.has(k):
					continue
				c[k] = (float(a[k]) + float(b[k])) / 2.0
		elif lv < 3:
			var f := lv / 3.0
			if a.type == "slow_override":
				c.amt = BASE_SLOW + (float(a.amt) - BASE_SLOW) * f
			for k in PRIMARY.get(a.type, []):
				if a.has(k):
					c[k] = float(a[k]) * f
			if a.type == "thorns": # phản theo % hoặc giật theo lượng cố định: thu nhỏ trường đang dùng
				for k in ["pct", "flat"]:
					if a.has(k):
						c[k] = float(a[k]) * f
		out.append(c)
	return out


## Hiệu ứng đang hiệu lực của đệ tử u (theo cấp, xem fx_at). Mỗi phần tử là bản sao của dict hiệu ứng, thêm `src` = id skill.
## Phẩm Chân truyền / Thiên kiêu có bị động mạnh hơn: trường chính (PRIMARY) × Q_SKILL[q] (sau khi tính cấp). Núm cân bằng.
static var Q_SKILL := [1.0, 1.0, 1.2, 1.4]


## Bình cảnh cấp bị động (spec v2 §5.3) theo cảnh giới [Luyện Khí, Trúc Cơ, Kết Đan]: cấp lưu trong u.skills vẫn tăng
## khi hợp thành, nhưng cấp có hiệu lực = min(cấp, LV_CAP[realm]). Mặc định [5, 5, 5] = tắt; nhóm thử nghiệm [3, 5, 5].
## (Spec đặt tên Game.PASSIVE_LV_CAP; đặt ở đây để trận, UI, xem trước và Game.skill_bonus dùng chung một hàm.)
static var LV_CAP := [5, 5, 5]
## Trường không nhân khi Đại Thành dù nằm trong PRIMARY (ngưỡng kích hoạt giữ nguyên, §5.4).
const DAI_THANH_SKIP := ["threshold"]


## Cấp có hiệu lực của bị động id trên u (0 nếu không có).
static func eff_lv(u, id: String) -> int:
	var lv: int = mini(VK.MAX_LV, int(u.get("skills", {}).get(id, 0)))
	return mini(lv, int(LV_CAP[clampi(int(u.get("realm", 0)), 0, LV_CAP.size() - 1)]))


## Bị động id của u đang Đại Thành: u đã Kết Đan và cấp hiệu lực = Lv5.
static func is_dai_thanh(u, id: String) -> bool:
	return int(u.get("realm", 0)) >= 2 and eff_lv(u, id) >= VK.MAX_LV


## Hiệu ứng ở cấp lv, có Đại Thành (dt) nếu lv = 5: trường chính × VK.DAI_THANH_K (trừ DAI_THANH_SKIP, trường số nguyên),
## hoặc giá trị "dai_thanh" khai báo riêng trong fx5. Xác suất ≤ 100%, làm chậm ≤ 90% (trần cộng dồn áp lúc dùng).
static func fx_dt(id: String, lv: int, dt: bool) -> Array:
	var out: Array = fx_at(id, lv)
	var raw: Array = VK.PASSIVES[id].fx5
	for i in out.size():
		var c: Dictionary = out[i]
		var over: Dictionary = c.get("dai_thanh", {})
		c.erase("dai_thanh")
		if not dt or lv < VK.MAX_LV:
			continue
		if over.is_empty() and i < raw.size():
			over = raw[i].get("dai_thanh", {})
		dt_apply(c, over)
	return out


## Áp Đại Thành lên một hiệu ứng c (Lv5): over không rỗng thì đè giá trị khai báo, rỗng thì nhân trường chính.
static func dt_apply(c: Dictionary, over: Dictionary) -> void:
	if not over.is_empty():
		for k in over:
			c[k] = over[k]
		return
	var keys: Array = PRIMARY.get(c.type, [])
	if c.type == "thorns":
		keys = ["pct", "flat"]
	elif c.type == "slow_override":
		keys = ["amt"]
	for k in keys:
		if c.has(k) and not INT_KEYS.has(k) and not DAI_THANH_SKIP.has(k):
			c[k] = float(c[k]) * VK.DAI_THANH_K
	if c.has("rate"):
		c.rate = minf(float(c.rate), 1.0)
	if c.type in ["slow_override", "hit_slow_attacker"] and c.has("amt"):
		c.amt = minf(float(c.amt), 0.9)


static func effects(u) -> Array:
	var out: Array = []
	var qm := float(Q_SKILL[clampi(int(u.get("q", 0)), 0, Q_SKILL.size() - 1)])
	for id in u.skills:
		if not effect_active(u, id):
			continue
		var lv: int = eff_lv(u, id)
		if lv <= 0:
			continue
		for e in fx_dt(id, lv, is_dai_thanh(u, id)):
			var c: Dictionary = e.duplicate()
			c["src"] = id
			var factor := qm * (1.25 if u.get("evolved","") == id else 1.0)
			if factor != 1.0:
				_q_scale(c, factor)
			out.append(c)
	return out


## Nhân trường sức mạnh chính của hiệu ứng c theo hệ số phẩm; xác suất tối đa 100%, làm chậm tối đa 90%.
static func _q_scale(c: Dictionary, qm: float) -> void:
	var keys: Array = PRIMARY.get(c.type, [])
	if c.type == "thorns":
		keys = ["pct", "flat"]
	elif c.type == "slow_override":
		keys = ["amt"]
	for k in keys:
		if c.has(k) and not INT_KEYS.has(k):
			c[k] = float(c[k]) * qm
	if c.has("rate"):
		c.rate = minf(float(c.rate), 1.0)
	if c.type in ["slow_override", "hit_slow_attacker"] and c.has("amt"):
		c.amt = minf(float(c.amt), 0.9)


## Bảng chọn khi Trúc Cơ: 2 skill Trúc Cơ theo môn chưa sở hữu (rút ngẫu nhiên bằng rng) + skill ngũ hành đúng linh căn
## (đứng cuối, nếu chưa sở hữu). Có thể ít hơn 3 phần tử nếu đã sở hữu bớt; rỗng nếu không còn gì để chọn.
static func offer(u, rng: RandomNumberGenerator, unlocked: Array = [], extra := 0) -> Array:
	var own: Array = VK.pool(u.sect, "truc_co_mon", unlocked).filter(func(id): return not u.skills.has(id))
	var picks: Array = []
	while picks.size() < 2 + extra and not own.is_empty():
		var i := rng.randi_range(0, own.size() - 1)
		picks.append(own[i])
		own.remove_at(i)
	var hid: String = VK.HANH_ID.get(u.el, "")
	if hid != "" and not u.skills.has(hid):
		picks.append(hid)
	return picks


## Bảng chọn lượt bị động Kết Đan (thẻ đột phá): 3 thần thông của môn, thẻ "ult:<id>". Rỗng nếu đã có thần thông.
static func offer_ult(u) -> Array:
	if String(u.get("ult", "")) != "":
		return []
	return VK.SECT_ULTS.get(String(u.sect), []).map(func(id): return "ult:" + id)


## Chữ số gọn: 3.0 → "3", 0.25 → "0.25".
static func num(x: float) -> String:
	return str(int(round(x))) if is_equal_approx(x, round(x)) else str(snappedf(x, 0.01))


## Chỉ số cộng ở cấp lv, vd "+1 công +8 máu".
static func stat_text(id: String, lv: int) -> String:
	var st: Dictionary = VK.PASSIVES[id].stats
	var parts := []
	for k in [["atk", "công", ""], ["hp", "máu", ""], ["heal", "hồi máu", ""], ["aspd_pct", "tốc đánh", "%"]]:
		var v: int = int(st.get(k[0], 0))
		if v != 0:
			parts.append("+%d%s %s" % [v * lv, k[2], k[1]])
	return " ".join(parts)


## Chữ chỉ số cho người sở hữu: "" nếu bị động không cộng chỉ số nào (đa số: bị động chỉ có hiệu ứng,
## 2026-12-14), "kế thừa: không cộng chỉ số" nếu có chỉ số nhưng kế thừa từ môn khác (own = stat_active).
static func stat_note(id: String, lv: int, own: bool) -> String:
	var st := stat_text(id, lv)
	if st == "" or own:
		return st
	return "kế thừa: không cộng chỉ số"


static func _nhip(rate: float) -> String:
	return "Khoảng mỗi %d lần" % maxi(1, roundi(1.0 / rate))


## Mô tả một hiệu ứng (xác suất hiển thị theo nhịp).
static func fx_text(e: Dictionary) -> String:
	match e.type:
		"extra_strike":
			return "%s đánh, tung thêm một đòn gây %d%% sát thương." % [_nhip(e.rate), roundi(e.dmg_pct * 100.0)]
		"bounce":
			return "Đòn đánh nảy sang %d yêu khác, gây %d%% sát thương ban đầu." % [e.n, roundi(e.dmg_pct * 100.0)]
		"chain":
			return "Sét lan %d lần giữa các yêu gần mục tiêu, gây %d%% sát thương mỗi lần." % [e.n, roundi(e.dmg_pct * 100.0)]
		"crit":
			return "%s đánh có một đòn bạo kích, gây sát thương gấp %s lần." % [_nhip(e.rate), num(e.mult)]
		"pierce":
			return "Cứ %d đòn, một đòn xuyên qua mọi yêu cùng hàng và gây %d%% sát thương." % [e.every, roundi(e.dmg_pct * 100.0)]
		"blast":
			return "Cứ %d đòn, sét nổ trong bán kính %s ô, gây %d%% sát thương." % [e.every, num(e.radius), roundi(e.dmg_pct * 100.0)]
		"stun_on_hit":
			return "%s đánh, làm mục tiêu choáng %s giây." % [_nhip(e.rate), num(e.dur)]
		"slow_override":
			return "Làm chậm mục tiêu %d%%." % roundi(e.amt * 100.0)
		"thorns":
			if e.has("pct"):
				return "Phản lại %d%% sát thương phải chịu." % roundi(e.pct * 100.0)
			return "%s bị đánh, gây lại %s sát thương và làm chậm kẻ tấn công." % [_nhip(e.rate), num(e.flat)]
		"shield_start":
			return "Đầu trận, nhận giáp bằng %d%% máu tối đa." % roundi(e.pct * 100.0)
		"dodge":
			return "%s bị tấn công, né được một đòn." % _nhip(e.rate)
		"regen":
			return "Hồi %s%% máu tối đa mỗi giây." % num(e.pct * 100.0)
		"on_hit_heal":
			return "Mỗi đòn đánh trúng hồi cho bản thân %s máu." % num(e.flat)
		"bonus_vs_status":
			return "Gây thêm %d%% sát thương lên yêu đang choáng hoặc bị làm chậm." % roundi(e.pct * 100.0)
		"execute":
			return "Gây thêm %d%% sát thương lên yêu còn dưới %d%% máu." % [roundi(e.pct * 100.0), roundi(e.threshold * 100.0)]
		"aura_aspd":
			return "Bản thân và đồng môn trong %s ô được tăng %d%% tốc đánh." % [num(e.radius), roundi(e.pct * 100.0)]
		"heal_speed":
			return "Tăng %d%% tốc độ hồi máu." % roundi(e.pct * 100.0)
		"heal_targets":
			return "Mỗi lần hồi máu có thể hồi cho %d người." % e.n
		"heal_crit":
			return "%s hồi máu, một lần hồi gấp %s lần bình thường." % [_nhip(e.rate), num(e.mult)]
		"heal_hot":
			return "Người được hồi máu nhận thêm %s máu mỗi giây trong %s giây." % [num(e.per_sec), num(e.dur)]
		"heal_dr":
			return "Người được hồi máu chịu ít hơn %d%% sát thương trong %s giây." % [roundi(e.pct * 100.0), num(e.dur)]
		"team_shield_pulse":
			return "Cứ %s giây, đồng đội trong tầm nhận %s giáp." % [num(e.every), num(e.amt)]
		"wave_buff":
			return "Đầu trận, tăng %d%% công và lượng máu hồi trong %s giây." % [roundi(e.pct * 100.0), num(e.dur)]
		"on_kill_heal":
			return "Mỗi khi có người trong đội hạ một yêu, bản thân hồi %d%% máu tối đa." % roundi(e.pct * 100.0)
		"hit_slow_attacker":
			return "Kẻ tấn công bị làm chậm %d%% trong %s giây." % [roundi(e.amt * 100.0), num(e.dur)]
		"aura_power":
			return "Bản thân và đồng đội trong %s ô được tăng %d%% công và lượng máu hồi." % [num(e.radius), roundi(e.pct * 100.0)]
		"low_hp_dr":
			return "Khi còn dưới %d%% máu, chịu ít hơn %d%% sát thương." % [roundi(e.threshold * 100.0), roundi(e.pct * 100.0)]
		"poison_on_hit":
			return "Đòn đánh gây độc, khiến mục tiêu mất %s máu mỗi giây trong %s giây." % [num(e.per_sec), num(e.dur)]
		"weaken_aura":
			return "Yêu trong phạm vi %s ô gây ít hơn %d%% sát thương." % [num(e.radius), roundi(e.pct * 100.0)]
		"splash_up":
			return "Chỉ Lôi phù sư được tăng %s ô bán kính nổ và %d%% sát thương lan." % [num(e.r), roundi(e.pct * 100.0)]
		"first_strike":
			return "Đòn đầu tiên đánh trúng mỗi yêu gây thêm %d%% sát thương." % roundi(e.pct * 100.0)
		"guard_behind":
			return "Đồng đội đứng sau trong %s ô và lệch tối đa %s hàng chịu ít hơn %d%% sát thương." % [num(e.r), num(e.depth), roundi(e.pct * 100.0)]
		"tk_cast_heal":
			return "Khi dùng tuyệt kỹ, hồi %d%% máu tối đa và nhận lượng giáp tương đương." % roundi(e.pct * 100.0)
		"kin_bond":
			if e.has("crit"):
				return "Mỗi đồng môn trong %s ô tăng %s%% tỉ lệ bạo kích cho bản thân. Bạo kích gây sát thương gấp %s lần. Tính tối đa %d đồng môn." % [num(e.r), num(e.crit * 100.0), num(e.mult), int(e.max)]
			return "Mỗi đồng môn trong %s ô giúp bản thân tăng %d%% công và giảm %d%% sát thương phải chịu. Tính tối đa %d đồng môn." % [num(e.r), roundi(e.atk * 100.0), roundi(e.dr * 100.0), int(e.max)]
		"tk_charge_on_hurt":
			return "Cứ mất %d%% máu tối đa, giảm %s giây hồi tuyệt kỹ." % [roundi(e.step * 100.0), num(e.secs)]
		"alone_bonus":
			return "Khi không có đồng đội trong %s ô, tăng %d%% tỉ lệ né và %d%% tốc đánh." % [num(e.r), roundi(e.dodge * 100.0), roundi(e.aspd * 100.0)]
		"tk_execute":
			return "Tuyệt kỹ hạ ngay yêu thường còn dưới %d%% máu. Mỗi yêu bị tuyệt kỹ hạ giúp giảm %d%% thời gian hồi chiêu, tối đa %d%% mỗi lần dùng." % [roundi(e.threshold * 100.0), roundi(e.refund * 100.0), roundi(VK.TK_REFUND_CAP * 100.0)]
		"tk_charge_stacks":
			return "Mỗi đòn đánh thường tích một lôi ấn, tối đa %d ấn. Tuyệt kỹ dùng hết số ấn đã tích. Mỗi ấn tăng %s%% sát thương tuyệt kỹ." % [int(e.max), num(e.pct * 100.0)]
		"kin_link":
			return "Khi có Lôi phù sư khác trong %s ô, cứ %s giây, một tia sét nối hai người. Yêu trên đường sét chịu sát thương bằng %d%% công." % [num(e.r), num(e.every), roundi(e.pct * 100.0)]
		"tk_ally_cdr":
			return "Khi dùng tuyệt kỹ, giúp đồng đội trong %s ô giảm %s giây hồi tuyệt kỹ." % [num(e.r), num(e.secs)]
		"lo_power":
			return "Khi Đan sư dùng tuyệt kỹ, đồng đội xung quanh được tăng %d%% công trong %s giây. Riêng Tụ Linh Trận, hiệu ứng áp dụng quanh tâm trận." % [roundi(e.pct * 100.0), num(VK.BAO_KHI_DUR)]
	return ""


## Mô tả ngắn hiện ngay dưới tên bị động (panel Nhân vật): chỉ số đang cộng (nếu cùng môn) + hiệu ứng đang có
## ở cấp lv (fx_at). own = Passives.stat_active(u, id).
## dt = đang Đại Thành (is_dai_thanh): mô tả theo giá trị thật sau khi nhân.
static func summary(id: String, lv: int, own: bool, dt := false, evolved := false) -> String:
	var parts := []
	var st := stat_note(id, lv, own)
	if st != "":
		parts.append(st)
	var texts := []
	for e in fx_dt(id, lv, dt):
		if evolved:
			_q_scale(e, 1.25)
		texts.append(fx_text(e))
	parts.append(" ".join(texts))
	return " · ".join(parts)


## Chữ mô tả đủ của skill id ở cấp lv (dùng cho tooltip): chỉ số mỗi cấp + hiệu ứng từng cấp (đánh dấu cấp hiện tại).
static func tooltip(id: String, lv: int) -> String:
	var p: Dictionary = VK.PASSIVES[id]
	var per := stat_text(id, 1)
	var lines := (["Mỗi cấp: %s" % per] if per != "" else []) + ["Hiệu ứng mạnh dần theo cấp:"]
	for l in range(1, VK.MAX_LV + 1):
		var texts := []
		for e in fx_at(id, l):
			texts.append(fx_text(e))
		lines.append("%s Lv%d: %s" % ["▸" if l == lv else "  ", l, "; ".join(texts)])
	var dtt := []
	for e in fx_dt(id, VK.MAX_LV, true):
		dtt.append(fx_text(e))
	lines.append("%s Đại Thành (Lv5 khi Kết Đan): %s" % ["▸" if lv > VK.MAX_LV else "  ", "; ".join(dtt)])
	if p.tier != "truc_co_hanh" and per != "":
		lines.append("Chỉ số chỉ cộng khi cùng môn; kế thừa từ môn khác chỉ có hiệu ứng.")
	return "\n".join(lines)
