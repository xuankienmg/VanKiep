extends RefCounted
## Hình, âm và băng chữ của độ kiếp; chỉ đọc battle.kiep (kiep.gd), không đụng mô phỏng.
## Cảnh kết quả chạy theo giờ thật (v.clock) nên vẫn diễn hết khi trận đã kết thúc.

const VK = preload("res://scripts/data.gd")
const Txt = preload("res://scripts/text.gd")
const Kiep = preload("res://scripts/kiep.gd")
const HUE := Color("a566ff")
const GOLD := Color("ffd76a")
const RED := Color("d8322b")
const WARN := 1.0 # giây báo trước mỗi tia
const BOLT_T := 0.35
const END_T := 1.8
const BANNER_T := 1.8
const DIM := 0.22

var seen := 0 # số tia đã diễn
var warned := -1 # tia đã phát âm cảnh báo
var started := false
var ended := false
var bolt_at := -99.0
var end_at := -99.0
var splash: Array = [] # chân những người bị lan ở tia vừa giáng


func reset() -> void:
	seen = 0
	warned = -1
	started = false
	ended = false
	bolt_at = -99.0
	end_at = -99.0
	splash = []


static func result_text(b) -> Array:
	if b.kiep.end == "win":
		return [Txt.t("ui.kiep.win"), Txt.t("ui.kiep.win_sub", {"sect": VK.sect_name(b.kiep.f.sect), "realm": VK.realm_name(b.kiep.realm)})]
	var sub := Txt.t("ui.kiep.fail_lose")
	if b.kiep.why == "dead":
		sub = Txt.t("ui.kiep.fail_dead", {"n": b.kiep.left}) if int(b.kiep.left) > 0 else Txt.t("ui.kiep.fail_last")
	return [Txt.t("ui.kiep.fail"), sub]


## Mỗi khung hình: phát hiện tia mới / kết quả mới rồi phát âm, rung, băng chữ.
func update(v) -> void:
	var b = v.battle
	if b == null or b.kiep.is_empty():
		return
	if not started:
		started = true
		v.queue_banner(Txt.t("ui.kiep.start", {"sect": VK.sect_name(b.kiep.f.sect), "realm": VK.realm_name(b.kiep.realm)}), HUE.lightened(0.45), 1.4, "", true)
	if int(b.kiep.i) > seen:
		seen = int(b.kiep.i)
		bolt_at = v.clock
		splash = []
		for o in b.units:
			if o != b.kiep.f and o.alive and b.dist(o, b.kiep.f) <= Kiep.SPLASH_R + 1e-6:
				splash.append(foot(v, o))
		v.shake = maxf(v.shake, 0.45)
		v.snd("kiep_bolt")
	elif warn_k(v) > 0.0 and warned != seen:
		warned = seen
		v.snd("kiep_warn")
	if b.kiep.end != "" and not ended:
		ended = true
		end_at = v.clock
		var s := result_text(b)
		var won: bool = b.kiep.end == "win"
		v.queue_banner(s[0], GOLD if won else RED.lightened(0.25), BANNER_T, s[1], true)
		v.snd("kiep_win" if won else "kiep_fail")


static func foot(v, f) -> Vector2:
	var k := clampf(v.acc / 0.1, 0.0, 1.0)
	return Vector2(v.xp(lerpf(float(f.prev_pos), float(f.pos), k)), v.gy(lerpf(float(f.prev_row), float(f.row), k)))


## 0 → 1 trong WARN giây trước tia kế; 0 = chưa tới lúc báo.
func warn_k(v) -> float:
	if not Kiep.active(v.battle):
		return 0.0
	var ts := Kiep.times(v.battle)
	var i := int(v.battle.kiep.i)
	return 0.0 if i >= ts.size() else clampf(1.0 - (float(ts[i]) - v._vt()) / WARN, 0.0, 1.0)


func _on(v) -> bool:
	return v.battle != null and not v.battle.kiep.is_empty() and started


## Độ tối của sân: nhẹ khi mây tụ, đậm hơn nửa giây đầu của thất bại.
func dim(v) -> float:
	if not _on(v):
		return 0.0
	if not ended:
		return DIM
	var age: float = v.clock - end_at
	if v.battle.kiep.end == "fail" and age < 0.5:
		return 0.5
	return DIM * clampf(1.0 - age / 0.8, 0.0, 1.0)


## Bán kính lan trên màn: ngang theo vị trí, dọc theo độ sâu.
static func radii(v) -> Vector2:
	return Vector2(Kiep.SPLASH_R * 76.0, Kiep.SPLASH_R * (v.gy(2.0) - v.gy(0.0)) / 2.0)


static func ring(v, c: Vector2, k: float, col: Color, width: float, fill := 0.0) -> void:
	var r := radii(v)
	v._xf(c, 0.0, Vector2(1.0, r.y / r.x))
	if fill > 0.0:
		v.draw_circle(Vector2.ZERO, r.x * k, Color(col, fill))
	v.draw_arc(Vector2.ZERO, r.x * k, 0.0, TAU, 56, col, width, true)
	v._xf(Vector2.ZERO)


func draw_floor(v) -> void:
	if not _on(v):
		return
	var c := foot(v, v.battle.kiep.f)
	if not ended:
		ring(v, c, 1.0, Color(HUE, 0.35), 1.5)
		var w := warn_k(v)
		if w > 0.0:
			ring(v, c, 1.7 - 0.7 * w, Color(HUE.lightened(0.3), 0.4 + 0.6 * w), 3.0, 0.22 * w)
		return
	var p: float = (v.clock - end_at) / END_T
	if v.battle.kiep.end == "win":
		if p < 1.0:
			for i in 3:
				var q := clampf(p * 1.5 - 0.18 * i, 0.0, 1.0)
				if q > 0.0:
					ring(v, c, 0.5 + 5.0 * q, Color(GOLD, 0.8 * (1.0 - q)), 4.0 * (1.0 - q) + 1.0)
	else:
		var fade := clampf(2.0 - p, 0.0, 1.0) # đất cháy sém lưu lâu hơn cảnh chính
		if fade > 0.0:
			ring(v, c, 0.75, Color(0.1, 0.03, 0.02, 0.5 * fade), 5.0, 0.5 * fade)


func draw_top(v) -> void:
	if not _on(v):
		return
	var f = v.battle.kiep.f
	var c := foot(v, f)
	var s: float = v.sc(f.row)
	var sky := Vector2(c.x, v.sky_y())
	_cloud(v, sky + Vector2(0, 46))
	var ba: float = v.clock - bolt_at
	if ba >= 0.0 and ba < BOLT_T:
		var k := 1.0 - ba / BOLT_T
		v._loi_bolt(sky, c, k, 7.0, 40 + seen, 6, HUE)
		if v.sfx == null or not v.sfx.low_flash:
			v._loi_light(c - Vector2(0, 20 * s), HUE.lightened(0.5), k, 70.0 * s)
		for i in splash.size():
			v._loi_bolt(c - Vector2(0, 24 * s), splash[i] - Vector2(0, 24 * s), k, 2.5, 80 + i, 1, HUE)
	if not ended:
		_pips(v, c - Vector2(0, 112.0 * s))
		return
	var age: float = v.clock - end_at
	if age < END_T:
		if v.battle.kiep.end == "win":
			_win(v, c, sky, s, age)
		else:
			_fail(v, c, sky, s, age)


## Mây kiếp trên đầu; thành công thì tách đôi, thất bại thì tan tại chỗ.
func _cloud(v, at: Vector2) -> void:
	var a := 1.0
	var split := 0.0
	if ended:
		var q := clampf((v.clock - end_at) / 0.9, 0.0, 1.0)
		a = 1.0 - q
		split = 90.0 * q if v.battle.kiep.end == "win" else 0.0
	if a <= 0.0:
		return
	for i in 9:
		var side := -1.0 if i < 4 else 1.0
		var x := (i - 4) * 17.0 + side * split + 4.0 * sin(v.clock * 0.9 + i)
		var y := 6.0 * sin(i * 2.1) + 2.0 * sin(v.clock * 1.4 + i * 1.7)
		var r := 40.0 - 4.0 * absf(i - 4)
		for j in 8: # nhiều lớp mờ chồng nhau cho mép mây mềm
			v.draw_circle(at + Vector2(x, y), r * (1.0 - 0.115 * j), Color(0.13, 0.09, 0.22, 0.075 * a))


## Chấm báo số tia: đã giáng thì tối, chưa giáng thì sáng.
func _pips(v, at: Vector2) -> void:
	var n := Kiep.times(v.battle).size()
	for i in n:
		var p := at + Vector2((i - (n - 1) / 2.0) * 11.0, 0.0)
		v.draw_circle(p, 4.2, Color(0.05, 0.03, 0.09, 0.85))
		v.draw_circle(p, 2.8, Color(0.35, 0.3, 0.42) if i < seen else HUE.lightened(0.4))


func _win(v, c: Vector2, sky: Vector2, s: float, age: float) -> void:
	var a := smoothstep(0.0, 0.15, age) * (1.0 - smoothstep(1.1, END_T, age))
	for i in 5: # cột sáng nhiều lớp, hẹp dần vào trong
		var w := (62.0 - 11.0 * i) * s
		v.draw_rect(Rect2(c.x - w * 0.5, sky.y, w, c.y - sky.y), Color(GOLD.lerp(Color.WHITE, 0.16 * i), 0.15 * a))
	for i in 18: # đốm linh khí bay lên
		var q := fposmod(age * 0.7 + i * 0.137, 1.0)
		var x := sin(i * 2.4 + age * 1.6) * (14.0 + 2.0 * i) * s
		v.draw_circle(c + Vector2(x, -130.0 * q * s), 2.6 * (1.0 - 0.5 * q), Color(GOLD.lightened(0.35), a * (1.0 - q)))


func _fail(v, c: Vector2, sky: Vector2, s: float, age: float) -> void:
	if age < 0.4:
		v._loi_bolt(sky, c, 1.0 - age / 0.4, 10.0, 97, 8, RED)
	for i in 16: # linh khí vỡ thành mảnh, văng ra rồi rơi
		var an := TAU * i / 16.0 + 0.3 * sin(i * 5.0)
		var sp := 46.0 + 9.0 * (i % 4)
		var p := c + Vector2(cos(an) * sp * age * 1.5, -44.0 + sin(an) * sp * age + 95.0 * age * age) * s
		if p.y > c.y + 5.0:
			p.y = c.y + 5.0
		var fade := 1.0 - smoothstep(0.7, 1.4, age)
		var d := Vector2(cos(an + age * 5.0), sin(an + age * 5.0)) * 5.0 * s
		v.draw_colored_polygon(PackedVector2Array([p + d, p + d.orthogonal() * 0.5, p - d, p - d.orthogonal() * 0.5]), Color(HUE.lerp(RED, 0.5), 0.9 * fade))
	for i in 7: # khói
		var q := clampf((age - 0.08 * i) / 1.3, 0.0, 1.0)
		if q > 0.0:
			v.draw_circle(c + Vector2(sin(i * 1.9 + age) * 14.0, -10.0 - 80.0 * q) * s, (7.0 + 15.0 * q) * s, Color(0.35, 0.33, 0.35, 0.3 * (1.0 - q)))


## Pha chuẩn bị: vòng lan quanh người chờ kiếp, ai đứng trong vòng thì sáng chân.
func draw_prep(v) -> void:
	for u in v.game.on_field():
		if not u.get("kiep", false):
			continue
		var pulse := 0.5 + 0.5 * sin(v.clock * 3.0)
		ring(v, v._vis_of(u).p, 1.0, Color(HUE, 0.55 + 0.25 * pulse), 2.0, 0.1)
		for o in v.game.on_field():
			if o.id != u.id and Vector2(float(o.pos) - float(u.pos), float(o.row) - float(u.row)).length() <= Kiep.SPLASH_R + 1e-6:
				ring(v, v._vis_of(o).p, 0.55, HUE.lightened(0.35), 2.5, 0.3)
