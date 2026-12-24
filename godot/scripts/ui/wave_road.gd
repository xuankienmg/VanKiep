extends Control
## Lộ trình 30 đợt trên đầu màn: đường mực, mốc đợt, huy chương boss. Rê chuột vào mốc để xem tên đợt.

const VK = preload("res://scripts/data.gd")
const Txt = preload("res://scripts/text.gd")
const Game = preload("res://scripts/game.gd")
const PlayUI = preload("res://scripts/play_ui.gd")
const Da = preload("res://scripts/ui/skin.gd")
const TipCard = preload("res://scripts/ui/tip_card.gd")
const SIZE := Vector2(520, 42)
const BOSS_R := 22.0

var track: Array = [] # PlayUI.wave_track
var next_tip := "" # "Đợt sau: …", hiện ở mốc đang đứng và mốc kế


func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = MOUSE_FILTER_STOP


func set_track(t: Array) -> void:
	track = t
	queue_redraw()


func point(w: int) -> Vector2:
	return Vector2(8.0 + (w - 1) * (SIZE.x - 16.0) / (Game.WAVE_COUNT - 1), 21.0 + sin(w * 1.3) * 4.0)


func _draw() -> void:
	if track.is_empty():
		return
	var line := PackedVector2Array()
	var passed := PackedVector2Array() # đoạn đã đi: từ đợt 1 tới mốc đang đứng
	for t in track:
		line.append(point(t.w))
		if t.state != "todo":
			passed.append(point(t.w))
	draw_polyline(line, Color(Da.INK, 0.85), 4.5, true) # lót mực cho nét nổi trên nền sương
	draw_polyline(line, Da.SILK2, 2.0, true)
	if passed.size() > 1:
		draw_polyline(passed, Da.DONG, 2.4, true)
	for t in track: # boss vẽ sau cùng để đè lên mốc hai bên
		if not t.boss:
			_dot(t)
	for t in track:
		if t.boss:
			_medal(t)


func _dot(t: Dictionary) -> void:
	var p := point(t.w)
	match t.state:
		"cur":
			draw_circle(p, 9.5, Color.WHITE, true, -1.0, true)
			draw_circle(p, 7.0, Da.SON, true, -1.0, true)
		"done":
			_bead(p, Da.DONG)
		_:
			_bead(p, Da.SILK2)


## Mốc đợt thường: hạt đặc màu, viền mực để tách khỏi nét nối và nền.
func _bead(p: Vector2, col: Color) -> void:
	draw_circle(p, 5.4, Da.INK, true, -1.0, true)
	draw_circle(p, 4.0, col, true, -1.0, true)


func _medal(t: Dictionary) -> void:
	var p := point(t.w)
	var ring: Color = Color.WHITE if t.state == "cur" else (Da.DONG if t.slain else Da.NET)
	draw_circle(p, BOSS_R, Da.INK, true, -1.0, true)
	draw_arc(p, BOSS_R, 0, TAU, 48, ring, 3.0 if t.state == "cur" else 2.0, true)
	draw_arc(p, BOSS_R - 3.5, 0, TAU, 48, Color(Da.NET, 0.5), 1.0, true)
	for g in PlayUI.wave_groups(t.w):
		if g.boss:
			var faded: bool = t.state == "done" and not t.slain # boss đã qua mà không hạ được
			draw_texture_rect(VK.tex(VK.enemy_tex(g.type)), Rect2(p - Vector2(21, 23), Vector2(42, 42)), false, Color(1, 1, 1, 0.45 if faded else 1.0))


func _get_tooltip(at: Vector2) -> String:
	for t in track:
		if point(t.w).distance_to(at) <= (BOSS_R if t.boss else 9.0):
			var key := "ui.wave.track" if not t.boss else ("ui.wave.track_slain" if t.slain else "ui.wave.track_boss")
			var tip := Txt.t(key, {"n": t.w, "max": Game.WAVE_COUNT})
			var cur: bool = t.state == "cur" or (t.w > 1 and track[t.w - 2].state == "cur")
			return TipCard.mark(self, {"title": tip, "lines": [next_tip]}) if cur and next_tip != "" else tip
	return ""
