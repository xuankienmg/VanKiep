extends Control
## Lớp phát hiệu ứng pixelfx trên sân: vfx bị động `sk_*` (assets/fx/skill_*), đòn đánh trong ATTACK_FX
## của battle_view.gd (assets/fx/atk_*) và tuyệt kĩ trong ACTIVE_FX (assets/fx/tk_*). Chỉ là hình ảnh: nhận sự kiện vfx từ battle.gd, không đụng sim nên
## tất định giữ nguyên. Thiếu sprite sheet thì bỏ qua lặng lẽ.
## Sprite sheet: assets/fx/<prefix>_<kind bỏ sk_>_<hành>.png/.json do tools/export_skill_fx.mjs sinh ra.
## Đạn bay (play_proj, assets/fx/proj_*): đòn xa bay từ tay người ra đòn tới đích rồi mới phát hiệu ứng nổ atk_*.

const MAX_ITEMS := 40 # số hiệu ứng (nổ + đạn) hiện cùng lúc; vượt thì bỏ cái cũ nhất
const MIN_SPEED := 1.6 # hiệu ứng ngắn vẫn phát nhanh 1,6× cho kịp nhịp trận
## Thời lượng thực tối đa một lần phát (giây): sheet dài hơn được tăng tốc thêm.
const MAX_DUR := 1.2 # bị động skill_*
const ATK_MAX_DUR := 0.45 # đánh thường (the, kiem, dan, loi, claw, heal): ~1 đòn/giây nên phải gọn
const ACT_MAX_DUR := 1.0 # Vạn Kiếm, Thiên Lôi
const TK_MAX_DUR := 1.0 # tuyệt kĩ tk_* (vùng/buff phát lặp theo v.hold, không bị giới hạn này)
## Chiêu boss (boss_*): thời lượng tối đa theo chiêu. Sheet lặp (Huyền Giáp) phát theo v.hold nên để lớn → tốc MIN_SPEED.
const BOSS_MAX_DUR := {"huyen_giap": 99.0} # các chiêu boss khác vẽ tay (battle_view BOSS_FX custom)
const UNTIL_FADE := 0.4 # giây hiệu lực (sim) cuối cùng: hiệu ứng px_until mờ dần
const SCALE := 0.8 # hiệu ứng gốc 100–300 px so với đệ tử chibi trên sân
const ATK_SCALE := 0.8 # cỡ riêng cho đòn đánh atk_*
const LINK_REACH := 150.0 # chain-lightning: tia chạm đích xa nhất cách pivot 150 px (pixelfx act.targets)
const EL_KEY := {"Kim": "kim", "Mộc": "moc", "Thủy": "thuy", "Hỏa": "hoa", "Thổ": "tho"}
const VK = preload("res://scripts/data.gd") # VK.EL_COLOR: màu hành cho vệt kiếm

## --- Đạn bay ---
const PROJ_TIME := 0.2 # giây bay (tốc độ trận ×1); ×2 thì bay nhanh gấp đôi
const SWORD_TIME := 0.16 # kiếm bay thẳng, nhanh như mũi tên
const PROJ_SCALE := 0.8 # cỡ mũi tên proj_arrow (dự phòng khi thiếu ảnh kiếm) so với sc(hàng)
const HAND := Vector2(18.0, -10.0) # tay người ra đòn so với (ux, uy) ở sc = 1
const SWORD_LEN := 46.0 # chiều dài ảnh kiếm (px) ở sc = 1
const SWORD_TRAIL := 7.0 # khoảng cách (px ở sc = 1) giữa các bóng vệt sau kiếm
const SWORD_PATH := "res://assets/fx/proj_sword.png" # ảnh kiếm tĩnh, mũi quay phải, tâm ảnh là trụ (tuỳ chọn)
## magic-missile (one-shot 58 khung): quả cầu tụ ở tay (trụ + (0,−26)) rồi bay 112 px sang phải, nổ ở khung ~25.
## Trước khi nổ: kéo giãn theo trục bay để điểm nổ rơi đúng đích; từ khung nổ: cỡ đều, neo điểm nổ tại đích.
const MISSILE_HAND := Vector2(0.0, -26.0)
const MISSILE_REACH := 112.0
const MISSILE_BURST := 25
const MISSILE_SPEED := 3.2 # 1,9 s gốc → ~0,6 s; nổ sau ~0,26 s
## ball-lightning: quả cầu đi vòng trong khung (công thức at(t) của pixelfx). Dùng đoạn khung 98–112 (cầu cao, ánh
## sáng dưới đất yếu, đang lao nhanh), lấy tâm cầu làm điểm bay, cắt khung quanh cầu và xoay bù hướng chuyển động
## của cầu trong khung để đuôi luôn kéo phía sau.
const BALL_SCALE := 1.0 # cỡ cầu sét so với sc(hàng)
const BALL_F0 := 98
const BALL_F1 := 112
const BALL_CROP := Rect2(-40, -22, 54, 44) # quanh tâm cầu (px sheet)

static var _sheets := {}
static var _sword: Texture2D = null
static var _sword_checked := false

var view = null # FieldView (battle_view.gd): dùng ux/ex/gy/sc/uy/ey/speed
var items: Array = [] # nổ: {sh, t, k, pos, row, enemy, flip}
var projs: Array = [] # đạn: {type, sh, el, a, b, fr, tr, p, dur, k, t, v, fx}


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST # giữ nét pixel của pixelfx
	set_anchors_preset(PRESET_FULL_RECT)


## Sprite sheet của (prefix, kind, linh căn): {tex, fw, fh, cols, frames, fps, pivot, loop, speed}; rỗng nếu chưa xuất.
## speed = tốc độ phát: max(MIN_SPEED, thời lượng gốc / max_dur(kind, prefix)) — cache theo key nên đã tính riêng từng loại đòn.
static func sheet(kind: String, el: String, prefix := "skill") -> Dictionary:
	var key := "%s_%s_%s" % [prefix, kind.trim_prefix("sk_").trim_prefix("tk_"), EL_KEY.get(el, "kim")]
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
				"loop": bool(px.get("loop", false)),
				"speed": maxf(MIN_SPEED, float(px.frames) / float(px.fps) / max_dur(kind, prefix)),
			}
	_sheets[key] = info
	return info


## Sheet của loại đạn trong ATTACK_FX.proj: "sword" dùng sheet proj_arrow làm dự phòng khi chưa có ảnh kiếm.
static func proj_sheet(proj: String, el: String) -> Dictionary:
	return sheet("arrow" if proj == "sword" else proj, el, "proj")


## Ảnh kiếm tĩnh assets/fx/proj_sword.png; null nếu chưa có.
static func sword_tex() -> Texture2D:
	if not _sword_checked:
		_sword_checked = true
		if ResourceLoader.exists(SWORD_PATH):
			_sword = load(SWORD_PATH)
	return _sword


## Thời lượng thực tối đa (giây) của một lần phát theo loại đòn.
static func max_dur(kind: String, prefix := "skill") -> float:
	if prefix == "skill":
		return MAX_DUR
	if prefix == "boss":
		return float(BOSS_MAX_DUR.get(kind, ACT_MAX_DUR))
	if prefix == "tk":
		return TK_MAX_DUR
	if kind == "van_kiem" or kind == "thien_loi":
		return ACT_MAX_DUR
	return ATK_MAX_DUR


## Tâm quả cầu ball-lightning ở thời điểm t (giây) so với trụ sheet — chép từ src/fx/lightning/ball-lightning.js.
static func ball_at(t: float) -> Vector2:
	var a := t / 4.0 * TAU
	return Vector2(38.0 * sin(a) + 9.0 * sin(2.0 * a + 1.0), -42.0 + 13.0 * sin(2.0 * a + 0.4) + 6.0 * sin(3.0 * a + 0.5))


## Phát một sự kiện vfx của battle.gd (v.kind, v.el, v.from/v.to, v.fr/v.tr, v.on_enemy).
## anchor_from: neo tại người tung đòn thay vì đích; on_enemy: đích là yêu (null = lấy v.on_enemy); flip: lật ngang.
## body: đặt tâm khung hình vào tâm thân (uy/ey) thay vì pivot sheet vào chân — cho đòn phải trúng người (vệt cào).
func play(v: Dictionary, prefix := "skill", anchor_from := false, on_enemy = null, flip := false, body := false) -> void:
	var sh := sheet(String(v.kind), String(v.get("el", "Kim")), prefix)
	if sh.is_empty():
		return
	_trim()
	var enemy: bool = bool(v.get("on_enemy", false)) if on_enemy == null else bool(on_enemy)
	# v.px_k: cỡ riêng (chiêu boss vùng rộng); v.hold: phát lặp trong ngần ấy giây; v.ent: bám theo người này (dict yêu/đệ tử)
	items.append({
		"sh": sh, "t": 0.0, "hold": float(v.get("hold", 0.0)), "ent": v.get("ent"),
		"f0": int(v.get("px_f0", 0)), # v.px_f0: bắt đầu từ khung này (bỏ đoạn đầu sheet)
		# v.px_loop [a, b]: (với hold) phát mở đầu một lần rồi chỉ lặp đoạn khung a..b (đoạn "đứng yên" của sheet)
		"loop": v.get("px_loop", []),
		"rate": float(v.get("px_rate", 1.0)), # v.px_rate: nhân tốc phát (< 1 = chậm hơn, nặng hơn)
		# v.px_until: (với hold + ent) còn phát khi ent[px_until] > 0 (đồng hồ hiệu lực trong sim, vd tk_sh_t) thay vì
		# đếm giờ thật — khớp đúng thời gian hiệu lực ở mọi tốc độ trận, mờ dần ở UNTIL_FADE giây cuối
		"until": String(v.get("px_until", "")),
		"k": float(v.get("px_k", SCALE if prefix == "skill" else ATK_SCALE)),
		"ky": float(v.get("px_ky", 1.0)), # v.px_ky: kéo giãn dọc thêm (vòm khiên dẹt → trùm hết người)
		"delay": float(v.get("px_delay", 0.0)), # v.px_delay: chờ ngần ấy giây (theo nhịp vfx của trận) rồi mới phát
		"pos": float(v.from if anchor_from else v.to),
		"row": float(v.get("fr", 1.0) if anchor_from else v.get("tr", 1.0)),
		"enemy": enemy, "flip": flip, "body": body,
		# hiệu ứng nối (nảy đòn): kéo sheet từ mục tiêu chính (from) tới mục tiêu phụ (to)
		"link": bool(v.get("link", false)), "from": float(v.from), "fr": float(v.get("fr", 1.0)),
	})


## Đòn xa: đạn fx.proj bay từ tay người ra đòn (đệ tử v.from, hàng v.fr) tới thân đích (yêu, hoặc đồng đội nếu
## fx.enemy = false), tới nơi mới phát nổ atk_* như play() (trừ khi fx.hit = false). fx là một mục ATTACK_FX.
func play_proj(v: Dictionary, fx: Dictionary) -> void:
	var el := String(v.get("el", "Kim"))
	var proj := String(fx.proj)
	var sh := proj_sheet(proj, el)
	var tex: Texture2D = sword_tex() if proj == "sword" else null
	if view == null or (sh.is_empty() and tex == null):
		_hit(v, fx)
		return
	_trim()
	var fr := float(v.get("fr", 1.0))
	var tr := float(v.get("tr", 1.0))
	var s0: float = view.sc(fr)
	var a := Vector2(view.ux(float(v.from)), view.uy(fr)) + HAND * s0
	var b := Vector2(view.ex(float(v.to)), view.ey(tr)) if fx.enemy else Vector2(view.ux(float(v.to)), view.uy(tr))
	var type := proj
	if proj == "sword" and tex == null:
		type = "arrow"
	projs.append({
		"type": type, "sh": sh, "tex": tex, "el": el, "a": a, "b": b, "fr": fr, "tr": tr,
		"p": 0.0, "t": 0.0, "dur": SWORD_TIME if proj == "sword" else PROJ_TIME,
		"k": float(fx.get("proj_scale", 1.0)), "v": v, "fx": fx, "hit_done": false,
	})


func _hit(v: Dictionary, fx: Dictionary) -> void:
	if fx.get("hit", true):
		play(v, "atk", fx.from, fx.enemy, fx.flip)


func _trim() -> void:
	while items.size() + projs.size() >= MAX_ITEMS:
		if items.is_empty():
			projs.pop_front()
		else:
			items.pop_front()


func clear_all() -> void:
	items.clear()
	projs.clear()
	queue_redraw()


## Khung đang phát. Có hold: lặp cả sheet, hoặc nếu có loop [a, b] thì phát f0 → hết đoạn mở đầu (tới b nếu f0 ≤ b,
## không thì tới khung cuối) một lần rồi chỉ lặp a..b — hiệu ứng bền (khiên) không chớp tắt theo vòng lặp gốc.
func _frame(it: Dictionary) -> int:
	var f0 := int(it.get("f0", 0))
	var f := f0 + int(it.t * float(it.sh.fps) * float(it.sh.speed) * float(it.get("rate", 1.0)))
	if float(it.get("hold", 0.0)) <= 0.0:
		return f
	var lp: Array = it.get("loop", [])
	if lp.size() < 2:
		return posmod(f, int(it.sh.frames))
	var a := clampi(int(lp[0]), 0, int(it.sh.frames) - 1)
	var b := clampi(int(lp[1]), a, int(it.sh.frames) - 1)
	var end := b if f0 <= b else int(it.sh.frames) - 1
	if f <= end:
		return f
	return a + (f - end - 1) % (b - a + 1)


## Còn phát: hiệu ứng lặp (hold) tới hết giờ và người được bám còn sống; còn lại tới khung cuối.
func _alive(it: Dictionary) -> bool:
	if float(it.get("hold", 0.0)) > 0.0:
		var ent = it.get("ent")
		if ent != null and String(it.get("until", "")) != "":
			return float(ent.get(it.until, 0.0)) > 0.0 and bool(ent.get("alive", true)) and it.t < float(it.hold) * 4.0
		return it.t < float(it.hold) and (ent == null or bool(ent.get("alive", true)))
	return _frame(it) < int(it.sh.frames)


## Độ đục của mục: mục có px_until mờ dần khi đồng hồ hiệu lực sắp hết.
func _fade(it: Dictionary) -> float:
	var ent = it.get("ent")
	if ent == null or String(it.get("until", "")) == "":
		return 1.0
	return clampf(float(ent.get(it.until, 0.0)) / UNTIL_FADE, 0.0, 1.0)


## Hệ số chậm của view (tuyệt kĩ đang được phóng: battle_view._slow < 1).
func _slow() -> float:
	return float(view._slow) if view != null and "_slow" in view else 1.0


## Tốc độ trận (1–2×) để đạn không trễ nhịp khi tua nhanh.
func _rate() -> float:
	return clampf(float(view.speed), 1.0, 2.0) if view != null and "speed" in view else 1.0


func _process(delta: float) -> void:
	if items.is_empty() and projs.is_empty():
		return
	var dt := minf(delta, 0.1) * _slow()
	for it in items:
		if float(it.delay) > 0.0:
			it.delay = float(it.delay) - dt * _rate()
			continue
		it.t += dt
	items = items.filter(func(it): return _alive(it))
	var keep: Array = []
	var arrived: Array = []
	for pr in projs:
		pr.t += dt * _rate()
		if pr.type == "missile":
			var f := int(pr.t * float(pr.sh.fps) * MISSILE_SPEED)
			if f >= MISSILE_BURST and not pr.hit_done:
				pr.hit_done = true
				arrived.append(pr)
			if f < int(pr.sh.frames):
				keep.append(pr)
		else:
			pr.p = pr.t / float(pr.dur)
			if pr.p >= 1.0:
				arrived.append(pr)
			else:
				keep.append(pr)
	projs = keep
	for pr in arrived:
		_hit(pr.v, pr.fx)
	queue_redraw()


func _src(sh: Dictionary, f: int) -> Rect2:
	@warning_ignore("integer_division")
	return Rect2((f % int(sh.cols)) * int(sh.fw), (f / int(sh.cols)) * int(sh.fh), int(sh.fw), int(sh.fh))


func _draw() -> void:
	if view == null:
		return
	for it in items:
		if float(it.delay) > 0.0:
			continue
		var sh: Dictionary = it.sh
		var f: int = mini(_frame(it), int(sh.frames) - 1)
		var src := _src(sh, f)
		if it.link:
			_draw_link(it, sh, src)
			continue
		var ent = it.get("ent")
		if ent != null: # bám theo người (vd boss đang đi khi khoác Huyền Giáp)
			it.pos = float(ent.pos)
			it.row = float(ent.row)
		var x: float = view.ex(it.pos) if it.enemy else view.ux(it.pos)
		var foot := Vector2(x, view.gy(it.row))
		var s: float = view.sc(it.row) * float(it.k)
		var sv := Vector2(s, s * float(it.get("ky", 1.0)))
		var rect := Rect2(foot - sh.pivot * sv, Vector2(sh.fw, sh.fh) * sv)
		if it.get("body", false):
			var mid := Vector2(x, view.ey(it.row) if it.enemy else view.uy(it.row))
			rect.position = mid - Vector2(sh.fw, sh.fh) * sv * 0.5
		var mod := Color(1, 1, 1, _fade(it))
		if it.flip:
			# lật ngang quanh trục x = foot.x: x' = 2·foot.x − x
			draw_set_transform(Vector2(2.0 * foot.x, 0.0), 0.0, Vector2(-1, 1))
			draw_texture_rect_region(sh.tex, rect, src, mod)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_texture_rect_region(sh.tex, rect, src, mod)
	for pr in projs:
		_draw_proj(pr)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Hiệu ứng nối (chain-lightning): gốc sheet (pivot = tay người tung) đặt ở thân mục tiêu chính, xoay về phía
## mục tiêu phụ và kéo dài theo trục ngang để tia chạm đúng thân mục tiêu phụ.
func _draw_link(it: Dictionary, sh: Dictionary, src: Rect2) -> void:
	var a := Vector2(view.ex(it.from), view.ey(it.fr)) if it.enemy else Vector2(view.ux(it.from), view.uy(it.fr))
	var b := Vector2(view.ex(it.pos), view.ey(it.row)) if it.enemy else Vector2(view.ux(it.pos), view.uy(it.row))
	var d := b - a
	var s: float = view.sc((it.fr + it.row) / 2.0) * float(it.k)
	var sx: float = maxf(d.length(), 8.0) / LINK_REACH
	draw_set_transform(a, d.angle(), Vector2(sx, s))
	draw_texture_rect_region(sh.tex, Rect2(-sh.pivot, Vector2(sh.fw, sh.fh)), src)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_proj(pr: Dictionary) -> void:
	var a: Vector2 = pr.a
	var b: Vector2 = pr.b
	var ang := (b - a).angle()
	var sh: Dictionary = pr.sh
	match pr.type:
		"missile":
			var f: int = mini(int(pr.t * float(sh.fps) * MISSILE_SPEED), int(sh.frames) - 1)
			var src := _src(sh, f)
			var s: float = view.sc(pr.fr) * ATK_SCALE
			var hand: Vector2 = sh.pivot + MISSILE_HAND
			if f < MISSILE_BURST:
				# kéo giãn dọc trục bay: điểm nổ (hand + REACH) rơi đúng b
				var sx := a.distance_to(b) / MISSILE_REACH
				draw_set_transform(a, ang, Vector2(sx, s))
				draw_texture_rect_region(sh.tex, Rect2(-hand, Vector2(sh.fw, sh.fh)), src)
			else:
				var burst: Vector2 = hand + Vector2(MISSILE_REACH, 0.0)
				var s2: float = view.sc(pr.tr) * ATK_SCALE
				draw_set_transform(b, 0.0, Vector2(s2, s2))
				draw_texture_rect_region(sh.tex, Rect2(-burst, Vector2(sh.fw, sh.fh)), src)
		"ball":
			var f: int = BALL_F0 + int(pr.t * float(sh.fps)) % (BALL_F1 - BALL_F0)
			var tt := float(f) / float(sh.fps)
			var c: Vector2 = sh.pivot + ball_at(tt)
			var vel := ball_at(tt) - ball_at(tt - 1.0 / float(sh.fps))
			var pos := a.lerp(b, pr.p)
			var s: float = view.sc(lerpf(pr.fr, pr.tr, pr.p)) * BALL_SCALE * float(pr.k)
			var src := _src(sh, f)
			var crop := Rect2(src.position + c + BALL_CROP.position, BALL_CROP.size)
			draw_set_transform(pos, ang - vel.angle(), Vector2(s, s))
			draw_texture_rect_region(sh.tex, BALL_CROP, crop)
		"arrow":
			var f: int = int(pr.t * float(sh.fps)) % int(sh.frames)
			var pos := a.lerp(b, pr.p)
			var s: float = view.sc(lerpf(pr.fr, pr.tr, pr.p)) * PROJ_SCALE * float(pr.k)
			draw_set_transform(pos, ang, Vector2(s, s))
			draw_texture_rect_region(sh.tex, Rect2(-sh.pivot, Vector2(sh.fw, sh.fh)), _src(sh, f))
		"sword":
			var tex: Texture2D = pr.tex
			var sz := Vector2(tex.get_width(), tex.get_height())
			var col: Color = VK.EL_COLOR.get(pr.el, Color.WHITE)
			# vệt sáng màu hành: bóng kiếm nhuộm màu ở vài vị trí ngay phía sau (sát nhau nên đọc thành vệt, không thành
			# nhiều thanh kiếm), thêm một lớp hào quang to hơn dưới thanh kiếm chính
			var s: float = view.sc(lerpf(pr.fr, pr.tr, pr.p)) * SWORD_LEN / sz.x * float(pr.k)
			var back := Vector2.RIGHT.rotated(ang)
			for i in [4, 3, 2, 1]:
				draw_set_transform(a.lerp(b, pr.p) - back * (SWORD_TRAIL * i * s * sz.x / SWORD_LEN), ang, Vector2(s, s))
				draw_texture_rect(tex, Rect2(-sz * 0.5, sz), false, Color(col, 0.42 - 0.08 * i))
			var pos := a.lerp(b, pr.p)
			draw_set_transform(pos, ang, Vector2(s * 1.08, s * 1.6))
			draw_texture_rect(tex, Rect2(-sz * 0.5, sz), false, Color(col.lightened(0.3), 0.55))
			draw_set_transform(pos, ang, Vector2(s, s))
			draw_texture_rect(tex, Rect2(-sz * 0.5, sz), false, Color.WHITE)
