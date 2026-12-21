extends SceneTree

class Preview extends "res://scripts/battle_view.gd":
	var frame := 0
	var legacy := false
	func _yeu_pose(e) -> Array:
		if e.boss and frame >= 105:
			return YeuFx.body_pose(e.s2, (frame - 146) / 60.0)
		return super(e)

	func _process(_dt: float) -> void:
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(0,0,1440,810), Color("263438"))
		var t := frame / 60.0
		clock = t
		battle.t = 5.0 + t
		for i in battle.enemies.size():
			var e = battle.enemies[i]
			var elapsed := t - (2.0 if t >= 2.0 else 1.0)
			e.pos = 6.0 + maxf(1.0 - t, 0.0) * e.sp
			e.prev_pos = e.pos + (0.01 if t < 1.0 else 0.0)
			_walk_t[e.ord] = t * e.sp / WALK_REF_SP
			if t < 1.0:
				_last_stride[e.ord] = Vector2(_vt(), _walk_t[e.ord])
			e.bite_started = battle.t - elapsed if t >= 1.0 and (not e.boss or t < 2.0) else -100.0
			e.scratch = t >= 2.0 and not e.boss and e.ai == ""
			e.atk_t = maxf(0.0, 0.28 - (battle.t - e.bite_started))
			var center := Vector2(142 + i*280, 206)
			var zoom := 2.6
			if legacy:
				center = Vector2(120 + i*232, 189)
				zoom = 2.35
				if e.boss:
					center = Vector2(238 + (i-6)*466, 587)
					zoom = 1.1
			_cam = Transform2D(0.0, Vector2.ONE*zoom, 0.0, center - zoom*Vector2(ex(e.pos),gy(1)))
			_xf(Vector2.ZERO)
			_enemy_bars.clear()
			_draw_enemy(e, 1.0)
			_enemy_labels.clear()
			draw_set_transform_matrix(Transform2D.IDENTITY)
			draw_string(ThemeDB.fallback_font, center+Vector2(-125,56), e.name, HORIZONTAL_ALIGNMENT_CENTER,250,26,Color("f5dfac"))

var view := Preview.new()
var folder := "res://../output/yeu_frames"

func _initialize():
	view.game = preload("res://scripts/game.gd").new(3)
	view.battle = view.game.begin_battle()
	var types := ["bang_lang","hoa_ho","ngoc_quy","tu_lang","kim_ho"]
	if "--legacy" in OS.get_cmdline_user_args():
		view.legacy = true
		folder = "res://../output/legacy_frames"
		types = ["lang","ho","quy","thi","nha","vu","lang_vuong","ho_vuong","huyen_quy"]
	for type in types:
		view.battle.spawn({"type":type,"el":"Mộc"}, 6.0)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	root.add_child(view)
	view.size = Vector2(1440,810)
	RenderingServer.frame_post_draw.connect(capture)

func capture():
	var f := view.frame
	if f % 2 == 0:
		var img := root.get_texture().get_image().get_region(Rect2i(0,0,1400,680 if view.legacy else 294))
		img.save_png(folder + "/%03d.png" % f)
	view.frame += 1
	if f == 178:
		quit()
