extends Control
## Hiệu ứng triệu hồi đệ tử mới trên sân (đặc tả mục 2b):
## 1) đốm sáng màu linh căn bay từ ô trúng trên bàn quay xuống chỗ đứng (FLY giây),
## 2) trận pháp pixelfx arcane/magic-circle-cast (tô màu theo linh căn) phát ở chân chỗ đứng, nhanh ×SPEED,
## 3) nhân vật hiện dần khi cột sáng lên đỉnh (khung REVEAL_FROM → REVEAL_TO), kèm âm "recruit".
## Chỉ là hình ảnh: không đụng sim (game.gd) nên tất định giữ nguyên.
## Thiếu sprite sheet thì vẫn chạy: chỉ vẽ đốm sáng + vòng sáng đơn giản.

const VK = preload("res://scripts/data.gd")
const FLY := 0.4
const SPEED := 2.0 # hiệu ứng gốc 3,9 s → ~2 s
const SRC_FPS := 30.0
const REVEAL_FROM := 40
const REVEAL_TO := 55
const DEFAULT_FRAMES := 118
const EL_KEY := {"Kim": "kim", "Mộc": "moc", "Thủy": "thuy", "Hỏa": "hoa", "Thổ": "tho"}

static var _sheets := {}

var view = null # FieldView (battle_view.gd): dùng xp/gy/sc và snd
var waiting := {} # id → true: đã có trong game nhưng chưa tới lượt triệu hồi
var items: Array = [] # {id, el, pos, depth, from, t, sounded}


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST # giữ nét pixel của pixelfx
	set_anchors_preset(PRESET_FULL_RECT)


## Sprite sheet của một linh căn: {tex, fw, fh, cols, frames, fps, pivot}; rỗng nếu chưa xuất.
static func sheet(el: String) -> Dictionary:
	var key: String = EL_KEY.get(el, "kim")
	if _sheets.has(key):
		return _sheets[key]
	var base := "res://assets/fx/summon_%s" % key
	var info := {}
	if ResourceLoader.exists(base + ".png") and FileAccess.file_exists(base + ".json"):
		var j = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
		if typeof(j) == TYPE_DICTIONARY and j.has("meta") and j.meta.has("pixelfx"):
			var px: Dictionary = j.meta.pixelfx
			info = {
				"tex": load(base + ".png"),
				"fw": int(px.frameSize[0]), "fh": int(px.frameSize[1]),
				"cols": int(px.columns), "frames": int(px.frames), "fps": float(px.fps),
				"pivot": Vector2(float(px.pivot[0]), float(px.pivot[1])),
			}
	_sheets[key] = info
	return info


## Ẩn đệ tử vừa thêm vào game cho tới khi hiệu ứng của người đó chạy.
func hide_unit(id: int) -> void:
	waiting[id] = true


## Hiện lại ngay một đệ tử đang chờ (vd. bị hợp thành hoặc bỏ qua hoạt ảnh trước khi kịp triệu hồi).
func show_unit(id: int) -> void:
	waiting.erase(id)
	items = items.filter(func(it): return it.id != id)
	queue_redraw() # _process thôi vẽ lại khi hết hiệu ứng: xoá hình cũ ngay


## Bắt đầu triệu hồi. from: điểm xuất phát theo toạ độ cục bộ của sân (thường là tâm ô trúng trên bàn quay).
func spawn(id: int, el: String, pos: float, depth: float, from: Vector2) -> void:
	waiting[id] = true
	items.append({"id": id, "el": el, "pos": pos, "depth": depth, "from": from, "t": 0.0, "sounded": false})


## Độ hiện của đệ tử: 0 = ẩn, 1 = hiện đủ. Ai không có hiệu ứng thì 1.
func reveal(id: int) -> float:
	for it in items:
		if it.id == id:
			var f: float = (float(it.t) - FLY) * float(sheet(it.el).get("fps", SRC_FPS)) * SPEED
			return clampf((f - REVEAL_FROM) / float(REVEAL_TO - REVEAL_FROM), 0.0, 1.0)
	return 0.0 if waiting.has(id) else 1.0


## Tổng thời gian một lần triệu hồi (giây).
func duration(el: String) -> float:
	var frames: int = int(sheet(el).get("frames", DEFAULT_FRAMES))
	return FLY + float(frames) / (SRC_FPS * SPEED)


func busy() -> bool:
	return not items.is_empty()


func clear_all() -> void:
	items.clear()
	waiting.clear()
	queue_redraw()


func _process(delta: float) -> void:
	if items.is_empty():
		return
	for it in items:
		it.t += minf(delta, 0.1)
		if not it.sounded and reveal(it.id) > 0.0:
			it.sounded = true
			if view != null:
				view.snd("recruit", randf_range(0.95, 1.05))
	for it in items:
		if it.t >= duration(it.el):
			waiting.erase(it.id)
	items = items.filter(func(it): return it.t < duration(it.el))
	queue_redraw()


func _draw() -> void:
	if view == null:
		return
	for it in items:
		var foot := Vector2(view.xp(it.pos), view.gy(it.depth))
		var col: Color = VK.EL_COLOR.get(it.el, Color.WHITE)
		if it.t < FLY:
			var k: float = it.t / FLY
			var mid: Vector2 = (it.from + foot) / 2.0 + Vector2(0, -120)
			var p: Vector2 = it.from.lerp(mid, k).lerp(mid.lerp(foot, k), k)
			draw_circle(p, 14.0, Color(col, 0.25))
			draw_circle(p, 6.0, Color(col.lightened(0.5), 0.95))
			continue
		var sh := sheet(it.el)
		if sh.is_empty():
			var a: float = 1.0 - clampf(it.t - FLY, 0.0, 1.0)
			draw_arc(foot, 30.0, 0, TAU, 32, Color(col, a), 3.0)
			continue
		var f: int = mini(int((it.t - FLY) * float(sh.fps) * SPEED), int(sh.frames) - 1)
		@warning_ignore("integer_division")
		var src := Rect2((f % int(sh.cols)) * int(sh.fw), (f / int(sh.cols)) * int(sh.fh), int(sh.fw), int(sh.fh))
		var s: float = view.sc(it.depth) * 0.9
		var dst := Rect2(foot - sh.pivot * s, Vector2(sh.fw, sh.fh) * s)
		draw_texture_rect_region(sh.tex, dst, src)
