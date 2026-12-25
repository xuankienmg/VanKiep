extends RefCounted
## Ngã rẽ lộ trình: đọc data/routes.json. Hàm thuần, không giữ trạng thái ván (Game.waves, routes_taken).
## Đợt của đường viết như VK.WAVES: nhóm [loài, số gốc, pha].

const Txt = preload("res://scripts/text.gd")
const PATH := "res://data/routes.json"

static var _legs: Array = []


static func legs() -> Array:
	if _legs.is_empty():
		_legs = JSON.parse_string(FileAccess.get_file_as_string(PATH)).legs
		for leg in _legs:
			for r in leg.routes:
				for wave in r.waves:
					for g in wave:
						for i in range(1, g.size()):
							g[i] = int(g[i]) # JSON đọc số thành float
	return _legs


## Chặng bắt đầu ở đợt wave; -1 = không có.
static func leg_at(wave: int) -> int:
	for i in legs().size():
		if int(legs()[i].from) == wave:
			return i
	return -1


## Chặng có đợt cuối là wave; -1 = không có.
static func leg_ending(wave: int) -> int:
	for i in legs().size():
		if int(legs()[i].to) == wave:
			return i
	return -1


static func options(leg: int) -> Array:
	return [] if leg < 0 else legs()[leg].routes.map(func(r): return String(r.id))


## Chặng chứa đường id; -1 = không có.
static func leg_of(id: String) -> int:
	for i in legs().size():
		if options(i).has(id):
			return i
	return -1


static func has(id: String) -> bool:
	return leg_of(id) >= 0


static func route(id: String) -> Dictionary:
	return legs()[leg_of(id)].routes.filter(func(r): return r.id == id)[0]


## Bản sao danh sách đợt, các đợt của chặng thay bằng đường id.
static func with_route(waves: Array, id: String) -> Array:
	var out := waves.duplicate(true)
	var from := int(legs()[leg_of(id)].from)
	var own: Array = route(id).waves
	for i in own.size():
		out[from - 1 + i] = own[i].duplicate(true)
	return out


static func title(id: String) -> String:
	return Txt.t("name.route." + id)


static func desc(id: String) -> String:
	return Txt.t("route." + id)
