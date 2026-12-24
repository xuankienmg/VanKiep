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
	for t in track:
		line.append(point(t.w))
	draw_polyline(line, Color(Da.SILK2, 0.55), 1.6, true)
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
			draw_circle(p, 9.5, Color.WHITE)
			draw_circle(p, 7.0, Da.SON)
		"done":
			draw_circle(p, 3.4, Da.DONG)
		_:
			draw_circle(p, 3.4, Color(Da.SILK2, 0.6))


func _medal(t: Dictionary) -> void:
	var p := point(t.w)
	var ring: Color = Color.WHITE if t.state == "cur" else (Da.DONG if t.slain else Da.NET)
	draw_circle(p, BOSS_R, Da.INK)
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
