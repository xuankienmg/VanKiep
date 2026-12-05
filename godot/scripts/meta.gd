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
