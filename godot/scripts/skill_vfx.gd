extends Control
## Lớp phát hiệu ứng bị động (pixelfx) trên sân. Chỉ là hình ảnh: nhận sự kiện vfx `sk_*` từ battle.gd,
## không đụng sim nên tất định giữ nguyên. Thiếu sprite sheet thì bỏ qua lặng lẽ.
## Sprite sheet: assets/fx/skill_<kind bỏ sk_>_<hành>.png/.json do tools/export_skill_fx.mjs sinh ra.

const MAX_ITEMS := 12 # số hiệu ứng hiện cùng lúc; vượt thì bỏ cái cũ nhất
const MIN_SPEED := 1.6 # hiệu ứng ngắn vẫn phát nhanh 1,6× cho kịp nhịp trận
const MAX_DUR := 1.2 # thời lượng thực tối đa một lần phát (giây): sheet dài hơn được tăng tốc thêm
const SCALE := 0.8 # hiệu ứng gốc 100–300 px so với đệ tử chibi trên sân
const EL_KEY := {"Kim": "kim", "Mộc": "moc", "Thủy": "thuy", "Hỏa": "hoa", "Thổ": "tho"}

static var _sheets := {}

var view = null # FieldView (battle_view.gd): dùng ux/ex/gy/sc
var items: Array = [] # {sh, t, pos, row, enemy}


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST # giữ nét pixel của pixelfx
	set_anchors_preset(PRESET_FULL_RECT)


## Sprite sheet của (kind, linh căn): {tex, fw, fh, cols, frames, fps, pivot, speed}; rỗng nếu chưa xuất.
## speed = tốc độ phát riêng của sheet: max(MIN_SPEED, thời lượng gốc / MAX_DUR).
static func sheet(kind: String, el: String) -> Dictionary:
	var key := "%s_%s" % [kind.trim_prefix("sk_"), EL_KEY.get(el, "kim")]
	if _sheets.has(key):
		return _sheets[key]
	var base := "res://assets/fx/skill_%s" % key
	var info := {}
	if ResourceLoader.exists(base + ".png") and FileAccess.file_exists(base + ".json"):
		var j = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
		if typeof(j) == TYPE_DICTIONARY and j.has("meta") and j.meta.has("pixelfx"):
			var px: Dictionary = j.meta.pixelfx
			var frames := int(px.frames)
			var fps := float(px.fps)
			info = {
				"tex": load(base + ".png"),
				"fw": int(px.frameSize[0]), "fh": int(px.frameSize[1]),
				"cols": int(px.columns), "frames": frames, "fps": fps,
				"pivot": Vector2(float(px.pivot[0]), float(px.pivot[1])),
				"speed": maxf(MIN_SPEED, float(frames) / fps / MAX_DUR),
			}
	_sheets[key] = info
	return info


## Phát một sự kiện vfx của battle.gd (v.kind, v.el, v.to, v.tr, v.on_enemy).
func play(v: Dictionary) -> void:
	var sh := sheet(String(v.kind), String(v.get("el", "Kim")))
	if sh.is_empty():
		return
	while items.size() >= MAX_ITEMS:
		items.pop_front()
	items.append({"sh": sh, "t": 0.0, "pos": float(v.to), "row": float(v.get("tr", 1.0)), "enemy": bool(v.get("on_enemy", false))})


func clear_all() -> void:
	items.clear()
	queue_redraw()


func _frame(it: Dictionary) -> int:
	return int(it.t * float(it.sh.fps) * float(it.sh.speed))


func _process(delta: float) -> void:
	if items.is_empty():
		return
	for it in items:
		it.t += minf(delta, 0.1)
	items = items.filter(func(it): return _frame(it) < int(it.sh.frames))
	queue_redraw()


func _draw() -> void:
	if view == null:
		return
	for it in items:
		var sh: Dictionary = it.sh
		var f: int = mini(_frame(it), int(sh.frames) - 1)
		@warning_ignore("integer_division")
		var src := Rect2((f % int(sh.cols)) * int(sh.fw), (f / int(sh.cols)) * int(sh.fh), int(sh.fw), int(sh.fh))
		var x: float = view.ex(it.pos) if it.enemy else view.ux(it.pos)
		var foot := Vector2(x, view.gy(it.row))
		var s: float = view.sc(it.row) * SCALE
		draw_texture_rect_region(sh.tex, Rect2(foot - sh.pivot * s, Vector2(sh.fw, sh.fh) * s), src)
