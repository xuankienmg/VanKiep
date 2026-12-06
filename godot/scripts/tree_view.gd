extends Control
## Cây kĩ năng Tông Môn Truyền Thừa: 1 nút gốc giữa, 7 nhánh. Kéo để di chuyển, cuộn để phóng to.

signal node_selected(id: String)

const VK = preload("res://scripts/data.gd")
const CAPTION_FONT = preload("res://assets/fonts/BeVietnamPro-Regular.ttf")
const CENTER := Vector2(440, 340) # tâm trong toạ độ dữ liệu JSON

var meta = null
var selected := "moc.ngo_tinh"
var offset := Vector2.ZERO
var zoom := 1.0
var dragging := false
var drag_moved := 0.0
var fit_pending := false
var _caption_key: Array = []
var _caption_layout: Array = []


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	clip_contents = true


func to_screen(p: Vector2) -> Vector2:
	return size / 2.0 + offset + (p - CENTER) * zoom


const RING0 := 115.0
const RING_STEP := 90.0
const LANE_PX := 72.0 # hai lane liền nhau cách ~72 px theo cung


## Toạ độ dữ liệu của nút ở vòng `ring`, lệch `lane` khỏi trục nhánh (góc độ `angle_deg`).
static func layout_pos(angle_deg: float, ring: float, lane: float) -> Vector2:
	var r := RING0 + (ring - 1.0) * RING_STEP
	var a := deg_to_rad(angle_deg) + lane * LANE_PX / r
	return CENTER + Vector2(cos(a), sin(a)) * r


## Vị trí nút n: `pos` ghi đè nếu có; gốc ở tâm; còn lại theo ring/lane của nhánh.
static func pos_of(n: Dictionary, regions: Dictionary) -> Vector2:
	if n.has("pos"):
		return Vector2(float(n.pos[0]), float(n.pos[1]))
	if not n.has("ring"):
		return CENTER
	return layout_pos(float(regions[n.region].angle), float(n.ring), float(n.get("lane", 0.0)))


func node_pos(n) -> Vector2:
	return pos_of(n, meta.regions)


func node_size(n) -> float:
	if n.id == "goc":
		return 96.0
	return 72.0 if n.tier == "dai" else 60.0


func color_of(n) -> Color:
	return Color(meta.regions[n.region].color)


func max_radius() -> float:
	var r := 0.0
	for n in meta.tree.nodes:
		r = maxf(r, CENTER.distance_to(node_pos(n)))
	return r + 60.0


## Đưa về giữa và thu phóng cho vừa cả cây; khung chưa có kích thước thì hoãn tới khi có.
func reset_view() -> void:
	offset = Vector2.ZERO
	if meta == null or size.x <= 0.0 or size.y <= 0.0:
		fit_pending = true
		zoom = 1.0
		return
	fit_pending = false
	zoom = clampf(minf(size.x, size.y) / (2.0 * max_radius()), 0.35, 1.0)


func zoom_by(f: float) -> void:
	zoom = clampf(zoom * f, 0.35, 2.0)


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
			zoom_by(1.1)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
			zoom_by(1.0 / 1.1)
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				dragging = true
				drag_moved = 0.0
			else:
				dragging = false
				if drag_moved < 6.0:
					_pick(ev.position)
	elif ev is InputEventMouseMotion and dragging:
		offset += ev.relative
		drag_moved += ev.relative.length()


func _pick(p: Vector2) -> void:
	for n in meta.tree.nodes:
		if to_screen(node_pos(n)).distance_to(p) <= node_size(n) * zoom / 2.0:
			selected = n.id
			node_selected.emit(n.id)
			return


func _process(_d: float) -> void:
	if fit_pending and meta != null and size.x > 0.0 and size.y > 0.0:
		reset_view()
	queue_redraw()


func _get_tooltip(at_position: Vector2) -> String:
	if meta == null:
		return ""
	for n in meta.tree.nodes:
		if to_screen(node_pos(n)).distance_to(at_position) <= node_size(n) * zoom / 2.0:
			return "%s\n%s · %d Đạo Vận" % [n.name, n.desc, int(n.cost)]
	return ""


## Chỉ bố trí lại khi kéo/zoom/đổi lựa chọn; nhãn không che hình hoặc nhãn khác.
func _layout_captions() -> Array:
	var key: Array = [size, offset, zoom, selected]
	if key == _caption_key:
		return _caption_layout
	_caption_key = key
	_caption_layout = []
	if zoom < 0.75:
		return _caption_layout
	var occupied: Array[Rect2] = [Rect2(0, 0, 220, 204)] # chú thích các nhánh
	var nodes: Array = meta.tree.nodes.duplicate()
	# Ưu tiên tên nút đang chọn khi khoảng trống hạn chế.
	nodes.sort_custom(func(a, b): return a.id == selected and b.id != selected)
	for n in nodes:
		if n.id == "goc":
			continue
		var p := to_screen(node_pos(n))
		var radius := node_size(n) * zoom / 2.0 + 4.0 + 2 * zoom
		var paragraph := TextParagraph.new()
		paragraph.alignment = HORIZONTAL_ALIGNMENT_CENTER
		paragraph.width = (LANE_PX - 4) * zoom
		paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
		paragraph.max_lines_visible = 2
		paragraph.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		paragraph.add_string(String(n.name).trim_prefix("Truyền: "), CAPTION_FONT, maxi(9, int(11 * zoom)))
		var extent := paragraph.get_size()
		var candidates := [p + Vector2(-extent.x / 2, radius), p + Vector2(-extent.x / 2, -radius - extent.y), p + Vector2(radius, -extent.y / 2), p + Vector2(-radius - extent.x, -extent.y / 2)]
		for origin in candidates:
			var rect := Rect2(origin, extent).grow(2)
			if not Rect2(Vector2.ZERO, size).encloses(rect):
				continue
			var collision := false
			for other in meta.tree.nodes:
				var center := to_screen(node_pos(other))
				var nearest := Vector2(clampf(center.x, rect.position.x, rect.end.x), clampf(center.y, rect.position.y, rect.end.y))
				if center.distance_to(nearest) < node_size(other) * zoom / 2.0 + 2 * zoom:
					collision = true
					break
			if not collision:
				for used in occupied:
					if rect.intersects(used):
						collision = true
						break
			if collision:
				continue
			occupied.append(rect)
			_caption_layout.append({"id": n.id, "paragraph": paragraph, "origin": origin})
			break
	return _caption_layout


func _draw() -> void:
	if meta == null:
		return
	var f := get_theme_default_font()
	var c := to_screen(CENTER)
	draw_circle(c, 260 * zoom, Color(0.83, 0.65, 0.29, 0.035))
	for i in range(1, 8):
		draw_arc(c, (RING0 + (i - 1) * RING_STEP) * zoom, 0, TAU, 128, Color(0.16, 0.13, 0.11), 1.0)
	# cạnh
	for n in meta.tree.nodes:
		var req: Dictionary = n.requires
		var srcs: Array = req.get("all", req.get("any", []))
		for s in srcs:
			var sn = meta.nodes[s]
			var so: bool = meta.is_owned(s)
			var to: bool = meta.is_owned(n.id)
			var col := Color(0.23, 0.18, 0.15)
			if so and to:
				col = color_of(n)
			elif so:
				col = Color(color_of(n), 0.45)
			if meta.is_soon(n.id):
				draw_dashed_line(to_screen(node_pos(sn)), to_screen(node_pos(n)), Color(0.35, 0.3, 0.26, 0.6), 2.0 * zoom, 6.0)
			else:
				draw_line(to_screen(node_pos(sn)), to_screen(node_pos(n)), col, 3.0 * zoom, true)
	# nút
	for n in meta.tree.nodes:
		var st: String = meta.state(n.id)
		var soon := st == "soon"
		var al := 0.4 if soon else 1.0
		var p := to_screen(node_pos(n))
		var sz := node_size(n) * zoom
		var col := color_of(n)
		if st == "owned":
			draw_circle(p, sz / 2.0 + 3 * zoom, Color(col, 0.12))
		# Ảnh mới chỉ chứa chủ thể; nền và viền thuộc giao diện để không lặp khung.
		if n.id != "goc":
			draw_circle(p, sz / 2.0, Color(0.075, 0.065, 0.055))
		var t: Texture2D = null
		if String(n.icon) != "":
			t = VK.tex("res://assets/skills/%s%s.png" % [n.icon, "_locked" if st == "locked" or soon else ""])
		if t != null:
			draw_texture_rect(t, Rect2(p - Vector2(sz, sz) / 2.0, Vector2(sz, sz)), false, Color(1, 1, 1, 0.8 if st == "avail" else al))
		else:
			draw_circle(p, sz / 2.0, Color(Color(0.08, 0.065, 0.055) if st == "locked" or soon else Color(0.11, 0.09, 0.07), al))
			var gcol := Color(0.35, 0.3, 0.26) if st == "locked" or soon else col
			draw_string(f, Vector2(p.x - sz / 2.0, p.y + sz * 0.17), n.glyph, HORIZONTAL_ALIGNMENT_CENTER, sz, int(sz * 0.5), Color(gcol, al))
		var ring := col if st != "locked" and not soon else Color(0.23, 0.18, 0.15)
		draw_arc(p, sz / 2.0, 0, TAU, 48, Color(ring, al), (3.0 if st == "owned" else 2.0) * zoom, true)
		if n.get("kind", "") == "choice":
			draw_string(f, p + Vector2(sz * 0.32, -sz * 0.32), "◇", HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * zoom), Color(col, al))
		if n.id == selected:
			draw_arc(p, sz / 2.0 + 6 * zoom, 0, TAU, 48, Color(0.95, 0.91, 0.85), 2.0, true)
	# Tên vẽ sau các hình; nếu không đủ chỗ thì đọc qua tooltip hoặc bảng chi tiết.
	for caption in _layout_captions():
		var st: String = meta.state(caption.id)
		var al := 0.4 if st == "soon" else 1.0
		var nc := Color(0.66, 0.6, 0.54) if st == "locked" or st == "soon" else Color(0.95, 0.91, 0.85)
		caption.paragraph.draw_outline(get_canvas_item(), caption.origin, 3, Color(0, 0, 0, 0.8 * al))
		caption.paragraph.draw(get_canvas_item(), caption.origin, Color(nc, al))
	# chú thích các nhánh
	var y := 14.0
	for reg in meta.tree.regions:
		if not reg.has("angle"):
			continue
		var txt: String = "%s · %s" % [String(reg.name).to_upper(), String(reg.desc)]
		var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 16
		draw_rect(Rect2(10, y, w, 20), Color(0.067, 0.055, 0.047, 0.9))
		draw_rect(Rect2(10, y, w, 20), Color(Color(reg.color), 0.6), false, 1.0)
		draw_string(f, Vector2(18, y + 14), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(reg.color))
		y += 26
