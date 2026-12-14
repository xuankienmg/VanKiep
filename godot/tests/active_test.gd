extends SceneTree
## Chạy: godot --headless --path godot -s res://tests/active_test.gd
## Tuyệt kĩ chủ động: dữ liệu, cấp, hợp thành, chữ mô tả, nhịp dùng trong trận, tác dụng từng kiểu chiêu.

const VK = preload("res://scripts/data.gd")
const Game = preload("res://scripts/game.gd")
const Battle = preload("res://scripts/battle.gd")
const Actives = preload("res://scripts/actives.gd")
const PassiveFx = preload("res://scripts/passive_fx.gd")

var fails := 0
## Mặc định chỉ in FAIL + tổng kết; đặt VK_VERBOSE=1 để in cả PASS.
var VERBOSE := OS.get_environment("VK_VERBOSE") != ""


func check(cond: bool, name: String) -> void:
	if cond:
		if VERBOSE: print("  PASS ", name)
	else:
		fails += 1
		print("  FAIL ", name)


func _init() -> void:
	test_data()
	print("== Kết quả: %d FAIL" % fails)
	quit(1 if fails > 0 else 0)


func test_data() -> void:
	print("== Dữ liệu tuyệt kĩ")
	check(VK.ACTIVES.size() == 12, "12 tuyệt kĩ")
	var kinds := {}
	for sect in VK.SECT_KEYS:
		check(Actives.pool(sect).size() == 3, "Môn %s có 3 tuyệt kĩ" % sect)
	for id in VK.ACTIVES:
		var a: Dictionary = VK.ACTIVES[id]
		kinds[a.kind] = true
		check(a.has("name") and float(a.cd) > 0.0 and float(a.first) > 0.0 and String(id).begins_with(String(a.sect) + "."), "%s đủ trường name/cd/first, id theo môn" % id)
	check(kinds.size() == 12, "12 kiểu chiêu khác nhau")
	check(Actives.pool("kiem") == ["kiem.luu_tinh", "kiem.dai_canh", "kiem.luc_mach"], "Kho Kiếm đúng thứ tự khai báo")
	print("== Cấp và hồi chiêu")
	check(is_equal_approx(Actives.power(1), 1.0) and is_equal_approx(Actives.power(5), 1.8), "Sức mạnh Lv1 = 1, Lv5 = 1,8")
	check(is_equal_approx(Actives.cd("kiem.luu_tinh", 1), 6.0) and is_equal_approx(Actives.cd("kiem.luu_tinh", 5), 4.8), "CD Lv1 = 6s, Lv5 = 4,8s (−5%/cấp)")
	check(is_equal_approx(Actives.power(9), 1.8), "Cấp vượt 5 tính như 5")
	print("== Hợp thành")
	var a1 := {"sect": "kiem", "tk": "kiem.dai_canh", "tk_lv": 2}
	check(Actives.merged(a1, {"sect": "kiem", "tk": "kiem.dai_canh", "tk_lv": 1}) == ["kiem.dai_canh", 3], "Cùng chiêu: lên 1 cấp từ cấp cao hơn")
	check(Actives.merged({"sect": "kiem", "tk": "kiem.dai_canh", "tk_lv": 5}, {"sect": "kiem", "tk": "kiem.dai_canh", "tk_lv": 5}) == ["kiem.dai_canh", 5], "Trần Lv5")
	check(Actives.merged(a1, {"sect": "kiem", "tk": "kiem.luc_mach", "tk_lv": 3}) == ["kiem.luc_mach", 3], "Khác chiêu: giữ chiêu cấp cao hơn")
	check(Actives.merged(a1, {"sect": "kiem", "tk": "kiem.luc_mach", "tk_lv": 2}) == ["kiem.dai_canh", 2], "Khác chiêu bằng cấp: giữ của người nhận")
	check(Actives.unit_tk({"sect": "loi"}) == "loi.tich_ta" and Actives.unit_lv({"sect": "loi"}) == 1, "Đệ tử không có trường tk: chiêu đầu kho, Lv1")
	print("== Chữ mô tả")
	var all_text := true
	for id in VK.ACTIVES:
		for lv in range(1, 6):
			if Actives.effect_text(id, lv) == "" or not Actives.text(id, lv).begins_with("CD "):
				all_text = false
	check(all_text, "Mọi tuyệt kĩ có mô tả ở mọi cấp")
	check(Actives.effect_text("dan.dai_hoan", 1).contains("+30% công") and Actives.effect_text("dan.dai_hoan", 5).contains("+54% công"), "Mô tả nhân sức mạnh theo cấp")
	check(Actives.text("kiem.luu_tinh", 3).begins_with("CD 5,4s"), "Chữ CD dùng dấu phẩy thập phân")
	var tip: String = Actives.tooltip("loi.loi_tran", 2)
	check(tip.contains("▸ Lv2") and tip.contains("Lv5") and tip.begins_with("Lôi Trận"), "Tooltip: tên + Lv1–5, đánh dấu cấp hiện tại")
