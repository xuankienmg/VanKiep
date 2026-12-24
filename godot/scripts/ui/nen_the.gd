extends StyleBox
## Nền thẻ lựa chọn giữa màn (ui_pick `_mid_card`): ngọc đậm chuyển sắc, quầng sáng màu loại thẻ sau tên,
## núi và trúc thủy mặc mờ ở chân thẻ. Là StyleBox nên không thêm nút con vào thẻ. Thiếu tranh thì còn nền chuyển sắc.
const TOP := Color("1d4a45")
const BOTTOM := Color("0b201f")
const FOOT := 50.0 # chừa nhãn hành động ở đáy thẻ

var accent := Color.WHITE
var nui: Texture2D
var tre: Texture2D
var glow_y := 0.52 # tâm quầng sáng theo chiều cao thẻ (ngang tên thẻ)


func _draw(ci: RID, r: Rect2) -> void:
	var top := TOP.lerp(accent, 0.10)
	RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, BOTTOM, BOTTOM]))
	_glow(ci, r)
	var foot := r.end.y - FOOT
	if tre != null:
		var h := minf(210.0, r.size.y * 0.5)
		tre.draw_rect(ci, Rect2(r.end.x - h - 2.0, foot - h, h, h), false, Color(0.80, 0.95, 0.86, 0.17))
	if nui != null: # núi phủ hết bề ngang, cắt hai mép tranh
		var s := nui.get_size()
		var w := s.x * 0.62
		var h2 := r.size.x * s.y / w
		nui.draw_rect_region(ci, Rect2(r.position.x, foot - h2 + 8.0, r.size.x, h2), Rect2((s.x - w) * 0.5, 0.0, w, s.y),
			Color(Color(0.72, 0.95, 0.88).lerp(accent, 0.35), 0.34))
	var edge := Color("a9843f").lerp(accent, 0.35)
	for e in [Rect2(r.position, Vector2(r.size.x, 1)), Rect2(r.position.x, r.end.y - 1, r.size.x, 1),
			Rect2(r.position, Vector2(1, r.size.y)), Rect2(r.end.x - 1, r.position.y, 1, r.size.y)]:
		RenderingServer.canvas_item_add_rect(ci, e, edge)


## Quầng bầu dục mờ dần ra mép, bán kính ngang bằng nửa thẻ nên không tràn ra ngoài.
func _glow(ci: RID, r: Rect2) -> void:
	var c := Vector2(r.get_center().x, r.position.y + r.size.y * glow_y)
	var rad := Vector2(r.size.x * 0.5, minf(110.0, r.size.y * 0.25))
	var off := Color(accent, 0.0)
	for i in 32:
		var a := c + Vector2.from_angle(TAU * i / 32.0) * rad
		var b := c + Vector2.from_angle(TAU * (i + 1) / 32.0) * rad
		RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([c, a, b]), PackedColorArray([Color(accent, 0.20), off, off]))
