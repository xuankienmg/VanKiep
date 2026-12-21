extends Node2D
## Vẽ trên giao diện, không nhận focus hoặc chặn thao tác kéo thả.
const KUNAI := preload("res://assets/kunai.svg")
const HAND := """<svg xmlns="http://www.w3.org/2000/svg" width="36" height="36" viewBox="0 0 36 36">
<path fill="#f5dfaf" stroke="#211d18" stroke-width="2" stroke-linejoin="round"
 d="M8 16V9Q11 5 14 9V14 6Q17 2 20 6V14 8Q23 5 26 9V15 12Q31 9 31 15V21L26 30H12L3 19Q2 14 8 16Z"/>
<path fill="none" stroke="#694a33" stroke-width="1.6" stroke-linecap="round" d="M8 16L13 21M14 9V15M20 8V14M26 12V16M13 27H26"/>
<path fill="#a63726" stroke="#251e18" stroke-width="1.5" d="M11 27H27V32H11Z"/>
%s</svg>"""
const DROP_OK := """<circle cx="27" cy="27" r="8" fill="#226a54" stroke="#fff0c9"/>
<path d="M23 27L26 30 32 23" fill="none" stroke="white" stroke-width="2.5"/>"""
const DROP_NO := """<circle cx="27" cy="27" r="8" fill="#ac3627" stroke="#fff0c9"/>
<path d="M23 23L31 31M23 31L31 23" stroke="white" stroke-width="2.5"/>"""
const BADGES := {Input.CURSOR_DRAG: "", Input.CURSOR_CAN_DROP: DROP_OK, Input.CURSOR_FORBIDDEN: DROP_NO}
const LIFE := 0.76
var clicks: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	set_process(false)
	if DisplayServer.get_name() != "headless":
		for shape in [Input.CURSOR_ARROW, Input.CURSOR_POINTING_HAND]:
			Input.set_custom_mouse_cursor(KUNAI, shape, Vector2(1, 1))
		for shape in BADGES:
			var image := Image.new()
			if image.load_svg_from_string(HAND % BADGES[shape]) == OK:
				Input.set_custom_mouse_cursor(ImageTexture.create_from_image(image), shape, Vector2(16, 16))


func _exit_tree() -> void:
	if DisplayServer.get_name() != "headless":
		for shape in [Input.CURSOR_ARROW, Input.CURSOR_POINTING_HAND] + BADGES.keys():
			Input.set_custom_mouse_cursor(null, shape)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if clicks.size() >= 20:
			clicks.pop_front()
		clicks.append({"pos": event.position, "age": 0.0, "angle": rng.randf() * PI})
		set_process(true)
		queue_redraw()


func _process(delta: float) -> void:
	for click in clicks:
		click.age += delta
	while not clicks.is_empty() and clicks.front().age >= LIFE:
		clicks.pop_front()
	set_process(not clicks.is_empty())
	queue_redraw()


func _draw() -> void:
	for click in clicks:
		var p := float(click.age) / LIFE
		var ease := 1.0 - pow(1.0 - p, 3)
		var pos: Vector2 = click.pos
		draw_set_transform(pos, 0, Vector2(1.25, 0.7))
		for j in 2:
			var q := (p - j * 0.15) / 0.85
			if q < 0 or q >= 1:
				continue
			var ink := Color("174c44") if j == 0 else Color("fff8bf")
			ink.a = pow(1.0 - q, 1.5)
			draw_arc(Vector2.ZERO, 2 + 32 * (1 - pow(1 - q, 3)), 0, TAU, 64, ink, (1 - q) * 1.6 + 0.3, true)
		var fade := pow(1.0 - p, 2)
		for i in 15:
			var a := float(click.angle) + i * 2.4
			var r := (15 + 23 * (0.5 + 0.5 * sin(i * 47))) * ease
			var offset := Vector2(r * cos(a), r * sin(a) * 0.7 - 7 * sin(p * PI))
			var color := Color("fff5ac") if i % 3 == 0 else Color("225047")
			draw_set_transform(pos + offset * 1.25, a, Vector2(3.8 - 3 * p, 0.9) * 1.25)
			draw_circle(Vector2.ZERO, 1, Color(color, fade), true, -1, true)
		draw_set_transform(pos)
		draw_circle(Vector2.ZERO, 5 * (1 - p), Color(Color("fff8c7"), fade))
