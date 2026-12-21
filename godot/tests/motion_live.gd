extends SceneTree
var main
var f := 0
var seen := {}
func _initialize():
	preload("res://scripts/game.gd").STARTER_UNIT = true
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
func _process(_delta):
	f += 1
	if f == 6:
		main.start_run()
	if f == 12:
		main.start_battle()
		var b = main.bview.battle
		b.q.clear()
		var u = b.units[0]
		u.hp = 100000.0
		u.max_hp = u.hp
		u.pos = 4.0
		var i := 0
		for type in ["bang_lang","hoa_ho","ngoc_quy","tu_lang","kim_ho"]:
			var e = b.spawn({"type":type,"el":"Mộc","row":i*0.5},7.0 + i*0.2)
			e.hp = 10000.0
			e.max_hp = e.hp
			i += 1
	if f > 12:
		var b = main.bview.battle
		for e in b.enemies:
			var state = ("scratch" if e.get("scratch",false) else "bite") if e.atk_t > 0 else "run"
			if main.bview._enemy_moving(e) or e.atk_t > 0:
				seen[e.type+state] = true
			if e.get("scratch",false) and b.t - e.bite_started > 0.6:
				e.alive = false
		if f in [95,210,350]:
			root.get_texture().get_image().save_png("res://../output/real%d.png"%f)
		if seen.size() == 15 or f >= 1200:
			print(seen)
			quit(0 if seen.size() == 15 else 1)
	return false
