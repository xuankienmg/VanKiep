extends RefCounted
## Tiến trình giữa các ván: Đạo Vận + cây kĩ năng Tông Môn Truyền Thừa (đọc từ data/skill_tree.json).

const TREE_PATH := "res://data/skill_tree.json"
const SAVE_PATH := "user://profile.json"
const ROOT := "goc"

var tree: Dictionary = {}
var nodes: Dictionary = {} # id -> node
var regions: Dictionary = {} # id -> region
var dao_van := 7 # vốn khởi đầu để thử cây
var owned: Array = [ROOT]
## id -> số Đạo Vận đã trả lúc mở nút; dùng để hoàn đúng khi cây đổi phiên bản.
var paid: Dictionary = {}
## Thông báo hoàn điểm khi nạp hồ sơ (cây đổi phiên bản); màn chính hiện một lần rồi xoá.
var refund_notes: Array = []
var save_path := SAVE_PATH


func _init(path := SAVE_PATH) -> void:
	save_path = path
	var f := FileAccess.open(TREE_PATH, FileAccess.READ)
	tree = JSON.parse_string(f.get_as_text())
	for n in tree.nodes:
		nodes[n.id] = n
	for r in tree.regions:
		regions[r.id] = r
	load_profile()


func load_profile() -> void:
	if save_path == "" or not FileAccess.file_exists(save_path):
		return
	var d = JSON.parse_string(FileAccess.open(save_path, FileAccess.READ).get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		return
	dao_van = int(d.get("dao_van", dao_van))
	# Giá đã trả cho từng nút. Hồ sơ cũ chưa có "paid": coi như đã trả đúng giá hiện tại.
	var old_paid: Dictionary = d.get("paid", {}) if typeof(d.get("paid")) == TYPE_DICTIONARY else {}
	owned = [ROOT]
	paid = {}
	var changed := false
	for id in d.get("owned", []):
		if id == ROOT or owned.has(id):
			continue
		var p := int(old_paid.get(id, nodes[id].cost if nodes.has(id) else 0))
		if not nodes.has(id):
			_refund(id, p, "đã bị xoá khỏi cây")
			changed = true
		elif p != int(nodes[id].cost):
			_refund(id, p, "đổi giá %d → %d" % [p, int(nodes[id].cost)])
			changed = true
		else:
			owned.append(id)
			paid[id] = p
	# Nút mất điều kiện mở (nút yêu cầu bị xoá/hoàn): hoàn lặp tới khi ổn định.
	var again := true
	while again:
		again = false
		for id in owned.duplicate():
			if id != ROOT and not reqs_met(id):
				owned.erase(id)
				_refund(id, int(paid[id]), "không còn đủ điều kiện mở")
				paid.erase(id)
				changed = true
				again = true
	if changed:
		save_profile()


## Hoàn Đạo Vận cho một nút không còn hợp lệ và ghi thông báo cho người chơi.
func _refund(id: String, amount: int, why: String) -> void:
	dao_van += amount
	var name: String = nodes[id].name if nodes.has(id) else id
	refund_notes.append("%s (%s): hoàn %d Đạo Vận" % [name, why, amount])


func save_profile() -> void:
	if save_path == "":
		return
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"dao_van": dao_van, "owned": owned, "paid": paid}))


func is_owned(id: String) -> bool:
	return owned.has(id)


func reqs_met(id: String) -> bool:
	var r: Dictionary = nodes[id].requires
	if r.has("all"):
		for x in r.all:
			if not owned.has(x):
				return false
		return true
	if r.has("any"):
		for x in r.any:
			if owned.has(x):
				return true
		return false
	return true


func state(id: String) -> String:
	if owned.has(id):
		return "owned"
	return "avail" if reqs_met(id) else "locked"


func can_unlock(id: String) -> bool:
	return not owned.has(id) and reqs_met(id) and dao_van >= int(nodes[id].cost)


func unlock(id: String) -> bool:
	if not can_unlock(id):
		return false
	dao_van -= int(nodes[id].cost)
	owned.append(id)
	paid[id] = int(nodes[id].cost)
	save_profile()
	return true


func spent() -> int:
	var s := 0
	for id in owned:
		s += int(nodes[id].cost)
	return s


func reset_tree() -> void:
	dao_van += spent()
	owned = [ROOT]
	paid = {}
	save_profile()


func add_dao_van(n: int) -> void:
	dao_van += n
	save_profile()


## Gộp hiệu ứng của mọi nút đã mở thành bộ modifier cho một ván.
func mods() -> Dictionary:
	var m := {
		"start_stones": 0, "cap_stones": 0, "start_veins": 0, "cap_veins": 0,
		"tap_weight": 0, "first_spin_free": false, "wave_first_spin_discount_pct": 0, "choose_starter_el": false,
		"merge_bonus_first": 0, "start_unit": 0, "start_items": [], "start_relic": 0,
		"block_first_leak": false, "the_hp": 0.0, "dan_heal": 0.0, "kiem_dmg": 0.0, "loi_slow": 0.0,
		"low_hp_heal_mult": 1.0, "revive_first": 0.0, "khac_add": 0.0, "khac_burst": 0.0,
	}
	for id in owned:
		for e in nodes[id].effects:
			match e.type:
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
					match e.sect + "." + e.stat:
						"the.hp": m.the_hp += float(e.add)
						"dan.heal": m.dan_heal += float(e.add)
						"kiem.dmg": m.kiem_dmg += float(e.add)
						"loi.slow": m.loi_slow += float(e.add)
				"rule.flag":
					match e.flag:
						"choose_starter_element": m.choose_starter_el = true
						"block_first_leak": m.block_first_leak = true
						"low_hp_heal_mult": m.low_hp_heal_mult = maxf(m.low_hp_heal_mult, float(e.mul))
						"revive_first_fallen": m.revive_first = maxf(m.revive_first, float(e.hp_pct))
						"khac_kill_burst": m.khac_burst += float(e.dmg)
	m.khac_add = minf(m.khac_add, 0.3) # trần: hệ số khắc tối đa 1,6
	return m


## Dòng tóm tắt "Áp dụng cho ván kế", gộp theo hiệu ứng.
func summary() -> Array:
	var m := mods()
	var out := []
	if m.start_stones: out.append(["Linh thạch khởi đầu", "+%d" % m.start_stones])
	if m.cap_stones: out.append(["Giới hạn linh thạch", "+%d" % m.cap_stones])
	if m.tap_weight: out.append(["Trọng số Tạp khí", "%d" % m.tap_weight])
	if m.first_spin_free: out.append(["Khai quẻ đầu miễn phí", "✓"])
	if m.wave_first_spin_discount_pct: out.append(["Lần khai quẻ đầu mỗi đợt", "−%d%%" % m.wave_first_spin_discount_pct])
	if m.choose_starter_el: out.append(["Đệ tử đầu tiên mang linh căn khắc yêu đợt 1", "✓"])
	if m.merge_bonus_first: out.append(["Hợp thành đầu tiên", "+%d tu vi" % m.merge_bonus_first])
	if m.start_unit: out.append(["Đệ tử khởi đầu", "+%d" % m.start_unit])
	if not m.start_items.is_empty(): out.append(["Túi đan khởi đầu", "+%d" % m.start_items.size()])
	if m.start_veins: out.append(["Linh mạch khởi đầu & tối đa", "+%d" % m.start_veins])
	if m.block_first_leak: out.append(["Lần thua trận đầu chỉ mất nửa máu", "✓"])
	if m.the_hp: out.append(["HP Thể tu", "+%d" % int(m.the_hp)])
	if m.start_relic: out.append(["Pháp bảo khởi đầu", "+%d" % m.start_relic])
	if m.dan_heal: out.append(["Hồi máu Đan sư", "+%d/s" % int(m.dan_heal)])
	if m.low_hp_heal_mult > 1.0: out.append(["Hồi máu khi dưới 30% HP", "×%d" % int(m.low_hp_heal_mult)])
	if m.revive_first > 0.0: out.append(["Hồi sinh đệ tử đầu tiên / đợt", "%d%%" % int(m.revive_first * 100)])
	if m.kiem_dmg: out.append(["Sát thương Kiếm tu", "+%d" % int(m.kiem_dmg)])
	if m.khac_add: out.append(["Hệ số khắc", "+%.2f" % m.khac_add])
	if m.loi_slow: out.append(["Làm chậm Lôi phù", "+%d%%" % int(m.loi_slow * 100)])
	if m.khac_burst: out.append(["Nổ khi hạ bằng đòn khắc", "%d" % int(m.khac_burst)])
	return out
