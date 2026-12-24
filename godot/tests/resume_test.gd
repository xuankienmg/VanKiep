extends SceneTree
## Chạy: godot --headless --path godot -s res://tests/resume_test.gd
## Về màn chính giữ ván rồi tiếp tục; lưu ván ra đĩa và mở lại (run_save.gd). Dùng file riêng, không đụng ván của người chơi.

const Meta = preload("res://scripts/meta.gd")
const Game = preload("res://scripts/game.gd")
const RunSave = preload("res://scripts/run_save.gd")
const PATH := "user://test_run.dat"

var main
var f := 0
var fails := 0
var t0 := 0.0
var before: PackedByteArray


func check(cond: bool, name: String) -> void:
	if not cond:
		fails += 1
		print("  FAIL ", name)
	elif OS.get_environment("VK_VERBOSE") != "":
		print("  PASS ", name)


func new_main() -> void:
	main = load("res://main.tscn").instantiate()
	main.meta = Meta.new("")
	main.run_path = PATH
	root.add_child(main)


## Ván nạp lại phải chơi tiếp y hệt ván gốc: quay, đánh, hàng hoá, thưởng.
func test_same_future() -> void:
	for s in [3, 11, 27]:
		var a = Game.new(s, Meta.new("").run_mods())
		a.stones += 300
		for i in 6:
			a.spin()
		a.shop.relics.add("kiem_y_phu")
		var b = RunSave.unpack(RunSave.pack(a))
		check(b != null and RunSave.pack(b) == RunSave.pack(a), "Nạp lại giữ nguyên mọi trạng thái (seed %d)" % s)
		if b == null:
			continue
		check(b.shop.relics.has("kiem_y_phu"), "Giữ cổ vật")
		for g in [a, b]:
			g.spin()
			for u in g.units:
				if not u.choice.is_empty():
					g.choose_passive(u.id, u.choice[0])
			var bt = g.begin_battle()
			bt.run_to_end()
			g.finish_wave(bt.over)
			g.spin()
		check(RunSave.pack(a) == RunSave.pack(b), "Ván nạp lại diễn ra y hệt ván gốc (seed %d)" % s)


func test_bad_files() -> void:
	check(RunSave.unpack(PackedByteArray()) == null, "File rỗng thì bỏ qua")
	check(RunSave.unpack(var_to_bytes({"v": -1})) == null, "Khác phiên bản thì bỏ qua")
	var d: Dictionary = bytes_to_var(RunSave.pack(Game.new(1)))
	d.relics.owned = ["khong_con_mon_nay"]
	check(RunSave.unpack(var_to_bytes(d)) == null, "Món đã bị xoá khỏi game thì bỏ qua")
	check(RunSave.read("user://khong_co.dat") == null, "Không có file thì không có ván")


func _initialize() -> void:
	Game.STARTER_UNIT = true
	RunSave.erase(PATH)
	test_same_future()
	test_bad_files()
	new_main()


func _process(_d: float) -> bool:
	f += 1
	match f:
		3:
			check(not main.home_resume_btn.visible, "Chưa có ván thì ẩn nút Tiếp tục")
			main.start_run()
			check(FileAccess.file_exists(PATH), "Mở ván là lưu")
			before = RunSave.pack(main.G)
			main.start_battle()
		20:
			main._to_menu()
			t0 = main.bview.battle.t
			check(main.screen == "home" and main.home_resume_btn.visible, "Về màn chính thấy nút Tiếp tục")
		60:
			check(main.bview.battle.t == t0, "Trận tạm dừng khi ở màn chính")
			main.resume_run()
			check(main.screen == "play" and main.bview.battle != null, "Tiếp tục đúng trận đang đánh")
		100:
			check(main.bview.battle.t > t0, "Trận chạy tiếp")
			main.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
			check(FileAccess.get_file_as_bytes(PATH) == before, "Đóng game giữa trận: bản lưu là pha chuẩn bị của đợt")
			main.free()
			new_main()
		105:
			check(main.G != null and main.home_resume_btn.visible, "Mở lại game còn ván dở")
			check(RunSave.pack(main.G) == before, "Ván mở lại đúng như lúc lưu")
			main.resume_run()
			main.start_battle()
			main.bview.battle.over = "win"
			main._to_menu()
			check(main.screen == "home" and main.G.wave == 2 and main.bview.battle == null, "Rời lúc banner thắng: đợt được chốt")
			check(RunSave.read(PATH).wave == 2, "Bản lưu sang đợt 2")
			main.resume_run()
			main.G.veins = 0
			main.start_battle()
			main.bview.battle.over = "lose"
			main._to_menu()
			check(main.screen == "result" and not FileAccess.file_exists(PATH), "Hết ván: sang tổng kết, xoá bản lưu")
			main.start_run()
			main._to_menu()
			before = RunSave.pack(main.G)
			main.start_run()
			check(FileAccess.get_file_as_bytes(PATH) == RunSave.pack(main.G) and RunSave.pack(main.G) != before, "Mở ván mới khi còn ván dở: bản lưu là ván mới")
			RunSave.erase(PATH)
			print("FAILS: ", fails)
			quit(1 if fails > 0 else 0)
	return false
