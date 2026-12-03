extends SceneTree
## Chạy: godot --headless --path godot -s res://tests/ui_test.gd

const PlayUI = preload("res://scripts/play_ui.gd")
const Game = preload("res://scripts/game.gd")

var fails := 0


func check(cond: bool, name: String) -> void:
	if cond:
		print("  PASS ", name)
	else:
		fails += 1
		print("  FAIL ", name)


func _init() -> void:
	print("== Phóng sân")
	check(is_equal_approx(PlayUI.field_scale(Vector2(1098, 600)), 1098.0 / 900.0), "giới hạn theo chiều rộng")
	check(is_equal_approx(PlayUI.field_scale(Vector2(2000, 380)), 1.0), "giới hạn theo chiều cao")
	check(is_equal_approx(PlayUI.field_scale(Vector2(100, 100)), 0.5), "không nhỏ hơn 0,5")

	print("== Nhóm yêu")
	var g1: Array = PlayUI.wave_groups(1)
	check(g1.size() == 1 and g1[0].type == "lang" and g1[0].el == "Mộc" and g1[0].count == 3 and g1[0].alive == 3 and not g1[0].boss, "đợt 1: 3 yêu lang Mộc, chưa giao chiến thì còn đủ")
	check(PlayUI.wave_groups(6).any(func(x): return x.boss), "đợt 6 có boss")
	var G = Game.new(7)
	var b = G.begin_battle()
	check(PlayUI.wave_groups(G.wave, b)[0].alive == 3, "đầu trận: yêu chưa xuất hiện vẫn tính là còn")
	b.run_to_end()
	var after: Array = PlayUI.wave_groups(G.wave, b)
	check(after[0].alive >= 0 and after[0].alive <= 3, "cuối trận: số còn trong khoảng 0–3")
	check(b.over != "win" or after[0].alive == 0, "thắng thì nhóm còn 0")

	print("== Khắc chế")
	check(PlayUI.khac_mark("Kim", "Mộc") == 1, "Kim khắc Mộc → 1")
	check(PlayUI.khac_mark("Mộc", "Kim") == -1, "Mộc bị Kim khắc → -1")
	check(PlayUI.khac_mark("Kim", "Thủy") == 0, "Kim với Thủy → 0")

	print("== Tóm tắt đội hình")
	var G2 = Game.new(3)
	check(PlayUI.team_summary(G2).begins_with("Đội hình: 0 đệ tử trên sân · khắc 0/"), "ván mới: chưa có đệ tử")

	print("== Chữ cảnh giới kế")
	check(PlayUI.next_realm_text({"realm": 0, "pts": 1}) == "còn %d lần hợp → Trúc Cơ" % (Game.TRUC_CO_PTS - 1), "Luyện Khí tu vi 1")
	check(PlayUI.next_realm_text({"realm": 1, "pts": Game.TRUC_CO_PTS}) == "còn %d lần hợp → Kết Đan" % (Game.KET_DAN_PTS - Game.TRUC_CO_PTS), "Trúc Cơ")
	check(PlayUI.next_realm_text({"realm": 2, "pts": Game.KET_DAN_PTS}) == "đã tới Kết Đan", "Kết Đan")

	print("== Linh mạch thấp")
	check(PlayUI.low_veins(6, 22), "6/22 là thấp (< 30%)")
	check(not PlayUI.low_veins(7, 22), "7/22 chưa thấp")

	print("== Tỉ lệ khai quẻ")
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

	print("FAILS: ", fails)
	quit(1 if fails > 0 else 0)
