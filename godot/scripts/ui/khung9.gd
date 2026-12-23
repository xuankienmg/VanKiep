extends StyleBox
## Khung 9 mảnh vẽ từ ảnh cỡ lớn, thu góc về `edge` px (StyleBoxTexture luôn vẽ lề đúng số px của ảnh nên mờ khi phóng cửa sổ).
var tex: Texture2D
var cut := 32.0 # lề góc trên ảnh (px ảnh)
var edge := 18.0 # lề góc khi vẽ (px màn)
var tile := false # cạnh lặp hoa văn (viền gấm) thay vì kéo giãn
var fill := Color.TRANSPARENT # nền lòng khung
var grow := 0.0 # nới khung ra ngoài control
var tint := Color.WHITE


func _draw(ci: RID, rect: Rect2) -> void:
	var r := rect.grow(grow)
	if fill.a > 0.0:
		RenderingServer.canvas_item_add_rect(ci, r.grow(-edge * 0.5 if tile else -1.0), fill)
	if tex == null:
		return
	var s := tex.get_size()
	var mid := s - Vector2.ONE * cut * 2.0
	var x := [r.position.x, r.position.x + edge, r.end.x - edge]
	var y := [r.position.y, r.position.y + edge, r.end.y - edge]
	var w := [edge, r.size.x - edge * 2.0, edge]
	var h := [edge, r.size.y - edge * 2.0, edge]
	var sx := [0.0, cut, s.x - cut]
	var sy := [0.0, cut, s.y - cut]
	var sw := [cut, mid.x, cut]
	var sh := [cut, mid.y, cut]
	for j in 3:
		for i in 3:
			if (i == 1 and j == 1) or w[i] <= 0.0 or h[j] <= 0.0:
				continue
			var nx := 1
			var ny := 1
			if tile:
				var k := edge / cut
				nx = maxi(1, roundi(w[i] / (mid.x * k))) if i == 1 else 1
				ny = maxi(1, roundi(h[j] / (mid.y * k))) if j == 1 else 1
			var d := Vector2(w[i] / nx, h[j] / ny)
			for a in nx:
				for b in ny:
					tex.draw_rect_region(ci, Rect2(Vector2(x[i] + a * d.x, y[j] + b * d.y), d), Rect2(sx[i], sy[j], sw[i], sh[j]), tint)
