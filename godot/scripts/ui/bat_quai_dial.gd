extends Control
## Vòng Bát Quái của bàn chiêu mộ — CHỈ vẽ trang trí và đường trúng (không đụng luật).
## 9 cung là bàn 3×3 của Game xếp theo Lạc Thư: 8 cung trên vòng sét tím, ô 4 là trung cung.
## Hàng/cột ngoài = cung tròn qua 3 cung liền nhau; hàng giữa, cột giữa, 2 chéo = đường xuyên tâm.
## Ô cung (PanelContainer) do ui_play.gd tạo và đặt theo cell_center()/CELL_OUT/CELL_IN.

const VK = preload("res://scripts/data.gd")
const Game = preload("res://scripts/game.gd")

## Góc (độ, 0 = trên, theo chiều kim đồng hồ) của ô 0..8; -1 = trung cung.
const CELL_ANGLE := [315.0, 0.0, 45.0, 270.0, -1.0, 90.0, 225.0, 180.0, 135.0]
const SIZE := 300.0
const R := 112.0 # bán kính vòng cung (vòng sét tím)
const CELL_OUT := 58.0 # đường kính cung ngoài
const CELL_IN := 76.0 # đường kính trung cung
const LINE_OFF := 7.0 # độ lệch bán kính của hàng (ngoài) / cột (trong) so với R
const WX_R := 64.0 # bán kính vòng ngũ hành
const WX_ORDER := ["Hỏa", "Thổ", "Kim", "Thủy", "Mộc"] # tương sinh theo chiều kim đồng hồ
const GOLD := Color(0.95, 0.8, 0.45)
const VIOLET := Color(0.72, 0.45, 1.0)

var spinning := false
## Cung (0–8) đang được chọn để rút lại: vẽ vòng vàng chập chờn quanh nó; -1 = không.
var sel_cell := -1
## Đường trúng đang sáng: [{"li": chỉ số trong Game.LINES, "col": Color}]
var hit_lines: Array = []
var _t := 0.0
var _zap_t := 0.0
var _zap: PackedVector2Array = PackedVector2Array()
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


## Làm sáng nút ngũ hành el (khi một đệ tử mang linh căn đó vừa ra).
func flash_el(el: String) -> void:
	_wx_flash[el] = _t


func _process(dt: float) -> void:
	_t += dt * (6.0 if spinning else 1.0)
	_zap_t -= dt
	if _zap_t <= 0.0 or _zap.is_empty():
		_zap_t = 0.06 if spinning else 0.11
		_build_zap()
	queue_redraw()


## Đường sét tím chập chờn quanh vòng cung.
func _build_zap() -> void:
	_zap = PackedVector2Array()
	var n := 96
	var amp := 3.4 if spinning else 2.2
	for k in n + 1:
		var deg := 360.0 * k / n
		_zap.append(_polar(R + randf_range(-amp, amp), deg))


func _draw() -> void:
	var c := center()
	# nền tối mờ để vòng nổi trên khung tre
	draw_circle(c, R + 34.0, Color(0.03, 0.02, 0.05, 0.55))
	draw_circle(c, R - 30.0, Color(0.12, 0.08, 0.03, 0.35))
	# vòng vàng ngoài + vạch chia độ xoay chậm
	draw_arc(c, R + 30.0, 0.0, TAU, 96, Color(GOLD, 0.55), 1.2, true)
	draw_arc(c, R + 24.0, 0.0, TAU, 96, Color(GOLD, 0.35), 1.0, true)
	for k in 72:
		var a := deg_to_rad(k * 5.0 + _t * 2.0)
		var d := Vector2(sin(a), -cos(a))
		var l := 5.0 if k % 9 == 0 else 2.5
		draw_line(c + d * (R + 24.0), c + d * (R + 24.0 + l), Color(GOLD, 0.6), 1.0, true)
	# vòng trong + vạch xoay ngược
	draw_arc(c, R - 28.0, 0.0, TAU, 96, Color(GOLD, 0.5), 1.2, true)
	for k in 48:
		var a := deg_to_rad(k * 7.5 - _t * 3.0)
		var d := Vector2(sin(a), -cos(a))
		draw_line(c + d * (R - 34.0), c + d * (R - 30.0), Color(GOLD, 0.45), 1.0, true)
	# bát giác + tứ tượng quanh lõi, xoay chậm
	var oct := PackedVector2Array()
	for k in 9:
		oct.append(_polar(R - 40.0, k * 45.0 + 22.5 + _t * 1.5))
	draw_polyline(oct, Color(GOLD, 0.25), 1.0, true)
	# vòng sét tím (quầng + nét chập chờn)
	draw_arc(c, R, 0.0, TAU, 128, Color(VIOLET, 0.12), 12.0, true)
	draw_arc(c, R, 0.0, TAU, 128, Color(VIOLET, 0.25), 5.0, true)
	draw_polyline(_zap, Color(0.86, 0.66, 1.0, 0.9), 1.6, true)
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
		var glow := 0.0
		if _wx_flash.has(e):
			glow = clampf(1.0 - (_t - float(_wx_flash[e])) / (6.0 if spinning else 1.0), 0.0, 1.0)
		var r := 13.0 + 4.0 * glow
		if glow > 0.0:
			draw_circle(p, r + 6.0, Color(col, 0.35 * glow))
		draw_circle(p, r, Color(0.05, 0.04, 0.07, 0.95))
		draw_arc(p, r, 0.0, TAU, 32, col.lightened(0.3 * glow), 2.0, true)
		var fs := 8
		var tw := font.get_string_size(e, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, p + Vector2(-tw / 2.0, 3.0), e, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col.lightened(0.25))
	# 8 đường xét trúng (mờ), rồi các đường đang trúng (đậm)
	for li in Game.LINES.size():
		_draw_line_path(li, Color(GOLD, 0.3), 1.5)
	for h in hit_lines:
		var col: Color = h.col
		_draw_line_path(int(h.li), Color(col, 0.35), 9.0)
		_draw_line_path(int(h.li), Color(col.lightened(0.35), 0.95), 3.0)
	# cung đang chọn để rút lại: quầng + vòng vàng đập nhẹ + 4 vạch xoay quanh (nằm ngoài viền cung nên không bị che)
	if sel_cell >= 0 and sel_cell <= 8:
		var sc := cell_center(sel_cell)
		var rr := cell_size(sel_cell) / 2.0 + 5.0
		var pulse := 0.5 + 0.5 * sin(_t * 5.0)
		draw_circle(sc, rr + 6.0, Color(GOLD, 0.12 + 0.1 * pulse))
		draw_arc(sc, rr, 0.0, TAU, 48, Color(1.0, 0.92, 0.6, 0.75 + 0.25 * pulse), 2.5, true)
		for k in 4:
			var a0 := _t * 1.6 + k * TAU / 4.0
			draw_arc(sc, rr + 4.0, a0, a0 + 0.7, 10, Color(GOLD, 0.9), 2.0, true)
	# vệt sáng quét khi đang quay
	if spinning:
		var a := fmod(_t * 1.4, TAU)
		draw_arc(c, R, a, a + 0.9, 24, Color(1.0, 0.95, 0.75, 0.9), 3.0, true)
		draw_arc(c, R - 28.0, -a * 1.3, -a * 1.3 + 0.6, 16, Color(1.0, 0.85, 0.5, 0.7), 2.0, true)


func _draw_line_path(li: int, col: Color, w: float) -> void:
	var l: Array = Game.LINES[li]
	if int(l[1]) == Game.CENTER: # đường xuyên tâm
		draw_line(cell_center(l[0]), cell_center(l[2]), col, w, true)
		return
	var a1: float = CELL_ANGLE[l[0]]
	var a2: float = CELL_ANGLE[l[2]]
	if fposmod(a2 - a1, 360.0) != 90.0:
		var tmp := a1
		a1 = a2
		a2 = tmp
	# hàng Bắc/Nam vẽ ngoài, cột Đông/Tây vẽ trong: 4 cung tách rời, bắt chéo ở ô góc — không liền thành một vòng,
	# để thấy rõ ba ô liền nhau quanh một ô góc (vd Bắc–Đông Bắc–Đông) không phải đường trúng
	var rr := R + (LINE_OFF if int(l[1]) in [1, 7] else -LINE_OFF)
	draw_arc(center(), rr, deg_to_rad(a1 - 90.0), deg_to_rad(a1), 24, col, w, true)
