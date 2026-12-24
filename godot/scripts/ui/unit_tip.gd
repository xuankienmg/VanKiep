extends RefCounted
## Thẻ tooltip đệ tử trên sân (vẽ tay lên battle_view.tip_layer): khung đồng, tên + hành + phẩm, cảnh giới và ngọc tu vi,
## lưới chỉ số màu theo bậc bẩm sinh, dải thưởng phẩm, câu nhắc đột phá. Dữ liệu từ PlayUI.unit_card.

const VK = preload("res://scripts/data.gd")
const Da = preload("res://scripts/ui/skin.gd")
const F_TITLE = preload("res://assets/fonts/Alegreya-Variable.ttf")
const F_TEXT = preload("res://assets/fonts/AlegreyaSans-Medium.ttf")
const F_BOLD = preload("res://assets/fonts/AlegreyaSans-Bold.ttf")

const PAD := 18.0
const MIN_W := 304.0
const HEAD_H := 46.0 # tên, tới vạch ngăn
const REALM_H := 34.0
const ROW_H := 28.0 # một hàng chỉ số
const COL_GAP := 26.0
const FS_NAME := 23
const FS_TEXT := 16
const FS_NUM := 20
const PIP := 15.0
const L := HORIZONTAL_ALIGNMENT_LEFT

static var _serif: FontVariation
static var _frame: StyleBox


static func serif() -> Font:
	if _serif == null:
		_serif = FontVariation.new()
		_serif.base_font = F_TITLE
		_serif.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
	return _serif


static func _w(f: Font, s: String, fs: int) -> float:
	return f.get_string_size(s, L, -1, fs).x


static func _cell_w(s: Dictionary) -> float:
	return 20.0 + _w(F_TEXT, s.label, FS_TEXT) + 12.0 + _w(serif(), s.num, FS_NUM)


## Cỡ thẻ theo nội dung: đủ rộng cho hàng tên, hàng cảnh giới và hai cột chỉ số.
static func size_of(d: Dictionary) -> Vector2:
	var head := _w(serif(), d.name, FS_NAME) + 10.0 + _w(F_BOLD, VK.el_name(d.el), 14) + 14.0
	if d.quality != "":
		head += 20.0 + _w(F_BOLD, d.quality, FS_TEXT)
	var realm: float = _w(F_BOLD, d.realm, FS_TEXT) + 16.0 + d.pips.y * PIP
	var cell := 0.0
	for s in d.stats:
		cell = maxf(cell, _cell_w(s))
	var w := ceilf(maxf(MIN_W, maxf(maxf(head, realm), cell * 2.0 + COL_GAP) + PAD * 2.0))
	var h := HEAD_H + REALM_H + ceilf(d.stats.size() / 2.0) * ROW_H + 14.0
	if d.bonus != "":
		h += _para_h(F_TEXT, d.bonus, w) + 22.0
	if d.hint != "":
		h += _para_h(F_BOLD, d.hint, w) + 10.0
	return Vector2(w, ceilf(h))


static func _para_w(w: float) -> float:
	return w - PAD * 2.0 - 14.0


static func _para_h(f: Font, s: String, w: float) -> float:
	return f.get_multiline_string_size(s, L, _para_w(w), 15).y


static func _para(c: Control, f: Font, at: Vector2, s: String, w: float, col: Color) -> void:
	c.draw_multiline_string(f, at + Vector2(0, f.get_ascent(15)), s, L, _para_w(w), 15, -1, col)


## frame = false: popup đã có khung (tip_card.gd), chỉ vẽ ruột.
static func draw(c: Control, d: Dictionary, r: Rect2, frame := true) -> void:
	if _frame == null:
		_frame = Da.khung(Color(Da.INK, 0.97), 16.0, 0.0)
	var el: Color = VK.EL_COLOR[d.el]
	var x0 := r.position.x + PAD
	var x1 := r.end.x - PAD
	var y := r.position.y
	if frame:
		c.draw_style_box(_frame, r)
	# ánh màu hành nhuốm phần đầu thẻ
	glow(c, Rect2(r.position + Vector2(5, 5), Vector2(r.size.x - 10, HEAD_H + REALM_H)), el)
	# tên · hành · phẩm
	var by := y + 34.0
	c.draw_string(serif(), Vector2(x0, by), d.name, L, -1, FS_NAME, Color.WHITE)
	var px := x0 + _w(serif(), d.name, FS_NAME) + 10.0
	var pill := StyleBoxFlat.new()
	pill.bg_color = el
	pill.set_corner_radius_all(5)
	var en := VK.el_name(d.el)
	c.draw_style_box(pill, Rect2(px, by - 16.0, _w(F_BOLD, en, 14) + 14.0, 20.0))
	c.draw_string(F_BOLD, Vector2(px + 7.0, by - 1.0), en, L, -1, 14, Color(0.07, 0.06, 0.05))
	if d.quality != "":
		c.draw_string(F_BOLD, Vector2(x1 - _w(F_BOLD, d.quality, FS_TEXT), by - 1.0), d.quality, L, -1, FS_TEXT, d.quality_col)
	y += HEAD_H
	rule(c, x0, x1, y)
	# cảnh giới + ngọc tu vi
	c.draw_string(F_BOLD, Vector2(x0, y + 22.0), d.realm, L, -1, FS_TEXT, d.realm_col)
	for i in d.pips.y:
		var o := Vector2(x1 - (d.pips.y - i - 0.5) * PIP, y + 17.0)
		var g := PackedVector2Array([o + Vector2(0, -6), o + Vector2(6, 0), o + Vector2(0, 6), o + Vector2(-6, 0)])
		c.draw_colored_polygon(g, Color("f0cf7c") if i < d.pips.x else Color("28504a"))
		g.append(g[0])
		c.draw_polyline(g, Color("a9843f"), 1.0, true)
	y += REALM_H
	# lưới chỉ số hai cột
	var cw := (x1 - x0 - COL_GAP) / 2.0
	for i in d.stats.size():
		var s: Dictionary = d.stats[i]
		var x: float = x0 + (i % 2) * (cw + COL_GAP)
		var ty: float = y + (i / 2) * ROW_H + 20.0
		c.draw_string(F_BOLD, Vector2(x, ty), s.icon, L, -1, FS_TEXT, s.icon_col)
		c.draw_string(F_TEXT, Vector2(x + 20.0, ty), s.label, L, -1, FS_TEXT, Da.SILK2)
		c.draw_string(serif(), Vector2(x + cw - _w(serif(), s.num, FS_NUM), ty), s.num, L, -1, FS_NUM, s.col)
	var rows := ceilf(d.stats.size() / 2.0)
	var mx := roundf((x0 + x1) / 2.0)
	c.draw_line(Vector2(mx, y + 5.0), Vector2(mx, y + rows * ROW_H - 2.0), Color(Da.NET, 0.35), 1.0)
	y += rows * ROW_H
	if d.bonus != "": # thưởng phẩm: dải màu phẩm
		var h := _para_h(F_TEXT, d.bonus, r.size.x)
		var band := Rect2(x0, y + 8.0, x1 - x0, h + 10.0)
		c.draw_rect(band, Color(d.quality_col, 0.13))
		c.draw_rect(Rect2(band.position, Vector2(3, band.size.y)), d.quality_col)
		_para(c, F_TEXT, band.position + Vector2(11, 5), d.bonus, r.size.x, Da.SILK)
		y += h + 22.0
	if d.hint != "":
		_para(c, F_BOLD, Vector2(x0, y + 8.0), d.hint, r.size.x, d.hint_col)


## Ánh màu từ góc trên trái, tắt dần sang phải và xuống dưới.
static func glow(c: Control, r: Rect2, col: Color) -> void:
	var off := Color(col, 0.0)
	c.draw_polygon([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], [Color(col, 0.24), off, off, off])


## Vạch ngăn đồng, nhạt dần về hai đầu, hạt thoi ở giữa.
static func rule(c: Control, x0: float, x1: float, y: float) -> void:
	var m := (x0 + x1) / 2.0
	var off := Color(Da.NET, 0.0)
	c.draw_polyline_colors([Vector2(x0, y), Vector2(m, y), Vector2(x1, y)], [off, Da.NET, off], 1.5)
	c.draw_colored_polygon([Vector2(m, y - 4), Vector2(m + 4, y), Vector2(m, y + 4), Vector2(m - 4, y)], Da.DONG)
