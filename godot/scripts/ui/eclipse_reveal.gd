extends Control
## Hoạt cảnh Thiên kiêu dùng đồng hồ của lượt quay, không thay đổi mô phỏng.
const VK = preload("res://scripts/data.gd")
const Txt = preload("res://scripts/text.gd")
const ECLIPSE = preload("res://assets/fx/shader/summon_eclipse.gdshader")
const PEERLESS_SKY = preload("res://assets/fx/shader/peerless_sky.gdshader")
var eclipse_mat: ShaderMaterial
var peerless_mat := ShaderMaterial.new()
const DURATION := 2.95
const GOLD := Color("ffcc73")
const PAPER := Color("fff1cb")
var peerless := false
var duration := DURATION
var age := 0.0
var rate := 1.0
var subdued := false
var art: Texture2D
var sect: String
var tone: Color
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
	eclipse_mat = mat
	peerless_mat.shader = PEERLESS_SKY
	sky.material = mat
	add_child(foreground)
	foreground.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	foreground.draw.connect(_paint)
	hide()


func begin(u: Dictionary, speed: float, low_flash: bool, caps: Font, script_font: Font) -> void:
	sect = VK.sect_name(u.sect)
	tone = VK.TONE[VK.sect_tone(u.sect)]
	peerless = u.get("shiny", false)
	duration = 4.2 if peerless else DURATION
	sky.material = peerless_mat if peerless else eclipse_mat
	art = VK.portrait_texture(u)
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
	if age >= duration:
		hide()
		return
	modulate.a = smoothstep(0.22, 0.7, age) * (1.0 - smoothstep(duration - 0.5, duration, age))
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
	if peerless:
		_paint_peerless()
		return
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
	_caption(title_font, sect, 0.67, 38, Color(tone.lightened(0.6), light))


func _celestial_gate(center: Vector2, radius: float) -> void:
	var open := smoothstep(0.32, 1.08, age)
	if open <= 0.0:
		return
	var strength := 0.42 if subdued else 1.0
	var r := radius * (0.32 + 0.68 * open)
	for i in 5:
		var col: Color = VK.FIVE_COLORS[i]
		var a := i * TAU / 5.0 + age * 0.42
		for j in 3:
			var angle := a if j != 1 else -a
			var ring := r * (0.86 + j * 0.07)
			foreground.draw_arc(center, ring, angle, angle + 1.19, 36, Color(col, strength * open * 0.8), 2.0 if j != 1 else 4.0, true)


func _paint_peerless() -> void:
	var center := size * Vector2(0.297, 0.485)
	var h := minf(size.y, size.x * 0.57)
	var emerge := smoothstep(0.68, 1.12, age)
	var light := smoothstep(0.96, 1.34, age)
	_celestial_gate(center, h * 0.435)
	# A rotating gold star chart behind the portrait.
	for i in 60:
		var dir := Vector2.from_angle(i * TAU / 60.0 - age * 0.16)
		var pt := center + dir * h * 0.405
		foreground.draw_line(pt, pt + dir * h * (0.026 if i % 5 == 0 else 0.009), Color(GOLD, 0.78 * emerge), 1.5, true)
	if art != null:
		var side := h * (0.99 + 0.12 * (1.0 - light) + 0.035 * smoothstep(1.3, 4.2, age))
		var origin := center + Vector2(-side * 0.5, -h * 0.415 + (1.0 - emerge) * h * 0.13)
		var tint := Color("101237").lerp(Color.WHITE, light)
		foreground.draw_texture_rect(art, Rect2(origin, Vector2.ONE * side), false, Color(tint, emerge))
	var crown := smoothstep(0.86, 1.32, age)
	_caption(title_font, Txt.t("ui.reveal.fortune"), 0.305, 32, Color(GOLD, crown))
	var k := smoothstep(1.04, 1.53, age)
	var k2 := smoothstep(1.33, 1.84, age)
	var vi := Txt.current_locale() == "vi"
	_caption(brush, "Tuyệt thế" if vi else "Peerless", 0.46 + (1.0 - k) * 0.06, 88, Color("a5efff", k))
	_caption(brush, "Thiên Kiêu" if vi else "Prodigy", 0.61 + (1.0 - k2) * 0.05, 122, Color("fff0bd", k2))
	var line := size * Vector2(0.735, 0.665)
	for sign_x in [-1.0, 1.0]:
		foreground.draw_line(line + Vector2(sign_x * 12, 0), line + Vector2(sign_x * size.x * 0.15 * k2, 0), Color(GOLD, k2), 1.6)
	foreground.draw_arc(line, h * 0.008, 0, TAU, 24, Color(GOLD, k2), 1.6, true)
	_caption(title_font, sect, 0.76, 43, Color("d8f7ff", smoothstep(1.55, 2.02, age)))
