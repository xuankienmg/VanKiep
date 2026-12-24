extends RefCounted
## Hình trên mặt sân và dấu trạng thái của Ảnh Báo / Chu Mẫu / U Minh Lộc. Chỉ đọc trạng thái trận, không sửa.
## v = battle_view (đang trong _draw).

const YS = preload("res://scripts/yeu_skills.gd")
const NETHER := Color("35e6c8")
const BROOD := Color("b06bff")
const INK := Color(0.07, 0.06, 0.12)
const WARN := Color(0.98, 0.33, 0.27)
const FLAT := 0.65 # ép dẹt vòng trên sàn cho ra hình elip (chỉ hình: tầm luật theo chiều sâu rộng hơn mép vẽ, xem dấu xích)
const SMOKE := ["anh_leap", "anh_land", "brood_out", "minh_tran", "minh_tan"]


## Bán trục elip (px) của vòng bán kính r ô trên mặt sân.
static func _axes(v, r: float) -> Vector2:
	return Vector2(v.xp(1.0) - v.xp(0.0), (v.gy(1.5) - v.gy(0.5)) * FLAT) * r


## Vòng elip bán kính r ô; dash > 0: chia thành chừng ấy đoạn, xoay theo spin.
static func _ring(v, p: Vector2, r: float, col: Color, w: float, spin := 0.0, dash := 0) -> void:
	if r < 0.02 or col.a <= 0.005:
		return
	var c := Vector2(v.xp(p.x), v.gy(p.y))
	var k := _axes(v, r)
	if dash == 0:
		var pts := PackedVector2Array()
		for i in 65:
			pts.append(c + k * Vector2.from_angle(i * TAU / 64.0))
		v.draw_polyline(pts, col, w, true)
		return
	for j in dash:
		var pts := PackedVector2Array()
		for i in 7:
			pts.append(c + k * Vector2.from_angle(spin + (j + i / 6.0 * 0.6) * TAU / dash))
		v.draw_polyline(pts, col, w, true)


static func _disc(v, p: Vector2, r: float, col: Color) -> void:
	if r < 0.02 or col.a <= 0.005:
		return
	var c := Vector2(v.xp(p.x), v.gy(p.y))
	var k := _axes(v, r)
	var pts := PackedVector2Array()
	for i in 48:
		pts.append(c + k * Vector2.from_angle(i * TAU / 48.0))
	v.draw_colored_polygon(pts, col)


## Chỗ đang vẽ của đệ tử (nội suy giữa hai bước như thân người).
static func _at(v, u) -> Vector2:
	var k := clampf(v.acc / 0.1, 0.0, 1.0)
	return Vector2(lerpf(float(u.get("prev_pos", u.pos)), float(u.pos), k), lerpf(float(u.get("prev_row", u.row)), float(u.row), k))


## Tiến độ 0..1 của một bộ đếm ngược dài total, trượt mượt giữa hai bước.
static func _prog(v, left: float, total: float) -> float:
	return clampf(1.0 - (left + 0.1 - v.acc) / total, 0.0, 1.0)


## Vết báo Ảnh Báo sắp vồ: vòng đỏ khép lại quanh chân, bốn vệt vuốt chĩa vào.
static func _pounce_mark(v, p: Vector2, f: float) -> void:
	_disc(v, p, 0.45, Color(INK, 0.45 * f))
	_ring(v, p, lerpf(1.0, 0.45, f), Color(WARN, 0.35 + 0.6 * f), 3.0)
	var c := Vector2(v.xp(p.x), v.gy(p.y))
	for i in 4:
		var d := Vector2.from_angle(PI * 0.25 + i * PI * 0.5) * _axes(v, 1.0)
		v.draw_line(c + d * lerpf(1.0, 0.62, f), c + d * lerpf(0.75, 0.40, f), Color(WARN, 0.35 + 0.6 * f), 3.5, true)


## Đất nứt chỗ nhện con sắp chui lên: hố tím và vết nứt gãy khúc toả ra. a = độ rõ.
static func _cracks(v, p: Vector2, f: float, a: float) -> void:
	_disc(v, p, 0.75 * f, Color(BROOD, 0.26 * a))
	_disc(v, p, 0.34 * f, Color(INK, 0.75 * a))
	var c := Vector2(v.xp(p.x), v.gy(p.y))
	var ax := _axes(v, 0.95)
	for i in 9:
		var g := i * TAU / 9.0 + 0.3
		var far := 0.75 + 0.25 * sin(i * 5.0)
		var line := PackedVector2Array([c])
		for j in [0.3, 0.62, 1.0]:
			var bend := 0.0 if j == 1.0 else (0.22 if (i + int(j * 10.0)) % 2 else -0.22)
			line.append(c + ax * Vector2.from_angle(g + bend) * j * far * f)
		for j in 3: # nứt thon dần ra ngoài, ánh tím chỉ ở lòng khe
			v.draw_line(line[j], line[j + 1], Color(INK, 0.85 * a), 5.0 - 1.6 * j, true)
			if j < 2:
				v.draw_line(line[j], line[j + 1], Color(BROOD.lightened(0.3), (0.35 + 0.6 * f) * a), 1.7 - 0.6 * j, true)


## Trận U Minh Tỏa Linh đang mở; a = độ rõ (mờ khi hươu bị choáng: trận tắt tác dụng).
static func _array(v, p: Vector2, a: float) -> void:
	var r: float = YS.ARRAY_R
	_disc(v, p, r, Color(0.03, 0.2, 0.22, 0.26 * a))
	_ring(v, p, r, Color(NETHER, 0.85 * a), 2.5)
	_ring(v, p, r * 0.9, Color(NETHER, 0.55 * a), 4.0, v.clock * 0.35, 20)
	_ring(v, p, r * 0.8, Color(NETHER, 0.45 * a), 1.5)
	_ring(v, p, r * 0.42, Color(NETHER, 0.5 * a), 1.5)
	var c := Vector2(v.xp(p.x), v.gy(p.y))
	var k := _axes(v, r * 0.8)
	for s in 2: # sao sáu cánh xoay ngược vành ngoài
		var tri := PackedVector2Array()
		for i in 4:
			tri.append(c + k * Vector2.from_angle(-v.clock * 0.25 + s * PI / 3.0 + i * TAU / 3.0))
		v.draw_polyline(tri, Color(NETHER, 0.4 * a), 1.8, true)
	for i in 6: # đốm lửa ma trên mép trận
		var q := c + _axes(v, r) * Vector2.from_angle(v.clock * 0.35 + i * TAU / 6.0)
		var fl := 9.0 + 3.0 * sin(v.clock * 9.0 + i * 2.0)
		v.draw_colored_polygon(PackedVector2Array([q + Vector2(-3.5, 0), q + Vector2(0, -fl), q + Vector2(3.5, 0), q + Vector2(0, 2.5)]), Color(NETHER.lightened(0.4), 0.8 * a))


static func draw_floor(v) -> void:
	v._xf(Vector2.ZERO)
	var b = v.battle
	for e in b.enemies: # trận nằm dưới cùng, vết báo vẽ sau để không bị che
		if not e.alive:
			continue
		if float(e.get("array_c", 0.0)) > 0.0:
			var f := _prog(v, float(e.array_c), YS.ARRAY_WINDUP)
			_ring(v, e.array_at, YS.ARRAY_R, Color(NETHER, 0.25 + 0.45 * f), 2.0, v.clock * 0.6, 12)
			_ring(v, e.array_at, YS.ARRAY_R * f, Color(NETHER, 0.5 * f), 1.5)
		if e.get("array_on", false):
			_array(v, e.array_pos, 1.0 if e.stun_t <= 0.0 else 0.25)
	for e in b.enemies:
		if not e.alive:
			continue
		if int(e.get("leap", 3)) == 1:
			var tg = YS.rearmost(b.units)
			if tg != null:
				_pounce_mark(v, _at(v, tg), _prog(v, float(e.leap_t), YS.LEAP_WINDUP))
		elif int(e.get("leap", 3)) == 2: # đang bay: vết báo đứng yên dưới chân người bị vồ
			var tg = YS.by_ord(b.units, int(e.leap_tg))
			if tg != null:
				_pounce_mark(v, _at(v, tg), 1.0)
		if float(e.get("brood_c", 0.0)) > 0.0:
			_cracks(v, e.brood_at, _prog(v, float(e.brood_c), YS.BROOD_WINDUP), 1.0)
	for x in b.vfx: # khói nhảy / đáp, đất tung, trận mở / vỡ
		var kd := String(x.kind)
		if not kd in SMOKE or x.get("tk_wait", false):
			continue
		var f := clampf(1.0 - float(x.life) / float(x.max), 0.0, 1.0)
		var p := Vector2(float(x.from), float(x.fr))
		if kd == "minh_tran":
			_ring(v, p, YS.ARRAY_R * (0.3 + 0.7 * f), Color(NETHER, 1.0 - f), 6.0)
			continue
		if kd == "brood_out":
			_cracks(v, p, 1.0, 1.0 - f)
		var c := Vector2(v.xp(p.x), v.gy(p.y))
		if kd == "minh_tan": # trận vỡ thành đốm lửa bay lên
			_ring(v, p, YS.ARRAY_R, Color(NETHER, 0.7 * (1.0 - f)), 2.0, 0.0, 14)
			for i in 26:
				var q := c + _axes(v, YS.ARRAY_R) * Vector2.from_angle(i * 2.4) * (0.35 + 0.65 * absf(sin(i * 7.0))) - Vector2(0, (30.0 + i % 5 * 8.0) * f)
				v.draw_circle(q, (3.0 + i % 3) * (1.0 - f) + 0.5, Color(NETHER.lightened(0.25), 0.9 * (1.0 - f)), true, -1.0, true)
			continue
		var col: Color = BROOD.darkened(0.55) if kd == "brood_out" else INK
		var wide := 52.0 if kd == "brood_out" else 40.0
		for i in 16:
			var d := Vector2.from_angle(i * 2.4) * Vector2(1.0, 0.36) * wide * (0.7 + 0.3 * sin(i * 7.0))
			var q := c + d * (0.35 + 0.65 * sqrt(f)) - Vector2(0, (12.0 + i % 4 * 7.0) * f)
			v.draw_circle(q, (5.0 + i % 4 * 1.5) * (1.0 - f) + 0.5, Color(col, 0.55 * (1.0 - f)), true, -1.0, true)


## Dấu cạnh thanh máu đệ tử: tơ (dính Triền Ti), giọt độc (Độc Nha), xích trên thanh hồi tuyệt kĩ (trong trận).
static func unit_marks(v, u, track: Rect2, a: float) -> void:
	if not u.alive:
		return
	var p := Vector2(track.end.x + 9.0, track.get_center().y + 1.0)
	var web := Color(0.95, 0.9, 1.0, a)
	var dark := Color(INK, 0.8 * a)
	if float(u.get("web_t", 0.0)) > 0.0:
		v.draw_circle(p, 6.5, dark, true, -1.0, true)
		for i in 3:
			var d := Vector2.from_angle(i * PI / 3.0) * 5.5
			v.draw_line(p - d, p + d, web, 1.1, true)
		v.draw_arc(p, 3.0, 0, TAU, 12, web, 1.0, true)
		p.x += 14.0
	if float(u.get("ven_t", 0.0)) > 0.0:
		for o in [[1.4, dark], [0.0, Color(0.78, 0.4, 1.0, a)]]:
			var g: float = o[0]
			v.draw_circle(p + Vector2(0, 1.5), 3.6 + g, o[1], true, -1.0, true)
			v.draw_colored_polygon(PackedVector2Array([p + Vector2(-3.2 - g, 0.5), p + Vector2(0, -6.0 - g * 1.5), p + Vector2(3.2 + g, 0.5)]), o[1])
	if YS.in_array(v.battle, u): # mắt xích đan nhau phủ lên thanh hồi tuyệt kĩ
		var y := track.end.y + 3.5
		var n := 6
		for pass_i in 2:
			for i in n:
				var q := Vector2(lerpf(track.position.x + 5.0, track.end.x - 5.0, i / float(n - 1)), y)
				var ring := PackedVector2Array()
				for j in 13:
					ring.append(q + Vector2(5.2, 2.6 if i % 2 else 1.4) * Vector2.from_angle(j * TAU / 12.0))
				v.draw_polyline(ring, Color(INK, 0.55 * a) if pass_i == 0 else Color(NETHER, 0.8 * a), 3.0 if pass_i == 0 else 1.3, true)
