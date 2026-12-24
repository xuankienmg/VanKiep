## Demo rối xương (scripts/cutout_rig.gd) cho cả 7 môn: đứng yên, đánh thường, bước, trúng đòn.
## godot --path godot -s res://tests/cutout_demo.gd
## Phím: 1 Đứng · 2 Đánh · 3 Bước · 4 Trúng đòn · 5 / 6 động tác rảnh · A tự chuyển · D xương/lưới · R viền · Esc thoát.
## VK_DEMO_CAPTURE=1 (kèm --fixed-fps 30): quay một vòng tự chuyển → user://cutout_demo/f_###.png rồi thoát.
## VK_DEMO_SEQ=acts: vòng tự chuyển chỉ gồm hai động tác rảnh (môn chưa có thì đứng yên).
## VK_DEMO_DEBUG=1: bật sẵn lớp xương/lưới.
extends SceneTree

const Rig = preload("res://scripts/cutout_rig.gd")
const VK = preload("res://scripts/data.gd")
const SECTS := ["kiem", "the", "loi", "dan", "tran", "thu", "khoi"]
var SEQ := [["act0", 2.5], ["act1", 2.5]] if OS.get_environment("VK_DEMO_SEQ") == "acts" else [["idle", 1.2], ["attack", 0.8], ["attack", 0.8], ["step", 2.0], ["hit", 0.8], ["idle", 0.6]]
const NAME := {"idle": "Đứng yên", "attack": "Đánh thường", "step": "Bước", "hit": "Trúng đòn", "act0": "Động tác rảnh 1", "act1": "Động tác rảnh 2"}
const SIZE := 300.0
const LEAN_T := 0.45

var rigs := []
var view: Node2D
var state := "idle"
var st_t := 0.0
var auto := true
var seq_i := 0
var seq_t := 0.0
var debug := OS.get_environment("VK_DEMO_DEBUG") == "1"
var rim := true
var font: Font
var capture := OS.get_environment("VK_DEMO_CAPTURE") == "1"
var cap_n := 0
const CAP_FRAMES := 186
var _held := {}


func _initialize() -> void:
	root.size = Vector2i(1440, 810)
	font = load("res://assets/fonts/BeVietnamPro-Regular.ttf")
	for s in SECTS:
		rigs.append(Rig.for_sprite(VK.SECT[s].sprite))
	view = Node2D.new()
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	root.add_child(view)
	view.draw.connect(_on_draw)
	if capture:
		DirAccess.make_dir_recursive_absolute("user://cutout_demo")
	_go(SEQ[0][0])


func _pos(i: int) -> Vector2:
	if i < 4:
		return Vector2(180 + i * 360, 380)
	return Vector2(360 + (i - 4) * 360, 770)


func _go(s: String) -> void:
	state = s
	st_t = 0.0
	if s.begins_with("act") and s != "attack":
		for r in rigs:
			if r != null:
				r.play_act(int(s.substr(3)))
	if s == "attack":
		for r in rigs:
			if r != null:
				r.attack()


func _process(delta: float) -> bool:
	_poll_keys()
	st_t += delta
	if auto:
		seq_t += delta
		if seq_t >= float(SEQ[seq_i][1]):
			seq_t = 0.0
			seq_i = (seq_i + 1) % SEQ.size()
			_go(SEQ[seq_i][0])
	elif (state == "attack" and st_t >= 0.6) or (state == "hit" and st_t >= LEAN_T):
		_go("idle")
	for r in rigs:
		if r == null:
			continue
		# như battle_view: trúng đòn = ngả ra sau quanh chân (_rot) + nén thân (_sq), bước = đồng hồ bước
		var ln := 1.0 - st_t / LEAN_T if state == "hit" and st_t < LEAN_T else 0.0
		r.ext_rot = -0.1 * sin((1.0 - ln) * PI) if ln > 0.0 else 0.0
		r.ext_sq = Vector2(1.0 + 0.05 * ln, 1.0 - 0.06 * ln)
		r.walk_at = st_t if state == "step" else -1.0
		r.update(delta)
	view.queue_redraw()
	if capture:
		if cap_n > 2:
			root.get_texture().get_image().save_png("user://cutout_demo/f_%03d.png" % (cap_n - 3))
		cap_n += 1
		if cap_n > CAP_FRAMES + 3:
			print("Đã lưu %d khung → %s" % [CAP_FRAMES, ProjectSettings.globalize_path("user://cutout_demo")])
			return true
	return false


## Script SceneTree không nhận _input: dò phím mỗi khung, chỉ bắt lúc vừa nhấn.
func _poll_keys() -> void:
	for k in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_A, KEY_D, KEY_R, KEY_ESCAPE]:
		var on := Input.is_physical_key_pressed(k)
		if on and not _held.get(k, false):
			match k:
				KEY_1: auto = false; _go("idle")
				KEY_2: auto = false; _go("attack")
				KEY_3: auto = false; _go("step")
				KEY_4: auto = false; _go("hit")
				KEY_5: auto = false; _go("act0")
				KEY_6: auto = false; _go("act1")
				KEY_A: auto = not auto; seq_i = 0; seq_t = 0.0; _go(SEQ[0][0])
				KEY_D: debug = not debug
				KEY_R: rim = not rim
				KEY_ESCAPE: quit()
		_held[k] = on


func _on_draw() -> void:
	view.draw_rect(Rect2(0, 0, 1440, 810), Color(0.13, 0.12, 0.10))
	for i in rigs.size():
		var p := _pos(i)
		view.draw_set_transform(p, 0.0, Vector2(1, 0.22))
		view.draw_circle(Vector2.ZERO, 90.0, Color(0, 0, 0, 0.35))
		view.draw_set_transform(Vector2.ZERO)
		# trúng đòn: giật lùi (như battle_view _recoil) — lò xo cảm được qua dời chỗ
		var off := 0.0
		if state == "hit" and st_t < LEAN_T:
			off = -14.0 * sin(clampf(st_t / LEAN_T, 0, 1) * PI)
		if rigs[i] == null:
			_text("(thiếu rối)", p - Vector2(0, 150), 18)
			continue
		rigs[i].draw(view, p + Vector2(off, 0), SIZE, Color.WHITE, Color(0.08, 0.06, 0.05, 0.9), 1.6 if rim else 0.0, false)
		if debug:
			rigs[i].draw_debug(view, p + Vector2(off, 0), SIZE)
		_text(SECTS[i], p + Vector2(0, 26), 16, Color(1, 1, 1, 0.5))
	_text("Trạng thái: %s%s" % [NAME[state], "  (tự chuyển)" if auto else ""], Vector2(720, 30), 20, Color(1, 0.85, 0.5))
	if not capture:
		_text("1 Đứng · 2 Đánh · 3 Bước · 4 Trúng đòn · 5/6 Động tác rảnh · A tự chuyển · D xương/lưới · R viền · Esc thoát", Vector2(720, 800), 15, Color(1, 1, 1, 0.55))


func _text(s: String, center: Vector2, fs: int, col := Color(1, 1, 1, 0.85)) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	view.draw_string(font, center - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
