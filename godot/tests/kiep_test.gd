extends SceneTree
## Độ kiếp khi đột phá Kết Đan / Nguyên Anh.
## Chạy: godot --headless --path godot -s res://tests/kiep_test.gd

const VK = preload("res://scripts/data.gd")
const Game = preload("res://scripts/game.gd")
const Battle = preload("res://scripts/battle.gd")
const RunSave = preload("res://scripts/run_save.gd")

var fails := 0
var VERBOSE := OS.get_environment("VK_VERBOSE") != ""


func check(cond: bool, name: String) -> void:
	if cond:
		if VERBOSE: print("  PASS ", name)
	else:
		fails += 1
		print("  FAIL ", name)


## Ván có n Thể tu trơn (không bị động) đang Viên Mãn ở cảnh giới realm, đứng xa nhau.
func fresh(realm := 1, n := 2) -> Object:
	var g = Game.new(900)
	g.phase = "prep"
	g.veins = 99
	g.units.clear()
	for i in n:
		var u = g.make_unit("the")
		u.skills = {}
		u.realm = realm
		u.pts = Game.realm_cap(realm)
		u.pos = 1.0 + 1.5 * i
		u.row = 1.0
		g.units.append(u)
	return g


func give(g, id: String) -> int:
	g.shop.bag.append({"id": id})
	return g.shop.bag.size() - 1


func test_wait() -> void:
	print("== Chờ kiếp")
	var g0 = fresh(0)
	var a = g0.units[0]
	check(g0.shop.use_pill(g0, give(g0, "truc_co_dan"), a.id) and a.realm == 1 and not a.get("kiep", false), "Trúc Cơ lên ngay")
	var g = fresh(1)
	var u = g.units[0]
	var o = g.units[1]
	check(g.shop.use_pill(g, give(g, "ket_dan_dan"), u.id), "Dùng được Kết Đan Đan")
	check(u.get("kiep", false) and u.realm == 1 and u.boons.is_empty() and g.shop.bag.is_empty(), "Vào chờ kiếp, mất một đan, chưa lên cảnh giới, chưa có thẻ")
	check(not g.shop.use_pill(g, give(g, "ket_dan_dan"), o.id) and g.shop.bag.size() == 1 and not o.get("kiep", false), "Người thứ hai bị chặn, giữ đan")
	check(g.kiep_block(o) != "", "Có lý do chặn")
	var d = g.make_unit("the")
	g.units.append(d)
	check(not g.can_merge(u.id, d.id) and not g.can_merge(d.id, u.id), "Chờ kiếp: không nhận hợp, không bị hợp")
	check(Game.break_pill(u) == "", "Đang chờ thì không cần thêm đan")
	var g2 = RunSave.unpack(RunSave.pack(g))
	check(g2 != null and g2.get_unit(u.id).get("kiep", false), "Lưu rồi mở lại vẫn chờ kiếp")
	Game.KIEP_ON = false
	var g3 = fresh(1)
	check(g3.shop.use_pill(g3, give(g3, "ket_dan_dan"), g3.units[0].id) and g3.units[0].realm == 2, "KIEP_ON = false: lên ngay như cũ")
	Game.KIEP_ON = true


func _init() -> void:
	Game.ROUTES_ON = false
	Game.STAT_ROLL = false
	test_wait()
	print("XONG kiep_test: ", "ĐẠT" if fails == 0 else "%d FAIL" % fails)
	quit(1 if fails > 0 else 0)
