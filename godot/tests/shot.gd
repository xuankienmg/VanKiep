extends SceneTree
## Chụp các màn để kiểm tra UI: godot --path godot -s res://tests/shot.gd
var main
var f := 0


func _initialize() -> void:
	preload("res://scripts/game.gd").STARTER_UNIT = true # cảnh chụp dùng Thể tu khởi đầu
	main = load("res://main.tscn").instantiate()
	root.add_child(main)


func snap(name: String) -> void:
	root.get_texture().get_image().save_png("user://shot_%s.png" % name)


func _process(_d: float) -> bool:
	f += 1
	match f:
		10:
			snap("home")
			main.show_screen("tree")
		25:
			snap("tree")
			main.start_run()
			# cho Thể tu khởi đầu sẵn Trúc Cơ để xem kĩ năng chủ động
			main.G.units[0].pts = 6
			main.G.units[0].realm = 1
			main.G.units[0].skills = {"the.a": 1, "the.b": 1}
			# ép miss = 2 để lần quay chắc trúng hàng giữa (Khí vận)
			main.G.miss = 2
			main.do_spin()
		38:
			snap("rolling")
		72:
			snap("hit")
		92:
			snap("drop")
		148:
			snap("summon") # giữa lúc triệu hồi: trận pháp ở chân, đệ tử mới đang hiện dần
		160:
			snap("recruit")
			# đệ tử mới đã tự ra sân: dời người mới nhất tới vị trí 3.25, chọn Thể tu để xem chỉ số
			if main.G.units.size() > 1:
				main._on_place(main.G.units[-1].id, 3.25, 0)
				main.G.sel = main.G.units[0].id
				main.render_play()
		175:
			snap("prep")
			main.start_battle()
			main.bview.speed = 2.0
		300:
			snap("battle")
		310:
			main.bview.skip()
		312:
			main.G.wave = preload("res://scripts/game.gd").WAVE_COUNT
			main.G.veins = 0
			main.bview.battle.over = "lose"
			main._continue_after_battle()
		325:
			snap("result")
			return true
	return false
