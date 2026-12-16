extends Control
## Cây kĩ năng Tông Môn Truyền Thừa: 1 nút gốc giữa, 8 hướng. Kéo để di chuyển, cuộn để phóng to.

signal node_selected(id: String)

const VK = preload("res://scripts/data.gd")
const CAPTION_FONT = preload("res://assets/fonts/BeVietnamPro-Regular.ttf")
const CENTER := Vector2(440, 340) # tâm trong toạ độ dữ liệu JSON

var meta = null
var selected := "goc"
var route_edges: Dictionary = {}
var matches_filter: Dictionary = {}
var filtering := false
var flash := 0.0
var flash_id := ""
var clock := 0.0
var branch_boxes := {}
const GOLD := Color("#ffda83")
const INK := Color("#101b24")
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
	return 68.0 if n.tier == "dai" else (56.0 if n.tier == "trung" else 48.0)


func color_of(n) -> Color:
	return Color(meta.regions[n.region].color)


func max_radius() -> float:
	var r := 0.0
	for n in meta.tree.nodes:
		r = maxf(r, CENTER.distance_to(node_pos(n)))
	return r + 98.0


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


func _zoom_at(at: Vector2, factor: float) -> void:
	var before := at - to_screen(CENTER)
	var previous := zoom
	zoom_by(factor)
	offset = at - size / 2.0 - before * (zoom / previous)


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
			_zoom_at(ev.position, 1.1)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
			_zoom_at(ev.position, 1.0 / 1.1)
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


func focus_point(point: Vector2, scale_factor := 1.1) -> void:
	zoom = scale_factor
	offset = (CENTER - point) * zoom


func _pick(p: Vector2) -> void:
	for key in branch_boxes:
		if branch_boxes[key].has_point(p):
			focus_point(layout_pos(meta.regions[key].angle, 3.6, 0.0), 1.0)
			return
	for n in meta.tree.nodes:
		if to_screen(node_pos(n)).distance_to(p) <= node_size(n) * zoom / 2.0:
			selected = n.id
			node_selected.emit(n.id)
			return


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	clock += delta
	flash = maxf(0.0, flash - delta)
	if fit_pending and meta != null and size.x > 0.0 and size.y > 0.0:
		reset_view()
	queue_redraw()


func _get_tooltip(at_position: Vector2) -> String:
	for key in branch_boxes:
		if branch_boxes[key].has_point(at_position):
			return meta.regions[key].desc + " · Nhấn để phóng to"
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
	var occupied: Array[Rect2] = []
	occupied.assign(branch_boxes.values())
	var nodes: Array = meta.tree.nodes.duplicate()
	# Ưu tiên tên nút đang chọn khi khoảng trống hạn chế.
	nodes.sort_custom(func(a, b): return a.id == selected and b.id != selected)
	for n in nodes:
		if n.id == "goc":
			continue
		var p := to_screen(node_pos(n))
		var radius := node_size(n) * zoom / 2.0 + 6.0 + 2 * zoom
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


func _polygon(p: Vector2, radius: float, count: int, angle := 0.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in count + 1:
		points.append(p + Vector2.from_angle(angle + TAU * i / count) * radius)
	return points


func _dial(c: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.045, 0.085, 0.72))
	var rim := 704.0 * zoom
	for radius in [68, 115, 205, 295, 385, 475, 565, 655, 687, 704, 711]:
		draw_arc(c, radius * zoom, 0, TAU, 180, Color(GOLD, 0.34 if radius >= 687 else 0.11), 1, true)
	for i in 128:
		var v := Vector2.from_angle(TAU * i / 128)
		draw_line(c + v * rim, c + v * (rim - (14 if i % 4 == 0 else 6) * zoom), Color(GOLD, 0.5), 1, true)
	branch_boxes.clear()
	for reg in meta.tree.regions:
		if not reg.has("angle"):
			continue
		var a := deg_to_rad(reg.angle)
		var v := Vector2.from_angle(a)
		var edge := Vector2.from_angle(a + PI / 8)
		var tint := Color(reg.color)
		var wedge := PackedVector2Array([c])
		for i in 17:
			wedge.append(c + Vector2.from_angle(a - PI / 8 + i * PI / 64) * rim)
		draw_colored_polygon(wedge, Color(tint, 0.075 if meta.nodes[selected].region == reg.id else 0.027))
		draw_line(c + edge * 65 * zoom, c + edge * rim, Color(GOLD, 0.2), 1, true)
		draw_polyline(_polygon(c + edge * rim, 6 * zoom, 4), Color(GOLD, 0.8), 1, true)
		# Quẻ trên vành ngoài.
		var tangent := v.orthogonal()
		for j in 3:
			var q := c + v * (642 + j * 10) * zoom
			if int(reg.angle / 45 + 2) & (1 << j):
				draw_line(q - tangent * 21 * zoom, q + tangent * 21 * zoom, tint, 5 * zoom, true)
			else:
				for signum in [-1, 1]:
					draw_line(q + tangent * 4 * zoom * signum, q + tangent * 21 * zoom * signum, tint, 5 * zoom, true)
		var center := c + v * (rim + (24 if absf(v.x) > 0.99 else 0))
		var width := CAPTION_FONT.get_string_size(reg.name.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 26
		branch_boxes[reg.id] = Rect2(center - Vector2(width / 2, 13), Vector2(width, 26))
	var level := preload("res://scripts/paths.gd").RANKS.keys().find(preload("res://scripts/paths.gd").rank(meta.peak))
	if meta.peak >= 109:
		for j in 16:
			var theta := j*TAU/16.0 + clock*0.12
			var ray := Vector2.from_angle(theta)
			draw_line(c+ray*48*zoom,c+ray*(70+6*sin(clock*2+j))*zoom,Color(GOLD,0.6),1.5,true)
		draw_arc(c,54*zoom,0,TAU,80,GOLD,2,true)
	for i in level:
		var point := c + Vector2.from_angle(-PI/2 + i*PI/4) * 77 * zoom
		draw_circle(point, 5*zoom, Color(GOLD,0.35))
		draw_circle(point, 3*zoom, GOLD)
	for i in 2:
		draw_polyline(_polygon(c, (63 + 6 * i) * zoom, 8, i * PI / 8), Color(GOLD, 0.65), 1, true)


func _draw() -> void:
	if meta == null:
		return
	_dial(to_screen(CENTER))
	for n in meta.tree.nodes:
		var p := to_screen(node_pos(n))
		for src in n.requires.get("all", n.requires.get("any", [])):
			var q := to_screen(node_pos(meta.nodes[src]))
			var active: bool = src in route_edges.get(n.id, [])
			var tint := color_of(n)
			if String(n.id).begins_with("ch.") and not active:
				draw_dashed_line(q, p, Color(GOLD, 0.5 if meta.is_owned(n.id) else 0.15), 1.3, 5)
			elif meta.is_soon(n.id):
				draw_dashed_line(q, p, Color(tint, 0.37), 1.3, 5)
			elif active:
				draw_line(q, p, Color(GOLD, 0.16), 8 * zoom, true)
				draw_line(q, p, GOLD, 2.2, true)
			else:
				var strength := 0.92 if meta.is_owned(n.id) and meta.is_owned(src) else (0.56 if meta.is_owned(src) else 0.29)
				draw_line(q, p, Color(tint, strength), maxf(1.2, 3 * zoom), true)
	for n in meta.tree.nodes:
		_draw_skill(n)
	for caption in _layout_captions():
		var alpha := 0.35 if meta.is_soon(caption.id) or (filtering and not matches_filter.has(caption.id)) else 1.0
		caption.paragraph.draw_outline(get_canvas_item(), caption.origin, 3, Color(0, 0, 0, alpha))
		caption.paragraph.draw(get_canvas_item(), caption.origin, Color(0.95, 0.91, 0.85, alpha))
	for key in branch_boxes:
		var rect: Rect2 = branch_boxes[key]
		var reg = meta.regions[key]
		var tint := Color(reg.color).lightened(0.22)
		draw_rect(rect, INK)
		draw_rect(rect, Color(tint, 0.75), false, 1)
		draw_string(CAPTION_FONT, rect.position + Vector2(0, 18), reg.name.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 13, tint)


func _draw_skill(n: Dictionary) -> void:
	var p := to_screen(node_pos(n))
	if not Rect2(Vector2.ZERO, size).grow(145).has_point(p):
		return
	var st: String = meta.state(n.id)
	var ready: bool = meta.can_unlock(n.id)
	var missing: bool = st == "avail" and not ready
	var muted: bool = filtering and not matches_filter.has(n.id) and n.id != "goc"
	var alpha := 0.19 if muted else (0.46 if st == "soon" else 1.0)
	var r := node_size(n) * zoom / 2
	var tint := color_of(n)
	var edge := Color("#697782") if st == "locked" or st == "soon" else (GOLD if ready else tint)
	if n.id in route_edges and n.id != "goc":
		edge = GOLD
	var diamond: bool = n.tier == "dai" and n.id != "goc"
	if not muted and (ready or st == "owned"):
		draw_circle(p, r + 5 * zoom, Color(edge, alpha * (0.17 + 0.07 * sin(clock * 3) if ready else 0.14)))
	var thickness := maxf(1.1, zoom * (3 if st == "owned" else 2))
	if diamond:
		var shape := _polygon(p, r, 4)
		draw_colored_polygon(shape.slice(0, 4), INK)
		draw_polyline(shape, Color(edge, alpha), thickness, true)
	else:
		draw_circle(p, r, INK)
		draw_arc(p, r, 0, TAU, 48, Color(edge, alpha), thickness, true)
	if String(n.id).begins_with("ch."):
		draw_arc(p, r * 0.82, 0, TAU, 40, Color(GOLD, alpha * 0.7), 1, true)
	if n.tier == "trung":
		draw_arc(p, r - 4 * zoom, 0, TAU, 40, Color(edge, alpha * 0.7), 1, true)
	var icon: Texture2D = VK.tex("res://assets/skills/%s%s.png" % [n.icon, "_locked" if st in ["locked", "soon"] else ""])
	var half := r * (0.68 if diamond else 0.91)
	if icon != null:
		draw_texture_rect(icon, Rect2(p - Vector2.ONE * half, Vector2.ONE * half * 2), false, Color(1, 1, 1, alpha * (0.55 if missing else 1.0)))
	if (missing or ready) and not muted:
		var badge := p + Vector2(0.78, 0.68) * r
		draw_circle(badge, 8, Color(INK, alpha))
		draw_string(CAPTION_FONT, badge - Vector2(10, -4), str(int(n.cost)), HORIZONTAL_ALIGNMENT_CENTER, 20, 11, Color(GOLD if ready else Color("#ff9484"), alpha))
	if n.id == selected and not muted:
		for i in 4:
			var angle := clock * 0.42 + i * PI / 2
			draw_arc(p, r + 5 * zoom, angle, angle + 1.12, 20, Color.WHITE, 1.8, true)
	if n.id == meta.target:
		draw_colored_polygon(_polygon(p - Vector2(0, r + 9), 5, 4).slice(0, -1), GOLD)
	if n.id == flash_id and flash > 0:
		draw_arc(p, r + (1 - flash) * 58 * zoom, 0, TAU, 64, Color(GOLD, flash), 3 * flash, true)
