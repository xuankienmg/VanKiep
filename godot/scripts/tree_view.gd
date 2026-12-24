extends Control
## Cây kĩ năng Tông Môn Truyền Thừa: 1 nút gốc giữa, 8 hướng. Kéo để di chuyển, cuộn để phóng to.

signal node_selected(id: String)
signal pin_requested(id: String)
signal unlock_beat(step: int, last_step: int)

const VK = preload("res://scripts/data.gd")
const Txt = preload("res://scripts/text.gd")
const TipCard = preload("res://scripts/ui/tip_card.gd")
const CAPTION_FONT = preload("res://assets/fonts/AlegreyaSans-Medium.ttf")
const CENTER := Vector2(440, 340) # tâm trong toạ độ dữ liệu JSON

var meta = null
var selected := "goc"
var route_edges: Dictionary = {}
var matches_filter: Dictionary = {}
var filtering := false
const STEP_TIME := 0.23
const BURST_TIME := 0.85
var _arrivals := {}
var _links := {}
var _previous := {}
var _destination := ""
var _elapsed := 0.0
var _beat := 0
var _last_beat := 0
var _low_flash := false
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
		elif ev.button_index == MOUSE_BUTTON_RIGHT and ev.pressed and not dragging:
			_pick(ev.position, true)
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				dragging = true
				drag_moved = 0.0
			else:
				dragging = false
				mouse_default_cursor_shape = CURSOR_ARROW
				if drag_moved < 6.0:
					_pick(ev.position)
	elif ev is InputEventMouseMotion and dragging:
		offset += ev.relative
		drag_moved += ev.relative.length()
		if drag_moved >= 6.0:
			mouse_default_cursor_shape = CURSOR_DRAG


func focus_point(point: Vector2, scale_factor := 1.1) -> void:
	zoom = scale_factor
	offset = (CENTER - point) * zoom


func _pick(p: Vector2, pin := false) -> void:
	for key in branch_boxes:
		if not pin and branch_boxes[key].has_point(p):
			focus_point(layout_pos(meta.regions[key].angle, 3.6, 0.0), 1.0)
			return
	for n in meta.tree.nodes:
		if to_screen(node_pos(n)).distance_to(p) <= node_size(n) * zoom / 2.0:
			if pin:
				if meta.target == n.id or meta.state(n.id) in ["locked", "avail"]:
					pin_requested.emit(n.id)
			else:
				selected = n.id
				node_selected.emit(n.id)
			return


## Chỉ trì hoãn phần hiển thị. Hồ sơ đã lưu toàn bộ các nút trước khi chạy.
func play_unlock(id: String, edges: Dictionary, previous: Dictionary, low_flash: bool) -> void:
	_destination = id
	_previous = previous
	_low_flash = low_flash
	_elapsed = 0.0
	_arrivals.clear()
	_links = edges if previous.size() > 1 else {id: []}
	_last_beat = roundi(_schedule(id) / STEP_TIME)
	_beat = 0
	unlock_beat.emit(0, _last_beat)
	# Khi đang phóng to, chỉ chỉnh khung nếu đường sáng bị khuất.
	var bounds := Rect2(node_pos(meta.nodes[id]), Vector2.ZERO)
	for key in _arrivals:
		bounds = bounds.expand(node_pos(meta.nodes[key]))
	bounds = bounds.grow(68)
	if size.x > 0 and size.y > 0 and not Rect2(Vector2.ZERO, size).encloses(Rect2(to_screen(bounds.position), bounds.size * zoom)):
		focus_point(bounds.get_center(), minf(zoom, minf(size.x / bounds.size.x, size.y / bounds.size.y)))
	queue_redraw()


## Hai nhánh sáng song song. Nút giao đợi nhánh dài nhất đi tới.
func _schedule(id: String) -> float:
	if _arrivals.has(id):
		return _arrivals[id]
	var arrival := 0.0
	for parent in _links[id]:
		arrival = maxf(arrival, _schedule(parent) + STEP_TIME)
	_arrivals[id] = arrival
	return arrival


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		_arrivals.clear()
		return
	clock += delta
	if not _arrivals.is_empty():
		_elapsed += delta
		# Các nhánh cùng sáng dùng chung một nốt, tránh chồng tiếng.
		var step := mini(_last_beat, floori(_elapsed / STEP_TIME))
		if step > _beat:
			_beat = step
			unlock_beat.emit(step, _last_beat)
		if _elapsed >= _arrivals[_destination] + BURST_TIME:
			_arrivals.clear()
	if fit_pending and meta != null and size.x > 0.0 and size.y > 0.0:
		reset_view()
	queue_redraw()


func _get_tooltip(at_position: Vector2) -> String:
	for key in branch_boxes:
		if branch_boxes[key].has_point(at_position):
			return Txt.t("ui.tree.region_tip", {"desc": meta.region_desc(key)})
	if meta == null:
		return ""
	for n in meta.tree.nodes:
		if to_screen(node_pos(n)).distance_to(at_position) <= node_size(n) * zoom / 2.0:
			var plan: Dictionary = meta.route(n.id)
			if meta.is_owned(n.id) or plan.cost < 0:
				return TipCard.mark(self, {"title": meta.node_name(n), "lines": [meta.node_desc(n)]})
			return TipCard.mark(self, {"title": meta.node_name(n), "lines": [meta.node_desc(n)], "note_col": TipCard.Da.DONG, "note":
				Txt.t("ui.tree.route_unpin" if meta.target == n.id else "ui.tree.route_pin", {"cost": int(plan.cost)})})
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
		paragraph.add_string(meta.node_caption(n), CAPTION_FONT, maxi(10, int(12 * zoom)))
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
		var width := CAPTION_FONT.get_string_size(meta.region_name(reg.id).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 26
		branch_boxes[reg.id] = Rect2(center - Vector2(width / 2, 13), Vector2(width, 26))
	var level := preload("res://scripts/paths.gd").RANKS.find(preload("res://scripts/paths.gd").rank(meta.peak))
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
			if _arrivals.has(n.id) and src in _links[n.id]:
				var progress := clampf((_elapsed - float(_arrivals[src])) / STEP_TIME, 0, 1)
				var head := q.lerp(p, progress)
				draw_line(q, p, Color(GOLD, .25), 1.5, true)
				if progress > 0:
					draw_line(q, head, Color(GOLD, .24), 11 * zoom, true)
					draw_line(q, head, GOLD, 3 * zoom, true)
				if progress > 0 and progress < 1:
					draw_line(q.lerp(p, maxf(0, progress - .35)), head, Color("#fff9da"), 4 * zoom, true)
					draw_circle(head, 5 * zoom, Color("#fff6c4"))
			elif String(n.id).begins_with("ch.") and not active:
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
		draw_string(CAPTION_FONT, rect.position + Vector2(0, 18), meta.region_name(reg.id).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 13, tint)


func _draw_skill(n: Dictionary) -> void:
	var p := to_screen(node_pos(n))
	if not Rect2(Vector2.ZERO, size).grow(145).has_point(p):
		return
	var st: String = meta.state(n.id)
	var animating := _arrivals.has(n.id)
	var age := _elapsed - float(_arrivals.get(n.id, 0))
	if animating and age < 0:
		st = _previous.get(n.id, st)
	var ready: bool = meta.can_unlock(n.id)
	var missing: bool = not animating and st == "avail" and not ready
	var muted: bool = not animating and filtering and not matches_filter.has(n.id) and n.id != "goc"
	var alpha := 0.19 if muted else (0.46 if st == "soon" else 1.0)
	var r := node_size(n) * zoom / 2
	var tint := color_of(n)
	var edge := Color("#697782") if st == "locked" or st == "soon" else (GOLD if ready else tint)
	if animating and age < 0:
		edge = edge.darkened(.4)
	elif animating or (n.id in route_edges and n.id != "goc"):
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
	if animating and age >= 0:
		_draw_unlock(p, r, age, n.id == _destination)


func _draw_unlock(p: Vector2, r: float, age: float, final_node: bool) -> void:
	var progress := age / (BURST_TIME if final_node else .46)
	if progress >= 1:
		return
	var fade := (1.0 - progress) * (.4 if _low_flash else 1.0)
	var spread := (1.0 - pow(1.0 - progress, 3)) * (52 if final_node else 23) * zoom
	draw_circle(p, r + 8 * zoom, Color(GOLD, .32 * fade))
	draw_arc(p, r + spread, 0, TAU, 56, Color(GOLD, fade), 2.5 * zoom, true)
	draw_arc(p, r + spread * .5, 0, TAU, 48, Color("#fff9d0", fade), 1.4, true)
	if _low_flash:
		return
	var count := 16 if final_node else 8
	for i in count:
		var dir := Vector2.from_angle(TAU * i / count + .3 * progress)
		var point := p + dir * (r + spread * (.8 + .28 * sin(i * 7.0)))
		draw_line(point - dir * 9 * zoom * fade, point, Color(GOLD, fade), 1.5, true)
		draw_circle(point, 2.3 * zoom * fade, Color("#fffce0", fade))
