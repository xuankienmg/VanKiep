extends "res://tests/tk_demo.gd"

var overlay = preload("res://scripts/thien_tran/rain.gd").new()

func _initialize():
	capture = false
	super()
	order = [4]

func _start(i:int):
	super(i)
	title.visible = false
	overlay.in_battle = true
	overlay.visible = false
	main.bview.add_child(overlay)
	overlay.set_process(false)

func _process(delta:float) -> bool:
	var done := super(delta)
	if idx < 0 or done: return done
	var view = main.bview
	var b = view.battle
	# This isolated demo supplies its own cast animation.
	while not view._tk_q.is_empty():
		view._tk_flush(view._tk_q.pop_front())
	overlay.visible = false
	overlay.transform = view._cam
	overlay.strikes.clear()
	overlay.top = ((view.get_global_transform()*view._cam).affine_inverse()*main.field_wrap.get_global_rect().position).y
	if b.t < CAST_AT:
		var caster = b.units[0]
		var radius := float(VK.ACTIVES["kiem.dai_canh"].r)
		var target = Actives._crowd(b,caster,float(caster.range),radius)
		if target != null:
			overlay.center = Vector2(view.xp(target.pos),view.gy(target.row))
			overlay.radius = radius*76.0*view.sc(target.row)
			overlay.t = float(b.t)+0.01
			overlay.aimed = overlay.center
			overlay.remaining = CAST_AT-float(b.t)
			overlay.visible = true
	for v in b.vfx:
		if v.kind == "tk_dai_canh_hit":
			overlay.strikes.append({"age":float(v.max)-float(v.life),"pos":Vector2(view.xp(v.to),view.gy(v.tr))+view._shake_off})
		if v.kind != "tk_dai_canh_tran": continue
		v.erase("tran")
		v.px = true
		overlay.center = Vector2(view.xp(v.to),view.gy(v.tr))+view._shake_off
		overlay.radius = float(v.floor_r)*76.0*view.sc(v.tr)


		overlay.t = maxf(0.10,float(v.max)-float(v.life))
		overlay.modulate.a = smoothstep(0,0.18,float(v.life))
		overlay.visible = true
	for z in b.zones:
		if z.kind != "sword_array": continue
		overlay.count = int(z.i)
		overlay.remaining = float(z.next)-float(b.t)
		var targets: Array = b.enemies.filter(func(o): return o.alive and b.dist(o,z)<=z.r+0.000001)
		targets.sort_custom(func(x,y):
			var dx: float = b.dist(x,z)
			var dy: float = b.dist(y,z)
			return dx<dy if absf(dx-dy)>0.000001 else x.ord<y.ord)
		overlay.aimed = overlay.center
		if not targets.is_empty():
			var enemy = targets[int(z.i)%targets.size()]
			overlay.aimed = Vector2(view.xp(enemy.pos),view.gy(enemy.row))+view._shake_off
	overlay.queue_redraw()
	return false


