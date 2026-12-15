extends Control
# Lớp vẽ đè lên nhãn phẩm chất Thiên kiêu: đốm linh khí bay lên từ dưới chữ rồi tan,
# thỉnh thoảng một tia sao 4 cánh loé ở rìa chữ. Chỉ hình ảnh; vị trí giả ngẫu nhiên theo chỉ số.

const MOTES := 3         # số đốm bay cùng lúc
const MOTE_LIFE := 2.4   # giây một đốm bay hết
const STAR_EVERY := 3.0  # giây giữa hai lần sao loé
const STAR_LIFE := 0.45

var col := Color("ffc83d")
var t := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _process(d: float) -> void:
	t += d
	queue_redraw()


static func _rnd(n: float) -> float:
	return fposmod(sin(n * 12.9898 + 78.233) * 43758.5453, 1.0)


func _draw() -> void:
	var lbl := get_parent() as RichTextLabel
	var w := size.x
	var h := size.y
	if lbl:
		w = minf(w, float(lbl.get_content_width()))
		h = minf(h, float(lbl.get_content_height()))
	if w <= 0.0 or h <= 0.0:
		return
	var bright := col.lerp(Color(1, 1, 0.9), 0.55)
	for m in MOTES:
		var ph := t / MOTE_LIFE + float(m) / MOTES
		var cyc := floorf(ph)
		var u := ph - cyc # 0 → 1 trong đời đốm
		var seed := cyc * 7.0 + float(m) * 13.0
		var x := w * (0.06 + 0.88 * _rnd(seed)) + sin(u * TAU + seed) * 2.0
		var y := h * (0.95 - 0.95 * u)
		var a := sin(u * PI) * 0.7
		var r := maxf(1.2, h * lerpf(0.045, 0.08, _rnd(seed + 3.0))) * (1.0 - 0.4 * u)
		draw_circle(Vector2(x, y), r * 1.8, Color(bright, a * 0.22))
		draw_circle(Vector2(x, y), r, Color(bright.lightened(0.3), a))
	var sp := t / STAR_EVERY
	var sc := floorf(sp)
	var st := (sp - sc) * STAR_EVERY
	if st < STAR_LIFE:
		var s := sin(st / STAR_LIFE * PI)
		var seed2 := sc * 5.0 + 1.0
		var c := Vector2(w * (0.1 + 0.8 * _rnd(seed2)), h * (0.15 + 0.7 * _rnd(seed2 + 2.0)))
		_star(c, h * 0.3 * s, Color(1, 1, 0.92, 0.75 * s))


func _star(c: Vector2, r: float, color: Color) -> void:
	if r <= 0.5:
		return
	var q := r * 0.18
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(0, -r), c + Vector2(q, -q), c + Vector2(r, 0), c + Vector2(q, q),
		c + Vector2(0, r), c + Vector2(-q, q), c + Vector2(-r, 0), c + Vector2(-q, -q)]), color)
	draw_circle(c, r * 0.35, Color(col, color.a * 0.35))
