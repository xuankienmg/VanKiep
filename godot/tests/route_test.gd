extends SceneTree
## Ngã rẽ lộ trình: dữ liệu đường, chọn đường, thưởng, lưu ván, bot.
## Chạy: godot --headless --path godot -s res://tests/route_test.gd

const VK = preload("res://scripts/data.gd")
const Routes = preload("res://scripts/routes.gd")

var fails := 0


func check(cond: bool, name: String) -> void:
	if not cond:
		fails += 1
		print("  FAIL ", name)
	elif OS.get_environment("VK_VERBOSE") != "":
		print("  PASS ", name)


func _init() -> void:
	TranslationServer.set_locale("vi")
	test_data()
	print("FAILS: ", fails)
	quit(1 if fails > 0 else 0)


func test_data() -> void:
	print("== Dữ liệu đường")
	check(Routes.legs().size() == 2, "Hai chặng")
	check(Routes.leg_at(3) == 0 and Routes.leg_at(6) == 1 and Routes.leg_at(4) == -1, "Chặng bắt đầu ở đợt 3 và 6")
	check(Routes.leg_ending(5) == 0 and Routes.leg_ending(9) == 1 and Routes.leg_ending(10) == -1, "Chặng kết thúc ở đợt 5 và 9")
	check(Routes.options(0) == ["phong_lam", "thach_coc"] and Routes.options(1) == ["hac_nha_linh", "u_minh_dam"], "Bốn đường")
	check(Routes.options(-1).is_empty() and not Routes.has("khong_co"), "Không có chặng / đường lạ")
	var base: Array = VK.WAVES.duplicate(true)
	for leg in 2:
		var from := int(Routes.legs()[leg].from)
		var to := int(Routes.legs()[leg].to)
		for id in Routes.options(leg):
			check(Routes.route(id).waves.size() == to - from + 1, "%s đủ đợt" % id)
			var ws := Routes.with_route(VK.WAVES, id)
			for w in range(1, VK.WAVES.size() + 1):
				if w < from or w > to:
					check(ws[w - 1] == VK.WAVES[w - 1], "%s không đụng đợt %d" % [id, w])
					continue
				var seen := {}
				var n := 0
				var hp := 0.0
				for g in ws[w - 1]:
					check(VK.ENEMY.has(g[0]) and VK.ENEMY_ROLE.has(g[0]) and not VK.is_boss(g[0]), "%s đợt %d: loài hợp lệ" % [id, w])
					var key := "%s/%d" % [g[0], VK.group_phase(g)]
					check(not seen.has(key), "%s đợt %d: trùng nhóm %s" % [id, w, key])
					seen[key] = true
					n += VK.group_count(g, w)
					hp += VK.group_count(g, w) * float(VK.ENEMY[g[0]].hp)
				check(n <= 22, "%s đợt %d: %d con, tối đa 22" % [id, w, n])
				var old := 0.0
				for g in VK.WAVES[w - 1]:
					old += VK.group_count(g, w) * float(VK.ENEMY[g[0]].hp)
				check(absf(hp / old - 1.0) <= 0.1, "%s đợt %d: máu %d so với %d, lệch quá 10%%" % [id, w, hp, old])
	check(VK.WAVES == base, "VK.WAVES không bị sửa")
