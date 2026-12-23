extends Control
## Hoạt cảnh Thiên kiêu dùng đồng hồ của lượt quay, không thay đổi mô phỏng.
const VK = preload("res://scripts/data.gd")
const Txt = preload("res://scripts/text.gd")
const ECLIPSE = preload("res://assets/fx/shader/summon_eclipse.gdshader")
const DURATION := 2.95
const GOLD := Color("ffcc73")
const PAPER := Color("fff1cb")
var age := 0.0
var rate := 1.0
var subdued := false
var art: Texture2D
var sect: String
var element: String
var title_font: Font
var brush: Font
var sky := ColorRect.new()
var foreground := Control.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	z_index = 20
	clip_contents = true
	add_child(sky)
	sky.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = ECLIPSE
	mat.set_shader_parameter("landscape", VK.tex("res://assets/backgrounds/bg_lane.png"))
	sky.material = mat
	add_child(foreground)
	foreground.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	foreground.draw.connect(_paint)
	hide()


func begin(u: Dictionary, speed: float, low_flash: bool, caps: Font, script_font: Font) -> void:
	sect = VK.sect_name(u.sect)
	element = u.el
	art = VK.tex(VK.SECT[u.sect].portrait)
	title_font = caps
	brush = script_font
	rate = speed
	subdued = low_flash
	age = 0.0
	modulate.a = 0.0
	sky.material.set_shader_parameter("subdued", subdued)
	show()


func _process(delta: float) -> void:
	if not visible:
		return
	age += minf(delta, 0.1) * rate
	if age >= DURATION:
		hide()
		return
	modulate.a = smoothstep(0.22, 0.7, age) * (1.0 - smoothstep(2.45, DURATION, age))
	sky.material.set_shader_parameter("age", age)
	sky.material.set_shader_parameter("aspect", size.x / maxf(1.0, size.y))
	foreground.queue_redraw()


func _caption(font: Font, text: String, y: float, fs: int, col: Color) -> void:
	var px := maxi(12, roundi(fs * minf(size.x / 1440.0, size.y / 810.0)))
	var w := size.x * 0.46
	var pos := Vector2(size.x * 0.505, size.y * y)
	foreground.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, w, px, 5, Color(0.06, 0.02, 0.01, col.a))
	foreground.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, w, px, col)


func _paint() -> void:
	var appear := smoothstep(0.62, 1.12, age)
	var light := smoothstep(0.94, 1.25, age)
	var h := minf(size.y * 0.88, size.x * 0.55)
	var center := Vector2(size.x * 0.315, size.y * 0.56)
	var rect := Rect2(center - Vector2.ONE * h * 0.5, Vector2.ONE * h)
	rect.position.y += (1.0 - appear) * h * 0.12
	if art != null:
		var tint := Color("281209").lerp(Color.WHITE, light)
		foreground.draw_texture_rect(art, rect, false, Color(tint, appear))
	var border := size.y * 0.044
	for y in [0.0, size.y - border]:
		foreground.draw_rect(Rect2(0, y, size.x, border), Color("100b09"))
	for y in [border, size.y - border]:
		foreground.draw_line(Vector2(0,y), Vector2(size.x,y), Color(GOLD, 0.55), 1.5)
	var k := smoothstep(0.57, 1.02, age)
	_caption(title_font, Txt.t("ui.reveal.title"), 0.32, 24, Color(GOLD, k))
	_caption(brush, Txt.t("ui.reveal.quality"), 0.505 + 0.03 * (1.0 - k), 110, Color(PAPER, k))
	var mid := Vector2(size.x * 0.735, size.y * 0.56)
	var extent := Vector2(size.x * 0.155 * light, 0)
	foreground.draw_line(mid - extent, mid + extent, Color(GOLD, light), 1.5)
	foreground.draw_set_transform(mid, PI / 4.0)
	foreground.draw_rect(Rect2(-5,-5,10,10), Color(GOLD, light))
	foreground.draw_set_transform(Vector2.ZERO)
	_caption(title_font, sect, 0.65, 38, Color(PAPER, light))
	_caption(title_font, Txt.t("ui.reveal.element", {"el": VK.el_name(element)}), 0.716, 23, Color(VK.EL_COLOR[element].lightened(0.45), light))
