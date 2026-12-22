extends RefCounted
## Dữ liệu cho wiki người chơi (wiki/): hàm thuần đọc dữ liệu tĩnh của game, không tạo Game/Battle.
## Ảnh: mỗi hàm ghi vào `images` (đường đích "img/..png" → {path, region}) để export_wiki.gd cắt/ghi file.

const VK = preload("res://scripts/data.gd")
const Game = preload("res://scripts/game.gd")
const Passives = preload("res://scripts/passives.gd")
const Actives = preload("res://scripts/actives.gd")
const UiPlay = preload("res://scripts/ui/ui_play.gd")

static var images := {}


## Chuỗi rỗng / thiếu → null (spec: trường chưa có dữ liệu để null).
static func _nz(v) -> Variant:
	if v == null or (v is String and v == ""):
		return null
	return v


static func hex(c: Color) -> String:
	return "#" + c.to_html(false)


## Đăng ký ảnh nguồn `path` (có thể kèm vùng cắt) cho đích `dst`; trả dst, hoặc null nếu nguồn không có.
static func _img(dst: String, path: String, region := Rect2()) -> Variant:
	if path == "" or not ResourceLoader.exists(path):
		return null
	var r = null if region.size == Vector2.ZERO else [region.position.x, region.position.y, region.size.x, region.size.y]
	images[dst] = {"path": path, "region": r}
	return dst


## Ảnh chibi nếu có, không thì bản gốc.
static func _sprite(path: String) -> String:
	var c: String = VK.chibi_path(path)
	return c if c != "" and ResourceLoader.exists(c) else path


static func _tex_img(dst: String, t: Texture2D) -> Variant:
	if t == null:
		return null
	if t is AtlasTexture:
		return _img(dst, t.atlas.resource_path, t.region)
	return _img(dst, t.resource_path)


static func elements() -> Dictionary:
	var list := []
	var mult := {}
	for el in VK.ELS:
		list.append({"id": el, "color": hex(VK.EL_COLOR[el]), "khac": VK.KHAC[el], "bi_khac": VK.counter_of(el)})
		mult[el] = {}
		for t in VK.ELS:
			mult[el][t] = snappedf(VK.mult(el, t), 0.01)
	return {"list": list, "mult": mult}


static func quality() -> Array:
	var out := []
	for i in VK.QUALITY.size():
		var q: Dictionary = VK.QUALITY[i]
		out.append({"id": i, "name": q.name, "color": hex(q.color), "mult": Game.Q_MULT[i]})
	return out


static func sects() -> Array:
	var out := []
	for k in VK.SECT_KEYS:
		var s: Dictionary = VK.SECT[k]
		out.append({
			"id": k, "name": s.name, "short": s.short, "base": VK.BASE_SECTS.has(k),
			"hp": s.hp, "dmg": s.dmg, "aspd": s.aspd, "range": s.range,
			"img": _img("img/sects/%s.png" % k, _sprite(s.sprite)),
			"portrait": _img("img/sects/%s_portrait.png" % k, s.portrait),
			"actives": Actives.pool(k), "ults": VK.SECT_ULTS[k],
			"passives_lk": VK.pool(k, "luyen_khi", VK.PASSIVES.keys()),
			"passives_tc": VK.pool(k, "truc_co_mon", VK.PASSIVES.keys()),
		})
	return out


static func actives() -> Array:
	var out := []
	for id in VK.ACTIVES:
		var a: Dictionary = VK.ACTIVES[id]
		out.append({
			"id": id, "name": a.name, "sect": a.sect, "cd": a.cd, "first": a.first,
			"text": Actives.text(id, VK.SKILL_BASE_LV), # mức Luyện Khí (kĩ năng không còn cấp riêng)
			"hoa_name": VK.TK_HOA[id].name, "hoa_text": Actives.hoa_text(id, VK.SKILL_BASE_LV),
		})
	return out


static func passives() -> Array:
	var out := []
	for id in VK.PASSIVES:
		var p: Dictionary = VK.PASSIVES[id]
		out.append({
			"id": id, "name": p.name, "sect": _nz(p.get("sect")), "tier": p.tier,
			"unlock": _nz(p.get("unlock")), "text": Passives.summary(id, Passives.realm_lv(0), true),
			"icon": _tex_img("img/passives/%s.png" % id.replace(".", "_"), Passives.icon(id)),
		})
	return out


static func ults() -> Array:
	var out := []
	for id in VK.ULTS:
		var u: Dictionary = VK.ULTS[id]
		out.append({"id": id, "name": u.name, "sect": u.sect, "desc": u.desc,
			"default": VK.SECT_ULTS[u.sect][0] == id})
	return out


const ROLE_NAME := {"khien": "Khiên", "chu_luc": "Chủ lực", "ho_tro": "Hỗ trợ", "bao": "Tự bạo", "nhanh": "Nhanh", "rinh": "Rình", "boss": "Boss"}


static func enemies() -> Array:
	var out := []
	for k in VK.ENEMY:
		var e: Dictionary = VK.ENEMY[k]
		var waves := []
		for w in range(1, Game.WAVE_COUNT + 1):
			if VK.WAVES[w - 1].any(func(g): return g[0] == k):
				waves.append(w)
		out.append({
			"id": k, "name": e.n, "boss": VK.is_boss(k), "role": ROLE_NAME.get(VK.enemy_role(k), ""),
			"hp": e.hp, "dmg": e.dmg, "aspd": e.aspd, "range": e.range, "speed": e.sp,
			"desc": _nz(e.get("desc")), "waves": waves,
			"img": _img("img/enemies/%s.png" % k, _sprite(VK.enemy_tex(k))),
		})
	return out


static func waves() -> Dictionary:
	var list := []
	var boss_waves: Array = VK.boss_waves()
	for w in range(1, Game.WAVE_COUNT + 1):
		var groups := []
		for g in VK.WAVES[w - 1]:
			groups.append({"type": g[0], "name": VK.ENEMY[g[0]].n, "el": g[1], "n": VK.group_count(g, w),
				"phase": VK.group_phase(g), "boss": VK.is_boss(g[0])})
		var sc: Vector2 = VK.wave_scale(w)
		list.append({"wave": w, "boss": boss_waves.has(w), "groups": groups,
			"hp_k": snappedf(sc.x, 0.01), "dmg_k": snappedf(sc.y, 0.01)})
	return {"count": Game.WAVE_COUNT, "list": list}


const KIND_NAME := {"co_vat": "Cổ vật", "bua": "Bùa", "dan": "Đan dược", "de_tu": "Đệ tử"}
const RARITY_NAME := {"thuong": "Thường", "hiem": "Hiếm"}


static func items() -> Array:
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
	var rj = JSON.parse_string(FileAccess.get_file_as_string("res://data/relics.json"))
	var out := []
	for it in j.items + rj.relics:
		var icon = null
		var idx: int = UiPlay.SHOP_ART_IDS.find(it.id)
		if UiPlay.RELIC_ICONS.has(it.id):
			var art: Array = UiPlay.RELIC_ICONS[it.id]
			icon = _img("img/items/%s.png" % it.id, art[0].resource_path, art[1])
		elif UiPlay.BREAK_PILL_ART.has(it.id):
			icon = _img("img/items/%s.png" % it.id, UiPlay.BREAK_PILL_ART[it.id].resource_path)
		elif idx >= 0:
			var col: int = idx % 5
			var row: int = floori(idx / 5.0)
			var r := Rect2(UiPlay.SHOP_ART_X[col], UiPlay.SHOP_ART_Y[row],
				UiPlay.SHOP_ART_X[col + 1] - UiPlay.SHOP_ART_X[col], UiPlay.SHOP_ART_Y[row + 1] - UiPlay.SHOP_ART_Y[row])
			icon = _img("img/items/%s.png" % it.id, UiPlay.SHOP_ART.resource_path, r)
		out.append({"id": it.id, "name": it.name, "kind": KIND_NAME.get(it.kind, it.kind),
			"rarity": VK.RELIC_TIER[int(it.tier)].name if it.kind == "co_vat" else RARITY_NAME.get(it.rarity, it.rarity), "price": it.price, "desc": _nz(it.get("desc")), "icon": icon})
	return out


static func skill_tree() -> Dictionary:
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/skill_tree.json"))
	var nodes := []
	for n in j.nodes:
		nodes.append({"id": n.id, "name": n.name, "region": n.region, "tier": _nz(n.get("tier")), "cost": n.get("cost", 0),
			"desc": _nz(n.get("desc")), "choice": n.get("kind", "") == "choice",
			"soon": n.get("coming_soon", false),
			"icon": _img("img/tree/%s.png" % n.icon, "res://assets/skills/%s.png" % n.icon) if n.has("icon") else null})
	return {"regions": j.regions, "nodes": nodes}


static func all() -> Dictionary:
	images = {}
	return {
		"elements": elements(), "quality": quality(), "realms": VK.REALMS, "sects": sects(),
		"actives": actives(), "passives": passives(), "ults": ults(), "enemies": enemies(),
		"waves": waves(), "items": items(), "skill_tree": skill_tree(), "images": images,
	}
