extends RefCounted
## Thẻ tooltip dùng chung: mọi tooltip của Control (tooltip_text / _get_tooltip) hiện trong cùng khung với thẻ đệ tử trên sân.
## ui_base nối SceneTree.node_added → dress(): thay nhãn mặc định trong popup bằng thẻ dựng theo dữ liệu gắn ở control.
## Tooltip một câu cứ gán tooltip_text như thường (chữ thường, tự xuống dòng); tooltip có cấu trúc thì TipCard.put(control, data).
## data (mọi khoá đều tuỳ chọn):
##   title, pill + pill_col (viên màu sau tên), tag + tag_col (góc phải), accent (ánh màu đầu thẻ), head (tiêu đề nhỏ),
##   unit (PlayUI.unit_card), stats [{label, num, col}], lines [chuỗi | {text, col}], bands [{head, text, col}], note, text (chữ thường thay plain)

const Da = preload("res://scripts/ui/skin.gd")
const UnitTip = preload("res://scripts/ui/unit_tip.gd")
const META := "tip_card"
const MAX_W := 380.0 # bề ngang chữ tối đa, dài hơn thì xuống dòng
const PAD := Vector2(18, 14) # lề nội dung của khung (panel_style)
const FS := 16


static func panel_style() -> StyleBox:
	var s := Da.khung(Color(Da.INK, 0.97), 16.0, 0.0)
	s.content_margin_left = PAD.x
	s.content_margin_right = PAD.x
	s.content_margin_top = PAD.y
	s.content_margin_bottom = PAD.y
	return s


static func put(c: Control, data: Dictionary) -> void:
	c.tooltip_text = mark(c, data)


## Gắn dữ liệu và trả chữ thường tương ứng (dùng trong _get_tooltip của control vẽ tay).
static func mark(c: Control, data: Dictionary) -> String:
	var t := plain(data)
	c.set_meta(META, {"data": data, "text": t})
	return t


static func plain(d: Dictionary) -> String:
	if d.has("text"):
		return d.text
	var out := PackedStringArray()
	var top := PackedStringArray()
	for k in ["title", "pill", "tag"]:
		if d.get(k, "") != "":
			top.append(d[k])
	if not top.is_empty():
		out.append(" · ".join(top))
	if d.get("head", "") != "":
		out.append(d.head)
	if d.has("stats"):
		out.append(" · ".join(d.stats.map(func(s): return "%s %s" % [s.label, s.num])))
	for l in d.get("lines", []):
		out.append(l if l is String else l.text)
	for b in d.get("bands", []):
		if b.get("head", "") != "":
			out.append(b.head)
		out.append(b.text)
	if d.get("note", "") != "":
		out.append(d.note)
	return "\n".join(out)


## Popup tooltip vừa vào cây (chưa đo cỡ): đổi ruột. Nhãn gốc phải giữ sống vì engine so chữ của nó để biết tooltip còn đúng.
static func dress(n: Node) -> void:
	if not (n is PopupPanel) or n.theme_type_variation != &"TooltipPanel" or n.get_child_count() == 0:
		return
	var lbl: Label = null
	for c in n.get_children():
		if c is Label:
			lbl = c
	if lbl == null: # tooltip tự dựng (_make_custom_tooltip)
		return
	var from := n.get_parent()
	var m: Dictionary = from.get_meta(META, {}) if from != null else {}
	var d: Dictionary = m.data if m.get("text", "") == lbl.text else {"lines": [lbl.text]}
	n.remove_child(lbl)
	var card := build(d)
	card.z_index = 1 # thêm lúc popup đang vào cây: khung hình đầu thứ tự vẽ chưa cập nhật, thẻ nằm dưới tấm nền
	lbl.visible = false
	card.add_child(lbl)
	n.add_child(card)


static func build(d: Dictionary) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if d.has("unit"):
		var sz := UnitTip.size_of(d.unit)
		var u := _gap(sz - PAD * 2.0)
		u.draw.connect(func(): UnitTip.draw(u, d.unit, Rect2(-PAD, Vector2(maxf(sz.x, u.size.x + PAD.x * 2.0), sz.y)), false))
		v.add_child(u)
	if d.get("title", "") != "":
		_header(v, d)
	if d.get("head", "") != "":
		v.add_child(_text(d.head, Da.DONG, UnitTip.F_BOLD))
	if d.has("stats"):
		v.add_child(_stats(d.stats))
	for l in d.get("lines", []):
		if l is String:
			v.add_child(_text(l, Da.SILK))
		else:
			v.add_child(_text(l.text, l.get("col", Da.SILK)))
	for b in d.get("bands", []):
		v.add_child(_band(b))
	if d.get("note", "") != "":
		v.add_child(_text(d.note, d.get("note_col", Da.SILK2)))
	return v


static func _gap(sz: Vector2) -> Control:
	var c := Control.new()
	c.custom_minimum_size = sz
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func _header(v: VBoxContainer, d: Dictionary) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.add_child(_text(d.title, Color.WHITE, UnitTip.serif(), 21))
	if d.get("pill", "") != "":
		var p := _text(d.pill, Color(0.07, 0.06, 0.05), UnitTip.F_BOLD, 14)
		var sb := StyleBoxFlat.new()
		sb.bg_color = d.pill_col
		sb.set_corner_radius_all(5)
		sb.content_margin_left = 7
		sb.content_margin_right = 7
		p.add_theme_stylebox_override("normal", sb)
		p.custom_minimum_size.x += 14
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(p)
	if d.get("tag", "") != "":
		var t := _text(d.tag, d.get("tag_col", Da.DONG), UnitTip.F_BOLD)
		t.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(t)
	v.add_child(h)
	var r := _gap(Vector2(180, 6))
	r.draw.connect(func():
		UnitTip.rule(r, 0.0, r.size.x, 2.0))
	v.add_child(r)
	if d.has("accent"): # ánh màu ở góc đầu thẻ, như màu hành trên thẻ đệ tử
		v.draw.connect(func(): UnitTip.glow(v, Rect2(Vector2(5, 5) - PAD, Vector2(v.size.x + PAD.x * 2.0 - 10.0, minf(80.0, v.size.y + PAD.y * 2.0 - 10.0))), d.accent))


## Hàng "nhãn mờ + số chữ tiêu đề".
static func _stats(list: Array) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	for s in list:
		var p := HBoxContainer.new()
		p.add_theme_constant_override("separation", 6)
		p.add_child(_text(s.label, Da.SILK2))
		p.add_child(_text(s.num, s.get("col", Color.WHITE), UnitTip.serif(), 20))
		h.add_child(p)
	return h


## Dải màu có vạch trái: thưởng phẩm, cộng hưởng, xem trước hợp thành.
static func _band(b: Dictionary) -> Control:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(b.col, 0.13)
	sb.border_color = b.col
	sb.border_width_left = 3
	sb.content_margin_left = 11
	sb.content_margin_right = 8
	sb.content_margin_top = 5
	sb.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	p.add_child(v)
	if b.get("head", "") != "":
		v.add_child(_text(b.head, b.col, UnitTip.F_BOLD, 15))
	v.add_child(_text(b.text, Da.SILK, UnitTip.F_TEXT, 15))
	return p


## Nhãn biết trước cỡ: popup đo cỡ trước khi bố trí nên không dựa vào tự xuống dòng của Label.
static func _text(s: String, col: Color, f: Font = UnitTip.F_TEXT, fs := FS) -> Label:
	var l := Label.new()
	l.text = s
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("line_spacing", 0)
	var w := f.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if w > MAX_W:
		w = MAX_W
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(ceilf(w), ceilf(f.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, w if w == MAX_W else -1.0, fs).y))
	return l
