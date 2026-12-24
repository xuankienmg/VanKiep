extends SceneTree
## Demo bàn chiêu mộ chấn động khi ra Chân truyền / Thiên kiêu, chạy trong màn chơi thật:
##   godot --path godot --resolution 1440x810 -s res://tests/quake_demo.gd      — phím 2 = Chân truyền, 3 = Thiên kiêu
##   … --fixed-fps 60 -s res://tests/quake_demo.gd -- <2|3> <thư mục>           — ghi khung hình 30 fps rồi thoát
## Ván demo không lưu ra đĩa; phẩm của đệ tử vừa chiêu mộ bị ép để chắc chắn có dị tượng.

var main
var f := 0
var started := false
var rec_q := 0
var rec_dir := ""
var shots: Array = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 2:
		rec_q = int(args[0])
		rec_dir = args[1]
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	root.window_input.connect(_on_key)


func _on_key(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_2, KEY_3]:
		roll(e.keycode - KEY_0)


## Quay tới khi trúng đúng một đường, rồi ép phẩm đệ tử vừa ra.
func roll(q: int) -> void:
	if not started or main.rolling:
		return
	for k in 400:
		main.G.stones = 9999
		main.G.units.clear()
		main.do_spin()
		if not main.rolling or main.roll_info.steps[0].hits.size() == 1:
			break
		main.rolling = false
		main.G.encounter = {}
		main.render_play()
	for s in main.roll_info.steps:
		for id in s.get("recruit_ids", []):
			var u = main.G.get_unit(int(id))
			if u != null:
				u.q = q


func _process(_d: float) -> bool:
	f += 1
	if f == 12:
		main.start_run()
	if f == 20:
		started = true
		if rec_q > 0:
			roll(rec_q)
	if rec_q == 0 or f <= 20:
		return false
	if main.roll_t < -100.0 or main.roll_t > float(main.roll_stop.max()) - 0.4: # từ lúc sắp chốt cung cuối
		if f % 2 == 0:
			var im := root.get_texture().get_image()
			im.resize(960, 540, Image.INTERPOLATE_BILINEAR)
			shots.append(im)
	if shots.size() >= (75 if rec_q == 2 else 155) or not main.rolling:
		for i in shots.size():
			shots[i].save_jpg("%s/%03d.jpg" % [rec_dir, i], 0.92)
		print("đã ghi ", shots.size(), " khung")
		return true
	return false
