extends SceneTree
## Chạy: godot --headless --path godot -s res://tests/ui_test.gd

const PlayUI = preload("res://scripts/play_ui.gd")
const TipCard = preload("res://scripts/ui/tip_card.gd")
const Game = preload("res://scripts/game.gd")
const VK = preload("res://scripts/data.gd")
const TreeView = preload("res://scripts/tree_view.gd")
const Meta = preload("res://scripts/meta.gd")
const Battle = preload("res://scripts/battle.gd")
## Chưa có tranh thẻ (docs/TODO.md): thẻ dùng sprite của môn. Có tranh thì xoá id khỏi đây.
const NO_CAST_ART: Array[String] = []

var fails := 0
## Mặc định chỉ in FAIL + tổng kết (đỡ ồn log); đặt VK_VERBOSE=1 để in cả PASS.
var VERBOSE := OS.get_environment("VK_VERBOSE") != ""


func check(cond: bool, name: String) -> void:
	if cond:
		if VERBOSE: print("  PASS ", name)
	else:
		fails += 1
		print("  FAIL ", name)


## Dock: lưới thẻ đội, hàng kĩ năng, chữ nút Vào trận.
func _check_dock() -> void:
	print("== Dock")
	var want := {0: [1, 1, false], 1: [1, 1, false], 5: [5, 1, false], 7: [7, 1, false], 8: [5, 2, false], 10: [5, 2, false], 12: [6, 2, true]}
	for n in want:
		var l: Dictionary = PlayUI.roster_layout(n, false)
		check([l.cols, l.rows, l.scroll] == want[n] and l.cols * l.rows >= n, "Lưới %d thẻ" % n)
	check(PlayUI.roster_layout(10, true) == {"cols": 10, "rows": 1, "scroll": false}, "Giao chiến: 10 thẻ một hàng")

	var g = Game.new(7)
	var u = g.make_unit("the")
	var own: Array = VK.PASSIVES.keys().filter(func(id): return String(id).begins_with("the."))
	var other: Array = VK.PASSIVES.keys().filter(func(id): return String(id).begins_with("kiem."))
	var kinds := func(x) -> Array: return PlayUI.skill_strip(x).map(func(i): return i.kind)
	u.skills = {}
	check(kinds.call(u) == ["empty", "empty", "empty", "empty", "empty"], "Chưa có bị động: 5 ô trống")
	u.skills = {own[0]: 1}
	check(kinds.call(u) == ["own", "empty", "empty", "empty", "empty"], "1 bị động")
	u.skills = {other[0]: 1, own[0]: 1, own[1]: 1}
	check(kinds.call(u) == ["own", "own", "inherit", "empty", "empty"], "Kế thừa xếp sau bị động của môn")
	u.skills = {other[0]: 1, own[0]: 1, own[1]: 1, own[2]: 1, other[1]: 1}
	u.realm = 2
	check(kinds.call(u) == ["own", "own", "own", "inherit", "inherit"], "Đủ 5 bị động")
	check(PlayUI.strip_icon(6, 282.0, 6.0) * 6 + 30.0 <= 282.0 and PlayUI.strip_icon(6, 282.0, 6.0) == 42.0, "6 ô vừa hàng 282 px")
	check(PlayUI.strip_icon(20, 282.0, 6.0) == 30.0, "Ô không nhỏ hơn 30 px")

	var p = g.make_unit("kiem")
	p.pts = 3
	check(PlayUI.realm_pips(p) == Vector2i(3, 5), "Tu vi 3/5")
	p.pts = 7
	p.realm = 1
	check(PlayUI.realm_pips(p) == Vector2i(2, 5), "Trúc Cơ tu vi 7: 2/5")
	p.arts = true
	p.realm = 0
	p.pts = 6
	check(PlayUI.realm_pips(p) == Vector2i(6, 6), "Mốc cộng 1: 6 viên")

	g.units.clear()
	g.units.append(g.make_unit("the"))
	var st: Dictionary = PlayUI.go_state(g, false)
	check(st.enabled and st.text == VK.Txt.t("ui.go"), "Vào trận được")
	check(not PlayUI.go_state(g, true).enabled and PlayUI.go_state(g, true).text == VK.Txt.t("ui.go_rolling"), "Đang quay")
	while g.over_cap() < 2:
		g.units.append(g.make_unit("the"))
	st = PlayUI.go_state(g, false)
	check(not st.enabled and st.fit and st.text == VK.Txt.t("ui.go_extra", {"n": 2}), "Dư 2 đệ tử: có nút Tự sắp xếp")
	g.shop.relic_offer = ["kiem_y_phu"]
	st = PlayUI.go_state(g, false)
	check(not st.enabled and not st.fit and st.text == VK.Txt.t("ui.go_pick"), "Còn lựa chọn bắt buộc: báo trước mọi việc khác")


## Dùng đan: ai dùng được, lý do (đặc tả giao diện §5.2) và số xem trước.
func _check_pills() -> void:
	print("== Dùng đan")
	var g = Game.new(7)
	g.units.clear()
	var low = g.make_unit("the")
	low.pts = 3
	var full = g.make_unit("kiem")
	full.pts = 5
	var mid = g.make_unit("loi")
	mid.realm = 1
	mid.pts = 8
	var mid_full = g.make_unit("dan")
	mid_full.realm = 1
	mid_full.pts = 10
	g.units.append_array([low, full, mid, mid_full])
	var why := func(id: String) -> Array:
		g.shop.bag = [{"id": id}]
		return PlayUI.pill_targets(g, 0).map(func(t): return "ok" if t.ok else t.reason)
	check(why.call("truc_co_dan") == ["Còn 2 tu vi", "ok", "Đã Trúc Cơ", "Đã Trúc Cơ"], "Trúc Cơ Đan")
	check(PlayUI.pill_block(g, 0) == "", "Có người dùng được thì không khoá")
	check(why.call("ket_dan_dan") == ["Chưa Trúc Cơ", "Chưa Trúc Cơ", "Còn 2 tu vi", "ok"], "Kết Đan Đan")
	check(why.call("tay_tuy_dan") == ["ok", "Đang Viên Mãn", "ok", "Đang Viên Mãn"], "Đan tu vi")
	g.shop.bag = [{"id": "hoi_linh_dan"}]
	g.veins = g.vein_max
	check(PlayUI.pill_block(g, 0) == VK.Txt.t("ui.bag.block_full"), "Linh mạch đầy")
	g.veins -= 1
	check(PlayUI.pill_block(g, 0) == "", "Đan cả tông môn dùng được ngay")
	# số xem trước phải khớp kết quả thật, và xem trước không đổi gì
	for alchemy in [false, true]:
		g.shop.mods = {"alchemy": alchemy}
		for t in [["truc_co_dan", full], ["ket_dan_dan", mid_full], ["tay_tuy_dan", low], ["dich_can_dan", mid]]:
			var u = t[1]
			var before: Dictionary = u.duplicate(true)
			g.shop.bag = [{"id": t[0]}]
			var lines := "\n".join(PlayUI.pill_preview(g, 0, u))
			check(u == before and g.shop.bag.size() == 1, "Xem trước không đổi trạng thái " + t[0])
			var hp0 := ceili(g.u_max_hp(u))
			check(g.shop.use_pill(g, 0, u.id), "Dùng " + t[0])
			var hp1 := ceili(g.u_max_hp(u))
			check(lines.contains("%d → %d" % [hp0, hp1]) if hp0 != hp1 else not lines.contains("Máu"), "Máu xem trước đúng %s: %s, thật %d" % [t[0], lines, hp1])
			u.clear()
			u.merge(before)
	g.units = [full]
	g.shop.bag = [{"id": "tay_tuy_dan"}]
	check(PlayUI.pill_block(g, 0) == VK.Txt.t("ui.bag.all_full"), "Mọi người Viên Mãn")
	g.shop.bag = [{"id": "ket_dan_dan"}]
	check(PlayUI.pill_block(g, 0) == VK.Txt.t("ui.bag.no_full", {"realm": VK.realm_name(1)}), "Chưa ai Viên Mãn đúng cảnh giới")
	g.units = []
	check(PlayUI.pill_block(g, 0) == VK.Txt.t("ui.bag.no_unit"), "Chưa có đệ tử")


## Túi trữ vật và lý do khoá nút mua (khung phải).
func _check_bag() -> void:
	print("== Túi trữ vật, lý do chưa mua được")
	var g = Game.new(7)
	var sh = g.shop
	sh.bag = [{"id": "hoi_linh_dan"}, {"id": "truc_co_dan"}, {"id": "hoi_linh_dan"}]
	sh.active = [{"id": "cuong_phong_phu", "sect": "", "dur": "waves", "left": 2}]
	sh.relics.add("kiem_y_phu")
	var all: Array = PlayUI.bag_items(g)
	check(all.map(func(i): return i.id) == ["hoi_linh_dan", "truc_co_dan", "cuong_phong_phu", "kiem_y_phu"], "Túi: đan, bùa, cổ vật")
	check(all[0].n == 2 and all[0].bag_idx == 0 and all[1].bag_idx == 1, "Đan cùng loại gộp một ô")
	check(all[2].left == 2 and all[2].bag_idx == -1, "Bùa ghi hạn còn lại, không dùng được")
	check(PlayUI.bag_items(g, "dan").size() == 2 and PlayUI.bag_items(g, "co_vat").size() == 1, "Lọc theo loại")
	var keys := {}
	for i in all:
		keys[i.key] = true
	check(keys.size() == all.size(), "Mỗi ô một khoá riêng")
	sh.bag = []
	sh.slots = [{"id": "hoi_linh_dan", "sect": "", "sold": false, "free": false}, {"id": "kiem_y_phu", "sect": "", "sold": false, "free": false}]
	g.stones = 0
	check(PlayUI.buy_block(g, 0, "counter") == VK.Txt.t("ui.shop.lack", {"n": sh.price(0)}), "Thiếu linh thạch: ghi số thiếu")
	g.stones = 99
	check(PlayUI.buy_block(g, 0, "counter") == "" and sh.can_buy(g, 0), "Đủ điều kiện: không có lý do khoá")
	check(PlayUI.buy_block(g, 1, "counter") == VK.Txt.t("ui.shop.owned") and not sh.can_buy(g, 1), "Cổ vật đã có")
	for i in sh.bag_max():
		sh.bag.append({"id": "tay_tuy_dan"})
	check(PlayUI.buy_block(g, 0, "counter") == VK.Txt.t("ui.shop.bag_full"), "Túi đầy đan")
	sh.slots[0].sold = true
	check(PlayUI.buy_block(g, 0, "counter") == VK.Txt.t("ui.shop.sold"), "Đã mua")


## Mô tả phải là câu trọn vẹn (kết thúc bằng dấu chấm), không sót chỗ trống {tên} hay tên biến — để đọc hiểu và dịch được.
func _check_descriptions() -> void:
	print("== Mô tả: câu trọn vẹn, dịch được")
	const Passives = preload("res://scripts/passives.gd")
	const Actives = preload("res://scripts/actives.gd")
	var texts := {}
	for f in [["skill_tree", "nodes"], ["relics", "relics"], ["relic_pairs", "pairs"], ["items", "items"]]:
		for it in JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % f[0]))[f[1]]:
			if it.id != "goc":
				texts["%s %s" % [f[0], it.id]] = {"skill_tree": func(): return Meta.node_desc(it), "relics": func(): return PlayUI.Shop.desc(it.id), "items": func(): return PlayUI.Shop.desc(it.id), "relic_pairs": func(): return PlayUI.Shop.Relics.pair_desc(it.id)}[f[0]].call()
			if it.has("trial"):
				texts["kiếp " + it.id] = VK.Txt.t("trial." + it.id)
	for id in VK.PASSIVES:
		for lv in [3, 5]:
			for e in Passives.fx_at(id, lv):
				texts["bị động %s %d" % [id, lv]] = Passives.fx_text(e)
	for id in VK.ACTIVES:
		texts["tuyệt kĩ " + id] = Actives.effect_text(id, 3)
		texts["Hoá " + id] = Actives.hoa_text(id, 3)
		for b in VK.TK_BUFFS:
			texts["tăng lực %s %s" % [id, b]] = Actives.buff_text(b, id)
	for k in texts:
		var s: String = texts[k]
		check(s.ends_with(".") and not s.contains("{") and not s.contains("_") and not s.contains("  "), "Mô tả %s: %s" % [k, s])
		if OS.get_environment("VK_DUMP") != "":
			print(k, " | ", s)


func _init() -> void:
	TranslationServer.set_locale("vi") # so chữ tiếng Việt, không theo ngôn ngữ của máy
	var relics = Game.new(43).shop.relics
	relics.add("kiem_y_phu")
	check(TipCard.plain(PlayUI.relic_card(relics, "kiem_y_phu", [])).contains("???"), "Cặp chưa lộ")
	var known := TipCard.plain(PlayUI.relic_card(relics, "kiem_y_phu", ["kiem_phong"]))
	check(known.contains("Phong Hành Ngọc") and not known.contains("✦"), "Cặp đã lộ")
	relics.add("phong_hanh_ngoc")
	check(TipCard.plain(PlayUI.relic_card(relics, "kiem_y_phu", [])).contains("✦"), "Cặp đang kích hoạt")
	_check_descriptions()
	print("== So sánh chỉ số kĩ năng")
	var stage := preload("res://scripts/ui/ui_stage.gd").new()
	var pill_icons := {}
	for id in ["truc_co_dan", "ket_dan_dan", "nguyen_anh_dan"]:
		check(stage._pill_badge(id) == "breakthrough", "Dấu đột phá " + id)
	for id in ["cuong_bao_dan", "ho_the_dan", "cuong_bao_dan_thuong", "ho_the_dan_thuong"]:
		check(stage._pill_badge(id) == "wave_buff", "Dấu buff " + id)
	check(stage._pill_badge("tay_tuy_dan") == "", "Tẩy Tủy Đan không có dấu buff hay đột phá")
	for id in PlayUI.Shop.items():
		if PlayUI.Shop.item(id).kind == "dan":
			var icon := stage._shop_item_icon(id)
			check(icon != null, "Ảnh đan " + id)
			if icon != null:
				var key := icon.resource_path
				if icon is AtlasTexture:
					key = icon.atlas.resource_path + str(icon.region)
				check(not pill_icons.has(key), "Ảnh đan riêng " + id)
				pill_icons[key] = id
	stage.free()
	var cards := preload("res://scripts/ui/ui_result.gd").new()
	for skill_id in VK.ACTIVES:
		var sect_id := String(skill_id).get_slice(".", 0)
		var figure := cards._cast_image({"sect": sect_id}, skill_id)
		if skill_id in NO_CAST_ART:
			check(figure != null and not cards._is_cast_art(figure), "Tranh lùi " + skill_id)
			continue
		var expected := "res://assets/skills/%s_cast.png" % String(skill_id).replace(".", "_")
		check(figure != null and figure.resource_path == expected and figure.get_width() > figure.get_height(), "Tranh tuyệt kỹ " + skill_id)
		var evolved := cards._cast_image({"sect": sect_id, "tk_hoa": true}, skill_id)
		check(evolved != null and evolved.resource_path == expected.replace("_cast.png", "_hoa_cast.png") and evolved.get_width() > evolved.get_height(), "Tranh Hoá " + skill_id)
		check(cards._cast_image({"sect": sect_id}, skill_id, true) == evolved, "Xem trước Hoá " + skill_id)
	var next := "Lv3 · 2 mục tiêu · +53% công · 9 giây · 1,5 ô"
	var marked := cards._skill_values(next, "Lv2 · 2 mục tiêu · +46% công · 9,5 giây · 1,5 ô")
	check(marked.count("[u]") == 2 and marked.contains("[u]+53%[/u]") and marked.contains("[u]9[/u]"), "Chỉ nhấn mạnh mức tăng và hồi chiêu giảm")
	var plain := cards._stat_tags.sub(marked, "", true).replace("\u00a0", " ")
	check(plain == "Lv3 · 2 mục tiêu · +46% → +53% công · 9,5 → 9 giây · 1,5 ô", "So sánh trực tiếp, không lặp chỉ số giữ nguyên")
	check(not cards._skill_values(next, next).contains("[u]"), "Chỉ số không đổi giữ màu cơ bản")
	var swap := cards._buff_comparison({"tk":"thu.linh_khe", "realm":0, "tk_buffs":[{"id":"cd"}]}, "pow", "cd")
	check("#ff956b" in swap.sub and "#ff956b" in swap.detail and "#79ffb5" in swap.detail, "Phân biệt hồi chiêu lâu hơn và sức mạnh tăng khi thay Tốc Thành")
	for id in VK.ACTIVES:
		for buff in VK.TK_BUFFS:
			if buff == "lv" or not cards.Actives.buff_ok(id, buff, 0):
				continue
			var hero := {"tk":id, "realm":0, "tk_hoa":true, "tk_buffs":[{"id":"pow" if buff == "cd" else "cd"}]}
			var offer := cards._buff_comparison(hero, buff)
			hero.tk_buffs.append({"id":buff})
			var snapshot := hero.duplicate(true)
			var panel := cards._buff_comparison(hero, buff)
			check(panel == offer and hero == snapshot, "Tăng lực khớp thẻ đột phá %s %s" % [id, buff])
	var sword := {"tk":"kiem.dai_canh", "realm":0, "tk_buffs":[{"id":"area","realm":1},{"id":"crit","realm":1}]}
	var transformed := cards._transform_comparison(sword, "tkh", 2)
	# Hoá Đại Canh (trận cố định, bán kính 2) làm bán kính tăng so với chiêu gốc 1,5.
	check("#79ffb5" in transformed.detail and "Giữ lại · Quảng Vực, Bạo Phát" in transformed.detail, "Hoá đánh dấu bán kính tăng và tăng lực giữ lại")
	var switched := cards._transform_comparison(sword, "tks:kiem.luu_tinh", 2)
	check("Thay · Quảng Vực → Tốc Thành" in switched.detail and "4,32" in switched.sub, "Đổi chiêu cập nhật cả hồi chiêu và thay thế")
	cards.free()
	print("== Phóng sân")
	const FieldView = preload("res://scripts/battle_view.gd")
	for view in [Vector2(1440, 810), Vector2(1890, 810), Vector2(1440, 1080)]:
		var fit := PlayUI.field_fit(view)
		var k: float = fit.k
		var tag := " %d×%d" % [view.x, view.y]
		check(is_equal_approx(PlayUI.FIELD_W * k, view.x), "Sân phủ hết bề ngang" + tag)
		var zone_r := (FieldView.FIELD_X0 + 5.25 * 76.0) * k
		check(zone_r < view.x - PlayUI.STAGE_W, "Khung phải không đè vùng xếp quân" + tag)
		var feet: float = fit.pos.y + FieldView.ROW_Y[2] * k
		check(feet < view.y - PlayUI.DOCK_TOP, "Chân hàng gần nằm trên dock" + tag)
		var head: float = fit.pos.y + (FieldView.ROW_Y[0] - 88.0) * k
		check(head > 110.0, "Đầu hàng xa nằm dưới thanh cổ vật" + tag)
	print("== Tooltip đệ tử")
	var tip_size := Vector2(300, 126)
	check(PlayUI.tip_rect(Vector2(200, 300), 40.0, tip_size, Vector2(740, 810)).position == Vector2(240, 300), "Còn chỗ thì nằm bên phải người")
	check(PlayUI.tip_rect(Vector2(600, 300), 40.0, tip_size, Vector2(740, 810)).position == Vector2(260, 300), "Sát khung phải thì lật sang trái người")
	for x in [60.0, 330.0, 420.0, 700.0]:
		check(Rect2(0, 0, 740, 810).encloses(PlayUI.tip_rect(Vector2(x, 760), 40.0, tip_size, Vector2(740, 810))), "Tooltip nằm trọn vùng trống, x = %d" % x)
	print("== Câu báo boss")
	check(PlayUI.road_note(7) == "Còn 3 đợt tới Lang Vương", "Đếm tới boss kế: " + PlayUI.road_note(7))
	check(PlayUI.road_note(10) == "Lang Vương xuất hiện đợt này", "Đợt boss: " + PlayUI.road_note(10))

	print("== Ngân sách đóng băng tuyệt kĩ")
	check(PlayUI.tk_freeze_ok([], 1, 3.0, 2.2), "lần đầu của đệ tử, chưa dùng ngân sách: đóng băng")
	check(not PlayUI.tk_freeze_ok([[1, 3.0, 1.0]], 1, 8.0, 1.0), "cùng người trong 6 s: không đóng băng lần hai")
	check(PlayUI.tk_freeze_ok([[1, 3.0, 1.0]], 1, 9.5, 1.0), "cùng người sau 6 s: đóng băng lại được")
	check(PlayUI.tk_freeze_ok([[1, 3.0, 1.0]], 2, 4.0, 1.0), "người khác, còn ngân sách: đóng băng")
	check(not PlayUI.tk_freeze_ok([[1, 3.0, 1.5], [2, 4.0, 1.2]], 3, 5.0, 1.0), "toàn sân quá 3 s trong 10 s: không đóng băng")
	check(PlayUI.tk_freeze_ok([[1, 3.0, 1.5], [2, 4.0, 1.2]], 3, 13.5, 1.0), "lần cũ ra khỏi cửa sổ 10 s: ngân sách hồi lại")

	print("== Nhóm yêu")
	var g1: Array = PlayUI.wave_groups(1)
	check(g1.size() == 1 and g1[0].type == "lang" and g1[0].count == 3 and g1[0].alive == 3 and not g1[0].boss, "đợt 1: 3 yêu lang, chưa giao chiến thì còn đủ")
	check(not PlayUI.wave_groups(6).any(func(x): return x.boss), "đợt 6 không còn boss")
	var g10: Array = PlayUI.wave_groups(10)
	check(g10[0].boss and g10[0].type == "lang_vuong" and g10[0].name == "Lang Vương", "đợt 10: nhóm boss Lang Vương mang tên boss")
	check(PlayUI.wave_groups(20)[0].name == "Hồ Vương" and PlayUI.wave_groups(30)[0].name == "Huyền Quy", "đợt 20/30: Hồ Vương, Huyền Quy")
	check(g10[1].name == VK.enemy_name("lang") and not g10[1].boss, "nhóm thường mang tên loài")

	print("== Nhãn đợt & chấm chương")
	check(PlayUI.wave_label(1, []) == "Đợt 1/30  ○○○", "đợt 1: chưa hạ boss nào")
	check(PlayUI.wave_label(11, [10]) == "Đợt 11/30  ●○○", "đã hạ Lang Vương: chấm chương 1 đầy")
	check(PlayUI.wave_label(25, [20]) == "Đợt 25/30  ○●○", "thua boss chương 1, hạ boss chương 2")
	check(PlayUI.wave_label(30, [10, 20]) == "Đợt 30/30  ●●○", "đợt 30")
	var G = Game.new(7)
	var b = G.begin_battle()
	check(PlayUI.wave_groups(G.wave, b)[0].alive == 3, "đầu trận: yêu chưa xuất hiện vẫn tính là còn")
	b.run_to_end()
	var after: Array = PlayUI.wave_groups(G.wave, b)
	check(after[0].alive >= 0 and after[0].alive <= 3, "cuối trận: số còn trong khoảng 0–3")
	check(b.over != "win" or after[0].alive == 0, "thắng thì nhóm còn 0")
	var gk = Game.new(7)
	gk.wave = 11
	var bk = gk.begin_battle()
	check(PlayUI.wave_groups(11, bk).size() == 3, "chưa gọi nhện con: 3 nhóm của đợt")
	for i in 2:
		bk.spawn({"type": "nhen_con", "row": 1.0}, 3.0).mom = 0
	var kg: Array = PlayUI.wave_groups(11, bk)
	check(kg.size() == 4 and kg[3].type == "nhen_con" and kg[3].alive == 2 and kg[3].count == 2, "nhện con còn sống có hàng riêng")
	for e in bk.enemies:
		e.alive = false
	check(PlayUI.wave_groups(11, bk).size() == 3, "nhện con chết hết: hàng mất")

	print("== Nhóm yêu cùng loài khác pha")
	var gp = Game.new(7)
	gp.wave = 1 + range(VK.WAVES.size()).filter(func(i): return VK.WAVES[i].any(func(x): return VK.WAVES[i].any(func(y): return x[0] == y[0] and VK.group_phase(x) != VK.group_phase(y))))[0]
	var bp = gp.begin_battle()
	var twins: Array = PlayUI.wave_groups(gp.wave, bp)
	var ia := range(twins.size()).filter(func(i): return twins[i].phase == 0 and twins.any(func(y): return y.type == twins[i].type and y.phase == 1))[0] as int
	var ib := range(twins.size()).filter(func(i): return twins[i].type == twins[ia].type and twins[i].phase == 1)[0] as int
	var si := range(bp.q.size()).filter(func(i): return bp.q[i].type == twins[ia].type and int(bp.q[i].phase) == 0)[0] as int
	var sp0: Dictionary = bp.q[si]
	bp.q.remove_at(si)
	var one: Dictionary = bp.spawn(sp0, 9.0)
	check(PlayUI.wave_groups(gp.wave, bp)[ia].alive == twins[ia].alive, "Ra sân thì vẫn tính là còn")
	one.alive = false
	var left: Array = PlayUI.wave_groups(gp.wave, bp)
	check(left[ia].alive == twins[ia].alive - 1 and left[ib].alive == twins[ib].alive, "Hạ một con pha 0: chỉ nhóm pha 0 giảm")

	print("== Tóm tắt đội hình")
	var G2 = Game.new(3)
	check(PlayUI.team_summary(G2).begins_with("0/%d đệ tử trên sân" % G2.unit_cap()) and not PlayUI.team_summary(G2).contains("khắc"), "ván mới: chưa có đệ tử")

	print("== Chữ cảnh giới kế")
	check(PlayUI.next_realm_text({"realm": 0, "pts": 1}) == "còn %d tu vi → Viên Mãn" % (Game.TRUC_CO_PTS - 1), "Luyện Khí tu vi 1")
	check(PlayUI.next_realm_text({"realm": 0, "pts": Game.TRUC_CO_PTS}) == "Viên Mãn: dùng Trúc Cơ Đan để đột phá Trúc Cơ", "Luyện Khí Viên Mãn")
	check(PlayUI.next_realm_text({"realm": 1, "pts": Game.TRUC_CO_PTS}) == "còn %d tu vi → Viên Mãn" % (Game.KET_DAN_PTS - Game.TRUC_CO_PTS), "Trúc Cơ")
	check(PlayUI.next_realm_text({"realm": 1, "pts": Game.KET_DAN_PTS}) == "Viên Mãn: dùng Kết Đan Đan để đột phá Kết Đan", "Trúc Cơ Viên Mãn")
	check(PlayUI.next_realm_text({"realm": 2, "pts": Game.KET_DAN_PTS}) == "còn %d tu vi → Viên Mãn" % (Game.NGUYEN_ANH_PTS - Game.KET_DAN_PTS), "Kết Đan")
	check(PlayUI.next_realm_text({"realm": 3, "pts": Game.VIEN_MAN_PTS}) == "đã tới trần tu vi", "Nguyên Anh Viên Mãn")

	print("== Tooltip đệ tử")
	var gt = Game.new(1)
	var ut: Dictionary = gt.recruit("dan", Game.TRUC_CO_PTS)
	check(PlayUI.realm_badge(gt, ut) == PlayUI.BREAK_BUY, "Viên Mãn thiếu đan có badge vàng")
	gt.shop.bag.append({"id": "ket_dan_dan"})
	check(PlayUI.realm_badge(gt, ut) == PlayUI.BREAK_BUY, "Đan sai cảnh giới không đổi badge")
	gt.shop.bag.append({"id": "truc_co_dan"})
	check(PlayUI.realm_badge(gt, ut) == PlayUI.BREAK_READY, "Có đúng đan chuyển sang xanh ngọc")
	gt.shop.bag.clear()
	gt.breakthrough(ut)
	check(PlayUI.realm_badge(gt, ut) == Color.TRANSPARENT, "Ẩn badge sau khi đột phá")
	check(PlayUI.realm_badge(gt, {"realm": 3, "pts": Game.VIEN_MAN_PTS}) == PlayUI.BREAK_CAP, "Đạt trần hiện badge xám")
	var tip: Array = PlayUI.unit_tip(gt, ut)
	check(tip.size() >= 4 and tip[0].begins_with(VK.sect_name(ut.sect)), "dòng 1: môn phái")
	check(tip[1].begins_with(Game.realm_name(ut)) and tip[1].contains("tu vi %d" % int(ut.pts)), "dòng 2: cảnh giới · tu vi")
	var joined := "\n".join(tip)
	check(joined.contains("Máu %d" % ceili(gt.u_max_hp(ut))) and joined.contains("Công %.1f" % gt.u_dmg(ut)) \
		and joined.contains("Tốc đánh %.2f/s (%d/5)" % [gt.u_aspd(ut), Game.stat_tier(ut, "aspd")]) and joined.contains("Tầm %.2f" % gt.u_range(ut)), "đủ 4 chỉ số lúc chuẩn bị")
	var cols := []
	for r in [-0.9, -0.5, 0.0, 0.5, 0.9]:
		cols.append(PlayUI.tier_color({"roll": {"hp": r}}, "hp").to_html(false))
	check(cols == ["ffffff", "5fd45f", "4fa3ff", "b46cff", "ffc83d"], "Màu bậc 1→5: trắng, lục, lam, tím, vàng")
	var um: Dictionary = ut.duplicate(true)
	um.roll.atk = 0.9
	check(PlayUI.stat_bb(um, "atk", "7.5") == "[color=#ffc83d]7.5[/color]", "Panel: số tô màu theo bậc")
	var card: Dictionary = PlayUI.unit_card(gt, um)
	check(card.stats[1].col == VK.STAT_TIER[4] and card.stats[1].num == PlayUI._vn_num(snappedf(gt.u_dmg(um), 0.1)), "Thẻ trên sân: số công màu bậc 5")
	check(card.quality == "" and card.bonus == "", "Thẻ trên sân: Ngoại môn không có phần phẩm")
	for lang in ["vi", "en"]: # thẻ đủ rộng cho mọi môn, phẩm, cảnh giới
		TranslationServer.set_locale(lang)
		for sect in VK.SECT_KEYS:
			var uw: Dictionary = um.duplicate(true)
			uw.merge({"sect": sect, "q": 3, "pts": Game.VIEN_MAN_PTS, "realm": 3}, true)
			var sz := preload("res://scripts/ui/unit_tip.gd").size_of(PlayUI.unit_card(gt, uw))
			check(sz.x <= 420.0 and sz.y <= 330.0, "Thẻ trên sân gọn: %s %s %s" % [lang, sect, sz])
	TranslationServer.set_locale("vi")
	check(TipCard.plain(PlayUI.roll_card(um)).contains("bậc 5/5 · khoảng 3.1–4.1"), "Tooltip panel ghi bậc và khoảng của môn")
	check(tip[1].begins_with("Trúc Cơ") and joined.contains("Hồi %.1f" % gt.u_heal(ut)) == (gt.u_heal(ut) > 0.0), "Đan sư Trúc Cơ: có cảnh giới; chỉ hiện Hồi khi có chỉ số hồi")
	ut.skills = {"dan.a": 1}
	check("\n".join(PlayUI.unit_tip(gt, ut)).contains("Hồi"), "Đan sư có Hồi Xuân Đan: hiện chỉ số Hồi")
	ut.skills = {"dan.doc_dan": 1}
	check(not "\n".join(PlayUI.unit_tip(gt, ut)).contains("Hồi"), "Đan sư không có bị động hồi: ẩn chỉ số Hồi")
	var uk: Dictionary = gt.recruit("kiem", 1)
	check(not "\n".join(PlayUI.unit_tip(gt, uk)).contains("Hồi"), "Kiếm tu không có chỉ số Hồi")
	check(PlayUI.quality_bonus_text(0) == "" and PlayUI.quality_bonus_text(1) == "Công/máu/hồi ×1,15 · tốc đánh +5%", "Chữ thưởng phẩm: Ngoại môn trống, Nội môn có chỉ số + tốc đánh")
	check(PlayUI.quality_bonus_text(2) == "Công/máu/hồi ×1,45 · tốc đánh +10% · tầm +0,25 · bị động mạnh +20%" and PlayUI.quality_bonus_text(3) == "Công/máu/hồi ×1,9 · tốc đánh +20% · tầm +0,5 · bị động mạnh +40%",
		"Chữ thưởng phẩm Chân truyền / Thiên kiêu")
	uk.q = 3
	check("\n".join(PlayUI.unit_tip(gt, uk)).contains("bị động mạnh +40%"), "Tooltip Thiên kiêu ghi thưởng phẩm")
	uk.q = 0
	check(PlayUI.unit_tip(gt, uk).size() == 4, "Ngoại môn: tooltip không thêm dòng thưởng phẩm")
	var gq = Game.new(5)
	var uq: Dictionary = gq.recruit("kiem", 1, null, 2)
	check(PlayUI.unit_tip(gq, uq)[0].contains("Chân truyền"), "Tooltip hiện tên phẩm khi q > 0")
	var up: Dictionary = gq.recruit("kiem", 1)
	check(not PlayUI.unit_tip(gq, up)[0].contains("Ngoại môn"), "Ngoại môn không ghi tên bậc")
	var bt = gt.begin_battle()
	var fu = bt.units[0]
	fu.hp = fu.max_hp * 0.5
	var tipb: Array = PlayUI.unit_tip(gt, fu.u, fu)
	check("\n".join(tipb).contains("Máu %d/%d" % [ceili(fu.hp), ceili(fu.max_hp)]), "trong trận: máu hiện tại / tối đa")
	check(PlayUI.unit_card(gt, fu.u, fu).stats[0].num == "%d/%d" % [ceili(fu.hp), ceili(fu.max_hp)], "Thẻ trong trận: máu còn / tối đa")

	print("== Thanh tiến độ & đợt sau")
	check(PlayUI.next_boss_wave(1) == 10 and PlayUI.next_boss_wave(10) == 10 and PlayUI.next_boss_wave(11) == 20, "boss kế: 10, chính nó, 20")
	check(PlayUI.next_boss_wave(Game.WAVE_COUNT + 1) == 0, "hết boss → 0")
	var tr: Array = PlayUI.wave_track(11, [10])
	check(tr.size() == Game.WAVE_COUNT, "mỗi đợt một ô")
	check(tr[9].boss and tr[9].slain and tr[9].state == "done", "đợt 10: boss đã hạ")
	check(tr[10].state == "cur" and tr[11].state == "todo" and not tr[10].boss, "đợt 11 đang đánh, 12 chưa tới")
	check(not tr[19].slain and tr[19].boss, "đợt 20: boss chưa hạ")

	print("== Chữ số sát thương")
	check(Battle.dmg_text(38.0) == "38" and Battle.dmg_text(12.6) == "13" and Battle.dmg_text(0.4) == "0.4", "chữ số sát thương: số nguyên, dưới 1 thì 1 chữ số thập phân")

	print("== Linh mạch thấp")
	check(PlayUI.low_veins(6, 22), "6/22 là thấp (< 30%)")
	check(not PlayUI.low_veins(7, 22), "7/22 chưa thấp")

	print("== Khí vận trên Thái Cực")
	check([0, 1, 2, 3].map(func(m): return PlayUI.luck_halves(m, 2)) == [0, 1, 2, 2], "Cần 2 lần trượt: mỗi lần sáng một nửa")
	check(PlayUI.luck_halves(0, 1) == 0 and PlayUI.luck_halves(1, 1) == 2, "Cần 1 lần trượt: sáng cả hai nửa cùng lúc")

	print("== Tỉ lệ chiêu mộ")
	var gw = Game.new(1)
	var od: Dictionary = PlayUI.roll_odds(gw.sym_weights())
	var sum := 0.0
	for k in od:
		sum += float(od[k])
	check(is_equal_approx(sum, 1.0) and is_equal_approx(float(od.kiem), 22.0 / 112.0) and is_equal_approx(float(od.tap), 24.0 / 112.0), "mỗi ô: môn phái ~20%, Tạp khí ~21%")
	check(float(PlayUI.roll_odds({"the": 22, "kiem": 22, "loi": 22, "dan": 22, "tap": 0}).tap) == 0.0, "không còn Tạp khí → 0%")
	var hc: float = PlayUI.hit_chance(gw.sym_weights())
	check(hc > 0.0 and hc < 1.0 and hc > PlayUI.hit_chance({"the": 22, "kiem": 22, "loi": 22, "dan": 22, "tap": 36}), "xác suất trúng nằm trong (0,1), nhiều Tạp khí thì thấp hơn")
	print("  (tham khảo) trúng ≥1 đường: ", snappedf(hc, 0.001))

	print("== Thống kê sát thương")
	var us := [{"id": 1}, {"id": 2}, {"id": 3}]
	var rows: Array = PlayUI.dmg_rows(us, {1: 30.0, 2: 70.0})
	check(rows.map(func(r): return r.id) == [2, 1, 3], "dmg_rows: sắp giảm dần, đệ tử không có số đứng cuối")
	check(is_equal_approx(rows[0].pct, 0.7) and is_equal_approx(rows[1].pct, 0.3) and rows[2].dmg == 0.0 and rows[2].pct == 0.0, "dmg_rows: pct là phần của tổng")
	var tie: Array = PlayUI.dmg_rows(us, {1: 5.0, 3: 5.0})
	check(tie.map(func(r): return r.id) == [1, 3, 2], "dmg_rows: hoà thì giữ thứ tự trong units")
	var none: Array = PlayUI.dmg_rows(us, {})
	check(none.map(func(r): return r.id) == [1, 2, 3] and none.all(func(r): return r.pct == 0.0), "dmg_rows: tổng 0 → pct 0, giữ thứ tự")
	check(not rows[0].has("i"), "dmg_rows: không lộ khoá phụ")
	var mg: Dictionary = PlayUI.dmg_merge({1: 10.0, 2: 4.0}, {2: 1.5, 3: 2.0})
	check(mg == {1: 10.0, 2: 5.5, 3: 2.0}, "dmg_merge: cộng theo khoá")
	var a0 := {1: 1.0}
	PlayUI.dmg_merge(a0, {1: 2.0})
	check(a0 == {1: 1.0}, "dmg_merge: không sửa dict đầu vào")
	print("== Cây truyền thừa: vị trí tự tính")
	var mt = Meta.new("")
	check(TreeView.layout_pos(-90.0, 1.0, 0.0).is_equal_approx(TreeView.CENTER + Vector2(0, -115)), "ring 1, lane 0 ở thẳng trên tâm, bán kính 115")
	var r3: float = TreeView.CENTER.distance_to(TreeView.layout_pos(0.0, 3.0, 1.5))
	check(is_equal_approx(r3, 115.0 + 2.0 * 90.0), "Bán kính ring 3 = 295, không đổi theo lane")
	var pts := []
	for n in mt.tree.nodes:
		pts.append([n.id, TreeView.pos_of(n, mt.regions)])
	var min_d := 1e9
	var pair := ""
	for i in pts.size():
		for j in range(i + 1, pts.size()):
			var d: float = pts[i][1].distance_to(pts[j][1])
			if d < min_d:
				min_d = d
				pair = "%s ~ %s" % [pts[i][0], pts[j][0]]
	check(min_d >= 64.0, "Không hai nút nào cách nhau < 64 px (gần nhất %.1f: %s)" % [min_d, pair])

	check(mt.route("cc.kiem_toc").cost == 12, "Lộ trình gồm cả nút đích")
	check(mt.route("pt.mo_phap_bao").cost == -1, "Không tính giá nút sắp có")
	check(mt.route("kim.dai_dien").cost == 13, "Chỉ mua một trong hai điều kiện")
	var plan: Dictionary = mt.route("hs.dao_van")
	var plan_cost := 0
	for key in plan.edges:
		plan_cost += int(mt.nodes[key].cost)
	check(plan.cost == plan_cost and plan.edges.has("kim.tu_bao"), "Điều kiện chung chỉ tính một lần")
	mt.dao_van = plan.cost - 1
	check(not mt.unlock_route("hs.dao_van") and mt.owned == ["goc"] and mt.dao_van == plan.cost - 1, "Thiếu điểm không mở dở")
	mt.dao_van = plan.cost
	mt.target = "hs.dao_van"
	check(mt.unlock_route("hs.dao_van") and mt.dao_van == 0 and mt.target == "", "Mở trọn đường Đạo Tâm")
	check(mt.spent() == plan.cost and mt.owned.all(func(id): return mt.reqs_met(id)), "Đúng tiền đề và tổng giá")
	check(not mt.unlock_route("hs.dao_van") and not mt.unlock_route("pt.mo_phap_bao"), "Không mua trùng hoặc mua nút sắp có")
	mt = Meta.new("")
	mt.dao_van = 13
	check(mt.unlock("kim.thien_co") and mt.unlock_route("kim.dai_dien") and mt.dao_van == 0, "Không tính lại tiền đề đã mở")
	_check_bag()
	_check_dock()
	_check_pills()
	print("FAILS: ", fails)
	quit(1 if fails > 0 else 0)
