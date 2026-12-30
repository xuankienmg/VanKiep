extends SceneTree
## Chụp độ kiếp: godot --path godot --resolution 1920x1080 --fixed-fps 60 -s res://tests/kiep_shot.gd -- win|fail → user://kiep_*.png

const Game = preload("res://scripts/game.gd")
const ENEMY = preload("res://scripts/data.gd").ENEMY

var main
var f := 0
var mode := "fail" if "fail" in OS.get_cmdline_user_args() else "win"
var todo: Array = []


func _initialize() -> void:
	Game.STARTER_UNIT = true
	Game.ROUTES_ON = false
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.run_path = ""


func setup() -> void:
	TranslationServer.set_locale("vi")
	preload("res://scripts/battle.gd").TK_ON = false # chiêu rút ngẫu nhiên có thể che chắn, đổi kết quả
	main.run_path = ""
	main.start_run()
	var G = main.G
	var u = G.units[0]
	u.realm = 1
	u.pts = Game.KET_DAN_PTS
	u.choice = []
	u.boons = []
	var o = G.make_unit("dan")
	o.pos = u.pos + 0.5
	o.row = u.row
	G.units.append(o)
	u.kiep = true
	main.render_play()
	f = 1
	todo = ["prep", "warn", "bolt_1", "bolt_2", "bolt_3", "end", "end_late", "after"]


func ready_for(name: String) -> bool:
	var b = main.bview.battle
	var k = main.bview._kiep
	match name:
		"prep": return f > 40
		"warn": return b != null and k.warn_k(main.bview) > 0.6
		"bolt_1": return k.seen > 0 and main.bview.clock - k.bolt_at > 0.03
		"bolt_2": return k.seen > 0 and main.bview.clock - k.bolt_at > 0.09
		"bolt_3": return k.seen > 0 and main.bview.clock - k.bolt_at > 0.22
		"end": return k.ended and main.bview.clock - k.end_at > 0.12
		"end_late": return k.ended and main.bview.clock - k.end_at > 0.9
	if mode == "fail": # chờ băng nhắc thử lại hiện rõ
		return b == null and k.ended and main.bview.banner_t > 0.5 and main.bview.banner_t < 1.4
	return b == null and k.ended and f % 45 == 0


func _process(_d: float) -> bool:
	f += 1
	if f == 5 and todo.is_empty():
		setup()
		return false
	if todo.is_empty():
		return false
	if f > 6000:
		print("HẾT GIỜ khi chờ ", mode, "/", todo[0])
		quit(1)
		return true
	if ready_for(todo[0]):
		root.get_texture().get_image().save_png("user://kiep_%s_%s.png" % [mode, todo[0]])
		if todo[0] == "prep":
			main.start_battle()
			var b = main.bview.battle
			b.q = [{"type": ENEMY.keys()[0], "row": 1.0, "t": 14.0}]
			for x in b.units:
				x.max_hp = 1000.0
				x.hp = 1000.0 if mode == "win" else 400.0
				x.dmg = 1e5
		todo.pop_front()
		if todo.is_empty():
			quit(0)
			return true
	return false
