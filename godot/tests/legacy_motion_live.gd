extends SceneTree
## Smoke test in the game renderer. Each actor finishes before the next approaches.
var main
var frame := 0
var pending := ["lang","ho","quy","thi","nha","vu","lang_vuong","ho_vuong","huyen_quy"]
var actor: Dictionary
var seen := {}
var completed := -1.0

func _initialize():
	preload("res://scripts/game.gd").STARTER_UNIT = true
	main = load("res://main.tscn").instantiate()
	root.add_child(main)

func next_actor(b):
	var unit = b.units[0]
	unit.pos = 3.0
	unit.row = 1.0
	unit.prev_pos = unit.pos
	unit.max_hp = 100000.0
	unit.hp = unit.max_hp
	actor = b.spawn({"type":pending.pop_front(),"el":"Mộc","row":1.0}, 7.0)
	actor.hp = 10000.0
	actor.max_hp = actor.hp
	actor.s2_t = b.t + 2.7
	seen.clear()
	completed = -1.0

func _process(_delta):
	frame += 1
	if frame == 6:
		main.start_run()
	if frame == 12:
		main.start_battle()
		main.bview.speed = 2.0
		main.bview.battle.q.clear()
		next_actor(main.bview.battle)
	if frame <= 12:
		return false
	var view = main.bview
	var b = view.battle
	if view._enemy_moving(actor):
		seen.move = true
	if actor.atk_t > 0 and actor.has("bite_started") and b.t - actor.bite_started < 0.3:
		seen["scratch" if actor.get("scratch",false) else "strike"] = true
	if actor.boss and float(view._yeu_pose(actor)[3]) >= 0.0:
		seen.special = true
	var done: bool = seen.has("move") and seen.has("strike") and (seen.has("special") if actor.boss else (actor.ai != "" or seen.has("scratch")))
	if done and completed < 0.0:
		completed = b.t
	if done and b.t - completed > 0.8:
		print(actor.type, " ", seen)
		if pending.is_empty():
			print("PASS 9/9")
			return true
		actor.alive = false
		next_actor(b)
	if b.t - actor.born > 14.0 or frame > 3000:
		push_error("Missing motion: %s %s" % [actor.type, seen])
		quit(1)
	return false
