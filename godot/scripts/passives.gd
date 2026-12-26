extends RefCounted
## Truy vấn bảng bị động VK.PASSIVES: hiệu ứng đang hiệu lực, bảng chọn Trúc Cơ, chữ mô tả.
## Hàm thuần (static), không giữ trạng thái — dùng chung cho game.gd, battle.gd và giao diện.

const VK = preload("res://scripts/data.gd")
const Txt = preload("res://scripts/text.gd")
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


## Skill id có hiệu ứng hoạt động với đệ tử u không (mọi bị động đang sở hữu).
static func effect_active(u, id: String) -> bool:
	return VK.PASSIVES.has(id)


## Bị động có cộng chỉ số cơ bản (stats) cho u không: chỉ bị động cùng môn và công pháp chung Trúc Cơ.
## Bị động kế thừa từ môn khác (hợp thành khác môn) chỉ có hiệu ứng, không cộng chỉ số (luật 2026-12-05).
static func stat_active(u, id: String) -> bool:
	var p: Dictionary = VK.PASSIVES.get(id, {})
	if p.is_empty():
		return false
	return p.tier == "truc_co_chung" or p.get("sect", "") == String(u.get("sect", ""))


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
		c.erase("dai_thanh") # dữ liệu Đại Thành cũ trong fx5: không còn dùng
		out.append(c)
	return out


## Hiệu ứng đang hiệu lực của đệ tử u (theo cấp, xem fx_at). Mỗi phần tử là bản sao của dict hiệu ứng, thêm `src` = id skill.
## Phẩm Chân truyền / Thiên kiêu có bị động mạnh hơn: trường chính (PRIMARY) × Q_SKILL[q] (sau khi tính cấp). Núm cân bằng.
static var Q_SKILL := [1.0, 1.0, 1.2, 1.4]


## Bậc bị động theo cảnh giới (kĩ năng không còn cấp riêng, 2026-12-21): Luyện Khí = VK.SKILL_BASE_LV (mức Lv3 cũ),
## mỗi cảnh giới +1 (Trúc Cơ = Lv4, Kết Đan = Lv5, Nguyên Anh vẫn Lv5), trần MAX_LV.
static func realm_lv(realm: int) -> int:
	return clampi(VK.SKILL_BASE_LV + realm, 1, VK.MAX_LV)


## Bậc có hiệu lực của bị động id trên u (0 nếu không sở hữu): theo cảnh giới, không theo số lần hợp thành.
static func eff_lv(u, id: String) -> int:
	if not u.get("skills", {}).has(id):
		return 0
	return realm_lv(int(u.get("realm", 0)))


static func effects(u) -> Array:
	var out: Array = []
	var qm := float(Q_SKILL[clampi(int(u.get("q", 0)), 0, Q_SKILL.size() - 1)])
	for id in u.skills:
		if not effect_active(u, id):
			continue
		var lv: int = eff_lv(u, id)
		if lv <= 0:
			continue
		for e in fx_at(id, lv):
			var c: Dictionary = e.duplicate()
			c["src"] = id
			var factor := qm * VK.skill_factor(u) * (1.25 if u.get("evolved","") == id else 1.0)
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


## Bảng chọn khi Trúc Cơ: 2 skill Trúc Cơ theo môn chưa sở hữu (rút ngẫu nhiên bằng rng) + 1 công pháp chung
## (đứng cuối, rút trong các chiêu chưa sở hữu). Có thể ít hơn 3 phần tử nếu đã sở hữu bớt; rỗng nếu không còn gì để chọn.
static func offer(u, rng: RandomNumberGenerator, unlocked: Array = [], extra := 0) -> Array:
	var own: Array = VK.pool(u.sect, "truc_co_mon", unlocked).filter(func(id): return not u.skills.has(id))
	var picks: Array = []
	while picks.size() < 2 + extra and not own.is_empty():
		var i := rng.randi_range(0, own.size() - 1)
		picks.append(own[i])
		own.remove_at(i)
	var shared: Array = VK.pool("", "truc_co_chung").filter(func(id): return not u.skills.has(id))
	if not shared.is_empty():
		picks.append(shared[rng.randi_range(0, shared.size() - 1)])
	return picks


## Chữ số gọn theo ngôn ngữ: 3.0 → "3", 0.25 → "0,25".
static func num(x: float) -> String:
	return Txt.num(x)


## Chỉ số cộng ở cấp lv, vd "+1 công +8 máu".
static func stat_text(id: String, lv: int, factor := 1.0) -> String:
	var st: Dictionary = VK.PASSIVES[id].stats
	var parts := []
	for k in ["atk", "hp", "heal", "aspd_pct"]:
		var v: int = int(st.get(k, 0))
		if v != 0:
			parts.append(Txt.t("passive.stat." + k, {"n": roundi(v * lv * factor)}))
	return " ".join(parts)


## Chữ chỉ số cho người sở hữu: "" nếu bị động không cộng chỉ số nào (đa số: bị động chỉ có hiệu ứng,
## 2026-12-14), "kế thừa: không cộng chỉ số" nếu có chỉ số nhưng kế thừa từ môn khác (own = stat_active).
static func stat_note(id: String, lv: int, own: bool, factor := 1.0) -> String:
	var st := stat_text(id, lv, factor)
	if st == "" or own:
		return st
	return Txt.t("passive.inherited")


## Xác suất hiển thị theo nhịp: 0,2 → 5 (khoảng mỗi 5 lần).
static func _nhip(rate: float) -> int:
	return maxi(1, roundi(1.0 / rate))


static func _pct(x: float) -> String:
	return "%d%%" % roundi(x * 100.0)


## Mô tả một hiệu ứng. Mẫu câu ở locale/vi.po, khoá passive.<type>;
## thêm kiểu hiệu ứng mới thì thêm câu trọn vẹn vào đó, không ghép câu từ các mảnh.
static func fx_text(e: Dictionary) -> String:
	match e.type:
		"extra_strike":
			return Txt.t("passive.extra_strike", {"n": _nhip(e.rate), "dmg": _pct(e.dmg_pct)})
		"bounce":
			return Txt.t("passive.bounce", {"n": int(e.n), "dmg": _pct(e.dmg_pct)})
		"chain":
			return Txt.t("passive.chain", {"n": int(e.n), "dmg": _pct(e.dmg_pct)})
		"crit":
			return Txt.t("passive.crit", {"n": _nhip(e.rate), "mult": num(e.mult)})
		"pierce":
			return Txt.t("passive.pierce", {"n": int(e.every), "dmg": _pct(e.dmg_pct)})
		"blast":
			return Txt.t("passive.blast", {"n": int(e.every), "r": num(e.radius), "dmg": _pct(e.dmg_pct)})
		"stun_on_hit":
			return Txt.t("passive.stun_on_hit", {"n": _nhip(e.rate), "dur": num(e.dur), "boss": num(e.get("boss_dur", e.dur))})
		"slow_override":
			return Txt.t("passive.slow_override", {"pct": _pct(e.amt)})
		"thorns":
			if e.has("pct"):
				return Txt.t("passive.thorns_pct", {"pct": _pct(e.pct)})
			return Txt.t("passive.thorns_flat", {"n": _nhip(e.rate), "dmg": num(e.flat)})
		"shield_start":
			return Txt.t("passive.shield_start", {"pct": _pct(e.pct)})
		"dodge":
			return Txt.t("passive.dodge", {"n": _nhip(e.rate)})
		"regen":
			return Txt.t("passive.regen", {"pct": num(e.pct * 100.0)})
		"on_hit_heal":
			return Txt.t("passive.on_hit_heal", {"hp": num(e.flat)})
		"bonus_vs_status":
			return Txt.t("passive.bonus_vs_status", {"pct": _pct(e.pct)})
		"execute":
			return Txt.t("passive.execute", {"pct": _pct(e.pct), "hp": _pct(e.threshold)})
		"aura_aspd":
			return Txt.t("passive.aura_aspd", {"r": num(e.radius), "pct": _pct(e.pct)})
		"heal_speed":
			return Txt.t("passive.heal_speed", {"pct": _pct(e.pct)})
		"heal_targets":
			return Txt.t("passive.heal_targets", {"n": int(e.n)})
		"heal_crit":
			return Txt.t("passive.heal_crit", {"n": _nhip(e.rate), "mult": num(e.mult)})
		"heal_hot":
			return Txt.t("passive.heal_hot", {"hp": num(e.per_sec), "dur": num(e.dur)})
		"heal_dr":
			return Txt.t("passive.heal_dr", {"pct": _pct(e.pct), "dur": num(e.dur)})
		"team_shield_pulse":
			return Txt.t("passive.team_shield_pulse", {"every": num(e.every), "amt": num(e.amt)})
		"wave_buff":
			return Txt.t("passive.wave_buff", {"dur": num(e.dur), "pct": _pct(e.pct)})
		"on_kill_heal":
			return Txt.t("passive.on_kill_heal", {"pct": _pct(e.pct)})
		"hit_slow_attacker":
			return Txt.t("passive.hit_slow_attacker", {"pct": _pct(e.amt), "dur": num(e.dur)})
		"aura_power":
			return Txt.t("passive.aura_power", {"r": num(e.radius), "pct": _pct(e.pct)})
		"low_hp_dr":
			return Txt.t("passive.low_hp_dr", {"hp": _pct(e.threshold), "pct": _pct(e.pct)})
		"poison_on_hit":
			return Txt.t("passive.poison_on_hit", {"hp": num(e.per_sec), "dur": num(e.dur)})
		"weaken_aura":
			return Txt.t("passive.weaken_aura", {"r": num(e.radius), "pct": _pct(e.pct)})
		"splash_up":
			return Txt.t("passive.splash_up", {"r": num(e.r), "pct": _pct(e.pct)})
		"first_strike":
			return Txt.t("passive.first_strike", {"pct": _pct(e.pct)})
		"guard_behind":
			return Txt.t("passive.guard_behind", {"r": num(e.r), "depth": num(e.depth), "pct": _pct(e.pct)})
		"tk_cast_heal":
			return Txt.t("passive.tk_cast_heal", {"pct": _pct(e.pct)})
		"kin_bond":
			if e.has("crit"):
				return Txt.t("passive.kin_bond_crit", {"r": num(e.r), "crit": num(e.crit * 100.0), "max": int(e.max), "mult": num(e.mult)})
			return Txt.t("passive.kin_bond", {"r": num(e.r), "atk": _pct(e.atk), "dr": _pct(e.dr), "max": int(e.max)})
		"tk_charge_on_hurt":
			return Txt.t("passive.tk_charge_on_hurt", {"step": _pct(e.step), "secs": num(e.secs)})
		"alone_bonus":
			return Txt.t("passive.alone_bonus", {"r": num(e.r), "dodge": _pct(e.dodge), "aspd": _pct(e.aspd)})
		"tk_execute":
			return Txt.t("passive.tk_execute", {"hp": _pct(e.threshold), "refund": _pct(e.refund), "cap": _pct(VK.TK_REFUND_CAP)})
		"tk_charge_stacks":
			return Txt.t("passive.tk_charge_stacks", {"max": int(e.max), "pct": num(e.pct * 100.0)})
		"kin_link":
			return Txt.t("passive.kin_link", {"r": num(e.r), "every": num(e.every), "dmg": _pct(e.pct)})
		"tk_ally_cdr":
			return Txt.t("passive.tk_ally_cdr", {"r": num(e.r), "secs": num(e.secs)})
		"lo_power":
			return Txt.t("passive.lo_power", {"pct": _pct(e.pct), "dur": num(VK.BAO_KHI_DUR)})
	return ""


## Mô tả ngắn hiện ngay dưới tên bị động (panel Nhân vật): chỉ số đang cộng (nếu cùng môn) + hiệu ứng ở bậc lv
## (bậc = realm_lv(cảnh giới), xem fx_at). own = Passives.stat_active(u, id). evolved = đã Tiến hoá (×1,25).
static func summary(id: String, lv: int, own: bool, evolved := false, unit := {}) -> String:
	var parts := []
	var st := stat_note(id, lv, own, VK.skill_factor(unit))
	if st != "":
		parts.append(st)
	var texts := []
	for e in fx_at(id, lv):
		var factor := VK.skill_factor(unit) * float(Q_SKILL[unit.get("q", 0)]) * (1.25 if evolved else 1.0)
		if factor != 1.0:
			_q_scale(e, factor)
		texts.append(fx_text(e))
	parts.append(" ".join(texts))
	return " · ".join(parts)


## Chữ mô tả đủ của skill id (tooltip): hiệu ứng ở từng cảnh giới, đánh dấu cảnh giới hiện tại (realm < 0: không đánh dấu).
static func tooltip(id: String, realm := -1) -> String:
	var p: Dictionary = VK.PASSIVES[id]
	var lines := [Txt.t("passive.tip_head")]
	var has_stat := false
	var last := 0 # cảnh giới cuối cùng mà bậc bị động còn tăng (Nguyên Anh dùng chung bậc với Kết Đan)
	for r in VK.REALM_COUNT:
		if r == 0 or realm_lv(r) > realm_lv(r - 1):
			last = r
	for r in last + 1:
		var lv := realm_lv(r)
		var st := stat_text(id, lv)
		has_stat = has_stat or st != ""
		var texts := []
		for e in fx_at(id, lv):
			texts.append(fx_text(e))
		lines.append("%s %s: %s" % ["▸" if r == mini(realm, last) else "  ", VK.realm_name(r), "; ".join(([st] if st != "" else []) + texts)])
	if p.tier != "truc_co_chung" and has_stat:
		lines.append(Txt.t("passive.tip_stat"))
	return "\n".join(lines)
