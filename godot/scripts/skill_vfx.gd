extends Control
## Lớp phát hiệu ứng pixelfx trên sân: vfx bị động `sk_*` (assets/fx/skill_*) và đòn đánh trong ATTACK_FX
## của battle_view.gd (assets/fx/atk_*). Chỉ là hình ảnh: nhận sự kiện vfx từ battle.gd, không đụng sim nên
## tất định giữ nguyên. Thiếu sprite sheet thì bỏ qua lặng lẽ.
## Sprite sheet: assets/fx/<prefix>_<kind bỏ sk_>_<hành>.png/.json do tools/export_skill_fx.mjs sinh ra.

const MAX_ITEMS := 40 # số hiệu ứng hiện cùng lúc; vượt thì bỏ cái cũ nhất
const MIN_SPEED := 1.6 # hiệu ứng ngắn vẫn phát nhanh 1,6× cho kịp nhịp trận
## Thời lượng thực tối đa một lần phát (giây): sheet dài hơn được tăng tốc thêm.
const MAX_DUR := 1.2 # bị động skill_*
const ATK_MAX_DUR := 0.45 # đánh thường (the, kiem, dan, loi, claw, heal): ~1 đòn/giây nên phải gọn
const ACT_MAX_DUR := 1.0 # thần thông act_*, Vạn Kiếm, Thiên Lôi
const SCALE := 0.8 # hiệu ứng gốc 100–300 px so với đệ tử chibi trên sân
const ATK_SCALE := 0.8 # cỡ riêng cho đòn đánh atk_*
const EL_KEY := {"Kim": "kim", "Mộc": "moc", "Thủy": "thuy", "Hỏa": "hoa", "Thổ": "tho"}

static var _sheets := {}

var view = null # FieldView (battle_view.gd): dùng ux/ex/gy/sc
var items: Array = [] # {sh, t, k, pos, row, enemy, flip}


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST # giữ nét pixel của pixelfx
	set_anchors_preset(PRESET_FULL_RECT)


## Sprite sheet của (prefix, kind, linh căn): {tex, fw, fh, cols, frames, fps, pivot, speed}; rỗng nếu chưa xuất.
## speed = tốc độ phát: max(MIN_SPEED, thời lượng gốc / max_dur(kind, prefix)) — cache theo key nên đã tính riêng từng loại đòn.
static func sheet(kind: String, el: String, prefix := "skill") -> Dictionary:
	var key := "%s_%s_%s" % [prefix, kind.trim_prefix("sk_"), EL_KEY.get(el, "kim")]
	if _sheets.has(key):
		return _sheets[key]
	var base := "res://assets/fx/%s" % key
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
				"speed": maxf(MIN_SPEED, float(px.frames) / float(px.fps) / max_dur(kind, prefix)),
			}
	_sheets[key] = info
	return info


## Thời lượng thực tối đa (giây) của một lần phát theo loại đòn.
static func max_dur(kind: String, prefix := "skill") -> float:
	if prefix == "skill":
		return MAX_DUR
	if kind.begins_with("act_") or kind == "van_kiem" or kind == "thien_loi":
		return ACT_MAX_DUR
	return ATK_MAX_DUR


## Phát một sự kiện vfx của battle.gd (v.kind, v.el, v.from/v.to, v.fr/v.tr, v.on_enemy).
## anchor_from: neo tại người tung đòn thay vì đích; on_enemy: đích là yêu (null = lấy v.on_enemy); flip: lật ngang.
func play(v: Dictionary, prefix := "skill", anchor_from := false, on_enemy = null, flip := false) -> void:
	var sh := sheet(String(v.kind), String(v.get("el", "Kim")), prefix)
	if sh.is_empty():
		return
	while items.size() >= MAX_ITEMS:
		items.pop_front()
	var enemy: bool = bool(v.get("on_enemy", false)) if on_enemy == null else bool(on_enemy)
	items.append({
		"sh": sh, "t": 0.0,
		"k": SCALE if prefix == "skill" else ATK_SCALE,
		"pos": float(v.from if anchor_from else v.to),
		"row": float(v.get("fr", 1.0) if anchor_from else v.get("tr", 1.0)),
		"enemy": enemy, "flip": flip,
	})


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
		var s: float = view.sc(it.row) * float(it.k)
		var rect := Rect2(foot - sh.pivot * s, Vector2(sh.fw, sh.fh) * s)
		if it.flip:
			# lật ngang quanh trục x = foot.x: x' = 2·foot.x − x
			draw_set_transform(Vector2(2.0 * foot.x, 0.0), 0.0, Vector2(-1, 1))
			draw_texture_rect_region(sh.tex, rect, src)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_texture_rect_region(sh.tex, rect, src)
