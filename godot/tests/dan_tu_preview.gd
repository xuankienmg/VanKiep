extends SceneTree

# Render at 60 fps into output/dan-tu-preview/frames.
class Comparison extends "res://scripts/battle_view.gd":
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
		label(270,47,"HIỆN TẠI",24)
		label(810,47,"ĐỀ XUẤT",24)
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
			var x := 178.0 + side*540 + walk*144 + intent*12
			var feet := Vector2(x,447)
			draw_set_transform(feet - Vector2(0,22),0,Vector2(1,0.18))
			for j in range(12,0,-1):
				draw_circle(Vector2.ZERO,42+j*4,Color(0.13,0.08,0.04,0.04 if side else 0.025))
			draw_set_transform(Vector2.ZERO)
			_rot = (0.042*intent + stride*0.032) * (0.35 if side else 1.0)
			_sq = Vector2(1.0+intent*0.025,1.0-intent*0.02) if not side else Vector2.ONE
			var at := hit if attacking else (walk if moving else -1.0)
			sprite(DAN,feet-Vector2(0,stride*stride*(2 if side else 6)),300,Color.WHITE,REALM_RIM[0],0.65 if side else 1.2,0,action if side else "idle",at if side else -1.0)
			_rot = 0
			_sq = Vector2.ONE
			if side:
				var orb := feet + Vector2(94+intent*27,-187-intent*27)
				for j in range(16,0,-1):
					draw_circle(orb,j*(1.5+intent),Color(0.86,1,0.48,0.02+intent*0.025))

func _initialize() -> void:
	render.call_deferred()

func render() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1080,540)
	var view := Comparison.new()
	root.add_child(view)
	view.size = root.size
	var dir := ProjectSettings.globalize_path("res://../output/dan-tu-preview/frames/")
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


