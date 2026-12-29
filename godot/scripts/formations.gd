extends RefCounted
## Đọc vị trí lúc chuẩn bị. Mỗi thế chỉ tính một lần cho từng người dù nhiều nhóm giao nhau.
const Txt = preload("res://scripts/text.gd")
const ALIGN := 0.22
const PCT := {"line": 10.0, "triangle": 10.0, "square": 12.0, "four_sects": 12.0, "heart": 20.0, "wind": 10.0, "swords": 60.0} # hiệu quả gốc (%), battle.gd nhân với hệ số trong bonuses()


## Tên thế trận (khoá name.formation.<thế>).
static func title(key: String) -> String:
	return Txt.t("name.formation." + key)


## Hiệu quả của từng thế đang hoạt động, đã nhân hệ số cây / Bát Quái / Chân Truyền: {thế: câu}.
static func effects(field: Array, m: Dictionary, heir: int, focus: String) -> Dictionary:
	var out := {}
	for values in bonuses(field, m, heir, focus).values():
		for key in values:
			if PCT.has(key):
				out[key] = Txt.t("ui.formation." + key, {"n": Txt.num(snappedf(PCT[key] * float(values[key]), 0.1))})
	return out


static func _join(groups: Dictionary, key: String, ids: Array, recipients: Array = []) -> void:
	if not groups.has(key):
		groups[key] = {"members": {}, "targets": {}, "links": []}
	var group: Dictionary = groups[key]
	for id in ids:
		group.members[id] = true
	for id in (ids if recipients.is_empty() else recipients):
		group.targets[id] = true
	for i in range(1, ids.size()):
		var pair := Vector2i(mini(ids[i-1], ids[i]), maxi(ids[i-1], ids[i]))
		if not group.links.has(pair):
			group.links.append(pair)


static func detect(field: Array, m: Dictionary) -> Dictionary:
	var groups := {}
	if not m.get("line", false):
		return groups
	var pts := {}
	var sects := {}
	for u in field:
		pts[u.id] = Vector2(u.pos, u.row)
		sects[u.sect] = true
	if m.get("four_sects", false) and sects.size() >= 4: # Tứ Môn Trận
		_join(groups, "four_sects", pts.keys())
	for u in field:
		var dirs := {}
		var nearby := []
		var p: Vector2 = pts[u.id]
		for v in field:
			if u.id == v.id:
				continue
			var d: Vector2 = pts[v.id] - p
			if d.length() <= 1.601:
				nearby.append(v)
			if absf(d.y) <= ALIGN:
				if m.get("wind", false) and u.sect == "loi" and v.sect == "the" and d.x > 0 and d.x <= 1.601:
					_join(groups, "wind", [u.id, v.id], [u.id])
				if absf(d.x) <= 1.301:
					dirs["left" if d.x < 0 else "right"] = v.id
			if absf(d.x) <= ALIGN and absf(d.y) <= 1.301:
				dirs["top" if d.y < 0 else "bottom"] = v.id
			if m.get("square", false) and d.x >= 0.599 and d.y >= 0.599 and maxf(d.x,d.y) <= 1.601:
				var top = null
				var side = null
				for w in field:
					if pts[w.id].distance_to(p + Vector2(d.x,0)) <= ALIGN:
						top = w.id
					if pts[w.id].distance_to(p + Vector2(0,d.y)) <= ALIGN:
						side = w.id
				if top != null and side != null:
					_join(groups, "square", [u.id, top, v.id, side, u.id])
		if dirs.has("left") and dirs.has("right"):
			_join(groups, "line", [dirs.left,u.id,dirs.right])
		if m.get("heart", false) and dirs.size() == 4:
			_join(groups, "heart", [dirs.left,u.id,dirs.right,u.id,dirs.top,u.id,dirs.bottom], [u.id])
		for i in nearby.size():
			var v = nearby[i]
			var a: Vector2 = pts[v.id] - p
			for j in range(i+1, nearby.size()):
				var w = nearby[j]
				var b: Vector2 = pts[w.id] - p
				if m.get("swords", false) and u.sect == "kiem" and v.sect == "kiem" and w.sect == "kiem" and maxf(a.length(), b.length()) <= 1.301:
					_join(groups, "swords", [v.id,u.id,w.id])
				if m.get("triangle", false) and u.id < mini(v.id,w.id) and absf(a.cross(b)) >= 0.24 and minf(a.length(),b.length()) >= 0.599 and a.distance_to(b) >= 0.599 and a.distance_to(b) <= 1.601:
					_join(groups, "triangle", [u.id,v.id,w.id,u.id])
	return groups


static func bonuses(field: Array, m: Dictionary, heir: int, focus: String) -> Dictionary:
	var groups := detect(field,m)
	var result := {}
	for u in field:
		var values := {}
		for key in groups:
			var group: Dictionary = groups[key]
			if not group.targets.has(u.id):
				continue
			var scale := (2.0 if m.get("variant",false) else 1.8) if m.get("way","") == "array" else 1.0
			if m.get("bagua", false) and key == focus:
				scale += 0.5
			if m.get("master", false) and group.members.has(heir):
				scale += 0.2
			values[key] = scale
		if m.get("way","") == "array":
			values["outside"] = not groups.values().any(func(group): return group.members.has(u.id))
		if m.get("fortress", false):
			values["fortress"] = mini(4,groups.size()) * 0.02
		result[u.id] = values
	return result
