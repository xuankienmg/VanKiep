extends "res://scripts/ui/ui_admin.gd"
## Giao diện Vận Kiếp: 4 màn — Màn hình chính, Tông Môn Truyền Thừa, Màn hình game, Màn hình tổng kết.
## Mã từng màn nằm ở scripts/ui/ (chuỗi kế thừa, cùng chung trạng thái); file này chỉ khởi động và nhịp khung.


func _ready() -> void:
	randomize()
	if meta == null:
		meta = Meta.new()
	sfx = Sfx.new()
	add_child(sfx)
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
	show_screen("home")


func _process(_d: float) -> void:
	sfx.combat = screen == "play" and bview.battle != null and bview.battle.over == ""
	if screen == "play" and btn_go != null and btn_go.visible:
		var dragging := get_viewport().gui_is_dragging()
		btn_go.modulate.a = 0.0 if dragging else 1.0
		btn_go.mouse_filter = MOUSE_FILTER_IGNORE if dragging else MOUSE_FILTER_STOP
	if rolling and roll_t > -100.0:
		_roll_process(_d)
	if screen == "play" and G != null and bview.battle != null:
		var b = bview.battle
		_render_header()
		strip_t -= _d
		if strip_t <= 0.0:
			strip_t = 0.25
			_render_wave_strip()
			_render_roster() # máu trên thẻ đội hình
			if dock_tab == "stats":
				_render_stats() # sát thương cập nhật theo trận
