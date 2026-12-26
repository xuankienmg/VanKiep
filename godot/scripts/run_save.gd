extends RefCounted
## Lưu / nạp ván đang dở (user://profile_run.dat). Thuần logic, không Node.
## Chỉ lưu ở pha chuẩn bị / chọn cổ vật: trận tất định, tắt game giữa trận thì mở lại ở pha chuẩn bị của đợt đó.
## Tự lấy mọi biến của Game, Shop, Relics nên thêm biến trạng thái mới không cần sửa file này.

const VK = preload("res://scripts/data.gd")
const Game = preload("res://scripts/game.gd")
const Shop = preload("res://scripts/shop.gd")
const Routes = preload("res://scripts/routes.gd")

## Tăng khi đổi ý nghĩa / cấu trúc dữ liệu ván: bản lưu cũ bị bỏ qua.
const VERSION := 4
const RNG_KEY := "__rng"


static func pack(g) -> PackedByteArray:
	return var_to_bytes({"v": VERSION, "seed": g.seed_val, "mods": g.mods,
		"game": _vars(g), "shop": _vars(g.shop), "relics": _vars(g.shop.relics)})


## Ván dựng lại từ dữ liệu lưu; null nếu hỏng, khác phiên bản hoặc nhắc tới thứ không còn trong game.
static func unpack(bytes: PackedByteArray):
	if bytes.size() < 8:
		return null
	var d = bytes_to_var(bytes)
	if typeof(d) != TYPE_DICTIONARY or d.get("v") != VERSION:
		return null
	for k in ["mods", "game", "shop", "relics"]:
		if typeof(d.get(k)) != TYPE_DICTIONARY:
			return null
	if not _known(d):
		return null
	for m in [d.mods, d.game.get("mods", {})]: # nút Định Quẻ cũ nay là Hoán Cung (2026-12-26): ván lưu trước đó vẫn dùng được
		if m.get("hold_col", false):
			m.swap_cell = true
	var g = Game.new(int(d.seed), d.mods)
	_restore(g, d.game)
	for u in g.units:
		if u.get("shiny", false):
			u.q = 3
	_restore(g.shop, d.shop)
	_restore(g.shop.relics, d.relics)
	g.shop.mods = g.mods # Game và Shop dùng chung một bộ modifier
	return g


## Ghi qua file tạm rồi đổi tên: tắt máy giữa chừng không làm hỏng bản lưu cũ.
static func write(path: String, g) -> void:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Không lưu được ván: " + path)
		return
	f.store_buffer(pack(g))
	f.close()
	DirAccess.rename_absolute(tmp, path)


static func read(path: String):
	return unpack(FileAccess.get_file_as_bytes(path)) if FileAccess.file_exists(path) else null


static func erase(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


static func _vars(o: Object) -> Dictionary:
	var out := {}
	for p in o.get_property_list():
		if not (p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var x = o.get(p.name)
		if x is RandomNumberGenerator:
			out[p.name] = {RNG_KEY: [x.seed, x.state]}
		elif typeof(x) != TYPE_OBJECT: # shop, relics lưu riêng; cur_battle không lưu
			out[p.name] = x
	return out


static func _restore(o: Object, vars: Dictionary) -> void:
	for k in vars:
		var x = vars[k]
		if x is Dictionary and x.has(RNG_KEY):
			var r = o.get(k)
			if r is RandomNumberGenerator:
				r.seed = x[RNG_KEY][0]
				r.state = x[RNG_KEY][1]
		else:
			o.set(k, x)


## Mọi đường, môn, bị động, tuyệt kĩ, món trong bản lưu còn tồn tại trong dữ liệu game.
static func _known(d: Dictionary) -> bool:
	for id in d.game.get("route_offer", []) + d.game.get("routes_taken", {}).values():
		if not Routes.has(id):
			return false
	for u in d.game.get("units", []):
		if not VK.SECT.has(u.sect) or not VK.ACTIVES.has(u.tk) or not VK.PASSIVES.has_all(u.skills.keys()):
			return false
	var ids: Array = d.relics.get("owned", []) + d.shop.get("relic_offer", [])
	for shelf in ["slots", "merch", "bag", "active"]:
		for s in d.shop.get(shelf, []):
			ids.append(s.id)
	return Shop.items().has_all(ids)
