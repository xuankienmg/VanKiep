extends SceneTree
## Độ kiếp khi đột phá Kết Đan / Nguyên Anh.
## Chạy: godot --headless --path godot -s res://tests/kiep_test.gd

const VK = preload("res://scripts/data.gd")
const Game = preload("res://scripts/game.gd")
const Battle = preload("res://scripts/battle.gd")
const Kiep = preload("res://scripts/kiep.gd")
const KiepFx = preload("res://scripts/kiep_fx.gd")
const PlayUI = preload("res://scripts/play_ui.gd")
const Bot = preload("res://tests/bot.gd")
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


## Trận trống có người độ kiếp là units[0]; hàng đợi giữ một yêu ra ở giây 80 để trận chưa kết thúc.
func arena(realm := 1, n := 2) -> Array:
	var g = fresh(realm, n)
	g.units[0].kiep = true
	var b = g.begin_battle()
	b.q = [{"type": VK.ENEMY.keys()[0], "row": 1.0, "t": 80.0}]
	for f in b.units:
		f.dmg = 0.0
		f.hp = 1000.0
		f.max_hp = 1000.0
		f.shield = 0.0
		f.dr_base = 0.0
		f.relic_dr = 0
	return [g, b]


func run_to(b, sec: float) -> void:
	while b.t < sec - 1e-6 and b.over == "":
		b.step()


func test_bolts() -> void:
	print("== Thiên lôi")
	var b = arena(1, 3)[1]
	var f = b.units[0]
	b.units[1].pos = f.pos + 0.5
	b.units[2].pos = f.pos + 2.0
	f["act_next"] = 50.0
	run_to(b, 4.0)
	check(is_equal_approx(f.hp, 1000.0), "Trước giây 4 chưa có sét")
	b.units[1].pos = f.pos + 0.5 # separate có thể đã đẩy nhẹ
	b.step()
	check(is_equal_approx(f.hp, 750.0), "Tia đầu ở giây 4: 25% máu tối đa")
	check(is_equal_approx(b.units[1].hp, 875.0), "Đồng đội trong 0,6 chịu một nửa")
	check(is_equal_approx(b.units[2].hp, 1000.0), "Ngoài bán kính: không sao")
	check(is_equal_approx(float(f.act_next), 50.0), "Sét không giảm hồi tuyệt kĩ")
	run_to(b, 12.2)
	check(is_equal_approx(f.hp, 250.0) and b.kiep.i == 3, "Kết Đan: đủ 3 tia")
	var b2 = arena(2)[1]
	b2.units[0].hp = 1e6
	run_to(b2, 16.2)
	check(b2.kiep.i == 5 and is_equal_approx(b2.units[0].hp, 1e6 - 1500.0), "Nguyên Anh: 5 tia × 30%")
	var b3 = arena()[1]
	b3.units[0].shield = 100.0
	b3.units[0].dr_base = 0.2
	run_to(b3, 4.1)
	check(is_equal_approx(b3.units[0].hp, 900.0), "Giảm 20% rồi khiên 100: 250 → 100")
	var b4 = arena()[1]
	run_to(b4, 4.0)
	b4.units[0].inv_t = 1.0
	b4.step()
	check(is_equal_approx(b4.units[0].hp, 1000.0), "Miễn thương chặn được sét")


func test_result() -> void:
	print("== Kết quả")
	var r = arena()
	run_to(r[1], 12.2)
	check(r[1].kiep.end == "win", "Sống qua tia cuối: thành công")
	r[1].units[0].hp = 0.0
	r[1].step()
	check(r[1].kiep.end == "win", "Ngã sau đó vẫn tính thành công")
	r[0].finish_wave("lose")
	var u = r[0].units[0]
	check(u.realm == 2 and not u.has("kiep") and not u.boons.is_empty(), "Lên Kết Đan và có thẻ, dù đợt thua")
	check(r[0].kiep_last.win and r[0].kiep_last.uid == u.id, "Giao diện nhận kết quả thành công")

	r = arena()
	run_to(r[1], 5.0)
	r[1].units[0].hp = 0.0
	r[1].step()
	check(r[1].kiep.end == "fail" and r[1].kiep.why == "dead" and r[1].kiep.left == 2, "Ngã khi còn 2 tia: thất bại")
	r[0].finish_wave("win")
	u = r[0].units[0]
	check(u.realm == 1 and u.pts == Game.KET_DAN_PTS and not u.has("kiep") and u.boons.is_empty(), "Thất bại giữ tu vi, bỏ chờ kiếp, không có thẻ")
	check(not r[0].kiep_last.win and r[0].kiep_last.pill == "ket_dan_dan", "Giao diện biết đan cần để thử lại")

	r = arena()
	run_to(r[1], 12.0)
	r[1].units[0].hp = 100.0
	r[1].step()
	check(r[1].kiep.end == "fail" and r[1].kiep.left == 0, "Ngã đúng tia cuối: thất bại")

	r = arena()
	run_to(r[1], 12.0)
	r[1].units[0].hp = 100.0
	r[1].units[0].revive_pct = 50.0
	r[1].step()
	check(r[1].kiep.end == "win", "Hồi sinh ngay tia cuối: thành công")

	r = arena()
	run_to(r[1], 5.0)
	r[1].q.clear()
	r[1].step()
	check(r[1].over == "win" and r[1].kiep.end == "win", "Thắng trận sớm: mây kiếp tan, thành công")

	r = arena()
	run_to(r[1], 5.0)
	r[1].over = "lose" # đặt thẳng: với số tia hiện tại, hết giờ (90 s) luôn tới sau tia cuối
	Kiep.settle(r[1])
	check(r[1].kiep.end == "fail" and r[1].kiep.why == "lose", "Trận thua khi kiếp chưa xong: thất bại")
	Kiep.settle(r[1])
	var told: Array = r[1].log_lines.filter(func(s): return String(s).ends_with(Kiep.log_text(r[1])))
	check(told.size() == 1, "Mỗi lần độ kiếp báo đúng một kết quả")


func test_same() -> void:
	print("== Tất định")
	var out := []
	for _i in 2:
		var g = fresh(1, 3)
		g.wave = 8
		g.units[0].kiep = true
		var b = g.begin_battle()
		b.run_to_end()
		out.append([b.t, b.kiep.end, b.kiep.left, b.units.map(func(f): return f.hp)])
		check(b.kiep.end != "", "Hết trận thì kiếp luôn có kết quả")
	check(out[0] == out[1], "Hai lần chạy cùng seed giống nhau")


func test_text() -> void:
	print("== Chữ kết quả")
	var b = arena()[1]
	var seen := {}
	for c in [["win", "bolts", 0], ["fail", "dead", 2], ["fail", "dead", 0], ["fail", "lose", 1]]:
		b.kiep.end = c[0]
		b.kiep.why = c[1]
		b.kiep.left = c[2]
		var s: Array = KiepFx.result_text(b)
		check(s[0] != "" and s[1] != "" and not String(s[1]).contains("{") and not String(s[1]).begins_with("ui."), "Có chữ cho %s" % [c])
		seen[s[1]] = true
	check(seen.size() == 4, "Mỗi trường hợp một câu riêng")


func test_ui() -> void:
	print("== Chữ pha chuẩn bị")
	var g = fresh(1)
	var u = g.units[0]
	var o = g.units[1]
	var bi := give(g, "ket_dan_dan")
	var lines: Array = PlayUI.pill_preview(g, bi, u)
	check(lines.any(func(s): return String(s).contains("3") and String(s).contains("25%")), "Xem trước ghi số tia và sát thương")
	var truc_co = fresh(0)
	check(PlayUI.pill_preview(truc_co, give(truc_co, "truc_co_dan"), truc_co.units[0]).all(func(s): return not String(s).contains("25%")), "Trúc Cơ không nhắc kiếp")
	g.shop.use_pill(g, bi, u.id)
	give(g, "ket_dan_dan")
	check(PlayUI.realm_badge(g, u) == PlayUI.BREAK_WAIT, "Nhãn chờ độ kiếp")
	var why := {}
	for t in PlayUI.pill_targets(g, 0):
		why[t.uid] = t.reason
	check(why[u.id] == g.kiep_block(u) and why[o.id] == g.kiep_block(o), "Bảng chọn người nêu đúng lý do")


func test_bot() -> void:
	print("== Bot")
	var g = fresh(1)
	g.wave = 10
	give(g, "ket_dan_dan")
	Bot.use_pills(g)
	check(not g.units.any(func(u): return u.get("kiep", false)) and g.shop.bag.size() == 1, "Bot không độ kiếp ở đợt boss")
	g.wave = 11
	Bot.use_pills(g)
	check(g.units.filter(func(u): return u.get("kiep", false)).size() == 1 and g.shop.bag.is_empty(), "Đợt thường: bot cho một người độ kiếp")


func _init() -> void:
	Battle.TK_ON = false # tuyệt kĩ (khiên, hồi máu) làm lệch số đo
	Game.ROUTES_ON = false
	Game.STAT_ROLL = false
	test_wait()
	test_bolts()
	test_result()
	test_same()
	test_text()
	test_ui()
	test_bot()
	print("XONG kiep_test: ", "ĐẠT" if fails == 0 else "%d FAIL" % fails)
	quit(1 if fails > 0 else 0)
