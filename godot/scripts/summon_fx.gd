extends Control
## Hiệu ứng triệu hồi đệ tử mới trên sân (đặc tả mục 2b):
## 1) đốm sáng màu của môn bay từ ô trúng trên bàn quay xuống chỗ đứng (FLY giây),
## 2) Shader draws a ring and pillar at the feet, peaking at REVEAL_FROM.
const PILLAR = preload("res://assets/fx/shader/summon_pillar.gdshader")
const SKY = preload("res://assets/fx/shader/summon_sky.gdshader")
const FORTUNE = preload("res://assets/fx/shader/summon_fortune.gdshader")
const SKY_END := 1.82
var sky: ColorRect
const VK = preload("res://scripts/data.gd")
const FLY := 0.4
const SPEED := 2.0 # hiệu ứng gốc 3,9 s → ~2 s
const SRC_FPS := 30.0
const REVEAL_FROM := 40
const REVEAL_TO := 55
const DEFAULT_FRAMES := 118

static var _sheets := {}

var view = null # FieldView (battle_view.gd): dùng xp/gy/sc và snd
var waiting := {} # id → true: đã có trong game nhưng chưa tới lượt triệu hồi
var items: Array = [] # {id, tone, pos, depth, from, t, sounded}


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST # giữ nét pixel của pixelfx
	set_anchors_preset(PRESET_FULL_RECT)
	sky = ColorRect.new()
	sky.mouse_filter = MOUSE_FILTER_IGNORE
	sky.hide()
	var mat := ShaderMaterial.new()
	mat.shader = SKY
	sky.material = mat
	add_child(sky)
	move_child(sky, 0)
	sky.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


## Dùng chung một bầu trời. Ưu tiên phẩm cao, rồi đến đợt triệu hồi mới hơn.
func _update_sky() -> void:
	if sky == null or view == null:
		return
	var best = null
	for it in items:
		if it.quality < 2 or it.t >= (2.27 if it.peerless else SKY_END):
			continue
		if best == null or it.priority > best.priority or (it.priority == best.priority and it.t < best.t):
			best = it
	sky.visible = best != null
	if best == null:
		return
	var mat: ShaderMaterial = sky.material
	var wanted := FORTUNE if best.peerless else SKY
	if mat.shader != wanted:
		mat.shader = wanted
	mat.set_shader_parameter("age", best.t)
	if not best.peerless:
		mat.set_shader_parameter("solar", best.quality == 3)
	mat.set_shader_parameter("subdued", view.sfx != null and view.sfx.low_flash)
	mat.set_shader_parameter("field_size", sky.size)
	mat.set_shader_parameter("foot", Vector2(view.xp(best.pos), view.gy(best.depth)))


## Sprite sheet của một màu: {tex, fw, fh, cols, frames, fps, pivot}; rỗng nếu chưa xuất.
static func sheet(tone: String) -> Dictionary:
	var key: String = VK.TONE_FILE.get(tone, "kim")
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
	for it in items:
		if it.id == id:
			it.pillar.queue_free()
	items = items.filter(func(it): return it.id != id)
	_update_sky()
	queue_redraw() # _process thôi vẽ lại khi hết hiệu ứng: xoá hình cũ ngay


## Bắt đầu triệu hồi. from: điểm xuất phát theo toạ độ cục bộ của sân (thường là tâm ô trúng trên bàn quay).
func spawn(id: int, tone: String, pos: float, depth: float, from: Vector2, quality := 0, rate := 1.0, peerless := false) -> void:
	waiting[id] = true
	var pillar := ColorRect.new()
	pillar.mouse_filter = MOUSE_FILTER_IGNORE
	pillar.visible = false
	var mat := ShaderMaterial.new()
	mat.shader = FORTUNE if peerless else PILLAR
	var low: bool = view != null and view.sfx != null and view.sfx.low_flash
	if peerless:
		mat.set_shader_parameter("ground", true)
		mat.set_shader_parameter("subdued", low)
	else:
		mat.set_shader_parameter("grade", quality)
		mat.set_shader_parameter("rank_color", VK.QUALITY[quality].color)
		mat.set_shader_parameter("tint", VK.TONE.get(tone, Color.WHITE))
		if low:
			mat.set_shader_parameter("intensity", 0.55)
	pillar.material = mat
	add_child(pillar)
	items.append({"peerless": peerless, "priority": 4 if peerless else quality, "rate": 1.0 if peerless else rate, "pillar": pillar, "id": id, "tone": tone, "pos": pos, "depth": depth, "from": from, "t": 0.0, "quality": quality, "gathered": false, "sounded": false})


## Độ hiện của đệ tử: 0 = ẩn, 1 = hiện đủ. Ai không có hiệu ứng thì 1.
func reveal(id: int) -> float:
	for it in items:
		if it.id == id:
			var f: float = (float(it.t) - FLY) * float(sheet(it.tone).get("fps", SRC_FPS)) * SPEED
			return clampf((f - REVEAL_FROM) / float(REVEAL_TO - REVEAL_FROM), 0.0, 1.0)
	return 0.0 if waiting.has(id) else 1.0


## Tổng thời gian một lần triệu hồi (giây).
func duration(tone: String) -> float:
	var frames: int = int(sheet(tone).get("frames", DEFAULT_FRAMES))
	return FLY + float(frames) / (SRC_FPS * SPEED)


func busy() -> bool:
	return not items.is_empty()


func clear_all() -> void:
	for it in items:
		it.pillar.queue_free()
	items.clear()
	waiting.clear()
	_update_sky()
	queue_redraw()


func _process(delta: float) -> void:
	if items.is_empty():
		return
	var best_quality := -1
	var gather := false
	for it in items:
		it.t += minf(delta, 0.1) * it.rate
		if not it.gathered and it.t >= FLY:
			it.gathered = true
			gather = true
		if not it.sounded and reveal(it.id) > 0.0:
			it.sounded = true
			best_quality = maxi(best_quality, it.quality)
	if view != null:
		if gather and not items.any(func(it): return it.quality >= 2 and not it.sounded):
			view.snd("summon_gather")
		if best_quality >= 0 and best_quality < 2:
			view.snd("summon_q%d" % best_quality)
	for it in items:
		if it.t >= duration(it.tone):
			it.pillar.queue_free()
			waiting.erase(it.id)
	items = items.filter(func(it): return it.t < duration(it.tone))
	_update_sky()
	queue_redraw()


func _draw() -> void:
	if view == null:
		return
	for it in items:
		var foot := Vector2(view.xp(it.pos), view.gy(it.depth))
		var col: Color = VK.TONE.get(it.tone, Color.WHITE)
		if it.t < FLY:
			var k: float = it.t / FLY
			var mid: Vector2 = (it.from + foot) / 2.0 + Vector2(0, -120)
			var p: Vector2 = it.from.lerp(mid, k).lerp(mid.lerp(foot, k), k)
			for j in range(1, 5 + 3 * it.quality):
				var u := maxf(0.0, k - j * 0.022)
				var tail: Vector2 = it.from.lerp(mid, u).lerp(mid.lerp(foot, u), u)
				draw_circle(tail, 5.0 - j * 0.3, Color(VK.FIVE_COLORS[(j - 1) % 5] if it.peerless else VK.QUALITY[it.quality].color, 0.65 - j * 0.045))
			draw_circle(p, 14.0, Color(col, 0.25))
			draw_circle(p, 6.0, Color(col.lightened(0.5), 0.95))
			continue
		var pillar: ColorRect = it.pillar
		var scale_k: float = view.sc(it.depth)
		pillar.size = Vector2(240, 320) * scale_k
		pillar.position = foot - Vector2(120, 272) * scale_k
		pillar.material.set_shader_parameter("age", it.t - FLY)
		pillar.visible = true
