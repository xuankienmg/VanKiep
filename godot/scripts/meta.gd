extends RefCounted
## Tiến trình giữa các ván: Đạo Vận + cây kĩ năng Tông Môn Truyền Thừa (đọc từ data/skill_tree.json).

const TreeEffects = preload("res://scripts/tree_effects.gd")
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
var presets: Dictionary = {}
var target := ""
var peak := 0
var way := ""
var trials := []
var variant := false
var ultimate := false
const Paths = preload("res://scripts/paths.gd")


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
	if typeof(d.get("presets")) == TYPE_DICTIONARY:
		presets = d.presets
	target = str(d.get("target", ""))
	if not nodes.has(target) or is_soon(target):
		target = ""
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
		elif is_soon(id):
			_refund(id, p, "chưa mở bán")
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
	peak = clampi(maxi(int(d.get("peak",0)), owned.size()-1),0,nodes.size()-1)
	way = str(d.get("way",""))
	variant = d.get("variant",false) == true
	ultimate = d.get("ultimate",false) == true
	if typeof(d.get("trials")) == TYPE_ARRAY:
		trials = d.trials
	_sync_choices()
	if changed:
		save_profile()


## Hoàn Đạo Vận cho một nút không còn hợp lệ và ghi thông báo cho người chơi.
func _refund(id: String, amount: int, why: String) -> void:
	dao_van += amount
	var name: String = nodes[id].name if nodes.has(id) else id
	refund_notes.append("%s (%s): hoàn %d Đạo Vận" % [name, why, amount])


func _sync_choices() -> void:
	peak = maxi(peak,owned.size()-1)
	var options := run_mods()
	variant = options.variant
	ultimate = options.ultimate
	way = options.way
	trials = options.trials.keys()


func run_mods() -> Dictionary:
	return Paths.configure(self,way,trials,variant,ultimate)


func save_profile() -> void:
	_sync_choices()
	if save_path == "":
		return
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"dao_van": dao_van, "owned": owned, "paid": paid, "presets": presets, "target": target, "peak": peak, "way":way, "trials":trials, "ultimate":ultimate, "variant":variant}))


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


func is_soon(id: String) -> bool:
	return bool(nodes[id].get("coming_soon", false))


func state(id: String) -> String:
	if owned.has(id):
		return "owned"
	if is_soon(id):
		return "soon"
	return "avail" if reqs_met(id) else "locked"


func can_unlock(id: String) -> bool:
	return not owned.has(id) and not is_soon(id) and reqs_met(id) and dao_van >= int(nodes[id].cost)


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


## Gộp hiệu ứng của mọi nút đã mở thành bộ modifier cho một ván (xem tree_effects.gd).
func mods() -> Dictionary:
	return TreeEffects.mods(tree, owned)


## Dòng tóm tắt "Áp dụng cho ván kế".
func summary() -> Array:
	return TreeEffects.summary(mods())


# Mỗi phương án lưu các cạnh thực sự cần đi. Ghép trước khi tính giá
# để hai điều kiện cùng dùng một tiền đề chỉ trả tiền một lần.
func _paths(id: String) -> Array:
	var req: Dictionary = nodes[id].requires
	var options: Array = req.get("all", req.get("any", []))
	if options.is_empty():
		return [{id: []}]
	if req.has("any"):
		var alternatives := []
		for parent in options:
			if is_owned(id) and not is_owned(parent):
				continue
			for path in _paths(parent):
				path[id] = [parent]
				alternatives.append(path)
		return alternatives
	var combinations := [{id: options}]
	for parent in options:
		var merged := []
		for path in _paths(parent):
			for existing in combinations:
				merged.append(existing.merged(path))
		combinations = merged
	return combinations


func route(id: String) -> Dictionary:
	var best := {"cost": -1, "edges": {}}
	if is_soon(id):
		return best
	for path in _paths(id):
		var cost := 0
		for key in path:
			if not is_owned(key):
				cost += int(nodes[key].cost)
		if best.cost < 0 or cost < best.cost:
			best = {"cost": cost, "edges": path}
	return best


func can_refund(id: String) -> bool:
	if id == ROOT or not is_owned(id):
		return false
	for other in owned:
		var req: Dictionary = nodes[other].requires
		if id in req.get("all", []):
			return false
		if id in req.get("any", []) and not req.any.any(func(x): return x != id and is_owned(x)):
			return false
	return true


func refund_node(id: String) -> bool:
	if not can_refund(id):
		return false
	dao_van += int(paid.get(id, nodes[id].cost))
	paid.erase(id)
	owned.erase(id)
	save_profile()
	return true


func store_preset(slot: String) -> void:
	presets[slot] = owned.duplicate()
	save_profile()


# Kiểm tra toàn bộ cấu hình trước khi thay đổi hồ sơ.
func apply_preset(slot: String) -> bool:
	var ids = presets.get(slot)
	if typeof(ids) != TYPE_ARRAY or not ids.has(ROOT):
		return false
	var budget := dao_van + spent()
	var prices := {}
	for id in ids:
		if id == ROOT:
			continue
		if not nodes.has(id) or is_soon(id) or prices.has(id):
			return false
		var req: Dictionary = nodes[id].requires
		if not req.get("all", []).all(func(x): return ids.has(x)):
			return false
		if req.has("any") and not req.any.any(func(x): return ids.has(x)):
			return false
		prices[id] = int(nodes[id].cost)
		budget -= prices[id]
	if budget < 0:
		return false
	paid = prices
	owned = ids.duplicate()
	dao_van = budget
	save_profile()
	return true
