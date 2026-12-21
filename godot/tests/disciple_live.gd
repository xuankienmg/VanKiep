extends SceneTree
const VK = preload("res://scripts/data.gd")
var main
var frame := 0
var checked := {}
var moved := {}

func _initialize():
	main = load("res://main.tscn").instantiate()
	root.add_child(main)

func _process(_dt):
	frame += 1
	if frame == 6:
		main.start_run()
	if frame == 12:
		main.G.units.clear()
		var i := 0
		for key in ["thu","tran","khoi","loi","dan","kiem","the"]:
			var unit = main.G.make_unit(key)
			unit.pos = 1.0 + 1.1 * floori(i / 3.0)
			unit.row = i % 3
			if key == "the":
				unit.pos = 4.0
				unit.row = 1.0
			main.G.units.append(unit)
			i += 1
		var sim = main.G.begin_battle()
		sim.q.clear()
		for row in 3:
			var target = sim.spawn({"type":"quy","row":row,"el":"Kim"},9.0)
			target.hp = 10000.0
			target.max_hp = target.hp
		for u in sim.units:
			u.hp = 10000.0
			u.max_hp = u.hp
		main.bview.start(sim)
		main.render_play()
	if frame <= 12:
		return false
	var v = main.bview
	for u in v.battle.units:
		if v._unit_stride.has(u.ord):
			moved[u.sect] = true
		if u.has("attack_started") and v._vt() - u.attack_started > 0.39:
			checked[u.sect] = true
	if frame == 95 or frame == 215:
		root.get_texture().get_image().save_png("res://../output/disciples_%d.png"%frame)
	if frame > 215 and moved.size() == VK.SECT.size() and checked.size() == VK.SECT.size():
		print("PASS step ",moved.keys()," attack ",checked.keys())
		return true
	if frame > 540:
		push_error("Incomplete: %s %s" % [moved,checked])
		quit(1)
	return false
