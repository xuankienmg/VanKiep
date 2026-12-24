extends Control
## Lớp trên cùng của vòng Bát Quái (CHỈ hình ảnh): chớp khi một cung chốt, vòng sáng lan từ tâm, linh khí hút về tâm và
## biểu tượng bay giữa các cung khi combo. Thời gian mọi mục tính bằng giây của nhịp quay (đã nhân rate).

const VK = preload("res://scripts/data.gd")
const FLASH := 0.28
const WAVE := 0.38
const MOTES := 14

var rate := 1.0
var low := false # "ít chớp sáng"
var center := Vector2.ZERO
var _items: Array = [] # {kind, age, delay, dur, …}
var _add: Control # phần cộng sáng
static var _spot: GradientTexture2D


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_add = Control.new()
	_add.mouse_filter = MOUSE_FILTER_IGNORE
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_add.material = m
	_add.draw.connect(_draw_light)
	add_child(_add)


func clear() -> void:
	_items.clear()
	_redraw()


func busy() -> bool:
	return not _items.is_empty()


func _put(d: Dictionary, delay: float, dur: float) -> void:
	d.age = -delay
	d.dur = dur
	_items.append(d)


func flash(p: Vector2, r: float, col: Color, k := 1.0) -> void:
	_put({"kind": "flash", "p": p, "r": r, "col": col, "k": k}, 0.0, FLASH)


func wave(k := 1.0) -> void:
	_put({"kind": "wave", "k": k}, 0.0, WAVE)


## Biểu tượng ở p tan thành linh khí hút về tâm.
func gather(p: Vector2, col: Color, dur: float) -> void:
	_put({"kind": "gather", "p": p, "col": col, "seed": randf() * 50.0}, 0.0, dur)


func core(delay: float, dur: float) -> void:
	_put({"kind": "core"}, delay, dur)


## Biểu tượng bay từ tâm ra cung (from_core) hoặc trượt giữa hai cung theo path(u 0..1) → vị trí.
func fly(sym: String, path: Callable, sz0: float, sz1: float, col: Color, from_core: bool, delay: float, dur: float) -> void:
	_put({"kind": "fly", "sym": sym, "path": path, "sz0": sz0, "sz1": sz1, "col": col, "born": from_core}, delay, dur)


func _process(dt: float) -> void:
	if _items.is_empty():
		return
	for it in _items:
		it.age += dt * rate
	_items = _items.filter(func(it): return it.age < it.dur)
	_redraw()


func _redraw() -> void:
	queue_redraw()
	_add.queue_redraw()


static func back_out(x: float) -> float:
	x = clampf(x, 0.0, 1.0) - 1.0
	return 1.0 + 2.70158 * x * x * x + 1.70158 * x * x


## Vẽ ký hiệu s giữa p, khớp cỡ biểu tượng trong cung đường kính sz ("" = "?").
static func draw_sym(ci: CanvasItem, s: String, p: Vector2, sz: float, a := 1.0, k := 1.0) -> void:
	if a <= 0.01 or k <= 0.0:
		return
	if VK.BQ_TEX.has(s):
		var tex: Texture2D = VK.tex(VK.BQ_TEX[s])
		if tex != null:
			var ts := tex.get_size()
			ts *= roundf(sz * 0.6) * k / maxf(ts.x, ts.y)
			ci.draw_texture_rect(tex, Rect2(p - ts / 2.0, ts), false, Color(1, 1, 1, a))
		return
	var font: Font = (ci as Control).get_theme_default_font()
	var fs := int(sz * 0.4)
	var txt := "?"
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var at := Vector2(-w / 2.0, (font.get_ascent(fs) - font.get_descent(fs)) / 2.0)
	var col := Color(0.78, 0.8, 0.86, a)
	if k == 1.0: # vẽ thẳng: shader trống cuộn cắt theo toạ độ gốc, đổi transform là chữ bị cắt mất
		ci.draw_string(font, p + at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		return
	ci.draw_set_transform(p, 0.0, Vector2.ONE * k)
	ci.draw_string(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	ci.draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	for it in _items:
		if it.kind != "fly" or it.age < 0.0:
			continue
		var u: float = it.age / it.dur
		if it.born:
			draw_sym(self, it.sym, it.path.call(back_out(u)), it.sz1, minf(1.0, u * 3.0), lerpf(0.35, 1.0, ease(u, 0.33)))
		else:
			var e := 1.0 - pow(1.0 - u, 3.0)
			draw_sym(self, it.sym, it.path.call(e), lerpf(it.sz0, it.sz1, e))


func _glow(p: Vector2, r: float, col: Color, a: float) -> void:
	if a > 0.01:
		_add.draw_texture_rect(_spot, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(col, minf(a, 1.0)))


func _draw_light() -> void:
	if _items.is_empty():
		return
	if _spot == null:
		var gr := Gradient.new()
		gr.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		_spot = GradientTexture2D.new()
		_spot.gradient = gr
		_spot.fill = GradientTexture2D.FILL_RADIAL
		_spot.fill_from = Vector2(0.5, 0.5)
		_spot.fill_to = Vector2(1.0, 0.5)
	for it in _items:
		if it.age < 0.0:
			continue
		var u: float = it.age / it.dur
		match it.kind:
			"flash":
				_add.draw_arc(it.p, it.r + 9.0 * ease(u, 0.33), 0, TAU, 48, Color(it.col, (1.0 - u) * it.k), 2.0, true)
				if not low:
					_glow(it.p, it.r * 1.5, Color(1.0, 0.9, 0.69), (1.0 - u) * (1.0 - u) * 0.65 * it.k)
			"wave":
				var r := lerpf(30.0, 160.0, ease(u, 0.33))
				var a: float = pow(1.0 - u, 1.3) * it.k * (0.3 if low else 1.0)
				_add.draw_arc(center, r, 0, TAU, 96, Color(1.0, 0.72, 0.3, a * 0.25), 11.0, true)
				_add.draw_arc(center, r, 0, TAU, 96, Color(1.0, 0.85, 0.55, a * 0.5), 4.0, true)
				_add.draw_arc(center, r, 0, TAU, 96, Color(1.0, 0.96, 0.85, a), 1.4, true)
			"core":
				_glow(center, 48.0, Color(1.0, 0.87, 0.6), sin(PI * u) * (0.25 if low else 0.6))
			"gather":
				for j in MOTES:
					var h1 := fposmod(sin(j * 12.99 + it.seed) * 43758.5, 1.0)
					var h2 := fposmod(sin(j * 78.23 + it.seed) * 24634.6, 1.0)
					var v := clampf((u - h1 * 0.3) / 0.7, 0.0, 1.0)
					var s: Vector2 = it.p + Vector2.from_angle(h2 * TAU) * (8.0 + 18.0 * h1)
					var d := center - s
					if d.length() < 40.0: # trung cung vỡ: linh khí xoáy tại chỗ
						d = d.rotated(0.8 * v)
					_glow(s + d * v * v + d.orthogonal() * sin(v * PI) * 0.25, 5.5 - 2.0 * v, it.col, sin(PI * minf(1.0, u * 1.1)))
			"fly":
				if it.born:
					for j in range(1, 5):
						if u > j * 0.07:
							_glow(it.path.call(back_out(u - j * 0.07)), 11.0 - j * 1.6, it.col, 0.5 - j * 0.09)
