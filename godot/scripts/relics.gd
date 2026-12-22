extends RefCounted
## Cổ vật: nạp data/relics.json, giữ cổ vật đang sở hữu trong ván, gộp hiệu ứng. Thuần logic.
## Mọi món ở đây có kind "co_vat" và tier 0..4 (VK.RELIC_TIER). Shop.item(id) tra được cả các món này.

const Txt = preload("res://scripts/text.gd")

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


signal pair_activated(id: String)

static var _pairs := {}
var _stats := {}


static func pairs() -> Dictionary:
	if _pairs.is_empty():
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/relic_pairs.json"))
		for p in data.pairs:
			_pairs[p.id] = p
	return _pairs


static func pair(id: String) -> Dictionary:
	return pairs()[id]


static func pair_name(id: String) -> String:
	return Txt.t("name.pair." + id)


## Mô tả cặp cộng hưởng (locale/vi.po, khoá relic_pair.<id>).
static func pair_desc(id: String) -> String:
	return Txt.t("relic_pair." + id)


static func pairs_of(id: String) -> Array:
	return pairs().values().filter(func(p): return p.a == id or p.b == id)


func active_pairs() -> Array:
	return pairs().values().filter(func(p): return has(p.a) and has(p.b))


func matches_owned(id: String) -> bool:
	return pairs_of(id).any(func(p): return has(p.b if p.a == id else p.a))


func add(id: String) -> Array:
	if has(id) or not all().has(id):
		return []
	owned.append(id)
	var active := active_pairs()
	var amp := 1.0
	for rid in owned:
		for e in relic(rid).effects:
			if e.stat == "relic_amp_pct":
				amp += float(e.value) / 100.0
	_stats.clear()
	for rid in owned:
		_accumulate(relic(rid).effects, amp)
	var unlocked := []
	for p in active:
		_accumulate(p.effects, 1.0)
		if id == p.a or id == p.b:
			unlocked.append(p.id)
	for pid in unlocked:
		pair_activated.emit(pid)
	return unlocked


func _accumulate(effects: Array, amp: float) -> void:
	for e in effects:
		var stat: String = e.stat
		var sect: String = e.get("sect", "")
		var value := float(e.value)
		if stat.ends_with("_pct") and stat != "relic_amp_pct":
			value *= amp
		if not _stats.has(stat):
			_stats[stat] = {}
		var by_sect: Dictionary = _stats[stat]
		var prev := float(by_sect.get(sect, 0))
		by_sect[sect] = minf(prev, value) if stat == "interest_per" and prev > 0 else prev + value


func eff(stat: String, sect := "") -> float:
	if not _stats.has(stat):
		return 0.0
	var values: Dictionary = _stats[stat]
	return float(values.get("", 0)) + (float(values.get(sect, 0)) if sect != "" else 0.0)
