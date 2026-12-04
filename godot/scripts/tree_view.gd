extends Control
## Cây kĩ năng Tông Môn Truyền Thừa: 1 nút gốc giữa, 5 hướng ngũ hành. Kéo để di chuyển, cuộn để phóng to.

signal node_selected(id: String)

const VK = preload("res://scripts/data.gd")
const CENTER := Vector2(440, 340) # tâm trong toạ độ dữ liệu JSON

var meta = null
var selected := "moc.ngo_tinh"
var offset := Vector2.ZERO
var zoom := 1.0
var dragging := false
var drag_moved := 0.0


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


func reset_view() -> void:
	offset = Vector2.ZERO
	zoom = 1.0


func zoom_by(f: float) -> void:
	zoom = clampf(zoom * f, 0.5, 2.0)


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
	queue_redraw()


func _draw() -> void:
	if meta == null:
		return
	var f := get_theme_default_font()
	var c := to_screen(CENTER)
	draw_circle(c, 260 * zoom, Color(0.83, 0.65, 0.29, 0.035))
	for r in meta.tree.layout.rings:
		draw_arc(c, float(r) * zoom, 0, TAU, 96, Color(0.16, 0.13, 0.11), 1.0)
	# đường mở rộng sau này
	for reg in meta.tree.regions:
		if not reg.has("angle"):
			continue
		var ang := deg_to_rad(float(reg.angle))
		var a := c + Vector2(cos(ang), sin(ang)) * 292.0 * zoom
		var b := c + Vector2(cos(ang), sin(ang)) * 370.0 * zoom
		draw_dashed_line(a, b, Color(Color(reg.color), 0.35), 3.0, 8.0)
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
			draw_line(to_screen(node_pos(sn)), to_screen(node_pos(n)), col, 3.0 * zoom, true)
	# nút
	for n in meta.tree.nodes:
		var st: String = meta.state(n.id)
		var p := to_screen(node_pos(n))
		var sz := node_size(n) * zoom
		var col := color_of(n)
		if st == "owned":
			draw_circle(p, sz / 2.0 + 6 * zoom, Color(col, 0.22))
		var icon := "res://assets/skills/%s%s.png" % [n.icon, "_locked" if st == "locked" else ""]
		var t: Texture2D = VK.tex(icon)
		if t != null:
			draw_texture_rect(t, Rect2(p - Vector2(sz, sz) / 2.0, Vector2(sz, sz)), false, Color(1, 1, 1, 0.8 if st == "avail" else 1.0))
		else:
			draw_circle(p, sz / 2.0, Color(0.08, 0.065, 0.055) if st == "locked" else Color(0.11, 0.09, 0.07))
			var gcol := Color(0.35, 0.3, 0.26) if st == "locked" else col
			draw_string(f, Vector2(p.x - sz / 2.0, p.y + sz * 0.17), n.glyph, HORIZONTAL_ALIGNMENT_CENTER, sz, int(sz * 0.5), gcol)
		var ring := col if st != "locked" else Color(0.23, 0.18, 0.15)
		draw_arc(p, sz / 2.0, 0, TAU, 48, ring, (3.0 if st == "owned" else 2.0) * zoom, true)
		if n.id == selected:
			draw_arc(p, sz / 2.0 + 6 * zoom, 0, TAU, 48, Color(0.95, 0.91, 0.85), 2.0, true)
		if n.id != "goc" and zoom >= 0.75:
			var ly := p.y + sz / 2.0 + 14 * zoom
			var nc := Color(0.95, 0.91, 0.85) if st != "locked" else Color(0.66, 0.6, 0.54)
			draw_string_outline(f, Vector2(p.x - 60, ly), n.name, HORIZONTAL_ALIGNMENT_CENTER, 120, 12, 4, Color(0, 0, 0, 0.8))
			draw_string(f, Vector2(p.x - 60, ly), n.name, HORIZONTAL_ALIGNMENT_CENTER, 120, 12, nc)
			var sub := "%s · %d" % [n.desc, int(n.cost)]
			draw_string_outline(f, Vector2(p.x - 70, ly + 14), sub, HORIZONTAL_ALIGNMENT_CENTER, 140, 10, 4, Color(0, 0, 0, 0.8))
			draw_string(f, Vector2(p.x - 70, ly + 14), sub, HORIZONTAL_ALIGNMENT_CENTER, 140, 10, Color(0.66, 0.6, 0.54))
	# chú thích 5 hướng
	var y := 14.0
	for reg in meta.tree.regions:
		if not reg.has("element"):
			continue
		var txt: String = "%s · %s" % [String(reg.element).to_upper(), String(reg.name).to_upper()]
		var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 16
		draw_rect(Rect2(10, y, w, 20), Color(0.067, 0.055, 0.047, 0.9))
		draw_rect(Rect2(10, y, w, 20), Color(Color(reg.color), 0.6), false, 1.0)
		draw_string(f, Vector2(18, y + 14), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(reg.color))
		y += 26
