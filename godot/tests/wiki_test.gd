extends SceneTree
## Test bộ dữ liệu wiki (tools/wiki_data.gd): đủ mục, đúng kiểu, ảnh trỏ tới file có thật.

const W = preload("res://tools/wiki_data.gd")
const VK = preload("res://scripts/data.gd")
const Game = preload("res://scripts/game.gd")

var fails := 0
var verbose := OS.get_environment("VK_VERBOSE") == "1"


func check(cond: bool, name: String) -> void:
	if cond:
		if verbose:
			print("PASS ", name)
	else:
		fails += 1
		print("FAIL ", name)


func _init() -> void:
	TranslationServer.set_locale("vi") # so chữ tiếng Việt, không theo ngôn ngữ của máy
	var d: Dictionary = W.all()
	print("== Ngũ hành")
	check(d.elements.list.size() == 5, "5 hành")
	check(String(d.elements.list[0].color).begins_with("#") and String(d.elements.list[0].color).length() == 7, "màu dạng #rrggbb")
	check(d.elements.list.all(func(e): return e.khac != ""), "hành nào cũng khắc một hành")
	check(d.elements.mult.Kim.Mộc > 1.0 and d.elements.mult.Mộc.Kim < 1.0, "Kim khắc Mộc có hệ số > 1")
	print("== Môn phái")
	check(d.sects.size() == VK.SECT_KEYS.size(), "đủ môn")
	for s in d.sects:
		check(s.actives.size() == (6 if s.id in ["thu", "khoi"] else 3), "môn %s đủ tuyệt kĩ" % s.id)
		check(s.ults.size() == 3, "môn %s có 3 thần thông" % s.id)
		check(s.hp > 0 and s.dmg > 0, "môn %s có chỉ số" % s.id)
	check(d.sects.filter(func(s): return s.base).size() == VK.BASE_SECTS.size(), "đánh dấu môn gốc")
	print("== Tuyệt kĩ / bị động / thần thông")
	check(d.actives.size() == VK.ACTIVES.size(), "đủ tuyệt kĩ")
	check(d.actives.all(func(a): return a.text != "" and a.hoa_name != ""), "tuyệt kĩ có mô tả + tên Hoá")
	check(d.passives.size() == VK.PASSIVES.size(), "đủ bị động")
	check(d.passives.all(func(p): return p.text != "" and not p.has("levels")), "bị động có một mô tả, không chia cấp")
	check(d.actives.all(func(a): return not a.has("levels")), "tuyệt kĩ không chia cấp")
	check(d.ults.size() == VK.ULTS.size(), "đủ thần thông")
	print("== Yêu & đợt")
	check(d.enemies.size() == VK.ENEMY.size(), "đủ loài yêu")
	var bosses: Array = d.enemies.filter(func(e): return e.boss)
	check(bosses.size() > 0 and bosses.all(func(e): return e.waves.size() > 0), "có boss, mỗi boss xuất hiện trong một đợt")
	check(d.enemies.filter(func(e): return e.id == "lang")[0].desc == null, "thiếu mô tả là null")
	for key in ["enemies", "items", "passives"]:
		for row in d[key]:
			for f in row:
				check(not (row[f] is String and row[f] == ""), "%s.%s.%s không là chuỗi rỗng" % [key, row.id, f])
	check(d.waves.list.size() == Game.WAVE_COUNT, "số đợt = WAVE_COUNT")
	check(d.waves.count == Game.WAVE_COUNT, "ghi WAVE_COUNT")
	check(d.waves.list[VK.boss_waves()[0] - 1].boss, "đợt boss đầu có boss")
	check(d.waves.list[0].groups[0].type == "lang", "đợt 1 là Yêu lang")
	print("== Phường Thị / cây")
	check(d.items.size() > 0 and d.items.all(func(i): return i.name != ""), "có vật phẩm")
	var relic_items: Array = d.items.filter(func(i): return i.kind == "Cổ vật")
	check(relic_items.size() == 32 and relic_items.all(func(i): return i.icon != null and not i.has("pairs")), "Đủ ảnh 32 cổ vật, không lộ cặp")
	check(d.items.any(func(i): return i.id == "huyen_thiet_lenh" and i.rarity == "Linh khí"), "cổ vật có trong wiki, phẩm theo tier")
	check(d.skill_tree.nodes.size() > 0 and d.skill_tree.regions.size() > 0, "có cây")
	print("== Ảnh")
	check(d.images.size() > 0, "có ảnh cần xuất")
	for dst in d.images:
		var src: Dictionary = d.images[dst]
		check(String(dst).begins_with("img/") and String(dst).ends_with(".png"), "đường ảnh %s" % dst)
		check(ResourceLoader.exists(src.path), "nguồn ảnh tồn tại %s" % src.path)
	for dst in d.images:
		var src: Dictionary = d.images[dst]
		if src.region != null and ResourceLoader.exists(src.path):
			var t: Texture2D = load(src.path)
			var rg: Array = src.region
			check(t != null and rg[0] >= 0 and rg[1] >= 0 and rg[0] + rg[2] <= t.get_width() and rg[1] + rg[3] <= t.get_height(), "vùng cắt nằm trong ảnh %s" % dst)
	for s in d.sects:
		check(s.img == null or d.images.has(s.img), "ảnh môn %s được xuất" % s.id)
	print("%s — %d lỗi" % ["OK" if fails == 0 else "FAIL", fails])
	quit(1 if fails > 0 else 0)
