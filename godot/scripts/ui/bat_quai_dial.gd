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
var _wx_flash := {} # hành → thời điểm bắt đầu sáng


func _init() -> void:
	custom_minimum_size = Vector2(SIZE, SIZE + 4.0) # thêm chỗ cho tên cung trên/dưới
	mouse_filter = MOUSE_FILTER_IGNORE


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
	trace = minf(1.0, trace + dt * rate / 0.34)
	_t += dt * (6.0 if spinning else 1.0)
	chain_time = maxf(0.0, chain_time - dt * rate)
	queue_redraw()


func _dir(deg: float) -> Vector2:
	var a := deg_to_rad(deg)
	return Vector2(sin(a), -cos(a))


## Vòng vàng phát sáng: vài lớp quầng mờ rồi nét sáng ở giữa.
func _glow_ring(r: float, w: float, a: float) -> void:
	var c := center()
	draw_arc(c, r, 0.0, TAU, 128, Color(GOLD, 0.06 * a), w * 7.0, true)
	draw_arc(c, r, 0.0, TAU, 128, Color(GOLD, 0.14 * a), w * 3.0, true)
	draw_arc(c, r, 0.0, TAU, 128, Color(1.0, 0.9, 0.62, 0.85 * a), w, true)


## Một xoắn ốc hoa văn trong dải viền: gốc ở góc deg lệch `off` độ, cuộn về phía `side` (±1).
func _curl(deg: float, off: float, rad: float, size: float, side: float, a: float) -> void:
	var base := center() + _dir(deg + off) * rad
	var t := _dir(deg + 90.0) * side # hướng tiếp tuyến (ra xa tia)
	var n := _dir(deg) # hướng pháp tuyến (ra ngoài)
	var pts := PackedVector2Array()
	var m := 22
	for s in m + 1:
		var th := 2.4 * PI * s / m
		var rr := size * (1.0 - 0.8 * s / m)
		pts.append(base + t * (cos(th) * rr - size) + n * (sin(th) * rr * 0.8))
	draw_polyline(pts, Color(1.0, 0.86, 0.5, a), 1.0, true)


## Hoa văn ở dải viền: tại tia chính là cặp xoắn lớn đối xứng + hạt thoi sáng; giữa hai tia là cặp xoắn nhỏ.
func _fleur(deg: float, major: bool) -> void:
	var r := R + 27.0 # giữa vành R+21 và R+32,5
	var c := center()
	if major:
		draw_line(c + _dir(deg) * (R + 21.0), c + _dir(deg) * (R + 32.5), Color(1.0, 0.92, 0.65, 0.9), 1.4, true)
		for sd in [-1.0, 1.0]:
			_curl(deg, sd * 3.0, r, 4.6, sd, 0.95)
			# đường lượn nối từ xoắn ra hai bên dọc dải
			var arc_a := deg_to_rad(deg + sd * 6.5 - 90.0)
			var arc_b := deg_to_rad(deg + sd * 11.0 - 90.0)
			draw_arc(c, r + 1.5, minf(arc_a, arc_b), maxf(arc_a, arc_b), 8, Color(GOLD, 0.6), 1.0, true)
		var p := c + _dir(deg) * r
		var u := _dir(deg) * 3.2
		var v := _dir(deg + 90.0) * 1.8
		draw_colored_polygon(PackedVector2Array([p + u, p + v, p - u, p - v]), Color(1.0, 0.95, 0.75, 0.95))
	else:
		for sd in [-1.0, 1.0]:
			_curl(deg, sd * 2.5, r, 3.0, sd, 0.7)
		draw_circle(c + _dir(deg) * r, 1.2, Color(1.0, 0.9, 0.6, 0.8))


## Bụi sáng lấp lánh rải trong dải viền (vị trí cố định, nhấp nháy lệch pha).
func _dust(a: float) -> void:
	for k in 60:
		var h := sin(k * 12.9898) * 43758.5453
		h -= floor(h)
		var deg := 360.0 * h
		var rr := R - 36.0 + 76.0 * fposmod(h * 7.31, 1.0)
		var tw := 0.5 + 0.5 * sin(_t * (1.5 + h * 2.0) + k)
		draw_circle(center() + _dir(deg) * rr, 0.5 + 0.6 * tw, Color(1.0, 0.9, 0.6, 0.55 * tw * a))


## Nút sao bốn cánh sáng ở giao điểm tia và vòng (như pháp trận gốc): quầng rộng nhiều lớp + tia loé dài.
func _star(p: Vector2, s: float, a: float) -> void:
	for k in 10:
		draw_circle(p, s * (6.5 - k * 0.6), Color(1.0, 0.8, 0.4, 0.04 * a))
	draw_circle(p, s * 0.9, Color(1.0, 0.9, 0.6, 0.55 * a))
	var fl := Color(1.0, 0.9, 0.65, 0.35 * a)
	draw_line(p + Vector2(-s * 6.0, 0), p + Vector2(s * 6.0, 0), fl, 1.0, true)
	draw_line(p + Vector2(0, -s * 6.0), p + Vector2(0, s * 6.0), fl, 1.0, true)
	var hot := Color(1.0, 0.98, 0.9, a)
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s * 2.2), p + Vector2(s * 0.28, 0), p + Vector2(0, s * 2.2), p + Vector2(-s * 0.28, 0)]), hot)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-s * 2.2, 0), p + Vector2(0, s * 0.28), p + Vector2(s * 2.2, 0), p + Vector2(0, -s * 0.28)]), hot)
	draw_circle(p, s * 0.45, hot)


## Dải hoa văn: hai dây sóng đan chéo quanh vòng + hạt vàng ở chỗ giao, xoay chậm.
func _filigree(r: float, amp: float, waves: int, rot: float, a: float) -> void:
	var n := waves * 8
	for ph in [0.0, PI]:
		var pts := PackedVector2Array()
		for k in n + 1:
			var deg := 360.0 * k / n + rot
			pts.append(center() + _dir(deg) * (r + amp * sin(TAU * waves * k / n + ph)))
		draw_polyline(pts, Color(GOLD, 0.55 * a), 1.0, true)
	for k in waves * 2:
		var deg := (k + 0.5) * 180.0 / waves + rot
		draw_circle(center() + _dir(deg) * r, 1.1, Color(1.0, 0.9, 0.6, 0.8 * a))


## Thước vạch: vạch dài mỗi `major`, quay theo `rot`.
func _ticks(r: float, n: int, major: int, l: float, rot: float, a: float) -> void:
	for k in n:
		var d := _dir(360.0 * k / n + rot)
		var ll := l * (1.8 if k % major == 0 else 1.0)
		draw_line(center() + d * r, center() + d * (r + ll), Color(GOLD, (0.75 if k % major == 0 else 0.45) * a), 1.0, true)


func _draw() -> void:
	var c := center()
	var pulse := 0.85 + 0.15 * sin(_t * 1.7)
	# nền tối như lòng pháp trận
	draw_circle(c, R + 39.0, Color(0.02, 0.015, 0.01, 0.72))
	draw_circle(c, R + 35.0, Color(0.08, 0.06, 0.03, 0.35))
	# 8 tia xuyên tâm (Bắc–Nam, Đông–Tây, 2 chéo) + 8 tia phụ rất mờ
	for k in 8:
		var d := _dir(k * 45.0)
		draw_line(c + d * 20.0, c + d * (R + 36.0), Color(GOLD, 0.1), 5.0, true)
		draw_line(c + d * 20.0, c + d * (R + 36.0), Color(1.0, 0.88, 0.55, 0.55), 1.2, true)
		var d2 := _dir(k * 45.0 + 22.5)
		draw_line(c + d2 * (R - 26.0), c + d2 * (R + 22.0), Color(GOLD, 0.22), 1.0, true)
	# viền ngoài (như hình gốc): vành sáng dày + vành mảnh, dải hoa văn xoắn, vành sáng thứ hai, thước vạch rủ vào trong
	_glow_ring(R + 36.0, 2.6, pulse)
	draw_arc(c, R + 32.5, 0.0, TAU, 128, Color(1.0, 0.88, 0.55, 0.6), 1.0, true)
	for k in 16:
		_fleur(k * 22.5, k % 2 == 1) # hoa văn lớn nằm giữa hai cung (trên tia thì bị cung che)
	_glow_ring(R + 21.0, 2.0, pulse)
	_ticks(R + 14.0, 144, 6, 3.0, 0.0, 1.0)
	draw_arc(c, R + 13.5, 0.0, TAU, 128, Color(GOLD, 0.3), 1.0, true)
	_dust(pulse)
	# vòng chính (các cung nằm trên) — vàng rực
	_glow_ring(R, 1.8, pulse)
	draw_arc(c, R - 5.0, 0.0, TAU, 128, Color(GOLD, 0.3), 1.0, true)
	# dải trong: thước vạch xoay ngược + viền đôi + hoa văn
	_ticks(R - 22.0, 72, 6, 3.0, _t * 3.0, 0.9)
	_glow_ring(R - 24.0, 1.0, pulse * 0.8)
	_filigree(R - 31.0, 2.4, 16, -_t * 2.0, 0.8)
	draw_arc(c, R - 37.0, 0.0, TAU, 128, Color(GOLD, 0.45), 1.0, true)
	# lõi tâm rực sáng + vòng xoắn quanh
	for k in 6:
		draw_circle(c, 56.0 - k * 3.0, Color(1.0, 0.78, 0.35, 0.05 * pulse))
	draw_arc(c, 45.0, 0.0, TAU, 96, Color(GOLD, 0.5), 1.0, true)
	for k in 8:
		var a0 := deg_to_rad(k * 45.0 + 22.5 - 90.0 + _t * 4.0)
		var p := c + Vector2(cos(a0), sin(a0)) * 43.0
		draw_arc(p, 4.0, a0, a0 + PI * 1.5, 12, Color(GOLD, 0.55), 1.0, true)
	# nút sao ở giao điểm tia × vòng
	for k in 8:
		var d := _dir(k * 45.0)
		_star(c + d * (R + 36.0), 3.2, pulse)
		_star(c + d * (R - 24.0), 1.8, pulse * 0.9)
		_star(c + d * 45.0, 1.5, pulse * 0.8)
		_star(c + _dir(k * 45.0 + 22.5) * (R + 36.0), 2.0, 0.8 * pulse)

	# vòng ngũ hành: tương sinh (cung màu) + tương khắc (sao nét mảnh)
	var wx_pos := []
	for k in 5:
		wx_pos.append(_polar(WX_R, k * 72.0))
	for k in 5:
		var e: String = WX_ORDER[k]
		var a0 := deg_to_rad(k * 72.0 + 14.0 - 90.0)
		var a1 := deg_to_rad(k * 72.0 + 58.0 - 90.0)
		draw_arc(c, WX_R, a0, a1, 16, Color(VK.EL_COLOR[e], 0.6), 2.0, true)
		draw_line(wx_pos[k], wx_pos[(k + 2) % 5], Color(1.0, 0.55, 0.5, 0.22), 1.0, true)
	var font := get_theme_default_font()
	for k in 5:
		var e: String = WX_ORDER[k]
		var col: Color = VK.EL_COLOR[e]
		var p: Vector2 = wx_pos[k]
		var glow := 1.0 if spinning and k == _lit_index else 0.0
		var face := Color(0.05, 0.04, 0.07, 0.95)
		if _wx_flash.has(e):
			var fade := clampf(1.0 - (_t - float(_wx_flash[e])) / 0.55, 0.0, 1.0)
			glow = 0.65 + 0.35 * fade
			face = face.lerp(col, 0.45 + 0.35 * fade)
			if fade > 0.0:
				draw_arc(p, 18.0 + 8.0 * (1.0 - fade), 0.0, TAU, 40, Color(col.lightened(0.6), fade), 2.0, true)
		var r := 13.0 + 4.0 * glow
		if glow > 0.0:
			draw_circle(p, r + 6.0, Color(col, 0.35 * glow))
		draw_circle(p, r, face)
		draw_arc(p, r, 0.0, TAU, 32, col.lightened(0.3 * glow), 2.0, true)
		var fs := 8
		var tw := font.get_string_size(e, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, p + Vector2(-tw / 2.0, 3.0), e, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col.lightened(0.25))
	# 12 đường xét trúng (mờ), rồi các đường đang trúng (đậm)
	for li in Game.LINES.size():
		_draw_line_path(li, Color(GOLD, 0.3), 1.5)
	for h in hit_lines:
		var col: Color = h.col
		_draw_line_path(int(h.li), Color(col, 0.35), 9.0, trace)
		_draw_line_path(int(h.li), Color(col.lightened(0.35), 0.95), 3.0, trace)
	# cung đang chọn để rút lại: quầng + vòng vàng đập nhẹ + 4 vạch xoay quanh (nằm ngoài viền cung nên không bị che)
	if spirit_ready or chain_time > 0.0:
		var chain := chain_time > 0.0
		var rank := mini(chain_level, 5) if chain else 1
		var power := (chain_time / 0.85 if chain else 0.8) * (0.45 if soft_light else 1.0)
		var hue := Color("ffad46") if chain else Color("54ffdf")
		var orbit := R + 33.0
		draw_arc(c, orbit, 0, TAU, 128, Color(hue, power * 0.32), 8.0, true)
		var count := 4 + rank * 2
		for k in count:
			var angle := TAU * k / count + (_t * 0.28 if not chain else -chain_time * (1.5 + rank))
			draw_arc(c, orbit, angle - 1.8 / count, angle, 12, Color(hue, power), 2.6, true)
			_star(c + Vector2.from_angle(angle) * orbit, 1.6 + rank * 0.25, power)
		if chain:
			draw_arc(c, lerpf(145.0, 40.0, power), 0, TAU, 96, Color(hue, power * 0.68), 2.0, true)
	if omen_cell >= 0:
		var point := cell_center(omen_cell)
		var halo := cell_size(omen_cell) * 0.5 + 8.0
		var omen_pulse := 0.7 + 0.25 * sin(_t * 2.0)
		draw_arc(point, halo, 0, TAU, 56, Color(1.0, 0.64, 0.12, omen_pulse), 3.0, true)
		for j in 4:
			_star(point + Vector2.from_angle(PI * 0.25 + j * PI * 0.5) * halo, 2.1, omen_pulse)
	for i in fate_cells:
		var radius := cell_size(i) * 0.5 + 3.0
		var cyan := Color(0.31, 1.0, 0.92, 0.78 + 0.2 * sin(_t * 4.0))
		draw_arc(cell_center(i), radius, 0, TAU, 48, cyan, 2.5, true)
	if sel_cell >= 0 and sel_cell <= 8:
		var sc := cell_center(sel_cell)
		var rr := cell_size(sel_cell) / 2.0 + 5.0
		var sp := 0.5 + 0.5 * sin(_t * 5.0)
		draw_circle(sc, rr + 6.0, Color(GOLD, 0.12 + 0.1 * sp))
		draw_arc(sc, rr, 0.0, TAU, 48, Color(1.0, 0.92, 0.6, 0.75 + 0.25 * sp), 2.5, true)
		for k in 4:
			var a0 := _t * 1.6 + k * TAU / 4.0
			draw_arc(sc, rr + 4.0, a0, a0 + 0.7, 10, Color(GOLD, 0.9), 2.0, true)
	# vệt sáng quét khi đang quay
	if spinning:
		var a := fmod(_t * 1.4, TAU)
		draw_arc(c, R, a, a + 0.9, 24, Color(1.0, 0.95, 0.75, 0.9), 3.0, true)
		draw_arc(c, R - 24.0, -a * 1.3, -a * 1.3 + 0.6, 16, Color(1.0, 0.85, 0.5, 0.7), 2.0, true)


func _draw_line_path(li: int, col: Color, w: float, progress := 1.0) -> void:
	if progress <= 0.0:
		return
	var l: Array = Game.LINES[li]
	if int(l[1]) == Game.CENTER: # đường xuyên tâm
		var tip := cell_center(l[0]).lerp(cell_center(l[2]), progress)
		draw_line(cell_center(l[0]), tip, col, w, true)
		if progress < 1.0 and w < 4.0:
			_star(tip, 2.5, 0.5 if soft_light else 1.0)
		return
	var a1: float = CELL_ANGLE[l[0]]
	var a2: float = CELL_ANGLE[l[2]]
	var turn := wrapf(a2 - a1, -180.0, 180.0) * progress
	# hàng Bắc/Nam vẽ ngoài, cột Đông/Tây vẽ trong, cung quanh ô góc (vd Bắc–Đông Bắc–Đông) vẽ đúng trên vòng:
	# 8 cung chồng nhau không trùng nét, đường trúng nào cũng thấy rõ
	var rr := R
	if int(l[1]) in [1, 7]:
		rr += LINE_OFF
	elif int(l[1]) in [3, 5]:
		rr -= LINE_OFF
	draw_arc(center(), rr, deg_to_rad(a1 - 90.0), deg_to_rad(a1 + turn - 90.0), 24, col, w, true)
	if progress < 1.0 and w < 4.0:
		_star(_polar(rr, a1 + turn), 2.5, 0.5 if soft_light else 1.0)
