extends Control
## Đột phá trên sân, chỉ hình (không đụng sim). Mốc phá cảnh `peak` khớp âm summon_truc_co / summon_ket_dan.
## Trúc Cơ: linh khí xoáy về thân, trận ngọc tự vẽ dưới chân → cột sáng + sóng xung kích → sen ngọc hai tầng nở.
## Kết Đan: linh khí tụ trên đầu thành kim đan, vòng quỹ đạo siết lại → hào quang bùng → đan chìm vào đan điền.
## Lớp sáng (trận đồ, cột sáng, sóng, hào quang) ở shader realm_reveal.gdshader trên ColorRect cộng sáng `light`;
## sen, kim đan, đốm linh khí, chữ vẽ ở _draw.
signal finished

const VK = preload("res://scripts/data.gd")
const Txt = preload("res://scripts/text.gd")
const SHADER = preload("res://assets/fx/shader/realm_reveal.gdshader")
const F_TITLE = preload("res://assets/fonts/Alegreya-Variable.ttf")
const F_SUB = preload("res://assets/fonts/AlegreyaSans-Bold.ttf")
const JADE := Color("55ffd9")
const JADE_HOT := Color("dcfff5")
const JADE_DEEP := Color("0c7a68")
const GOLD := Color("ffbf37")
const GOLD_HOT := Color("fff1ad")
const EMBER := Color("bf5213")
const BOX := Vector2(640, 560) # khung lớp sáng, đơn vị chuẩn
const BOX_FOOT := Vector2(320, 450) # chỗ chân đệ tử trong khung
const DANTIAN := 46.0 # đan điền: độ cao so với chân
const CROWN := 118.0 # chỗ kết đan trên đầu
var foot: Vector2
var s := 1.0 # cỡ người theo độ sâu
var caption: String
var title: String
var golden: bool
var age := 0.0
var peak := 0.55
var end := 1.95
var reduced: bool
var light := ColorRect.new()
var title_font := FontVariation.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	title_font.base_font = F_TITLE
	title_font.variation_opentype = {"wght": 700}
	title_font.spacing_glyph = 2
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	light.material = mat
	light.mouse_filter = MOUSE_FILTER_IGNORE
	light.show_behind_parent = true # chữ, sen, kim đan nằm trên lớp sáng
	add_child(light)
	cancel()


func cancel() -> void:
	hide()
	set_process(false)


func begin(u, low_flash: bool) -> void:
	var field = get_parent()
	foot = Vector2(field.xp(u.pos), field.gy(u.row))
	s = float(field.sc(u.row)) / maxf(0.01, float(field.sc(1.0)))
	title = VK.realm_name(u.realm)
	caption = Txt.t("ui.reveal.realm", {"sect": VK.sect_name(u.sect), "realm": VK.realm_name(u.realm)})
	golden = u.realm >= 2
	peak = 0.76 if golden else 0.55
	end = 2.35 if golden else 1.95
	reduced = low_flash
	age = 0.0
	light.size = BOX * s
	light.position = foot - BOX_FOOT * s
	var m: ShaderMaterial = light.material
	m.set_shader_parameter("box", BOX * s)
	m.set_shader_parameter("foot", BOX_FOOT * s)
	m.set_shader_parameter("s", s)
	m.set_shader_parameter("peak", peak)
	m.set_shader_parameter("golden", golden)
	m.set_shader_parameter("col", GOLD if golden else JADE)
	m.set_shader_parameter("hot", GOLD_HOT if golden else JADE_HOT)
	m.set_shader_parameter("power", 0.55 if reduced else 1.0)
	m.set_shader_parameter("flare", 0.0 if reduced else 1.0)
	_sync()
	show()
	set_process(true)


func _process(delta: float) -> void:
	age += minf(delta, 0.1)
	if age >= end:
		cancel()
		finished.emit()
		return
	_sync()


func _sync() -> void:
	var m: ShaderMaterial = light.material
	m.set_shader_parameter("age", age)
	m.set_shader_parameter("fade", _fade())
	m.set_shader_parameter("core_y", _core_h())
	queue_redraw()


func _fade() -> float:
	return 1.0 - smoothstep(end - 0.55, end, age)


## Độ cao kim đan so với chân: tụ trên đầu, sau phá cảnh chìm xuống đan điền.
func _core_h() -> float:
	return lerpf(CROWN, DANTIAN, _ease_in_out(clampf((age - peak - 0.32) / 0.6, 0.0, 1.0)))


static func _ease_in_out(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)


static func _ease_back(x: float) -> float:
	var c := 1.9
	return 1.0 + (c + 1.0) * pow(x - 1.0, 3.0) + c * pow(x - 1.0, 2.0)


## Điểm (đơn vị chuẩn, gốc chân) → toạ độ sân.
func _at(p: Vector2) -> Vector2:
	return foot + p * s


func _halo(p: Vector2, radius: float, color: Color, power: float) -> void:
	for i in range(7, 0, -1):
		draw_circle(p, radius * i / 7.0, Color(color, power * 0.085), true, -1, true)


func _draw() -> void:
	var color := GOLD if golden else JADE
	var charge := smoothstep(0.0, peak, age)
	var release := smoothstep(peak, peak + 0.8, age)
	var fade := _fade()
	var power := fade * (0.6 if reduced else 1.0)
	var burst := smoothstep(peak - 0.04, peak + 0.06, age) * (1.0 - smoothstep(peak + 0.06, peak + 0.45, age))
	if not reduced and burst > 0.0: # loé cả sân lúc phá cảnh
		draw_rect(Rect2(Vector2.ZERO, size), Color(color.lightened(0.5), (0.06 if golden else 0.1) * burst))
	_draw_inflow(color, charge, power)
	if golden:
		_draw_core(charge, release, power)
	else:
		_draw_lotus(release, power)
	_draw_sparks(color, release, power)
	_draw_caption(color, fade)


## Linh khí xoáy vào: mỗi đốm đi theo đường xoắn ốc về đích, có đuôi.
func _draw_inflow(color: Color, charge: float, power: float) -> void:
	if age > peak + 0.1:
		return
	var goal := Vector2(0, -CROWN) if golden else Vector2(0, -58)
	var n := 34
	for i in n:
		var period := 0.62 + 0.18 * fposmod(i * 0.37, 1.0)
		var k0 := fposmod(age / period + i * 0.618, 1.0)
		var pts := PackedVector2Array()
		for j in 6:
			var k := clampf(k0 - j * 0.045, 0.0, 1.0)
			var rad := (1.0 - k) * (120.0 + 50.0 * fposmod(i * 0.71, 1.0))
			var ang := i * 2.399 + k * 3.2 * (1.0 if i % 2 == 0 else -1.0)
			pts.append(_at(goal + Vector2(cos(ang) * rad, sin(ang) * rad * 0.55)))
		var a := power * sin(k0 * PI) * (0.35 + 0.65 * charge) * (1.0 - smoothstep(peak - 0.05, peak + 0.1, age))
		draw_polyline(pts, Color(color, a * 0.55), 2.0 * s, true)
		draw_circle(pts[0], 2.2 * s, Color(color.lightened(0.6), a), true, -1, true)


## Sen ngọc hai tầng nở dưới chân (cánh 3D chiếu phối cảnh: tầng sau vẽ trước, mờ hơn).
func _draw_lotus(release: float, power: float) -> void:
	var bloom := clampf((age - peak) / 0.55, 0.0, 1.0)
	if bloom <= 0.0:
		return
	var open := _ease_back(bloom)
	var a_vis := power * smoothstep(0.0, 0.25, bloom)
	var petals := [] # [độ sâu, điểm, màu]
	for layer in 2:
		var count := 9 if layer == 0 else 7
		var tilt := lerpf(0.1, 1.2 if layer == 0 else 0.72, open)
		var length := (40.0 if layer == 0 else 30.0) * (0.55 + 0.45 * open)
		var width := (11.0 if layer == 0 else 9.0)
		var rot := age * 0.25 + layer * PI / count
		for i in count:
			var a := TAU * i / count + rot
			petals.append(_petal(a, tilt, length, width, 8.0 + layer * 2.0, layer))
	petals.sort_custom(func(x, y): return x[0] < y[0])
	_halo(_at(Vector2(0, -6)), 52.0 * s, JADE, a_vis * 0.6)
	for p in petals:
		var depth: float = p[0]
		var shade := 0.55 + 0.45 * clampf(depth * 0.5 + 0.5, 0.0, 1.0)
		var k := a_vis * shade
		var cols := PackedColorArray()
		for c in p[2]:
			cols.append(Color(c, c.a * k))
		if not Geometry2D.triangulate_polygon(p[1]).is_empty(): # cánh nhìn nghiêng sát cạnh thì chỉ vẽ viền
			draw_polygon(p[1], cols)
		var rim: PackedVector2Array = p[1].duplicate()
		rim.append(rim[0])
		draw_polyline(rim, Color(JADE_HOT, 0.75 * k), 1.3 * s, true)
	# nhuỵ sen: đốm sáng giữa
	_halo(_at(Vector2(0, -4)), 16.0 * s, JADE_HOT, a_vis * (1.0 - release * 0.5))


## Một cánh sen: gốc cách tâm `base_r`, góc quanh trục `a`, nghiêng `tilt` khỏi phương thẳng đứng.
## Trả [độ sâu (sin a, dương = gần), điểm, màu theo đỉnh].
func _petal(a: float, tilt: float, length: float, width: float, base_r: float, layer: int) -> Array:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var steps := 7
	var side_pts := []
	for side: float in [1.0, -1.0]:
		for j in steps + 1:
			var t := float(j) / steps
			if side < 0.0:
				if j == 0 or j == steps: # đỉnh và gốc đã có ở nửa kia
					continue
				t = 1.0 - t
			var half := width * pow(sin(PI * minf(t * 1.05, 1.0)), 0.75) * (1.0 - 0.35 * t)
			var along := t * length
			var cup := sin(PI * t) * 3.0 # cánh cong lòng chảo
			var rr := base_r + along * sin(tilt) - cup * cos(tilt)
			var hh := along * cos(tilt) + cup * sin(tilt)
			var w := half * side
			var x3 := cos(a) * rr - sin(a) * w
			var z3 := sin(a) * rr + cos(a) * w
			side_pts.append([Vector2(x3, z3 * 0.32 - hh), t])
	for sp in side_pts:
		pts.append(_at(sp[0]))
		var t: float = sp[1]
		var c := JADE_DEEP.lerp(JADE, smoothstep(0.0, 0.6, t)).lerp(JADE_HOT, smoothstep(0.6, 1.0, t))
		c.a = lerpf(0.82, 0.55, t) if layer == 0 else lerpf(0.9, 0.7, t)
		cols.append(c)
	return [sin(a) - 0.01 * layer, pts, cols]


## Kim đan: lõi lửa vàng, vòng quỹ đạo nghiêng siết lại khi tụ, sau phá cảnh chìm xuống đan điền rồi tan vào thân.
func _draw_core(charge: float, release: float, power: float) -> void:
	var h := _core_h()
	var p := _at(Vector2(0, -h))
	var sink := clampf((age - peak - 0.32) / 0.6, 0.0, 1.0)
	var r := (3.0 + 12.0 * charge) * (1.0 - 0.45 * sink) * s
	var vis := power * (1.0 - smoothstep(0.75, 1.0, sink) * 0.85)
	_halo(p, (60.0 - 18.0 * sink) * s, GOLD, vis * charge)
	# vòng quỹ đạo: 3 elip nghiêng, nửa sau mờ, đầu sao chổi sáng
	var orbit := (78.0 - 44.0 * charge + 16.0 * release) * (1.0 - 0.5 * sink) * s
	for i in 3:
		var rot := i * PI / 3.0 + 0.4
		var spin := age * (2.4 + i * 0.5) * (1.0 if i != 1 else -1.0)
		var ring_a := vis * (0.35 + 0.65 * charge) * (1.0 - 0.5 * release)
		var prev := Vector2.ZERO
		for j in 49:
			var t := TAU * j / 48.0
			var q := Vector2(cos(t) * orbit, sin(t) * orbit * 0.34).rotated(rot)
			if j > 0:
				var front := sin(t) > 0.0
				draw_line(p + prev, p + q, Color(GOLD, ring_a * (0.9 if front else 0.35)), 1.6 * s, true)
			prev = q
		for k in 5: # đuôi sao chổi
			var t := spin - k * 0.12
			var q := Vector2(cos(t) * orbit, sin(t) * orbit * 0.34).rotated(rot)
			draw_circle(p + q, (3.2 - k * 0.5) * s, Color(GOLD_HOT, ring_a * (1.0 - k * 0.18)), true, -1, true)
	# lõi đan
	draw_circle(p, r + 1.5 * s, Color(EMBER, vis), true, -1, true)
	for i in range(8, 0, -1):
		var k := i / 8.0
		draw_circle(p - Vector2(1.5, 2.0) * s * (1.0 - k), r * k, Color(GOLD.lerp(Color.WHITE, (1.0 - k) * 0.85), vis), true, -1, true)
	draw_arc(p, r + 1.0 * s, 0, TAU, 48, Color(GOLD_HOT, vis), 1.6 * s, true)
	draw_arc(p, r * 0.62, PI * 1.05, PI * 1.55, 12, Color(Color.WHITE, vis * 0.9), 1.4 * s, true) # ánh bóng
	if sink >= 1.0: # đan nhập đan điền: quầng loé ở bụng
		var land := clampf((age - peak - 0.92) / 0.4, 0.0, 1.0)
		_halo(_at(Vector2(0, -DANTIAN)), (20.0 + 46.0 * land) * s, GOLD_HOT, power * (1.0 - land))


## Đốm linh khí sau phá cảnh: Trúc Cơ bay lên như hơi ngọc, Kết Đan bắn toả như tàn lửa rồi rơi chậm.
func _draw_sparks(color: Color, release: float, power: float) -> void:
	if age < peak:
		return
	var t := age - peak
	var n := 30
	for i in n:
		var seed_a := fposmod(i * 0.618, 1.0)
		var seed_b := fposmod(i * 0.414 + 0.3, 1.0)
		var life := 0.9 + 0.6 * seed_b
		var k := t / life
		if k >= 1.0:
			continue
		var pt: Vector2
		if golden:
			var ang := TAU * seed_a
			var spd := 90.0 + 110.0 * seed_b
			var origin := Vector2(0, -CROWN)
			pt = origin + Vector2(cos(ang), sin(ang) * 0.7) * spd * (1.0 - pow(1.0 - k, 2.0)) + Vector2(0, 60.0 * k * k)
		else:
			var x := (seed_a - 0.5) * 120.0 + sin(age * 2.0 + i) * 8.0
			pt = Vector2(x * (0.6 + 0.4 * k), -10.0 - k * (150.0 + 60.0 * seed_b))
		var a := power * sin(k * PI) * (0.6 + 0.4 * seed_b)
		var q := _at(pt)
		var c := Color(color.lightened(0.55), a)
		var arm := (3.5 + 2.0 * seed_b) * s
		draw_line(q - Vector2(0, arm), q + Vector2(0, arm), c, 1.8 * s, true)
		draw_line(q - Vector2(arm * 0.6, 0), q + Vector2(arm * 0.6, 0), c, 1.2 * s, true)


## Tên cảnh giới trên đầu đệ tử: dải mực mờ, chữ lớn + dòng phụ, hai nét vạch vươn ra hai bên có hạt thoi.
func _draw_caption(color: Color, fade: float) -> void:
	var k := smoothstep(peak - 0.1, peak + 0.35, age)
	var a := k * fade
	if a <= 0.0:
		return
	var cx := clampf(foot.x, 230.0, size.x - 230.0)
	var y := foot.y - (CROWN + 64.0) * s - 8.0 * k
	var band_w := 230.0
	var band := PackedVector2Array([Vector2(cx - band_w, y - 40), Vector2(cx, y - 40), Vector2(cx + band_w, y - 40),
		Vector2(cx + band_w, y + 30), Vector2(cx, y + 30), Vector2(cx - band_w, y + 30)])
	var ink := Color(0.04, 0.025, 0.02)
	draw_polygon(band, PackedColorArray([Color(ink, 0), Color(ink, 0.55 * a), Color(ink, 0),
		Color(ink, 0), Color(ink, 0.55 * a), Color(ink, 0)]))
	var fs := 38
	var x0 := cx - 300.0
	draw_string_outline(title_font, Vector2(x0, y), title, HORIZONTAL_ALIGNMENT_CENTER, 600, fs, 8, Color(ink, a))
	draw_string(title_font, Vector2(x0, y), title, HORIZONTAL_ALIGNMENT_CENTER, 600, fs, Color(color.lightened(0.45), a))
	var tw := title_font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var reach := 70.0 * smoothstep(peak, peak + 0.5, age)
	for side: float in [-1.0, 1.0]:
		var p0 := Vector2(cx + side * (tw * 0.5 + 16.0), y - 12.0)
		var p1 := p0 + Vector2(side * reach, 0)
		draw_line(p0, p1, Color(color, 0.8 * a), 1.5, true)
		draw_set_transform(p1, PI / 4.0)
		draw_rect(Rect2(-3.5, -3.5, 7, 7), Color(color.lightened(0.3), a))
		draw_set_transform(Vector2.ZERO)
	var sy := y + 22.0
	draw_string_outline(F_SUB, Vector2(x0, sy), caption, HORIZONTAL_ALIGNMENT_CENTER, 600, 17, 5, Color(ink, a))
	draw_string(F_SUB, Vector2(x0, sy), caption, HORIZONTAL_ALIGNMENT_CENTER, 600, 17, Color(Color("f3e6c8"), a))
