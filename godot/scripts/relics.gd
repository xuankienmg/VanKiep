extends RefCounted
## Cổ vật: nạp data/relics.json, giữ cổ vật đang sở hữu trong ván, gộp hiệu ứng. Thuần logic.
## Mọi món ở đây có kind "co_vat" và tier 0..4 (VK.RELIC_TIER). Shop.item(id) tra được cả các món này.

const PATH := "res://data/relics.json"

static var _all: Dictionary = {}

## id cổ vật theo thứ tự nhận (không trùng).
var owned: Array = []


static func all() -> Dictionary:
	if _all.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		for it in j.relics:
			_all[it.id] = it
	return _all


static func relic(id: String) -> Dictionary:
	return all()[id]


## Môn của cổ vật (chỉ có ích cho môn đó); "" = dùng chung.
static func sect_of(id: String) -> String:
	return String(relic(id).get("sect", ""))


static func tier_of(id: String) -> int:
	return int(relic(id).tier)


## Các id cổ vật phẩm t.
static func ids_of_tier(t: int) -> Array:
	return all().keys().filter(func(id): return int(all()[id].tier) == t)


func has(id: String) -> bool:
	return owned.has(id)


func add(id: String) -> void:
	if not owned.has(id):
		owned.append(id)


## Tổng stat từ cổ vật đang có; luật sect như Shop.eff (rỗng = cả đội, có giá trị = chỉ môn đó).
func eff(stat: String, sect := "") -> float:
	var tot := 0.0
	for id in owned:
		for e in relic(id).effects:
			if e.stat != stat:
				continue
			var es: String = e.get("sect", "")
			if es == "" or es == sect:
				tot += float(e.value)
	return tot
