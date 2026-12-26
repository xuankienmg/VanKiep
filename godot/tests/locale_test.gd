extends SceneTree
## File dịch locale/*.po: mọi khoá code/dữ liệu gọi tới đều có câu tiếng Việt, không có câu thừa,
## và ngôn ngữ khác (nếu có) giữ đúng khoá + chỗ trống {tên}.
## Chạy: godot --headless --path godot -s res://tests/locale_test.gd

const VK = preload("res://scripts/data.gd")
const Txt = preload("res://scripts/text.gd")
const Shop = preload("res://scripts/shop.gd")
const Meta = preload("res://scripts/meta.gd")
const Paths = preload("res://scripts/paths.gd")
const Battle = preload("res://scripts/battle.gd")
const Routes = preload("res://scripts/routes.gd")
const DIR := "res://locale/"
## Nhóm khoá mà chuỗi trong mã nguồn phải có câu tương ứng.
const GROUPS := ["fmt", "passive", "skill", "relic_tip", "trial", "enemy", "ui", "log", "merge", "fx", "stat", "name"]

var fails := 0


func check(cond: bool, name: String) -> void:
	if not cond:
		fails += 1
		print("  FAIL ", name)


func gd_files(dir: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir + f)
	for d in DirAccess.get_directories_at(dir):
		out += gd_files(dir + d + "/")
	return out


func slots(s: String) -> Array:
	var out := []
	for m in RegEx.create_from_string("\\{(\\w+)\\}").search_all(s):
		if not out.has(m.get_string(1)):
			out.append(m.get_string(1))
	out.sort()
	return out


func _init() -> void:
	TranslationServer.set_locale("vi")
	var vi: Translation = load(DIR + "vi.po")
	var keys: Array = Array(vi.get_message_list()).map(func(k): return String(k))
	var used := {}
	var prefixes := [] # khoá ghép lúc chạy ("ui.dock." + id, "ui.guide.%s_tip"): không dò được câu thừa trong nhóm này
	var meta := Meta.new("")
	var effect_types := {} # kiểu hiệu ứng của nút cây ("passive.unlock"…) trông giống khoá dịch
	for n in meta.tree.nodes:
		for e in n.get("effects", []): effect_types[e.type] = true
	print("== Khoá trong mã nguồn")
	var re := RegEx.create_from_string("\"([a-z_]+(?:\\.[a-z_0-9]+)+)\"")
	var re_dyn := RegEx.create_from_string("\"([a-z_]+\\.[a-z_0-9]+[a-z_.0-9]*[._])(?:%[sd][^\"]*)?\"")
	for f in gd_files("res://scripts/"):
		var src := FileAccess.get_file_as_string(f)
		for m in re.search_all(src):
			var k := m.get_string(1)
			if keys.has(k) or (not k.ends_with("_") and k.get_slice(".", 0) in GROUPS and not effect_types.has(k)):
				used[k] = f
		for m in re_dyn.search_all(src):
			var p := m.get_string(1)
			if p.get_slice(".", 0) in GROUPS and not p.begins_with("name.") and not prefixes.has(p): # name.* kiểm theo dữ liệu
				prefixes.append(p)
	print("== Khoá theo dữ liệu")
	for id in Shop.items(): used["item." + id] = "món"
	for id in Shop.Relics.pairs(): used["relic_pair." + id] = "cặp cộng hưởng"
	for id in Paths.WAYS:
		used["way." + id] = "Đại Đạo"
		used["way_variant." + id] = "Đại Đạo"
	for n in meta.tree.nodes:
		if Meta.unlock_passive(n) == "": used["name.node." + n.id] = "tên nút"
		used[("trial." if n.has("trial") else "tree.") + n.id] = "cây"
	for id in meta.regions:
		used["name.region." + id] = "tên nhánh"
		if id != "goc": used["tree_region." + id] = "nhánh cây"
	var formations := RegEx.create_from_string("_join\\(groups, *\"(\\w+)\"").search_all(FileAccess.get_file_as_string("res://scripts/formations.gd")).map(func(m): return m.get_string(1))
	var route_ids: Array = Routes.options(0) + Routes.options(1)
	for id in route_ids: used["route." + id] = "đường"
	var names := {
		"item": Shop.items(), "pair": Shop.Relics.pairs(), "sect": VK.SECT, "sect_short": VK.SECT, "skill": VK.ACTIVES, "hoa": VK.TK_HOA,
		"buff": VK.TK_BUFFS, "passive": VK.PASSIVES, "enemy": VK.ENEMY.keys() + ["fox_cub"], "way": Paths.WAYS, "rank": Paths.RANKS,
		"formation": formations, "boss_skill": Battle.S2, "boss_variant": range(3), "boss_title": VK.ENEMY.keys().filter(func(k): return VK.is_boss(k)),
		"realm": range(VK.REALM_COUNT), "realm_short": range(VK.REALM_COUNT), "quality": range(VK.QUALITY.size()), "tier": range(VK.RELIC_TIER.size()),
		"route": route_ids}
	for g in names:
		for id in names[g]: used["name.%s.%s" % [g, id]] = "tên"
	for k in used:
		check(keys.has(k), "Thiếu câu cho khoá %s (%s)" % [k, used[k]])
	for id in VK.PASSIVES:
		for k in VK.PASSIVES[id].stats:
			check(keys.has("passive.stat." + k), "Thiếu câu chỉ số " + k)
	for k in keys:
		var by_id: bool = prefixes.any(func(p): return k.begins_with(p)) or (k.begins_with("enemy.") and VK.ENEMY.has(k.trim_prefix("enemy.")))
		check(used.has(k) or by_id, "Câu thừa, không nơi nào dùng: " + k)
	print("== Ngôn ngữ khác")
	for f in DirAccess.get_files_at(DIR):
		if not f.ends_with(".po") or f == "vi.po":
			continue
		var tr_file: Translation = load(DIR + f)
		var done := Array(tr_file.get_message_list()).map(func(k): return String(k))
		for k in keys:
			check(done.has(k) and String(tr_file.get_message(k)) != "", "%s: chưa dịch %s" % [f, k])
		check(Txt.locales().has(f.get_basename()), "%s: chưa đăng ký trong project.godot" % f)
		for k in tr_file.get_message_list():
			var s := String(tr_file.get_message(k))
			check(keys.has(String(k)), "%s: khoá lạ %s" % [f, k])
			check(s == "" or slots(s) == slots(String(vi.get_message(k))), "%s: sai chỗ trống ở %s" % [f, k])
	print("== Dự phòng và số thập phân")
	var old := TranslationServer.get_locale()
	TranslationServer.set_locale("en_US")
	check(Txt.num(5.4) == "5.4" and Txt.t("fmt.seconds", {"n": 3}) == "3s", "Máy tiếng Anh thì dùng bản tiếng Anh")
	check(Txt.current_locale() == "en" and Txt.locale_name("en") == "English" and Txt.locale_name("vi") == "Tiếng Việt", "Danh sách ngôn ngữ trong Cài đặt")
	var fr := Translation.new() # ngôn ngữ mới dịch dở: câu nào thiếu thì dùng tiếng Việt
	fr.locale = "fr"
	fr.add_message("fmt.seconds", "{n} secondes")
	TranslationServer.add_translation(fr)
	TranslationServer.set_locale("fr")
	check(Txt.t("fmt.seconds", {"n": 3}) == "3 secondes", "Dùng bản dịch dở khi có câu")
	check(Shop.desc("loi_an") == String(vi.get_message("item.loi_an")), "Câu chưa dịch thì về tiếng Việt")
	TranslationServer.remove_translation(fr)
	check(Txt.num(5.4) == "5,4" and Txt.current_locale() == "vi", "Chưa có file dịch thì về tiếng Việt")
	TranslationServer.set_locale("vi")
	check(Txt.num(5.4) == "5,4" and Txt.num(3.0) == "3", "Tiếng Việt dùng dấu phẩy thập phân")
	TranslationServer.set_locale(old)
	print("FAILS: ", fails)
	quit(1 if fails > 0 else 0)
