extends Control
## Đột phá trên sân. Mốc nở sen và kết đan khớp với build_summon.mjs.
signal finished

const VK = preload("res://scripts/data.gd")
const Txt = preload("res://scripts/text.gd")
const FACE = preload("res://assets/fonts/AlegreyaSans-Bold.ttf")
const JADE := Color("55ffd9")
const GOLD := Color("ffbf37")
var foot: Vector2
var caption: String
var golden: bool
var age := 0.0
var reduced: bool


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	cancel()


func cancel() -> void:
	hide()
	set_process(false)


func begin(u, low_flash: bool) -> void:
	var field = get_parent()
	foot = Vector2(field.xp(u.pos), field.gy(u.row))
	caption = Txt.t("ui.reveal.realm", {"sect": VK.sect_name(u.sect), "realm": VK.realm_name(u.realm)})
	golden = u.realm == 2
	reduced = low_flash
	age = 0.0
	show()
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	age += minf(delta, 0.1)
	if age >= (2.10 if golden else 1.78):
		cancel()
		finished.emit()
		return
	queue_redraw()


func _halo(p: Vector2, radius: float, color: Color, power: float) -> void:
	for i in range(8, 0, -1):
		draw_circle(p, radius * i / 8.0, Color(color, power * 0.09), true, -1, true)


func _draw() -> void:
	var color := GOLD if golden else JADE
	var peak := 0.76 if golden else 0.55
	var charge := smoothstep(0.0, peak, age)
	var release := smoothstep(peak, peak + 0.74, age)
	var end := 2.10 if golden else 1.78
	var fade := 1.0 - smoothstep(end - 0.55, end, age)
	var power := fade * (0.5 if reduced else 1.0)
	var ring := 22.0 + 26.0 * charge + 18.0 * release
	draw_set_transform(foot, 0, Vector2(1, 0.31))
	for r in [ring, ring * 0.86, ring + 42.0 * release]:
		draw_arc(Vector2.ZERO, r, 0, TAU, 80, Color(color, power*charge*(1.0-release*0.55)), 3.0, true)
	draw_set_transform(Vector2.ZERO)
	var above := foot - Vector2(0, 125)
	_halo(foot, ring, color, power * charge * 0.7)
	if golden:
		_draw_core(above, charge, release, power)
	else:
		_draw_lotus(charge, release, power)
	for i in 28:
		var k := fposmod(age * 0.79 + i * 0.618, 1.0)
		var angle := i * 2.4 + age * 1.8
		var x := cos(angle) * (45.0 + 28.0 * release)
		var pt := foot + Vector2(x, -k * 169.0)
		if golden and age < peak:
			pt = above + Vector2.from_angle(angle) * (1.0-charge) * (48.0 + k * 86.0)
		var sparkle := Color(color.lightened(0.52), power * sin(k * PI))
		draw_line(pt-Vector2(0,3), pt+Vector2(0,3), sparkle, 2.0, true)
		draw_line(pt-Vector2(2,0), pt+Vector2(2,0), sparkle, 1.3, true)
	var a := smoothstep(0.15, peak, age) * fade
	var origin := Vector2(0, 64 - 8 * charge)
	draw_string_outline(FACE, origin, caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, 25, 7, Color(0.085,0.045,0.025,a))
	draw_string(FACE, origin, caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, 25, Color(color.lightened(0.32),a))


func _draw_lotus(charge: float, release: float, power: float) -> void:
	for i in 10:
		var a := TAU * i / 10 + age * 0.35
		var dir := Vector2(cos(a), sin(a)*0.32)
		var base := foot + dir * 22.0
		var tip := foot + dir * (30.0 + charge*48.0) - Vector2(0, 56.0 - 25.0*charge + release*28.0)
		var mid := (tip + base)*0.5
		var side := (tip-base).orthogonal().normalized() * (4.0+charge*9.0)
		var petal := PackedVector2Array([base, mid+side, tip, mid-side])
		var alpha := power * charge * (0.5 if sin(a) > 0 else 0.85)
		draw_colored_polygon(petal, Color(JADE, alpha*0.38))
		petal.append(base)
		draw_polyline(petal, Color(JADE.lightened(0.3),alpha), 1.8, true)
		_halo(tip, 11.0, JADE, alpha)


func _draw_core(p: Vector2, charge: float, release: float, power: float) -> void:
	var r := 3.0 + 13.0 * charge
	_halo(p, 55.0, GOLD, power*charge)
	for i in 3:
		draw_set_transform(p, age * 1.65 + i * PI / 3.0, Vector2(1,0.43))
		draw_arc(Vector2.ZERO, 68.0 - charge*36.0 + release*13.0, 0, TAU, 64, Color(GOLD, power * 0.95), 2.0, true)
	draw_set_transform(Vector2.ZERO)
	draw_circle(p, r, Color(Color("bf5213"),power), true, -1, true)
	for i in range(8,0,-1):
		draw_circle(p - Vector2(2,3), (r-2)*i/8.0, Color(GOLD.lightened(1.0-i/8.0),power), true, -1, true)
	draw_arc(p, r, 0, TAU, 48, Color(Color("fff1ad"),power), 1.8, true)
