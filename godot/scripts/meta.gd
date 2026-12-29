extends RefCounted
## Tiến trình giữa các ván: Đạo Vận + cây kĩ năng Tông Môn Truyền Thừa (đọc từ data/skill_tree.json).

const Txt = preload("res://scripts/text.gd")
const VK = preload("res://scripts/data.gd")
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
var relic_pairs_seen: Array = []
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


## Mô tả nút cây n (locale/vi.po, khoá tree.<id>; kiếp nạn = luật trial.<id> + câu thưởng Đạo Vận). "" nếu không có.
static func node_desc(n: Dictionary) -> String:
	if n.has("trial"):
		return Txt.t("trial." + n.id) + " " + Txt.t("trial.reward", {"pct": int(n.trial)})
	return Txt.opt("tree." + n.id)


## Tên nút cây. Nút mở bị động ghép "Truyền: <tên bị động>".
static func node_name(n: Dictionary) -> String:
	var pid := unlock_passive(n)
	return Txt.t("name.node_unlock", {"skill": VK.passive_name(pid)}) if pid != "" else Txt.t("name.node." + n.id)


## Tên ngắn dưới nút trên cây (nút mở bị động chỉ ghi tên bị động).
static func node_caption(n: Dictionary) -> String:
	var pid := unlock_passive(n)
	return VK.passive_name(pid) if pid != "" else node_name(n)


## Id bị động mà nút n mở ("" nếu nút không mở bị động).
static func unlock_passive(n: Dictionary) -> String:
	for e in n.get("effects", []):
		if e.get("type", "") == "passive.unlock":
			return String(e.passive)
	return ""


static func region_name(id: String) -> String:
	return Txt.t("name.region." + id)


static func region_desc(id: String) -> String:
	return Txt.opt("tree_region." + id)


## Nội dung một file hồ sơ; null nếu không có hoặc hỏng.
static func _parse(path: String):
	if not FileAccess.file_exists(path):
		return null
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if typeof(d) == TYPE_DICTIONARY else null


## Hồ sơ đã lưu. File chính hỏng thì lấy bản sao lưu .bak; mất file chính mà còn .tmp là tắt máy đúng lúc đổi tên.
## Chỉ còn .bak = người chơi tự xoá profile.json để chơi lại từ đầu.
func _read_profile():
	if save_path == "":
		return null
	if not FileAccess.file_exists(save_path):
		return _parse(save_path + ".tmp")
	var d = _parse(save_path)
	if d == null:
		push_warning("Hồ sơ hỏng, dùng bản sao lưu: " + save_path)
		d = _parse(save_path + ".bak")
	return d


func load_profile() -> void:
	var d = _read_profile()
	if d == null:
		return
	if typeof(d.get("presets")) == TYPE_DICTIONARY:
		presets = d.presets
	if d.get("relic_pairs_seen") is Array:
		relic_pairs_seen = d.relic_pairs_seen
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
			_refund(id, p, Txt.t("ui.refund.removed"))
			changed = true
		elif is_soon(id):
			_refund(id, p, Txt.t("ui.refund.soon"))
			changed = true
		elif p != int(nodes[id].cost):
			_refund(id, p, Txt.t("ui.refund.price", {"old": int(p), "new": int(nodes[id].cost)}))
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
				_refund(id, int(paid[id]), Txt.t("ui.refund.blocked"))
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
	var name: String = node_name(nodes[id]) if nodes.has(id) else id
	refund_notes.append(Txt.t("ui.refund.note", {"node": name, "reason": why, "n": amount}))


func _sync_choices() -> void:
	peak = maxi(peak,owned.size()-1)
	var options := run_mods()
	variant = options.variant
	ultimate = options.ultimate
	way = options.way
	trials = options.trials.keys()


func run_mods() -> Dictionary:
	return Paths.configure(self,way,trials,variant,ultimate)


func discover_pair(id: String) -> void:
	if not relic_pairs_seen.has(id):
		relic_pairs_seen.append(id)
		save_profile()


## Ghi qua file tạm rồi đổi tên, giữ bản trước ở .bak: tắt máy giữa chừng không mất tiến trình.
func save_profile() -> void:
	_sync_choices()
	if save_path == "":
		return
	var tmp := save_path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Không lưu được hồ sơ: " + save_path)
		return
	f.store_string(JSON.stringify({"dao_van": dao_van, "owned": owned, "paid": paid, "presets": presets, "target": target, "peak": peak, "way":way, "trials":trials, "ultimate":ultimate, "variant":variant, "relic_pairs_seen":relic_pairs_seen}))
	var err := f.get_error()
	f.close()
	if err != OK: # vd đầy ổ đĩa: giữ nguyên hồ sơ cũ
		push_warning("Không lưu được hồ sơ: " + save_path)
		return
	if _parse(save_path) != null:
		DirAccess.copy_absolute(save_path, save_path + ".bak")
	if DirAccess.rename_absolute(tmp, save_path) != OK:
		push_warning("Không lưu được hồ sơ: " + save_path)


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
	if not nodes.has(id) or is_soon(id):
		return []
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
	if not nodes.has(id) or is_soon(id):
		return best
	for path in _paths(id):
		var cost := 0
		for key in path:
			if not is_owned(key):
				cost += int(nodes[key].cost)
		if best.cost < 0 or cost < best.cost:
			best = {"cost": cost, "edges": path}
	return best


func can_unlock_route(id: String) -> bool:
	var cost := int(route(id).cost)
	return not is_owned(id) and cost >= 0 and cost <= dao_van


## Tính lại lúc bấm, chỉ trừ điểm và lưu một lần cho toàn bộ lộ trình.
func unlock_route(id: String) -> bool:
	var plan := route(id)
	if is_owned(id) or plan.cost < 0 or plan.cost > dao_van:
		return false
	for key in plan.edges:
		if not is_owned(key):
			owned.append(key)
			paid[key] = int(nodes[key].cost)
	dao_van -= int(plan.cost)
	if is_owned(target):
		target = ""
	save_profile()
	return true
