extends SceneTree
const Game = preload("res://scripts/game.gd")
const VK = preload("res://scripts/data.gd")
const SECTS = ["kiem","the","loi","dan","thu","tran","khoi"]
const FOLDER = "res://../output/disciple_frames"
class Preview extends "res://scripts/battle_view.gd":
	var frame := 0
	func _process(_dt: float) -> void:
		queue_redraw()

	func _hp_bar(_canvas: CanvasItem, _track: Rect2, _fraction: float, _ghost: float, _pigment: Color, _boss := false) -> void:
		pass

	func _draw_tk_bar(_u, _x: float, _y: float, _w: float, _a: float) -> void:
		pass

	func _draw() -> void:
		draw_rect(Rect2(0,0,1440,810),Color("16252d"))
		var t := frame / 60.0
		clock = t
		battle.t = t
		for i in battle.units.size():
			var u = battle.units[i]
			u.pos = 4.0
			u.prev_pos = u.pos - (VK.UNIT_SPEED * Battle.DT if t >= 0.2 and t < 1.4 else 0.0)
			_tick_unit_stride(u, 1.0/60.0)
			if t >= 1.5:
				u.attack_started = 1.5 if t < 2.3 else 2.3
			u.atk_t = maxf(0.0,0.28 - (t-u.get("attack_started",-10.0)))
			var center := Vector2(145+350*i,254) if i<4 else Vector2(320+350*(i-4),585)
			_cam = Transform2D(0, Vector2.ONE*2.85, 0, center-2.85*Vector2(xp(u.pos),gy(1)))
			_xf(Vector2.ZERO)
			_draw_battle_unit(u)
			draw_set_transform_matrix(Transform2D.IDENTITY)
			draw_string(ThemeDB.fallback_font,center+Vector2(-125,48),VK.sect_name(u.sect),HORIZONTAL_ALIGNMENT_CENTER,250,26,Color("f5dfac"))

var view := Preview.new()

func _initialize():
	view.game = Game.new(3)
	view.game.units.clear()
	for key in SECTS:
		var unit = view.game.make_unit(key)
		unit.pos = 4.0
		view.game.units.append(unit)
	view.battle = view.game.begin_battle()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	root.add_child(view)
	view.size = Vector2(1440,810)
	RenderingServer.frame_post_draw.connect(capture)

func capture():
	if view.frame % 2 == 0:
		var img := root.get_texture().get_image().get_region(Rect2i(0,0,1400,672))
		img.save_png(FOLDER+"/%03d.png" % view.frame)
	view.frame += 1
	if view.frame == 180:
		quit()
