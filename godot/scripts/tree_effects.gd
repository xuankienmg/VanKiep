extends RefCounted
## Cây Truyền Thừa: gộp hiệu ứng các nút đã mở thành modifier cho một ván (dict `mods`) và dòng tóm tắt.
## Hàm thuần (static) — không đọc file, không giữ trạng thái; test được headless.

## Cờ luật (rule.flag) chỉ bật/tắt: mỗi cờ thành khoá bool cùng tên trong mods.
const BOOL_FLAGS := [
	"cai_menh", "tu_linh", "thien_co", "co_duyen", "di_tuong",
	"respin_row", "favored_sect", "preview_col", "hold_col", "first_refresh_free", "shop_hold", "sell_pill",
	"shop_unit_khac", "boss_free_rare", "choose_starter_sect", "change_element", "truyen_cong", "offer_reroll",
	"cross_merge_two",
]
## Tên chỉ số cũ trong JSON → tên chuẩn.
const STAT_ALIAS := {"dmg": "atk"}


static func defaults() -> Dictionary:
	var m := {
		"start_stones": 0, "cap_stones": 0, "start_veins": 0, "cap_veins": 0,
		"tap_weight": 0, "first_spin_free": false, "wave_first_spin_discount_pct": 0, "choose_starter_el": false,
		"merge_bonus_first": 0, "start_unit": 0, "start_items": [], "start_relic": 0,
		"block_first_leak": false, "low_hp_heal_mult": 1.0, "revive_first": 0.0, "khac_add": 0.0, "khac_burst": 0.0,
		"sect_stats": {}, "all_stats": {},
		"tam_tai_add": 0, "miss_refund": 0, "respin_add": 0, "qi_need_add": 0, "max_combo_add": 0,
		"refresh_base_add": 0, "bag_add": 0, "slots_add": 0, "rarity_add": {}, "first_buy_discount": 0,
		"wave_reward_add": 0, "interest": {}, "loss_streak_add": 0, "boss_veins": 0,
		"start_unit_pts": 0, "discard_add": 0, "passives_unlocked": [], "offer_add": 0,
		"dao_van_per_run": 0, "dao_van_per_ket_dan": 0, "leak_block_every": 0, "unit_cap_add": 0,
	}
	for f in BOOL_FLAGS:
		m[f] = false
	return m


## Gộp hiệu ứng của các nút `owned` (id) trong `tree` (dict JSON đã parse). Nút coming_soon bị bỏ qua.
static func mods(tree: Dictionary, owned: Array) -> Dictionary:
	var by_id := {}
	for n in tree.get("nodes", []):
		by_id[n.id] = n
	var m := defaults()
	for id in owned:
		var n: Dictionary = by_id.get(id, {})
		if n.is_empty() or n.get("coming_soon", false):
			continue
		for e in n.get("effects", []):
			_apply(m, e)
	var caps: Dictionary = tree.get("caps", {})
	m.tap_weight = maxi(int(m.tap_weight), int(caps.get("board.weight.tap_min", -999)))
	m.respin_add = mini(int(m.respin_add), int(caps.get("board.respin.max", 99)) - 1)
	m.khac_add = minf(float(m.khac_add), float(caps.get("element.mult.ally.khac", 1.6)) - 1.3)
	return m


static func _add(d: Dictionary, k: String, v: float) -> void:
	d[k] = float(d.get(k, 0.0)) + v


static func _apply(m: Dictionary, e: Dictionary) -> void:
	match String(e.type):
		"start.resource":
			m["start_stones" if e.resource == "linh_thach" else "start_veins"] += int(e.add)
		"cap.resource":
			m["cap_stones" if e.resource == "linh_thach" else "cap_veins"] += int(e.add)
		"board.weight":
			m.tap_weight += int(e.add)
		"board.cost":
			if e.has("wave_first_discount_pct"):
				m.wave_first_spin_discount_pct += int(e.wave_first_discount_pct)
			else:
				m.first_spin_free = true
		"start.item":
			m.start_items.append(String(e.item))
		"merge.bonus":
			m.merge_bonus_first += int(e.add)
		"start.unit":
			m.start_unit += 1
		"start.relic":
			m.start_relic += 1
		"element.mult":
			m.khac_add += float(e.add)
		"sect.stat":
			var st: String = STAT_ALIAS.get(String(e.stat), String(e.stat))
			if not m.sect_stats.has(e.sect):
				m.sect_stats[e.sect] = {}
			_add(m.sect_stats[e.sect], st, float(e.add))
		"stat.all":
			_add(m.all_stats, String(e.stat), float(e.add))
		"board.tam_tai": m.tam_tai_add += int(e.add)
		"board.miss_refund": m.miss_refund += int(e.add)
		"board.respin": m.respin_add += int(e.add)
		"board.qi_need": m.qi_need_add += int(e.add)
		"board.max_combo": m.max_combo_add += int(e.add)
		"shop.refresh_base": m.refresh_base_add += int(e.add)
		"shop.bag": m.bag_add += int(e.add)
		"shop.slots": m.slots_add += int(e.add)
		"shop.rarity": m.rarity_add[e.rarity] = int(m.rarity_add.get(e.rarity, 0)) + int(e.add)
		"shop.first_buy_discount": m.first_buy_discount += int(e.add)
		"econ.wave_reward": m.wave_reward_add += int(e.add)
		"econ.interest": m.interest = {"per": int(e.per), "max": int(e.max)}
		"econ.loss_streak": m.loss_streak_add += int(e.add)
		"econ.boss_veins": m.boss_veins += int(e.add)
		"start.unit_pts": m.start_unit_pts += int(e.add)
		"unit.cap": m.unit_cap_add += int(e.add)
		"discard.per_pts": m.discard_add += int(e.add)
		"passive.unlock": m.passives_unlocked.append(String(e.passive))
		"truc_co.offer": m.offer_add += int(e.add)
		"sect.unlock":
			if not m.has("sects_unlocked"):
				m.sects_unlocked = []
			m.sects_unlocked.append(e.sect)
		"talent":
			m[e.key] = true
			if not m.has("talent_names"):
				m.talent_names = []
			m.talent_names.append(e.name)
		"meta.dao_van":
			m.dao_van_per_run += int(e.get("per_run", 0))
			m.dao_van_per_ket_dan += int(e.get("per_ket_dan", 0))
		"rule.flag":
			var f: String = e.flag
			match f:
				"choose_starter_element": m.choose_starter_el = true
				"block_first_leak": m.block_first_leak = true
				"low_hp_heal_mult": m.low_hp_heal_mult = maxf(m.low_hp_heal_mult, float(e.mul))
				"revive_first_fallen": m.revive_first = maxf(m.revive_first, float(e.hp_pct))
				"khac_kill_burst": m.khac_burst += float(e.dmg)
				"leak_block_every": m.leak_block_every = int(e.waves)
				_:
					if BOOL_FLAGS.has(f):
						m[f] = true


const SECT_NAME := {"thu":"Ngự Thú sư", "tran":"Trận sư", "khoi":"Khôi Lỗi sư", "the": "Thể tu", "kiem": "Kiếm tu", "loi": "Lôi phù sư", "dan": "Đan sư"}
const STAT_LABEL := {"hp": "Máu", "atk": "Công", "aspd_pct": "Tốc đánh", "range": "Tầm", "heal": "Hồi máu", "slow": "Làm chậm", "dr": "Giảm sát thương nhận"}


## Dòng tóm tắt "Áp dụng cho ván kế": [[nhãn, giá trị]].
static func summary(m: Dictionary) -> Array:
	var out := []
	if m.start_stones: out.append(["Linh thạch khởi đầu", "+%d" % m.start_stones])
	if m.cap_stones: out.append(["Giới hạn linh thạch", "+%d" % m.cap_stones])
	if m.start_veins: out.append(["Linh mạch khởi đầu & tối đa", "+%d" % m.start_veins])
	if m.tap_weight: out.append(["Tỉ lệ ô Tạp khí (trọng số)", "%d" % m.tap_weight])
	if m.first_spin_free: out.append(["Chiêu mộ đầu miễn phí", "✓"])
	if m.wave_first_spin_discount_pct: out.append(["Lần chiêu mộ đầu mỗi đợt", "−%d%%" % m.wave_first_spin_discount_pct])
	if m.tam_tai_add: out.append(["Tam Tài", "+%d linh thạch" % m.tam_tai_add])
	if m.miss_refund: out.append(["Chiêu mộ trượt hoàn", "%d linh thạch" % m.miss_refund])
	if m.respin_add: out.append(["Lượt Đổi 1 ô mỗi đợt", "%d" % (1 + m.respin_add)])
	if m.qi_need_add: out.append(["Khí vận cần trượt", "%d lần" % m.qi_need_add])
	if m.max_combo_add: out.append(["Combo tối đa", "+%d lần rơi" % m.max_combo_add])
	if m.refresh_base_add: out.append(["Giá làm mới Phường Thị", "%d" % m.refresh_base_add])
	if m.bag_add: out.append(["Sức chứa túi đan", "+%d" % m.bag_add])
	if m.slots_add: out.append(["Ô hàng Phường Thị", "+%d" % m.slots_add])
	if m.rarity_add.get("hiem", 0): out.append(["Hàng hiếm ra nhiều hơn", "×%d" % (1 + m.rarity_add.hiem)])
	if m.first_buy_discount: out.append(["Món mua đầu mỗi đợt", "−%d" % m.first_buy_discount])
	if m.wave_reward_add: out.append(["Thưởng đợt", "+%d" % m.wave_reward_add])
	if not m.interest.is_empty(): out.append(["Lãi cuối đợt", "+1 / %d (tối đa %d)" % [m.interest.per, m.interest.max]])
	if m.loss_streak_add: out.append(["Linh thạch bù khi thua liên tiếp", "+%d" % m.loss_streak_add])
	if m.boss_veins: out.append(["Thắng boss hồi linh mạch", "+%d" % m.boss_veins])
	if m.start_unit: out.append(["Đệ tử khởi đầu", "+%d" % m.start_unit])
	if m.unit_cap_add: out.append(["Giới hạn đệ tử vào trận", "+%d" % m.unit_cap_add])
	if m.start_unit_pts: out.append(["Tu vi đệ tử khởi đầu", "+%d" % m.start_unit_pts])
	if m.choose_starter_el: out.append(["Đệ tử khởi đầu mang linh căn khắc yêu đợt 1", "✓"])
	if not m.start_items.is_empty(): out.append(["Túi đan khởi đầu", "+%d" % m.start_items.size()])
	if m.start_relic: out.append(["Món vĩnh viễn khởi đầu", "+%d" % m.start_relic])
	if m.discard_add: out.append(["Giải tán: mỗi tu vi", "+%d linh thạch" % m.discard_add])
	if m.merge_bonus_first: out.append(["Hợp thành đầu tiên", "+%d tu vi" % m.merge_bonus_first])
	if m.block_first_leak: out.append(["Lần thua đầu chỉ mất nửa linh mạch", "✓" if not m.leak_block_every else "mỗi %d đợt" % m.leak_block_every])
	elif m.leak_block_every: out.append(["Hộ Sơn Đại Trận: chặn thua", "mỗi %d đợt" % m.leak_block_every])
	if m.low_hp_heal_mult > 1.0: out.append(["Đan sư hồi cho người dưới 30% máu", "×%d" % int(m.low_hp_heal_mult)])
	if m.revive_first > 0.0: out.append(["Hồi sinh đệ tử đầu tiên / đợt", "%d%%" % int(m.revive_first * 100)])
	for s in m.sect_stats:
		for st in m.sect_stats[s]:
			var v: float = m.sect_stats[s][st]
			var txt := "+%d%%" % roundi(v * 100) if st in ["slow", "dr"] else ("+%d%%" % roundi(v) if st == "aspd_pct" else (("+%.1f" % v).replace(".", ",") if st == "range" else ("+%d/s" % roundi(v) if st == "heal" else "+%d" % roundi(v))))
			out.append(["%s %s" % [STAT_LABEL.get(st, st), SECT_NAME.get(s, s)], txt])
	for st in m.all_stats:
		var lab: String = {"hp": "Máu mọi đệ tử", "hp_pct": "Máu mọi đệ tử", "atk_pct": "Sát thương mọi đệ tử"}.get(st, st)
		out.append([lab, ("+%d%%" if st.ends_with("_pct") else "+%d") % roundi(m.all_stats[st])])
	if m.khac_add: out.append(["Sát thương đòn khắc hành", "+%d%%" % roundi(m.khac_add * 100)])
	if m.khac_burst: out.append(["Nổ khi hạ yêu bằng đòn khắc", "%d sát thương" % int(m.khac_burst)])
	if not m.passives_unlocked.is_empty(): out.append(["Bị động mới đã mở", "%d" % m.passives_unlocked.size()])
	if m.offer_add: out.append(["Lựa chọn khi Trúc Cơ", "+%d" % m.offer_add])
	if m.dao_van_per_run: out.append(["Đạo Vận mỗi ván", "+%d" % m.dao_van_per_run])
	if m.dao_van_per_ket_dan: out.append(["Đạo Vận mỗi Kết Đan", "+%d" % m.dao_van_per_ket_dan])
	var choice_names := {"cai_menh": "Nghịch Thiên Cải Mệnh", "tu_linh": "Tụ Linh", "thien_co": "Thiên Cơ", "co_duyen": "Cơ Duyên", "di_tuong": "Dị Tượng",
		"respin_row": "Cải vận đổi cả hành viền", "favored_sect": "Chọn môn ưu tiên", "preview_col": "Xem trước trung cung", "hold_col": "Giữ trung cung",
		"first_refresh_free": "Làm mới đầu trận miễn phí", "shop_hold": "Ký gửi hàng", "sell_pill": "Bán đan", "shop_unit_khac": "Đệ tử bán khắc yêu",
		"boss_free_rare": "Món hiếm miễn phí sau boss", "choose_starter_sect": "Chọn môn khởi đầu", "change_element": "Đổi linh căn",
		"truyen_cong": "Truyền Công", "offer_reroll": "Rút lại bảng chọn", "cross_merge_two": "Hợp khác môn học 2 bị động"}
	for key in m.get("sects_unlocked",[]):
		out.append(["Mở " + SECT_NAME[key],"✓"])
	for talent in m.get("talent_names", []):
		out.append([talent, "✓"])
	for f in BOOL_FLAGS:
		if m[f]:
			out.append([choice_names[f], "✓"])
	return out
