extends RefCounted
## Truy vấn bảng bị động VK.PASSIVES: hiệu ứng đang hiệu lực, bảng chọn Trúc Cơ, chữ mô tả.
## Hàm thuần (static), không giữ trạng thái — dùng chung cho game.gd, battle.gd và giao diện.

const VK = preload("res://scripts/data.gd")
const ICON_ATLAS = preload("res://assets/skills/passive_icons.png")
const ICON_ROWS := [
	["the.a", "the.b", "the.thiet_bo", "the.long_tuong", "the.dich_can", "the.phuc_ma"],
	["kiem.a", "kiem.b", "kiem.doc_co", "kiem.thanh_lien", "kiem.lang_ba", "kiem.tru_tien"],
	["loi.a", "loi.b", "loi.tu_tieu", "loi.oanh_dinh", "loi.dan_loi", "loi.ho_the"],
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


## Hiệu ứng đang hiệu lực của đệ tử u (Lv5 thay Lv3). Mỗi phần tử là bản sao của dict hiệu ứng, thêm `src` = id skill.
static func effects(u) -> Array:
	var out: Array = []
	for id in u.skills:
		if not effect_active(u, id):
			continue
		var p: Dictionary = VK.PASSIVES[id]
		var lv: int = mini(VK.MAX_LV, int(u.skills[id]))
		var list: Array = p.fx5 if lv >= 5 else (p.fx3 if lv >= 3 else [])
		for e in list:
			var c: Dictionary = e.duplicate()
			c["src"] = id
			out.append(c)
	return out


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


static func _nhip(rate: float) -> String:
	return "khoảng mỗi %d lần" % maxi(1, roundi(1.0 / rate))


## Mô tả một hiệu ứng (xác suất hiển thị theo nhịp).
static func fx_text(e: Dictionary) -> String:
	match e.type:
		"extra_strike":
			return "%s đánh thêm 1 đòn (%d%% sát thương)" % [_nhip(e.rate), roundi(e.dmg_pct * 100.0)]
		"bounce":
			return "đòn nảy sang %d yêu khác (%d%% sát thương)" % [e.n, roundi(e.dmg_pct * 100.0)]
		"chain":
			return "sét lan %d lần sang yêu gần mục tiêu (%d%% sát thương)" % [e.n, roundi(e.dmg_pct * 100.0)]
		"crit":
			return "%s bạo kích (×%s sát thương)" % [_nhip(e.rate), num(e.mult)]
		"pierce":
			return "mỗi %d đòn, 1 đòn xuyên mọi yêu cùng hàng (%d%% sát thương)" % [e.every, roundi(e.dmg_pct * 100.0)]
		"blast":
			return "mỗi %d đòn, giáng sét nổ bán kính %s (%d%% sát thương)" % [e.every, num(e.radius), roundi(e.dmg_pct * 100.0)]
		"stun_on_hit":
			return "%s choáng %ss" % [_nhip(e.rate), num(e.dur)]
		"slow_override":
			return "làm chậm %d%%" % roundi(e.amt * 100.0)
		"thorns":
			if e.has("pct"):
				return "phản %d%% sát thương nhận" % roundi(e.pct * 100.0)
			return "%s bị đánh, giật kẻ đánh %s sát thương và làm chậm" % [_nhip(e.rate), num(e.flat)]
		"shield_start":
			return "đầu đợt có giáp bằng %d%% máu tối đa" % roundi(e.pct * 100.0)
		"dodge":
			return "%s né đòn của yêu" % _nhip(e.rate)
		"regen":
			return "hồi %s%% máu tối đa mỗi giây" % num(e.pct * 100.0)
		"on_hit_heal":
			return "mỗi đòn đánh hồi %s máu" % num(e.flat)
		"bonus_vs_status":
			return "+%d%% sát thương lên yêu đang choáng hoặc chậm" % roundi(e.pct * 100.0)
		"execute":
			return "+%d%% sát thương lên yêu dưới %d%% máu" % [roundi(e.pct * 100.0), roundi(e.threshold * 100.0)]
		"aura_aspd":
			return "đồng môn trong %s ô được +%d%% tốc đánh" % [num(e.radius), roundi(e.pct * 100.0)]
		"heal_speed":
			return "nhịp hồi nhanh hơn %d%%" % roundi(e.pct * 100.0)
		"heal_targets":
			return "mỗi nhịp hồi cho %d người" % e.n
		"heal_crit":
			return "%s nhịp hồi bạo kích (×%s)" % [_nhip(e.rate), num(e.mult)]
		"heal_hot":
			return "người được hồi nhận thêm +%s máu/giây trong %ss" % [num(e.per_sec), num(e.dur)]
		"heal_dr":
			return "người được hồi giảm %d%% sát thương nhận trong %ss" % [roundi(e.pct * 100.0), num(e.dur)]
		"team_shield_pulse":
			return "mỗi %ss, cả đội trong tầm được %s giáp" % [num(e.every), num(e.amt)]
		"wave_buff":
			return "đầu đợt: +%d%% công và hồi máu trong %ss" % [roundi(e.pct * 100.0), num(e.dur)]
		"on_kill_heal":
			return "mỗi khi toàn đội diệt 1 yêu, hồi %d%% máu tối đa" % roundi(e.pct * 100.0)
		"hit_slow_attacker":
			return "kẻ đánh mình bị chậm %d%% trong %ss" % [roundi(e.amt * 100.0), num(e.dur)]
		"aura_power":
			return "đồng đội trong %s ô được +%d%% công và hồi máu" % [num(e.radius), roundi(e.pct * 100.0)]
		"low_hp_dr":
			return "khi máu dưới %d%%, giảm %d%% sát thương nhận" % [roundi(e.threshold * 100.0), roundi(e.pct * 100.0)]
		"poison_on_hit":
			return "đòn ném đan gây độc %s sát thương/giây trong %ss" % [num(e.per_sec), num(e.dur)]
		"weaken_aura":
			return "yêu trong %s ô quanh mình gây ít hơn %d%% sát thương" % [num(e.radius), roundi(e.pct * 100.0)]
	return ""


## Chữ mô tả đủ của skill id ở cấp lv (dùng cho tooltip): chỉ số mỗi cấp + trạng thái hai mốc.
static func tooltip(id: String, lv: int) -> String:
	var p: Dictionary = VK.PASSIVES[id]
	var lines := ["Mỗi cấp: %s" % stat_text(id, 1)]
	for mark in [3, 5]:
		var key := "fx%d" % mark
		var texts := []
		for e in p[key]:
			texts.append(fx_text(e))
		lines.append("Lv%d (%s): %s" % [mark, "đã mở" if lv >= mark else "chưa mở", "; ".join(texts)])
	if p.tier != "truc_co_hanh":
		lines.append("Chỉ số chỉ cộng khi cùng môn; kế thừa từ môn khác chỉ có hiệu ứng.")
	return "\n".join(lines)
