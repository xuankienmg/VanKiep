extends "res://scripts/ui/ui_admin.gd"
## Giao diện Cultivation Slots: 4 màn — Màn hình chính, Tông Môn Truyền Thừa, Màn hình game, Màn hình tổng kết.
## Mã từng màn nằm ở scripts/ui/ (chuỗi kế thừa, cùng chung trạng thái); file này chỉ khởi động và nhịp khung.


const Display = preload("res://scripts/display.gd")


func _ready() -> void:
	randomize()
	var real := get_tree().current_scene == self # chạy game thật; test dựng main bằng tay thì không đụng bản lưu, cửa sổ
	if real:
		preload("res://scripts/user_dir.gd").migrate() # trước khi nạp hồ sơ và tùy chọn
	if meta == null:
		meta = Meta.new()
	sfx = Sfx.new()
	add_child(sfx)
	if real:
		Display.apply(get_window(), sfx.fullscreen, sfx.win_size)
	_build_theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = C_BG
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	_build_home()
	_build_tree()
	_build_play()
	_build_result()
	_build_overlay()
	_build_admin() # bảng Admin (F1)
	var pointer_layer := CanvasLayer.new()
	pointer_layer.layer = 100
	add_child(pointer_layer)
	pointer_layer.add_child(preload("res://scripts/ui/ink_pointer.gd").new())
	bview.sfx = sfx
	if run_path == "" and real:
		run_path = "user://profile_run.dat"
	if run_path != "":
		G = RunSave.read(run_path)
		if G != null:
			_bind_run()
	show_screen("home")


## F11 / Alt+Enter: bật tắt toàn màn hình.
func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and (ev.keycode == KEY_F11 or (ev.keycode == KEY_ENTER and ev.alt_pressed)):
		sfx.fullscreen = not sfx.fullscreen
		sfx.save_options()
		Display.apply(get_window(), sfx.fullscreen, sfx.win_size)
		get_viewport().set_input_as_handled()
		return
	super(ev)


func _process(_d: float) -> void:
	sfx.combat = screen == "play" and bview.battle != null and bview.battle.over == ""
	bview.banner_hold = overlay.visible
	sfx.at_home = screen == "home" or screen == "tree"
	if not sfx.combat:
		preload("res://scripts/cutout_rig.gd").warm_next() # dựng sẵn rối xương đệ tử, mỗi khung một môn (chỉ lúc chưa giao chiến)
	if rolling and roll_t > -100.0:
		_roll_process(_d)
	if screen == "play" and G != null and bview.battle != null:
		var b = bview.battle
		_render_header()
		strip_t -= _d
		if strip_t <= 0.0:
			strip_t = 0.25
			_render_foes()
			_tick_roster() # máu trên thẻ đội hình
			if side == "stats":
				_render_stats() # sát thương cập nhật theo trận
