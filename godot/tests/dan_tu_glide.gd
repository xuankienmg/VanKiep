extends SceneTree

# Render at 60 fps into output/dan-tu-preview/glide.
class GlideComparison extends "res://scripts/battle_view.gd":
	const DAN := "res://assets/characters_chibi/dan_su.png"

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_d25_idle(DAN)

	func _process(_delta: float) -> void:
		pass

	func label(x: float, y: float, msg: String, px: int) -> void:
		draw_string(ThemeDB.fallback_font, Vector2(x - 240, y), msg, HORIZONTAL_ALIGNMENT_CENTER, 480, px, Color("ffe9bd"))

	func _draw() -> void:
		draw_texture_rect(preload("res://assets/backgrounds/bg_lane.png"), Rect2(0, 0, 1080, 540), false)
		draw_rect(Rect2(0,0,1080,76),Color("152d2cf5"))
		draw_rect(Rect2(0,490,1080,50),Color("152d2cf5"))
		draw_line(Vector2(540,0),Vector2(540,490),Color("ffe9bd99"),2)
		label(270,47,"BƯỚC CHÂN · V1",24)
		label(810,47,"LƯỚT KHÍ · V2",24)
		var t := fmod(clock, 3.6)
		var walk := clampf(t - 0.65, 0, 1.2)
		var hit := t - 2.2
		var moving := walk > 0 and walk < 1.2
		var attacking := hit >= 0 and hit < 0.4
		var action := "attack" if attacking else ("step" if moving else "idle")
		var intent := smoothstep(0,0.12,hit)*(1-smoothstep(0.15,0.38,hit))
		var stride := sin(TAU * walk / 0.6)
		label(540,522,"ĐAN TU    /    " + ("Ra đòn" if attacking else ("Di chuyển" if moving else "Đứng yên")),21)
		for side in 2:
			var u := walk / 1.2
			var lift := smoothstep(0,0.28,u)*(1-smoothstep(0.70,1,u))
			var speed := sin(PI*u)
			var progress := u - sin(TAU*u)/TAU if side else u
			var land := sin(PI*clampf((t-1.85)/0.19,0,1)) if side else 0.0
			var x := 178.0 + side*540 + progress*172.8 + intent*12
			var feet := Vector2(x,447)
			draw_set_transform(feet - Vector2(0,22),0,Vector2(1,0.18))
			for j in range(12,0,-1):
				draw_circle(Vector2.ZERO,42+j*4+side*lift*9,Color(0.13,0.08,0.04,0.04-side*lift*0.021))
			draw_set_transform(Vector2.ZERO)
			if side and moving:
				for k in 3:
					var line := PackedVector2Array()
					for j in 36:
						var f := j/35.0
						line.append(Vector2(x+24-f*(85+108*speed),423-lift*(14+8*k+f*22)+sin(f*7-8*t+k)*6))
					draw_polyline(line,Color(0.5,1,0.73,0.14*lift),6,true)
					draw_polyline(line,Color(1,1,0.76,0.64*lift),1.6,true)
				for k in 19:
					var f := fmod(k*0.618+t*1.4,1.0)
					draw_circle(Vector2(x+12-f*186,418-52*f+sin(k*13.0)*20),1.8,Color(1,1,0.68,lift*sin(PI*f)))
			_rot = 0.0147*intent + (0.102*speed*speed-0.028*land if side else stride*0.0112)
			_sq = Vector2(1+0.012*land,1-0.025*land)
			var at := hit if attacking else (walk if moving else -1.0)
			var height := lift*(31+5*speed) if side else stride*stride*2
			sprite(DAN,feet-Vector2(0,height),300,Color.WHITE,REALM_RIM[0],0.65,0,"idle" if side and moving else action,-1.0 if side and moving else at)
			var hand_offset := Vector2(183*_rot,-height+94*_rot+land*4)
			_rot = 0
			_sq = Vector2.ONE
			if is_visible_in_tree():
				var orb := feet + hand_offset + Vector2(94+intent*27,-187-intent*27)
				for j in range(16,0,-1):
					draw_circle(orb,j*(1.5+intent),Color(0.86,1,0.48,0.02+intent*0.025))

func _initialize() -> void:
	render.call_deferred()

func render() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1080,540)
	var view := GlideComparison.new()
	root.add_child(view)
	view.size = root.size
	var dir := ProjectSettings.globalize_path("res://../output/dan-tu-preview/glide/")
	DirAccess.make_dir_recursive_absolute(dir)
	var start := int(OS.get_environment("DAN_START"))
	for i in range(start-3,216):
		view.clock = max(i,0)/60.0
		view.queue_redraw()
		await RenderingServer.frame_post_draw
		if i >= start and root.get_texture().get_image().save_png(dir+"%03d.png"%i) != OK:
			quit(1)
			return
	quit()



