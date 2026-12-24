extends Control
## Vòng Bát Quái của bàn chiêu mộ — CHỈ vẽ trang trí và đường trúng (không đụng luật).
## 9 cung là bàn 3×3 của Game xếp theo Lạc Thư: 8 cung trên vòng vàng, ô 4 là trung cung.
## Hàng/cột ngoài = cung tròn qua 3 cung liền nhau; hàng giữa, cột giữa, 2 chéo = đường xuyên tâm.
## Ô cung (PanelContainer) do ui_play.gd tạo và đặt theo cell_center()/CELL_OUT/CELL_IN.

const VK = preload("res://scripts/data.gd")
const Game = preload("res://scripts/game.gd")

## Góc (độ, 0 = trên, theo chiều kim đồng hồ) của ô 0..8; -1 = trung cung.
const CELL_ANGLE := [315.0, 0.0, 45.0, 270.0, -1.0, 90.0, 225.0, 180.0, 135.0]
const SIZE := 300.0
const R := 112.0 # bán kính vòng cung (vòng vàng chính)
const CELL_OUT := 58.0 # đường kính cung ngoài
const CELL_IN := 76.0 # đường kính trung cung
const LINE_OFF := 7.0 # độ lệch bán kính của hàng (ngoài) / cột (trong) so với R
const WX_R := 64.0 # bán kính vòng ngũ hành
const WX_ORDER := ["Hỏa", "Thổ", "Kim", "Thủy", "Mộc"] # tương sinh theo chiều kim đồng hồ
const GOLD := Color(0.95, 0.8, 0.45)

var spinning := false
## Tiến độ vẽ đường trúng: đường thứ k chạy từ k × TRACE_GAP tới k × TRACE_GAP + 1 (vẽ lần lượt cho kịp nhìn).
const TRACE_GAP := 1.1
const TRACE_SEC := 0.34 # giây vẽ xong một đường
var trace := 1.0
var rate := 1.0
var kick_time := 0.0
var kick_strength := 0.0


func kick(final_stop: bool) -> void:
	pivot_offset = center()
	kick_time = 0.11
	kick_strength = (0.023 if final_stop else 0.012) / sqrt(rate)

var _lit_index := -1
var _target_index := 0
## Cung (0–8) đang được chọn để rút lại: vẽ vòng vàng chập chờn quanh nó; -1 = không.
var sel_cell := -1
var fate_cells := {}
var omen_cell := -1
var spirit_ready := false
var chain_level := 0
var chain_time := 0.0
var soft_light := false
## Đường trúng đang sáng: [{"li": chỉ số trong Game.LINES, "col": Color}]
var hit_lines: Array = []
var _t := 0.0
## Đang giao chiến (bàn khoá, phủ mờ): ngừng vẽ lại để nhường CPU cho sân; hoạt cảnh dở thì chạy nốt.
var paused := false

## Hoa văn là tranh khắc nổi vẽ sẵn (tools/make_dial_art.py), xếp chồng và xoay từng lớp; vòng ngũ hành + 12 đường mờ
## nướng một lần bằng SubViewport. Mỗi khung chỉ vẽ lại 5 ảnh.
const ART := [["dial_base", 0.0], ["dial_son", 1.2], ["dial_loi", -2.0]] # [ảnh, độ xoay mỗi giây]
const CORE := [["dial_taiji", 5.0]] # đè lên vòng ngũ hành, dưới trung cung
const BAKE_H := 172.0 # nửa cạnh một ô nướng (dư lề ngoài vành)
const BAKE_K := 2.0 # nướng gấp đôi cho nét khi phóng to cửa sổ
var cv: CanvasItem = self # nơi các hàm vẽ bên dưới đang vẽ vào
var _bake: SubViewport
var _art: Node2D # tranh hoa văn
var _core: Node2D # Thái Cực
var _face: Node2D # ảnh nướng vòng ngũ hành
var _light: ColorRect # lớp cộng sáng (dial_light.gdshader): vành, đường trúng, quầng cung
var _hit_t := 99.0 # giây từ lúc bắt đầu vẽ đường trúng


class BakeLayer extends Node2D:
	var paint: Callable

	func _draw() -> void:
		paint.call(self)
var _wx_flash := {} # hành → thời điểm bắt đầu sáng


func _init() -> void:
	custom_minimum_size = Vector2(SIZE, SIZE + 4.0) # thêm chỗ cho tên cung trên/dưới
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	_bake = SubViewport.new()
	_bake.transparent_bg = true
	_bake.disable_3d = true
	_bake.size = Vector2i(Vector2.ONE * BAKE_H * 2.0 * BAKE_K)
	_bake.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_bake)
	var layer := BakeLayer.new()
	layer.scale = Vector2.ONE * BAKE_K
	layer.position = (Vector2.ONE * BAKE_H - center()) * BAKE_K
	layer.paint = _paint_wuxing
	_bake.add_child(layer)
	_art = BakeLayer.new()
	_art.show_behind_parent = true
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_art.paint = _paint_art.bind(ART)
	add_child(_art)
	_face = BakeLayer.new()
	_face.show_behind_parent = true
	_face.paint = _paint_face
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA # ảnh nướng trên nền trong suốt đã nhân sẵn alpha
	_face.material = mat
	add_child(_face)
	_core = BakeLayer.new()
	_core.show_behind_parent = true
	_core.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_core.paint = _paint_art.bind(CORE)
	add_child(_core)
	_light = ColorRect.new()
	_light.show_behind_parent = true
	_light.mouse_filter = MOUSE_FILTER_IGNORE
	_light.size = Vector2.ONE * BAKE_H * 2.0
	_light.position = center() - Vector2.ONE * BAKE_H
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://assets/fx/shader/dial_light.gdshader")
	sm.set_shader_parameter("half_size", BAKE_H)
	sm.set_shader_parameter("ring_r", R)
	_light.material = sm
	add_child(_light)


## Đưa trạng thái (đường trúng, cung sáng, nút hành, vệt quay) vào shader ánh sáng.
func _update_light() -> void:
	var m: ShaderMaterial = _light.material
	var c := center()
	var la := PackedVector4Array()
	var lc := PackedVector4Array()
	var cell_k := {} # cung → [độ sáng, màu]
	for hi in mini(hit_lines.size(), 12):
		var li := int(hit_lines[hi].li)
		var col: Color = hit_lines[hi].col
		var l: Array = Game.LINES[li]
		var prog := clampf(trace - TRACE_GAP * hi, 0.0, 1.0)
		for j in 3: # cung bừng lên khi đường chạy tới rồi dịu xuống, thở nhẹ
			var age := _hit_t - (TRACE_GAP * hi + 0.5 * j) * TRACE_SEC
			var k := smoothstep(0.0, 0.1, age) * (0.62 + 0.75 * exp(-maxf(age, 0.0) * 4.5) + 0.06 * sin(_t * 3.0 + j))
			if k > float(cell_k.get(l[j], [0.0])[0]):
				cell_k[l[j]] = [k, col]
		if prog <= 0.0:
			continue
		if int(l[1]) == Game.CENTER:
			var a := cell_center(l[0]) - c
			var b := a.lerp(cell_center(l[2]) - c, prog)
			la.append(Vector4(a.x, a.y, b.x, b.y))
			lc.append(Vector4(col.r, col.g, col.b, 0.0))
		else:
			var turn := deg_to_rad(wrapf(CELL_ANGLE[l[2]] - CELL_ANGLE[l[0]], -180.0, 180.0) * prog)
			la.append(Vector4(_line_r(l), deg_to_rad(CELL_ANGLE[l[0]] - 90.0) + turn * 0.5, absf(turn) * 0.5, 0.0))
			lc.append(Vector4(col.r, col.g, col.b, 1.0))
	var ha := PackedVector4Array()
	var hc := PackedVector4Array()
	var halo := func(p: Vector2, r: float, k: float, col: Color) -> void:
		if ha.size() < 18 and k > 0.0:
			ha.append(Vector4(p.x - c.x, p.y - c.y, r, k))
			hc.append(Vector4(col.r, col.g, col.b, 1.0))
	for i in cell_k:
		halo.call(cell_center(i), cell_size(i) * 0.5, cell_k[i][0], cell_k[i][1])
	if sel_cell >= 0 and sel_cell <= 8:
		halo.call(cell_center(sel_cell), cell_size(sel_cell) * 0.5, 0.42 + 0.14 * sin(_t * 3.0), GOLD)
	if omen_cell >= 0:
		halo.call(cell_center(omen_cell), cell_size(omen_cell) * 0.5, 0.6 + 0.16 * sin(_t * 2.0), Color(1.0, 0.64, 0.12))
	for i in fate_cells:
		halo.call(cell_center(i), cell_size(i) * 0.5, 0.4 + 0.12 * sin(_t * 3.0), Color(0.31, 1.0, 0.92))
	for k in 5:
		var e: String = WX_ORDER[k]
		var g := 0.7 if spinning and k == _lit_index else 0.0
		if _wx_flash.has(e):
			g = 0.3 + 0.9 * exp(-(_t - float(_wx_flash[e])) * 4.0)
		halo.call(_polar(WX_R, k * 72.0), 13.0, g, VK.EL_COLOR[e])
	m.set_shader_parameter("line_n", la.size())
	m.set_shader_parameter("halo_n", ha.size())
	la.resize(12)
	lc.resize(12)
	ha.resize(18)
	hc.resize(18)
	m.set_shader_parameter("line_a", la)
	m.set_shader_parameter("line_c", lc)
	m.set_shader_parameter("halo_a", ha)
	m.set_shader_parameter("halo_c", hc)
	var orb := Vector4.ZERO
	if chain_time > 0.0:
		orb = Vector4(1.0, 0.68, 0.28, chain_time / 0.85)
	elif spirit_ready:
		orb = Vector4(0.33, 1.0, 0.87, 0.75)
	m.set_shader_parameter("orbit", orb)
	m.set_shader_parameter("sweep", fmod(_t * 1.4, TAU) if spinning else -1.0)
	m.set_shader_parameter("t", _t)
	m.set_shader_parameter("power", 0.6 if soft_light else 1.0)


func _paint_art(node: Node2D, layers: Array) -> void:
	var rect := Rect2(-Vector2.ONE * BAKE_H, Vector2.ONE * BAKE_H * 2.0)
	for l in layers:
		var tex: Texture2D = VK.tex("res://assets/board/bat_quai/%s.png" % l[0])
		if tex != null:
			node.draw_set_transform(center(), deg_to_rad(fmod(_t * float(l[1]), 360.0)))
			node.draw_texture_rect(tex, rect, false)
	node.draw_set_transform(Vector2.ZERO)


func _paint_face(node: Node2D) -> void:
	node.draw_texture_rect(_bake.get_texture(), Rect2(center() - Vector2.ONE * BAKE_H, Vector2.ONE * BAKE_H * 2.0), false)


## Tâm cố định (vòng luôn rộng SIZE, căn giữa trong khung) để đặt cung được ngay khi dựng.
func center() -> Vector2:
	return Vector2(SIZE / 2.0, 154.0)


func _polar(r: float, deg: float) -> Vector2:
	var a := deg_to_rad(deg)
	return center() + Vector2(sin(a), -cos(a)) * r


## Tâm cung i trong toạ độ của vòng.
func cell_center(i: int) -> Vector2:
	return center() if CELL_ANGLE[i] < 0.0 else _polar(R, CELL_ANGLE[i])


func cell_size(i: int) -> float:
	return CELL_IN if i == Game.CENTER else CELL_OUT


func start_highlight(units: Array) -> void:
	spinning = true
	_wx_flash.clear()
	_target_index = 0 if units.is_empty() else WX_ORDER.find(units[0].el)


func advance_highlight(seconds_left: float) -> void:
	var steps_left := ceili(maxf(seconds_left, 0.0) / 0.10)
	_lit_index = posmod(_target_index - steps_left, WX_ORDER.size())


## Làm sáng nút ngũ hành el (khi một đệ tử mang linh căn đó vừa ra).
func flash_el(el: String) -> void:
	_wx_flash[el] = _t


func _process(dt: float) -> void:
	if kick_time > 0.0:
		kick_time = maxf(0.0, kick_time - dt)
		rotation = kick_strength * sin(kick_time * TAU / 0.11) * (kick_time / 0.11)
	_hit_t = 0.0 if trace <= 0.0 else _hit_t + dt * rate
	var trace_end := 1.0 + TRACE_GAP * maxi(hit_lines.size() - 1, 0)
	trace = minf(trace_end, trace + dt * rate / TRACE_SEC)
	_t += dt * (6.0 if spinning else 1.0)
	var busy := spinning or kick_time > 0.0 or trace < trace_end or chain_time > 0.0
	chain_time = maxf(0.0, chain_time - dt * rate)
	if paused and not busy:
		return
	_update_light()
	_art.queue_redraw()
	_core.queue_redraw()
	queue_redraw()


func _dir(deg: float) -> Vector2:
	var a := deg_to_rad(deg)
	return Vector2(sin(a), -cos(a))


## Bụi sáng lấp lánh rải trong dải viền (vị trí cố định, nhấp nháy lệch pha).
func _dust(a: float) -> void:
	for k in 60:
		var h := sin(k * 12.9898) * 43758.5453
		h -= floor(h)
		var deg := 360.0 * h
		var rr := R - 36.0 + 76.0 * fposmod(h * 7.31, 1.0)
		var tw := 0.5 + 0.5 * sin(_t * (1.5 + h * 2.0) + k)
		cv.draw_circle(center() + _dir(deg) * rr, 0.5 + 0.6 * tw, Color(1.0, 0.9, 0.6, 0.55 * tw * a))


## Đốm sáng tròn, mép tan dần (không tia thập): đầu đường đang vẽ, hạt trên vành.
static var _spot: GradientTexture2D


func _star(p: Vector2, s: float, a: float) -> void:
	if _spot == null:
		var gr := Gradient.new()
		gr.offsets = PackedFloat32Array([0.0, 0.1, 0.22, 0.45, 1.0])
		gr.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 0.96, 0.85, 0.85), Color(1, 0.84, 0.52, 0.34), Color(1, 0.72, 0.36, 0.09), Color(1, 0.65, 0.3, 0)])
		_spot = GradientTexture2D.new()
		_spot.gradient = gr
		_spot.fill = GradientTexture2D.FILL_RADIAL
		_spot.fill_from = Vector2(0.5, 0.5)
		_spot.fill_to = Vector2(1.0, 0.5)
		_spot.width = 64
		_spot.height = 64
	var r := s * 4.5
	cv.draw_texture_rect(_spot, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1, 1, 1, a))


## Vòng ngũ hành + 12 đường xét trúng mờ (nướng một lần vào _bake).
func _paint_wuxing(node: Node2D) -> void:
	cv = node
	var c := center()
	# vòng ngũ hành: tương sinh (cung màu) + tương khắc (sao nét mảnh)
	for k in 5:
		var a0 := deg_to_rad(k * 72.0 + 14.0 - 90.0)
		var a1 := deg_to_rad(k * 72.0 + 58.0 - 90.0)
		cv.draw_arc(c, WX_R, a0, a1, 16, Color(VK.EL_COLOR[WX_ORDER[k]], 0.6), 1.6, true)
		var tip := _polar(WX_R, k * 72.0 + 39.0) # mũi nhỏ giữa cung: chiều tương sinh
		for sd in [-3.0, 3.0]:
			cv.draw_line(tip, _polar(WX_R + sd, k * 72.0 + 35.5), Color(VK.EL_COLOR[WX_ORDER[k]], 0.85), 1.3, true)
		cv.draw_line(_polar(WX_R, k * 72.0), _polar(WX_R, (k + 2) % 5 * 72.0), Color(1.0, 0.55, 0.5, 0.22), 1.0, true)
	for k in 5:
		_wx_node(k, 0.0, Color(0.05, 0.04, 0.07, 0.95))
	for li in Game.LINES.size(): # 12 đường xét trúng (mờ)
		_draw_line_path(li, Color(GOLD, 0.16), 1.2)
	cv = self


## Nút ngũ hành thứ k; glow 0 = thường, 1 = đang được chiếu sáng.
func _wx_node(k: int, glow: float, face: Color) -> void:
	var e: String = WX_ORDER[k]
	var col: Color = VK.EL_COLOR[e]
	var p := _polar(WX_R, k * 72.0)
	var r := 13.0 + 1.5 * glow
	cv.draw_circle(p, r, face)
	cv.draw_arc(p, r, 0.0, TAU, 32, col.lightened(0.4 * glow), 1.6, true)
	var font := get_theme_default_font()
	var fs := 8
	var tw := font.get_string_size(VK.el_name(e), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	cv.draw_string(font, p + Vector2(-tw / 2.0, 3.0), VK.el_name(e), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col.lightened(0.25))


## Phần đổi theo từng khung, vẽ trên ảnh nướng (_paint_face): bụi sáng, nút hành đang sáng, đường trúng, cung chọn.
func _draw() -> void:
	var c := center()
	_dust(0.85 + 0.15 * sin(_t * 1.7))
	for k in 5:
		var e: String = WX_ORDER[k]
		var glow := 1.0 if spinning and k == _lit_index else 0.0
		var face := Color(0.05, 0.04, 0.07, 0.95)
		if _wx_flash.has(e):
			var col: Color = VK.EL_COLOR[e]
			var fade := clampf(1.0 - (_t - float(_wx_flash[e])) / 0.55, 0.0, 1.0)
			glow = 0.65 + 0.35 * fade
			face = face.lerp(col, 0.12 + 0.35 * fade)
		if glow > 0.0:
			_wx_node(k, glow, face)
	# các đường đang trúng (đậm)
	for hi in hit_lines.size():
		var h: Dictionary = hit_lines[hi]
		var prog := clampf(trace - TRACE_GAP * hi, 0.0, 1.0)
		var col: Color = h.col
		_draw_line_path(int(h.li), Color(col.lightened(0.75), 0.85), 1.4, prog) # lõi mảnh; quầng do shader
	# cung đang chọn để rút lại: quầng + vòng vàng đập nhẹ + 4 vạch xoay quanh (nằm ngoài viền cung nên không bị che)
	if spirit_ready or chain_time > 0.0:
		var chain := chain_time > 0.0
		var rank := mini(chain_level, 5) if chain else 1
		var power := (chain_time / 0.85 if chain else 0.8) * (0.45 if soft_light else 1.0)
		var hue := Color("ffad46") if chain else Color("54ffdf")
		var orbit := R + 33.0
		var count := 4 + rank * 2
		for k in count:
			var angle := TAU * k / count + (_t * 0.28 if not chain else -chain_time * (1.5 + rank))
			cv.draw_arc(c, orbit, angle - 1.8 / count, angle, 12, Color(hue.lightened(0.4), power * 0.8), 1.4, true)
			_star(c + Vector2.from_angle(angle) * orbit, 1.6 + rank * 0.25, power)
		if chain:
			cv.draw_arc(c, lerpf(145.0, 40.0, power), 0, TAU, 96, Color(hue, power * 0.68), 2.0, true)
	if omen_cell >= 0:
		var point := cell_center(omen_cell)
		var halo := cell_size(omen_cell) * 0.5 + 8.0
		var omen_pulse := 0.7 + 0.25 * sin(_t * 2.0)
		cv.draw_arc(point, halo, 0, TAU, 56, Color(1.0, 0.76, 0.36, omen_pulse), 1.5, true)
		for j in 4:
			_star(point + Vector2.from_angle(PI * 0.25 + j * PI * 0.5) * halo, 2.1, omen_pulse)
	for i in fate_cells:
		var radius := cell_size(i) * 0.5 + 3.0
		var cyan := Color(0.31, 1.0, 0.92, 0.78 + 0.2 * sin(_t * 4.0))
		cv.draw_arc(cell_center(i), radius, 0, TAU, 48, cyan, 1.5, true)
	if sel_cell >= 0 and sel_cell <= 8:
		var sc := cell_center(sel_cell)
		var rr := cell_size(sel_cell) / 2.0 + 5.0
		var sp := 0.5 + 0.5 * sin(_t * 5.0)
		cv.draw_arc(sc, rr, 0.0, TAU, 48, Color(1.0, 0.92, 0.6, 0.6 + 0.25 * sp), 1.4, true)
		for k in 4:
			var a0 := _t * 1.6 + k * TAU / 4.0
			cv.draw_arc(sc, rr + 4.0, a0, a0 + 0.7, 10, Color(GOLD, 0.8), 1.4, true)


## Bán kính cung tròn của một đường không qua trung cung: hàng Bắc/Nam vẽ ngoài, cột Đông/Tây vẽ trong, cung quanh ô góc
## (vd Bắc–Đông Bắc–Đông) đúng trên vòng — các cung chồng nhau không trùng nét, đường trúng nào cũng thấy rõ.
func _line_r(l: Array) -> float:
	if int(l[1]) in [1, 7]:
		return R + LINE_OFF
	return R - LINE_OFF if int(l[1]) in [3, 5] else R


func _draw_line_path(li: int, col: Color, w: float, progress := 1.0) -> void:
	if progress <= 0.0:
		return
	var l: Array = Game.LINES[li]
	if int(l[1]) == Game.CENTER: # đường xuyên tâm
		var tip := cell_center(l[0]).lerp(cell_center(l[2]), progress)
		cv.draw_line(cell_center(l[0]), tip, col, w, true)
		if progress < 1.0 and w < 4.0:
			_star(tip, 2.5, 0.5 if soft_light else 1.0)
		return
	var a1: float = CELL_ANGLE[l[0]]
	var a2: float = CELL_ANGLE[l[2]]
	var turn := wrapf(a2 - a1, -180.0, 180.0) * progress
	var rr := _line_r(l)
	cv.draw_arc(center(), rr, deg_to_rad(a1 - 90.0), deg_to_rad(a1 + turn - 90.0), 24, col, w, true)
	if progress < 1.0 and w < 4.0:
		_star(_polar(rr, a1 + turn), 2.5, 0.5 if soft_light else 1.0)
