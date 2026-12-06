extends Control
## Sơn môn duy nhất, 3 hàng: vẽ đội hình lúc chuẩn bị (kéo-thả tự do) và trận đấu có hiệu ứng + âm thanh.

signal finished
signal unit_clicked(unit_id: int)
signal unit_placed(unit_id: int, pos: float, depth: float)
signal unit_merged(target_id: int, donor_id: int)

const VK = preload("res://scripts/data.gd")
const Game = preload("res://scripts/game.gd")
const SummonFx = preload("res://scripts/summon_fx.gd")
const SkillVfx = preload("res://scripts/skill_vfx.gd")
const PlayUI = preload("res://scripts/play_ui.gd")
const DAMAGE_FONT = preload("res://assets/fonts/LilitaOne-Regular.ttf")
var _realm_tex_cache := {} # đường dẫn ảnh cảnh giới → có file không
var _shake_off := Vector2.ZERO # độ rung màn của khung đang vẽ (số sát thương đặt transform riêng rồi trả về)
const GOLD := Color(0.85, 0.70, 0.37)
const W := 900.0
const H := 380.0
## Sân hẹp + chiều sâu: chân trời hạ xuống HORIZON_Y (≈50% khung), các lớp nền trước lớp trời dịch xuống BG_SHIFT_Y.
## Chân nhân vật ở độ sâu 0 (xa) → 2 (gần) chạy từ ROW_Y[0] đến ROW_Y[2]; chọn sao cho cả thân người đứng xa nhất
## vẫn nằm dưới chân trời (không "lọt ra ngoài sân"), và người gần nhất đứng trên trục vị trí.
const HORIZON_Y := 190.0
const BG_SHIFT_Y := 23.75 # = 50px trên ảnh nền 1920×800 (mép sân trong ảnh ở y≈350 → 400)
const ROW_Y := [236.0, 290.0, 344.0] # chân nhân vật ở hàng 1, 2, 3 (hàng 1 xa nhất)
const ROW_SCALE := [0.9, 0.95, 1.0] # phối cảnh nhẹ: người ở xa chỉ nhỏ hơn 10% (trước 62%: cùng một đệ tử trông to nhỏ khác nhau)
const CHAR_K := 0.95 # cỡ mọi nhân vật / yêu trên sân (trước 0,8: chibi quá nhỏ, khó nhìn)
const DEPTH_HAZE := 0.07 # người/yêu ở xa nhạt đi theo sương (0 = tắt); thấp để chibi vẫn rõ
const SPRITE_RIM := 1.2 # viền tối quanh sprite (px sân), 0 = tắt
## Ngoại hình theo cảnh giới (Luyện Khí / Trúc Cơ / Kết Đan): cỡ người, màu viền, hào quang.
## Có ảnh riêng characters_chibi/<môn>_truc_co.png / _ket_dan.png thì dùng ảnh đó (xem unit_sprite).
const REALM_SCALE := [1.0, 1.1, 1.2]
## Viền = 4 bản sao sprite lệch 1 chút, nhuộm màu viền: chỉ màu TỐI mới thành bóng viền; màu sáng (ngà/vàng, trước 2026-12-04)
## nhuộm gần như nguyên màu sprite → chồng hình, nhân vật Trúc Cơ/Kết Đan bị nhoè. Cảnh giới giờ thể hiện bằng ảnh riêng.
const REALM_RIM_W := [1.2, 1.2, 1.2] # độ dày viền (px sân) theo cảnh giới
const REALM_RIM := [Color(0.05, 0.035, 0.03, 0.55), Color(0.05, 0.035, 0.03, 0.55), Color(0.12, 0.08, 0.02, 0.6)]
const REALM_SUFFIX := ["", "_truc_co", "_ket_dan"]
const AURA_TRUC_CO := "res://assets/characters/aura_truc_co.png"
const AURA_KET_DAN := "res://assets/characters/aura_ket_dan.png"
const AXIS_Y := 360.0
## Hoành độ (toạ độ sân 900×380) của vị trí 0 — ngay chân bậc thềm cổng tông môn, để vùng xếp quân bắt đầu sát cổng.
const FIELD_X0 := 56.0
const GROUND_TOP := 165.0 # chỉ dùng cho ảnh nền dải ngang cũ (1920×360)
## Cắt ảnh nền (tỉ lệ theo chiều cao ảnh gốc): phần cảnh giữ gần nguyên, phần đất kéo giãn thành sân 3 hàng
const BG_SCENE := [0.167, 0.617]
const BG_GROUND := [0.617, 0.917]
## Ảnh nền có tỉ lệ rộng/cao ≤ mức này (vd 1920×800 = 2,4) được coi là nền 3/4 vẽ sẵn cho 3 hàng: vẽ nguyên ảnh, không ghép dải.
## Ảnh dải ngang cũ (1920×360 = 5,3) vẫn đi theo cách ghép BG_SCENE / BG_GROUND.
const BG_FULL_MAX_ASPECT := 3.0
## Đòn đánh phát bằng pixelfx (assets/fx/atk_<kind>_<hành>): neo "to" (đích) hay "from" (người tung), đích là yêu hay đệ tử, lật ngang.
## proj: đạn bay từ tay người ra đòn tới đích trước (skill_vfx.play_proj: sword = ảnh kiếm/proj_arrow, missile, ball), proj_scale: cỡ đạn;
## hit = false: không phát nổ atk_* khi tới (magic-missile đã có nổ sẵn).
const ATTACK_FX := {
	"the": {"from": false, "enemy": true, "flip": false},
	"kiem": {"from": false, "enemy": true, "flip": false, "proj": "sword"},
	"dan": {"from": false, "enemy": true, "flip": false, "proj": "missile", "hit": false},
	"loi": {"from": false, "enemy": true, "flip": false, "proj": "ball"},
	"heal": {"from": false, "enemy": false, "flip": false, "proj": "missile"},
	"claw": {"from": false, "enemy": false, "flip": true, "body": true},
	"act_the": {"from": true, "enemy": false, "flip": false},
	"act_kiem": {"from": false, "enemy": true, "flip": false, "proj": "sword", "proj_scale": 1.4},
	"act_loi": {"from": false, "enemy": true, "flip": false, "proj": "ball", "proj_scale": 1.25},
	"act_dan": {"from": true, "enemy": false, "flip": false},
	"van_kiem": {"from": false, "enemy": true, "flip": false, "proj": "sword", "proj_scale": 1.4},
	"thien_loi": {"from": false, "enemy": true, "flip": false},
}

var game = null
var summon_fx = null # hiệu ứng triệu hồi (summon_fx.gd), vẽ đè lên sân với lọc nearest
var skill_vfx = null # hiệu ứng pixelfx (skill_vfx.gd): bị động sk_* và đòn đánh ATTACK_FX, vẽ đè lên sân
var battle = null
## Đồng hồ bước của từng yêu (khoá = e.ord): chỉ chạy khi yêu đang di chuyển, theo tốc độ trận × tốc độ yêu.
var _walk_t := {}
const WALK_REF_SP := 1.5 # yêu tốc độ này phát sheet walk đúng fps gốc
var sfx = null
var forest_map := VK.BG_DEFAULT_FOREST
var speed := 1.0
var acc := 0.0
var claw_tick := -1
var notified := false
var clock := 0.0
var drop_hover: Dictionary = {}
var hover_at := Vector2(-9999, -9999) # vị trí chuột trên sân (để hiện tooltip đệ tử); ngoài sân = -9999
var drop_at := Vector2(-9999, -9999) # điểm thả đang xét gần nhất (toạ độ sân)
var press_id := -1
var shake := 0.0
var banner_text := ""
var banner_col := GOLD
var banner_t := 0.0
var banner_max := 1.0
## Parallax nền: par.x từ -1 (chuột mép trái) đến 1 (mép phải), cộng lắc rất chậm theo thời gian, làm mượt.
## Lớp xa lệch ít, lớp gần lệch nhiều, ngược hướng chuột. Lớp sân không lệch vì nhân vật đứng trên đó.
const PARALLAX_PX := 16.0 # lệch tối đa (px màn hình) của lớp có hệ số 1
const PARALLAX_SPLIT_PX := 5.0 # nền 2 lớp tách tự động: lớp trời chỉ lệch tối đa 5px (chỗ sau cổng vá tạm)
const PARALLAX_SWAY := 0.25 # biên độ lắc tự động (phần của PARALLAX_PX)
var par := Vector2.ZERO


func _ready() -> void:
	custom_minimum_size = Vector2(W, H)
	mouse_filter = MOUSE_FILTER_STOP
	clip_contents = true # các lớp nền parallax và mây trôi vẽ lố ra ngoài khung
	# sprite chibi 256px thu còn ~100px: dùng mipmap để nét không bị răng cưa/nhoè (ảnh chibi import có mipmap)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	summon_fx = SummonFx.new()
	summon_fx.view = self
	add_child(summon_fx)
	skill_vfx = SkillVfx.new()
	skill_vfx.view = self
	add_child(skill_vfx)


func xp(p: float) -> float:
	return FIELD_X0 + p * 76.0


## Độ sâu d liên tục 0 (xa) → 2 (gần): không còn hàng cố định.
func gy(d) -> float:
	return lerpf(ROW_Y[0], ROW_Y[2], clampf(float(d), 0.0, 2.0) / 2.0)


func sc(d) -> float:
	return lerpf(ROW_SCALE[0], ROW_SCALE[2], clampf(float(d), 0.0, 2.0) / 2.0) * CHAR_K


## Màu phủ theo chiều sâu: người ở xa ngả lạnh và nhạt nhẹ như nhìn qua sương.
func haze(d, base := Color.WHITE) -> Color:
	var k := DEPTH_HAZE * (1.0 - clampf(float(d), 0.0, 2.0) / 2.0)
	return Color(base.r * (1.0 - k), base.g * (1.0 - k * 0.9), base.b * (1.0 - k * 0.55), base.a)


func uy(d) -> float: # tâm thân đệ tử
	return gy(d) - 46.0 * sc(d)


func ey(d) -> float: # tâm thân yêu
	return gy(d) - 24.0 * sc(d)


func ux(pos: float) -> float:
	return xp(pos)


func ex(pos: float) -> float:
	return xp(pos)


func snd(name: String, pitch := 1.0, vol_db := 0.0) -> void:
	if sfx != null:
		sfx.play(name, pitch, vol_db)


func show_banner(text: String, col := GOLD, dur := 1.4) -> void:
	banner_text = text
	banner_col = col
	banner_t = dur
	banner_max = dur


func start(b) -> void:
	skill_vfx.clear_all()
	summon_fx.clear_all() # vào trận thì mọi đệ tử hiện đủ
	battle = b
	_walk_t.clear()
	acc = 0.0
	claw_tick = -1
	notified = false
	show_banner("ĐỢT %d" % game.wave)
	snd("wave_start")


func skip() -> void:
	if battle == null:
		return
	battle.run_to_end()
	battle.fx.clear()
	battle.vfx.clear()
	skill_vfx.clear_all()
	battle.sfx_q.clear()


func _process(delta: float) -> void:
	var rdt := minf(delta, 0.1)
	clock += rdt
	shake = maxf(0.0, shake - rdt * 2.5)
	banner_t = maxf(0.0, banner_t - rdt)
	# parallax: theo chuột khi ở trong khung, cộng lắc rất chậm; làm mượt để không giật
	var target := Vector2(sin(clock * 0.21) * PARALLAX_SWAY, 0.0)
	var mp := get_local_mouse_position()
	if Rect2(Vector2.ZERO, Vector2(W, H)).has_point(mp):
		target.x += clampf(mp.x / W * 2.0 - 1.0, -1.0, 1.0) * (1.0 - PARALLAX_SWAY)
	par = par.lerp(target, 1.0 - exp(-rdt * 2.5))
	_sync_drag_preview()
	if battle != null:
		if battle.over == "":
			acc += rdt * speed
			while acc >= 0.1 and battle.over == "":
				acc -= 0.1
				battle.step()
		var vt := rdt * minf(speed, 2.0)
		for f in battle.fx:
			f.life -= rdt
			f.dy -= rdt * (52.0 if _uses_damage_font(f.text) else 26.0) # số bay nhanh hơn để đòn liên tiếp không đè nhau
		battle.fx = battle.fx.filter(func(f): return f.life > 0.0)
		for v in battle.vfx:
			if v.new:
				v.new = false
				if v.kind == "claw":
					claw_tick = battle.n
				_vfx_sound(v)
				if String(v.kind).begins_with("sk_"):
					skill_vfx.play(v)
				elif ATTACK_FX.has(v.kind) and not SkillVfx.sheet(v.kind, String(v.get("el", "")), "atk").is_empty():
					var a: Dictionary = ATTACK_FX[v.kind]
					if a.has("proj"):
						skill_vfx.play_proj(v, a) # đạn bay tới đích rồi mới nổ
					else:
						skill_vfx.play(v, "atk", a.from, a.enemy, a.flip, a.get("body", false))
					v.px = true # đã phát bằng pixelfx: _draw_vfx bỏ nét vẽ tay
			v.life -= vt
		battle.vfx = battle.vfx.filter(func(v): return v.life > 0.0)
		for s in battle.sfx_q:
			if s == "boss_appear":
				snd(s)
				for e in battle.enemies:
					if e.boss and e.alive:
						show_banner("☠ %s" % String(e.name).to_upper(), Color(1, 0.4, 0.35), 2.0)
						break
			elif s != "":
				snd(s, randf_range(0.95, 1.05), -7.0) # lớp phủ khắc hệ: nhỏ hơn đòn chính
		battle.sfx_q.clear()
		for u in battle.units:
			u.atk_t = maxf(0.0, u.atk_t - rdt * speed)
		for e in battle.enemies:
			e.atk_t = maxf(0.0, e.atk_t - rdt * speed)
			e.death_t = maxf(0.0, e.death_t - rdt)
			# Đang đi thì bước theo tốc độ; dừng (cắn, choáng, chết) thì về khung đứng.
			if _enemy_moving(e):
				_walk_t[e.ord] = float(_walk_t.get(e.ord, 0.0)) + rdt * speed * float(e.sp) / WALK_REF_SP
			else:
				_walk_t[e.ord] = 0.0
		if battle.over != "" and not notified:
			notified = true
			if battle.over == "win":
				show_banner("Chiến thắng", Color(0.5, 0.9, 0.6), 1.8)
				snd("win")
			else:
				show_banner("THẤT THỦ",Color(1, 0.4, 0.35), 2.2)
				snd("lose")
			finished.emit()
	queue_redraw()


func _vfx_sound(v) -> void:
	match v.kind:
		"the": snd("punch", randf_range(0.9, 1.1))
		"kiem", "dan": snd("sword", randf_range(0.9, 1.15))
		"loi": snd("zap", randf_range(0.9, 1.1))
		"heal": snd("heal")
		"claw": snd("claw", randf_range(0.8, 1.2))
		"van_kiem": snd("ult")
		"thien_loi": snd("zap", 0.6)
		"enemy_die": snd("enemy_die", randf_range(0.9, 1.1))
		"unit_die": snd("unit_die")
		"leak":
			snd("leak")
			shake = 1.0
		"act_the":
			snd("punch", 0.6)
			shake = 0.5
		"act_kiem": snd("ult", 1.2)
		"act_loi": snd("zap", 0.8)
		"act_dan": snd("unlock", 0.8)


# ---------------- tương tác: bấm để xem, kéo để xếp / hợp thành ----------------
func pos_from_x(x: float) -> float:
	return (x - FIELD_X0) / 76.0


func depth_from_y(y: float) -> float:
	# con trỏ thường ở thân nhân vật → lấy chân thấp hơn một chút
	return snappedf(clampf((y + 34.0 * CHAR_K - ROW_Y[0]) / (ROW_Y[2] - ROW_Y[0]) * 2.0, 0.0, 2.0), 0.05)


func zone_rect() -> Rect2:
	return Rect2(xp(0.25), HORIZON_Y - 10, xp(5.25) - xp(0.25), AXIS_Y - HORIZON_Y + 10)


func unit_at(p: Vector2):
	if game == null:
		return null
	var f: Array = game.on_field()
	# người ở gần (dưới) vẽ đè lên → xét trước
	f.sort_custom(func(a, b): return float(a.row) > float(b.row))
	for u in f:
		if summon_fx.reveal(u.id) <= 0.0:
			continue # chưa hiện (chờ triệu hồi): không bấm / thả lên được
		var s := sc(u.row)
		if Rect2(xp(u.pos) - 28 * s, gy(u.row) - 88 * s, 56 * s, 92 * s).has_point(p):
			return u
	return null


func can_edit() -> bool:
	return game != null and battle == null and game.phase == "prep"


## Đệ tử trong trận (bản ghi battle.units) dưới điểm p, xét người ở gần trước.
func battle_unit_at(p: Vector2):
	if battle == null:
		return null
	var f: Array = battle.units.duplicate()
	f.sort_custom(func(a, b): return float(a.row) > float(b.row))
	for u in f:
		if not u.alive:
			continue # đã biến mất khỏi sân: không hiện tooltip
		var s := sc(u.row)
		if Rect2(xp(u.pos) - 28 * s, gy(u.row) - 88 * s, 56 * s, 92 * s).has_point(p):
			return u
	return null


func _gui_input(ev: InputEvent) -> void:
	if game == null:
		return
	if ev is InputEventMouseMotion:
		hover_at = ev.position
		return
	if battle != null:
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		var u = unit_at(ev.position)
		var id: int = u.id if u != null else -1
		if ev.pressed:
			press_id = id
		elif id >= 0 and id == press_id:
			unit_clicked.emit(id) # chuột trái: chỉ xem chỉ số, không đổi vị trí


func _get_drag_data(at: Vector2):
	if not can_edit():
		return null
	var u = unit_at(at)
	if u == null:
		return null
	summon_fx.show_unit(u.id) # đang triệu hồi dở mà bị kéo thì hiện đủ luôn
	_set_preview(u)
	press_id = -1
	return {"unit": u.id, "from_field": true}


func _set_preview(u) -> void:
	var c := Control.new()
	var t := TextureRect.new()
	t.texture = VK.tex(VK.SECT[u.sect].sprite)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var k := get_global_transform().get_scale().x # sân đang phóng: hình kéo cũng to theo
	t.size = Vector2(88, 88) * k
	t.position = Vector2(-44, -72) * k
	t.modulate = Color(1, 1, 1, 0.75)
	c.add_child(t)
	set_drag_preview(c)
	drag_preview = c


## Hình kéo theo chuột: ẩn khi đang trỏ chỗ trống trên sân, vì sân đã vẽ bóng đúng cỡ ở chỗ sẽ thả
## (không thì thấy 2 hình chồng nhau). Hiện lại khi trỏ lên thân người khác (hợp thành) hoặc ra ngoài sân.
var drag_preview: Control = null


func _sync_drag_preview() -> void:
	if drag_preview == null or not is_instance_valid(drag_preview):
		drag_preview = null
		return
	drag_preview.visible = not ghost_drawn_at(get_local_mouse_position())


## Sân có đang vẽ bóng ở chỗ sẽ thả (con trỏ ở mp) không.
func ghost_drawn_at(mp: Vector2) -> bool:
	return drop_hover.get("mode", "") == "place" \
		and Rect2(Vector2.ZERO, Vector2(W, H)).has_point(mp)


## Khung thân đệ tử trên sân (dùng cho thả để hợp thành và viền sáng).
func body_rect(u) -> Rect2:
	var s := sc(u.row)
	return Rect2(xp(u.pos) - 28 * s, gy(u.row) - 88 * s, 56 * s, 92 * s)


## Người sẽ được hợp khi thả ở p: thả lên thân người khác là hợp thành (xét người ở gần trước, như unit_at).
func merge_candidate(p: Vector2, did: int):
	var f: Array = game.on_field()
	f.sort_custom(func(a, b): return float(a.row) > float(b.row))
	for u in f:
		if u.id == did or summon_fx.reveal(u.id) <= 0.0 or not game.can_merge(u.id, did):
			continue
		if body_rect(u).grow(4).has_point(p):
			return u
	return null


## Bảng xem trước kết quả hợp thành, nổi phía trên đầu người nhận.
func _draw_merge_preview(t, lines: Array) -> void:
	if lines.is_empty():
		return
	var fs := 12
	var w := 0.0
	for l in lines:
		w = maxf(w, font().get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	w += 20.0
	var h := lines.size() * 17.0 + 10.0
	var top := body_rect(t)
	var x := clampf(top.get_center().x - w / 2.0, 4.0, W - w - 4.0)
	var y := maxf(4.0, top.position.y - h - 12.0)
	var r := Rect2(x, y, w, h)
	draw_rect(r, Color(0.067, 0.055, 0.047, 0.94))
	draw_rect(r, Color(1, 0.85, 0.4), false, 1.5)
	for i in lines.size():
		var col := Color(1, 0.85, 0.4) if i == 0 else (Color(0.62, 0.9, 0.55) if String(lines[i]).begins_with("Đột phá") else Color(0.93, 0.88, 0.8))
		draw_string(font(), Vector2(x + 10, y + 18 + i * 17), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _drag_unit_id() -> int:
	var dd = get_viewport().gui_get_drag_data()
	if typeof(dd) == TYPE_DICTIONARY and dd.has("unit"):
		return int(dd.unit)
	return -1


func _can_drop_data(at: Vector2, data) -> bool:
	drop_at = at
	drop_hover = {}
	if not can_edit() or typeof(data) != TYPE_DICTIONARY or not data.has("unit"):
		return false
	var did := int(data.unit)
	var tgt = merge_candidate(at, did) # thả lên thân người khác = hợp thành
	if tgt != null:
		drop_hover = {"mode": "merge", "id": tgt.id, "unit": did}
		return true
	if zone_rect().has_point(at):
		drop_hover = {"mode": "place", "pos": game.snap_pos(pos_from_x(at.x)), "row": depth_from_y(at.y), "unit": did}
		return true
	return false


func _drop_data(at: Vector2, data) -> void:
	if not _can_drop_data(at, data):
		return
	var h := drop_hover
	drop_hover = {}
	if h.mode == "merge":
		unit_merged.emit(int(h.id), int(h.unit))
	else:
		snd("drop")
		unit_placed.emit(int(h.unit), float(h.pos), float(h.row))


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END or what == NOTIFICATION_MOUSE_EXIT:
		drop_hover = {}
	if what == NOTIFICATION_MOUSE_EXIT:
		hover_at = Vector2(-9999, -9999)


# ---------------- helpers vẽ ----------------
func font() -> Font:
	return get_theme_default_font()


func ctext(s: String, c: Vector2, fs: int, col: Color, outline := true) -> void:
	if outline:
		draw_string_outline(font(), Vector2(c.x - 140, c.y), s, HORIZONTAL_ALIGNMENT_CENTER, 280, fs, maxi(4, fs / 4), Color(0, 0, 0, 0.85 * col.a))
	draw_string(font(), Vector2(c.x - 140, c.y), s, HORIZONTAL_ALIGNMENT_CENTER, 280, fs, col)


## Số sát thương (Lilita One): viền tối dày + bóng đổ để nổi trên nền cỏ/sprite; mới bật ra thì phóng to rồi thu về (life 0,9 → 0,75).
## Cỡ số theo loại (battle.add_num): khắc to nhất, bị khắc nhỏ, đệ tử bị đánh / hồi máu nhỏ hơn số đánh yêu.
const DAMAGE_SIZE := {"khac": 28, "": 22, "bi": 18, "hurt": 19, "heal": 19}


func _draw_damage_number(text: String, center: Vector2, color: Color, life := 0.0, size := 22) -> void:
	var width := DAMAGE_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var pop := 1.0 + clampf((life - 0.75) / 0.15, 0.0, 1.0) * 0.25
	draw_set_transform(Vector2(roundf(center.x), roundf(center.y)) + _shake_off, 0.0, Vector2(pop, pop))
	var origin := Vector2(-width / 2.0, 0.0)
	var shade := Color(0.06, 0.04, 0.03, color.a * 0.95)
	draw_string_outline(DAMAGE_FONT, origin + Vector2(0, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color(0, 0, 0, color.a * 0.5))
	draw_string_outline(DAMAGE_FONT, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, shade)
	draw_string(DAMAGE_FONT, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	draw_set_transform(_shake_off, 0.0, Vector2.ONE)


func _uses_damage_font(text: String) -> bool:
	var t := text.trim_prefix("+")
	return t.is_valid_float() and not t.containsn("e")


func bar(x: float, y: float, w: float, f: float, col: Color, h := 5.0) -> void:
	draw_rect(Rect2(x, y, w, h), Color(0, 0, 0, 0.65))
	draw_rect(Rect2(x, y, w * clampf(f, 0.0, 1.0), h), col)



func foot(c: Vector2, w: float, col: Color) -> void:
	draw_set_transform(c, 0.0, Vector2(1.0, 0.28))
	draw_circle(Vector2.ZERO, w / 2.0, Color(col, 0.6 * col.a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Đệ tử đang chọn: vòng ngoài dưới chân sáng lên theo nhịp + linh khí (hạt sáng màu linh căn) bốc lên từ vòng, mờ dần.
## Gọi hai lần quanh sprite: front = false vẽ vòng sáng + hạt nửa sau vòng (sau lưng), front = true vẽ hạt nửa trước.
## Chỉ hình ảnh, chạy theo clock của view (không đụng mô phỏng).
const SEL_MOTES := 18


func _draw_sel_aura(u, c: Vector2, s: float, alpha: float, front: bool) -> void:
	var el_col: Color = VK.EL_COLOR[u.el]
	var glow := el_col.lerp(Color(1.0, 0.95, 0.75), 0.45) # sáng hơn màu hành, ngả vàng
	var pulse := 0.5 + 0.5 * sin(clock * 4.0)
	var rx := 30.0 * s
	var ry_k := 0.3 # elip dẹt như bóng chân
	if not front:
		draw_set_transform(c + _shake_off, 0.0, Vector2(1.0, ry_k))
		# quầng sáng: nhiều vòng dày → mảnh, mờ → đậm
		for k in 3:
			var w: float = [14.0, 8.0, 3.0][k] * s
			var al: float = [0.18, 0.32, 0.95][k] * (0.7 + 0.3 * pulse) * alpha
			draw_arc(Vector2.ZERO, rx + 2.0 * s * pulse, 0, TAU, 48, Color(glow, al), w, true)
		# vòng sóng toả ra, lặp mỗi 1,2 s
		var wv := fposmod(clock / 1.2, 1.0)
		draw_arc(Vector2.ZERO, rx * (1.0 + 0.45 * wv), 0, TAU, 48, Color(glow, 0.6 * (1.0 - wv) * alpha), 2.0 * s, true)
	draw_set_transform(_shake_off, 0.0, Vector2.ONE)
	# linh khí: mỗi hạt có góc cố định trên vòng (góc vàng), bay lên theo chu kì riêng
	for i in SEL_MOTES:
		var ang := float(i) * 2.39996 + float(u.id)
		var is_front := sin(ang) > 0.0 # nửa dưới elip = gần người xem
		if is_front != front:
			continue
		var period := 1.6 + 0.5 * fposmod(float(i) * 0.37, 1.0)
		var ph := fposmod(clock / period + float(i) / SEL_MOTES, 1.0)
		var base := c + Vector2(cos(ang) * rx * 0.9, sin(ang) * rx * 0.9 * ry_k)
		var p := base + Vector2(sin(clock * 2.0 + float(i)) * 4.0 * s * ph, -ph * 78.0 * s)
		var fade := sin(ph * PI) * alpha
		var r := (3.4 - 1.6 * ph) * s
		draw_circle(p, r * 2.4, Color(glow, 0.45 * fade)) # quầng màu linh căn
		draw_circle(p, r, Color(glow.lightened(0.7), fade)) # lõi gần trắng


## Vẽ sprite (đáy giữa ở center_bottom). Có viền tối mảnh quanh bóng nhân vật để chibi áo sáng không chìm vào nền cỏ.
## Có sheet idle (VK.idle_anim) thì vẽ khung theo đồng hồ; phase lệch nhịp để các nhân vật cùng loại không thở đồng loạt.
## kind: "idle" chạy theo đồng hồ chung + phase; "walk" chạy theo `at` (đồng hồ bước riêng của yêu), thiếu sheet walk thì
## lùi về idle rồi ảnh tĩnh.
func sprite(path: String, center_bottom: Vector2, size: float, mod := Color.WHITE, rim_col := REALM_RIM[0], rim_w := SPRITE_RIM, phase := 0.0, kind := "idle", at := -1.0) -> void:
	var anim: Dictionary = VK.anim(path, kind)
	if anim.is_empty() and kind != "idle":
		anim = VK.anim(path, "idle")
		at = -1.0
	var t: Texture2D = anim.tex if not anim.is_empty() else VK.tex(path)
	if t == null:
		return
	var src := Rect2()
	var wide := size # khung sheet có thể rộng hơn cao (hiệu ứng lan ngang); chân luôn ở giữa ngang
	if not anim.is_empty():
		var f: int = posmod(int(floor((at if at >= 0.0 else clock + phase) * anim.fps)), anim.n)
		src = Rect2((f % anim.cols) * anim.w, (f / anim.cols) * anim.h, anim.w, anim.h)
		wide = size * anim.w / anim.h
	var r := Rect2(center_bottom.x - wide / 2.0, center_bottom.y - size, wide, size)
	if SPRITE_RIM > 0.0 and mod.a > 0.05:
		var rim := Color(rim_col, rim_col.a * mod.a)
		for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			_tex_draw(t, Rect2(r.position + o * rim_w, r.size), src, rim)
	_tex_draw(t, r, src, mod)


func _tex_draw(t: Texture2D, r: Rect2, src: Rect2, mod: Color) -> void:
	if src.has_area():
		draw_texture_rect_region(t, r, src, mod)
	else:
		draw_texture_rect(t, r, false, mod)


## Ảnh đệ tử theo cảnh giới: có file riêng cho Trúc Cơ / Kết Đan thì dùng, không thì dùng ảnh gốc của môn.
func unit_sprite(u) -> String:
	var base: String = VK.SECT[u.sect].sprite
	var rl: int = clampi(int(u.realm), 0, 2)
	if rl == 0:
		return base
	var alt: String = VK.chibi_path(base).get_basename() + REALM_SUFFIX[rl] + ".png"
	if not _realm_tex_cache.has(alt):
		_realm_tex_cache[alt] = ResourceLoader.exists(alt)
	return alt if _realm_tex_cache[alt] else base


## Vẽ đệ tử theo cảnh giới: hào quang phía sau (Kết Đan: quả đan vàng xoay chậm), vòng khí dưới chân (Trúc Cơ trở lên),
## rồi sprite riêng của cảnh giới, to hơn một chút, cùng viền tối mảnh như Luyện Khí.
func draw_unit_body(u, x: float, g: float, s: float, mod: Color) -> void:
	var rl: int = clampi(int(u.realm), 0, 2)
	var size: float = 88.0 * s * REALM_SCALE[rl]
	var a: float = mod.a
	if rl >= 1:
		var ring: Texture2D = VK.tex(AURA_TRUC_CO if rl == 1 else AURA_KET_DAN)
		if rl == 2 and ring != null:
			var pulse := 0.85 + 0.15 * sin(clock * 2.0 + float(u.id))
			var orb := size * 1.25 * pulse
			draw_set_transform(Vector2(x, g - size * 0.5) + _shake_off, clock * 0.4, Vector2.ONE)
			draw_texture_rect(ring, Rect2(-orb / 2.0, -orb / 2.0, orb, orb), false, Color(1, 1, 1, 0.45 * a)) # nhạt: đậm quá làm nhân vật trông mờ
			draw_set_transform(_shake_off, 0.0, Vector2.ONE)
		var foot_ring: Texture2D = VK.tex(AURA_TRUC_CO)
		if foot_ring != null:
			var fw := size * 0.95
			draw_set_transform(Vector2(x, g) + _shake_off, 0.0, Vector2(1.0, 0.5))
			draw_texture_rect(foot_ring, Rect2(-fw / 2.0, -fw / 2.0, fw, fw), false, Color(1, 0.86, 0.5, 0.85 * a) if rl == 2 else Color(1, 1, 1, 0.75 * a))
			draw_set_transform(_shake_off, 0.0, Vector2.ONE)
	sprite(unit_sprite(u), Vector2(x, g), size, mod, REALM_RIM[rl], REALM_RIM_W[rl], float(u.id) * 0.37)


# ---------------- draw ----------------
## Vẽ một lớp nền 1920×800: phóng đều cho vừa chiều cao khung, căn trái (cùng cách với nền một lớp), lệch ngang ox px.
## wrap = true: lớp lặp ngang liền mạch (mây trôi), vẽ nối 2 bản. Không lặp thì phần hở ở mép (khi lệch) được lấp
## bằng cột ảnh sát mép kéo ra — chỉ vài px, và brief yêu cầu 40px sát mép không có vật quan trọng.
## oy: dịch xuống (px màn hình) — các lớp trước lớp trời dịch BG_SHIFT_Y để hạ chân trời; đáy lớp bị khung cắt.
func _draw_layer(t: Texture2D, ox: float, wrap := false, oy := 0.0) -> void:
	var tw := float(t.get_width())
	var th := float(t.get_height())
	var s := H / th
	var dw := tw * s
	if wrap:
		var x0 := fposmod(ox, dw) - dw
		while x0 < W:
			draw_texture_rect(t, Rect2(x0, oy, dw, H), false)
			x0 += dw
		return
	# chỉ lấy phần ảnh lọt trong khung (cắt mép phải như nền một lớp)
	var sx := maxf(0.0, -ox / s)
	var sw := minf(tw - sx, (W - maxf(ox, 0.0)) / s)
	draw_texture_rect_region(t, Rect2(maxf(ox, 0.0), oy, sw * s, H), Rect2(sx, 0, sw, th))
	if ox > 0.0:
		draw_texture_rect_region(t, Rect2(0, oy, ox + 1.0, H), Rect2(0, 0, 1, th))
	var right := maxf(ox, 0.0) + sw * s
	if right < W:
		draw_texture_rect_region(t, Rect2(right - 1.0, oy, W - right + 1.0, H), Rect2(tw - 1.0, 0, 1, th))


## Dải đáy tối (trục vị trí hiện lên đây khi đang kéo) vẽ bằng code: lớp sân đã dịch xuống nên dải đáy trong ảnh bị đẩy ra ngoài khung.
func _draw_footer() -> void:
	var top := AXIS_Y - 12.0
	for i in 12:
		draw_rect(Rect2(0, top + i, W, 1), Color(0.11, 0.09, 0.075, (i + 1) / 12.0 * 0.9))
	draw_rect(Rect2(0, top + 12, W, H - top - 12), Color(0.11, 0.09, 0.075, 0.92))


## Các lớp nền đang có (theo VK.BG_LANE_LAYERS): [[Texture2D, lệch tối đa px, tốc độ trôi], ...]. Rỗng nếu thiếu lớp trời/sân.
func _bg_layers() -> Array:
	if VK.tex(VK.BG_LANE_SKY) == null or VK.tex(VK.BG_LANE_GROUND) == null:
		return []
	# chỉ có 2 lớp tách tự động (lớp trời chứa cả núi, chỗ sau cổng chỉ vá tạm) → cho lớp trời lệch tối đa PARALLAX_SPLIT_PX
	var split_only := VK.tex(VK.BG_LANE_MOUNTAINS_MID) == null
	var out := []
	for l in VK.BG_LANE_LAYERS:
		var t: Texture2D = VK.tex(l[0])
		if t == null:
			continue
		var amp: float = float(l[1]) * PARALLAX_PX
		if split_only and l[0] == VK.BG_LANE_SKY:
			amp = PARALLAX_SPLIT_PX
		out.append([t, amp, float(l[2])])
	return out


func _forest_background() -> Texture2D:
	if forest_map == VK.BG_DEFAULT_FOREST and ResourceLoader.exists(VK.BG_FOREST_MAPS.ink):
		forest_map = "ink" # nền thuỷ mặc đã có thì dùng thay rừng tre
	var path := String(VK.BG_FOREST_MAPS.get(forest_map, ""))
	return VK.tex(path) if not path.is_empty() else null


func _draw_forest_atmosphere() -> void:
	var mist := VK.tex(VK.BG_FOREST_MIST)
	if mist != null:
		_draw_forest_mist(mist, Vector2(288, 49), 42.0, 48.0, 23.0, 0.34, 5.0)
		_draw_forest_mist(mist, Vector2(396, 53), 80.0, 37.0, 26.0, 0.38, 10.0)
		_draw_forest_mist(mist, Vector2(459, 57), 117.0, 30.0, 15.0, 0.22, 14.0)
	var cranes := VK.tex(VK.BG_FOREST_CRANES)
	if cranes == null or forest_map == "ink": # tranh thuỷ mặc đã vẽ sẵn đàn hạc
		return
	var progress := fposmod(clock + 11.0, 38.0) / 38.0
	var flock := Vector2(lerpf(-108.0, W + 72.0, progress), 51.0 - sin(progress * PI) * 17.0)
	var frame_size := Vector2(cranes.get_width() / 4.0, cranes.get_height())
	for i in 3:
		var frame := int(fposmod(clock + i * 0.23, 0.68) / 0.17) % 4
		var at := flock + Vector2(54.0 - 27.0 * i, 10.0 * i)
		draw_texture_rect_region(cranes, Rect2(at, Vector2(28.0, 21.0)),
			Rect2(Vector2(frame_size.x * frame, 0), frame_size), Color(1, 1, 1, 0.92))


func _draw_forest_mist(texture: Texture2D, size: Vector2, y: float, period: float, delay: float, opacity: float, parallax: float) -> void:
	var phase := fposmod(clock + delay, period) / period
	var x := lerpf(-size.x - parallax, W + parallax, phase) - par.x * parallax
	draw_texture_rect(texture, Rect2(Vector2(x, y), size), false, Color(1, 1, 1, opacity))


func _draw() -> void:
	var off := Vector2.ZERO
	if shake > 0.0:
		off = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 7.0 * shake
	_shake_off = off
	draw_set_transform(off, 0.0, Vector2.ONE)
	var rect := Rect2(Vector2.ZERO, Vector2(W, H))
	draw_rect(rect, Color(0.08, 0.065, 0.055))
	var forest := _forest_background()
	var bg: Texture2D = VK.tex(VK.BG_LANE) if forest == null else null
	var layers := _bg_layers() if forest == null else []
	var bg_full := false
	if forest != null:
		bg_full = true
		draw_texture_rect(forest, rect, false)
		_draw_forest_atmosphere()
		_draw_footer()
	elif not layers.is_empty():
		# nhiều lớp, xa → gần; mỗi lớp lệch theo par (chuột + lắc nhẹ) nhân biên độ của lớp, mây trôi liên tục
		bg_full = true
		for i in layers.size():
			var l: Array = layers[i]
			var drift: float = l[2]
			# lớp đầu (trời, đục) giữ nguyên chỗ; các lớp sau dịch xuống để hạ chân trời
			_draw_layer(l[0], -par.x * float(l[1]) - clock * drift, drift > 0.0, 0.0 if i == 0 else BG_SHIFT_Y)
		_draw_footer()
	elif bg != null and float(bg.get_width()) / float(bg.get_height()) <= BG_FULL_MAX_ASPECT:
		# nền 3/4 vẽ sẵn cho sân 3 hàng (1920×800): phóng đều, căn trái, không kéo giãn — xem design/codex-asset-brief.md §9
		# (một ảnh duy nhất: dịch cả ảnh xuống, phần trời trên cùng lấp bằng hàng ảnh đầu tiên kéo ra)
		bg_full = true
		var fh := float(bg.get_height())
		var fw := minf(fh * W / H, float(bg.get_width()))
		draw_texture_rect_region(bg, Rect2(0, 0, W, BG_SHIFT_Y + 1.0), Rect2(0, 0, fw, 1))
		draw_texture_rect_region(bg, Rect2(0, BG_SHIFT_Y, W, H), Rect2(0, 0, fw, fh))
		_draw_footer()
	elif bg != null:
		var bh := float(bg.get_height())
		var sw := minf(bh * W / H, float(bg.get_width()))
		# cảnh (cổng, núi): giữ tỉ lệ gần như cũ
		draw_texture_rect_region(bg, Rect2(0, 0, W, GROUND_TOP), Rect2(0, bh * BG_SCENE[0], sw, bh * (BG_SCENE[1] - BG_SCENE[0])))
		# mặt sân (cỏ + đường đá): kéo giãn để đủ chỗ cho 3 hàng
		draw_texture_rect_region(bg, Rect2(0, GROUND_TOP, W, H - GROUND_TOP), Rect2(0, bh * BG_GROUND[0], sw, bh * (BG_GROUND[1] - BG_GROUND[0])))
	draw_rect(Rect2(0, 0, W, H), Color(0.067, 0.055, 0.047, 0.2))
	# đổ bóng nhẹ chân tường để mặt sân và cảnh liền nhau (chỉ cần khi ghép 2 dải ảnh cũ)
	for i in (0 if bg_full else 8):
		draw_rect(Rect2(0, GROUND_TOP - 4 + i * 3, W, 3), Color(0.067, 0.055, 0.047, 0.18 * (1.0 - i / 8.0)))
	# trục vị trí 0–10: chỉ hiện khi đang kéo đệ tử (để đặt cho chuẩn); bình thường sân sạch
	if game != null and battle == null and get_viewport().gui_is_dragging():
		draw_line(Vector2(xp(0), AXIS_Y), Vector2(xp(10), AXIS_Y), Color(0.9, 0.85, 0.75, 0.25))
		for p in range(0, 11, 2):
			ctext(str(p), Vector2(xp(p), AXIS_Y + 14), 10, Color(0.9, 0.85, 0.75, 0.7))
	if game != null:
		if battle == null:
			_draw_prep()
		else:
			_draw_battle()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_banner()
	_draw_hover_tip()


## Tooltip chỉ số + cảnh giới khi rê chuột lên đệ tử (chuẩn bị lẫn trong trận); ẩn khi đang kéo.
func _draw_hover_tip() -> void:
	if game == null or get_viewport().gui_is_dragging():
		return
	var lines: Array = []
	var anchor := Vector2.ZERO
	if battle != null:
		var f = battle_unit_at(hover_at)
		if f == null:
			return
		lines = PlayUI.unit_tip(game, f.u, f)
		anchor = Vector2(xp(f.pos) + 30 * sc(f.row), gy(f.row) - 90 * sc(f.row))
	else:
		var u = unit_at(hover_at)
		if u == null:
			return
		lines = PlayUI.unit_tip(game, u)
		anchor = Vector2(xp(u.pos) + 30 * sc(u.row), gy(u.row) - 90 * sc(u.row))
	for i in lines.size():
		for k in TIP_GLYPH:
			lines[i] = String(lines[i]).replace(k, TIP_GLYPH[k])
	var fnt := font()
	var sizes := [14, 12, 12, 12]
	var w := 0.0
	for i in lines.size():
		w = maxf(w, fnt.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, sizes[i]).x)
	var pad := 8.0
	var lh := 17.0
	var box := Rect2(anchor, Vector2(w + pad * 2, lh * lines.size() + pad * 2 - 2))
	# giữ trong khung sân: tràn phải thì lật sang trái người
	if box.end.x > W - 4:
		box.position.x = anchor.x - 60 * sc(1.0) - box.size.x
	box.position.x = clampf(box.position.x, 4, W - 4 - box.size.x)
	box.position.y = clampf(box.position.y, 4, H - 4 - box.size.y)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.065, 0.055, 0.92)
	sb.border_color = Color(GOLD, 0.8)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	draw_style_box(sb, box)
	for i in lines.size():
		var col: Color = GOLD if i == 0 else (Color(0.93, 0.88, 0.8) if i == 1 else Color(0.85, 0.82, 0.76))
		_draw_tip_line(fnt, box.position + Vector2(pad, pad + 13 + lh * i), lines[i], sizes[i], col)


## Ký tự icon trong tooltip: ⚔ ⚡ không có glyph trong font → thay bằng † » (cùng bộ với panel Nhân vật).
const TIP_GLYPH := {"⚔": "†", "⚡": "»"}
## Màu icon chỉ số (khớp STAT_ICON của ui_play.gd).
const TIP_ICON_COL := {
	"♥": Color("#ff6b6b"), # máu
	"†": Color("#ffb347"), # công
	"»": Color("#6cc4ff"), # tốc đánh
	"➶": Color("#4fd6c0"), # tầm
	"✚": Color("#7ee07e"), # hồi máu
}


## Vẽ một dòng tooltip, icon chỉ số tô màu riêng, phần chữ còn lại màu col.
func _draw_tip_line(fnt: Font, at: Vector2, text: String, fs: int, col: Color) -> void:
	var run := ""
	var x := at.x
	for ch in text:
		if TIP_ICON_COL.has(ch):
			if run != "":
				draw_string(fnt, Vector2(x, at.y), run, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
				x += fnt.get_string_size(run, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				run = ""
			draw_string(fnt, Vector2(x, at.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, TIP_ICON_COL[ch])
			x += fnt.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		else:
			run += ch
	if run != "":
		draw_string(fnt, Vector2(x, at.y), run, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _draw_banner() -> void:
	if banner_t <= 0.0 or banner_text == "":
		return
	var p := 1.0 - banner_t / banner_max
	var a := clampf(minf(p * 6.0, banner_t * 3.0), 0.0, 1.0)
	var s := 1.0 + (1.0 - clampf(p * 5.0, 0.0, 1.0)) * 0.6
	draw_rect(Rect2(0, H / 2.0 - 46, W, 80), Color(0, 0, 0, 0.45 * a))
	draw_set_transform(Vector2(W / 2.0, H / 2.0), 0.0, Vector2(s, s))
	draw_string_outline(font(), Vector2(-400, 14), banner_text, HORIZONTAL_ALIGNMENT_CENTER, 800, 42, 10, Color(0, 0, 0, 0.8 * a))
	draw_string(font(), Vector2(-400, 14), banner_text, HORIZONTAL_ALIGNMENT_CENTER, 800, 42, Color(banner_col, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _realm_pips(c: Vector2, u) -> void:
	for i in int(u.realm):
		var p := c + Vector2((i - (u.realm - 1) / 2.0) * 12.0, 0)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -5), p + Vector2(5, 0), p + Vector2(0, 5), p + Vector2(-5, 0)]), GOLD)


func _draw_unit_prep(u, x: float, row: float, alpha := 1.0, selected := false) -> void:
	var s := sc(row)
	var g := gy(row)
	var bob := sin(clock * 2.2 + float(u.id)) * 1.5
	foot(Vector2(x, g), 48 * s, Color(VK.EL_COLOR[u.el], alpha))
	if selected:
		_draw_sel_aura(u, Vector2(x, g), s, alpha, false)
	draw_unit_body(u, x, g + bob, s, haze(row, Color(1, 1, 1, alpha)))
	if selected:
		_draw_sel_aura(u, Vector2(x, g), s, alpha, true)
	_realm_pips(Vector2(x, g - 94 * s * REALM_SCALE[clampi(int(u.realm), 0, 2)]), u)
	if int(u.realm) == 0 and int(u.pts) > 1:
		ctext("tầng %d" % int(u.pts), Vector2(x, g - 90 * s), 10, Color(0.93, 0.88, 0.8, alpha))
	if u.pending:
		ctext("!", Vector2(x + 24 * s, g - 78 * s), 20, Color(1, 0.85, 0.4, alpha))
	if selected:
		ctext(VK.SECT[u.sect].name, Vector2(x, g + 16), 11, Color(1, 1, 1, alpha))


func _draw_prep() -> void:
	var dragging := get_viewport().gui_is_dragging()
	var z := zone_rect()
	var pulse := 0.5 + 0.5 * sin(clock * 5.0)
	if dragging:
		draw_rect(z, Color(GOLD, 0.2 + 0.08 * pulse)) # mặt sân sáng nên cần đậm hơn mới thấy vùng xếp quân
		draw_dashed_line(Vector2(z.end.x, z.position.y), Vector2(z.end.x, z.end.y), Color(GOLD, 0.8), 2.0, 8.0)
		ctext("giữa sân", Vector2(z.end.x, z.position.y - 4), 10, Color(GOLD, 0.9))
	var f: Array = game.on_field()
	if f.is_empty() and not dragging:
		var stroke := VK.tex("res://assets/ui/brush_stroke.png")
		if stroke != null:
			# kiểu thuỷ mặc: chữ mực trên nền đất, nét cọ gạch dưới
			var hc := z.get_center()
			draw_texture_rect(stroke, Rect2(hc.x - 105, hc.y + 2, 230, 14), false, Color(1, 1, 1, 0.7))
			ctext("Bấm Chiêu mộ để nhận đệ tử", hc, 15, Color(0.2, 0.15, 0.11), false)
		else:
			ctext("Bấm Chiêu mộ để nhận đệ tử", z.get_center(), 13, Color(0.93, 0.88, 0.8))
	var drag_id := _drag_unit_id() if dragging else -1
	# vẽ theo độ sâu, kể cả bóng mờ nơi sẽ thả
	var items: Array = []
	for u in f:
		items.append([float(u.row), u, false])
	if dragging and drop_hover.get("mode", "") == "place":
		var du = game.get_unit(drag_id)
		if du != null:
			items.append([float(drop_hover.row), du, true])
	items.sort_custom(func(a, b): return a[0] < b[0])
	for it in items:
		var u = it[1]
		var d: float = it[0]
		if it[2]:
			var gx := xp(float(drop_hover.pos))
			_draw_unit_prep(u, gx, d, 0.55, false)
			ctext("vị trí %.2f" % float(drop_hover.pos), Vector2(gx, gy(d) + 16), 10, GOLD)
			continue
		var a: float = (0.45 if dragging and u.id == drag_id else 1.0) * summon_fx.reveal(u.id)
		if a <= 0.0:
			continue # chưa tới lượt triệu hồi
		var merge_tgt: bool = drop_hover.get("mode", "") == "merge" and int(drop_hover.get("id", -1)) == u.id
		if merge_tgt:
			_draw_merge_outline(u, drag_id, pulse) # viền sáng: người sẽ được hợp
		_draw_unit_prep(u, xp(u.pos), d, a, game.sel == u.id or merge_tgt)
	# bảng xem trước của người sắp hợp
	if dragging and drag_id >= 0:
		if drop_hover.get("mode", "") == "merge":
			var t = game.get_unit(int(drop_hover.id))
			if t != null:
				_draw_merge_preview(t, Game.merge_preview_lines(game.merge_preview(t.id, drag_id)))


## Viền sáng quanh đệ tử sắp được hợp khi đang kéo: vàng = cùng môn (thừa kế bị động), lam = khác môn (cộng tu vi, học bị động kế thừa: chỉ hiệu ứng).
const MERGE_SAME_COL := Color(1.0, 0.82, 0.3)
const MERGE_CROSS_COL := Color(0.45, 0.78, 1.0)


func _draw_merge_outline(u, drag_id: int, pulse: float) -> void:
	var du = game.get_unit(drag_id)
	var col: Color = MERGE_SAME_COL if du != null and du.sect == u.sect else MERGE_CROSS_COL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(col, 0.14 + 0.08 * pulse)
	sb.border_color = Color(col, 0.75 + 0.25 * pulse)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(col, 0.45)
	sb.shadow_size = 8
	draw_style_box(sb, body_rect(u).grow(6))


func _lunge(t: float, dir: float, amt: float) -> float:
	if t <= 0.0:
		return 0.0
	var p := 1.0 - t / 0.28
	return sin(p * PI) * amt * dir


func _draw_battle() -> void:
	var alpha := clampf(acc / 0.1, 0.0, 1.0) if battle.over == "" else 1.0
	# Sát thương cận chiến và hiệu ứng dùng vị trí ở bước vừa xử lý.
	if battle.n == claw_tick:
		alpha = 1.0
	# vẽ theo độ sâu (xa → gần) để có chiều sâu
	var items: Array = []
	for u in battle.units:
		items.append([float(u.row), 0, u])
	for e in battle.enemies:
		if not e.alive and e.death_t <= 0.0:
			continue
		items.append([_enemy_depth(e, alpha), 1, e])
	items.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	for it in items:
		if it[1] == 0:
			_draw_battle_unit(it[2], alpha)
		else:
			_draw_enemy(it[2], alpha)
	for v in battle.vfx:
		_draw_vfx(v)
	for f in battle.fx:
		var r: float = float(f.get("row", 1.0))
		var on_u: bool = f.get("on_unit", false)
		var p := Vector2(xp(f.pos) + f.jx, (gy(r) - 96 * sc(r) if on_u else gy(r) - 64 * sc(r)) + f.dy)
		var color := Color(f.col, clampf(f.life * 1.6, 0.0, 1.0))
		if _uses_damage_font(f.text):
			_draw_damage_number(f.text, p, color, float(f.life), DAMAGE_SIZE.get(f.get("kind", ""), 22))
		else:
			ctext(f.text, p, 16 if f.big else 13, color)


func _draw_battle_unit(u, alpha := 1.0) -> void:
	if not u.alive:
		return # bị hạ: biến mất hẳn (cả bóng, vòng hành, thanh máu); hiệu ứng unit_die đã phát lúc gục
	# nội suy giữa hai bước mô phỏng: đệ tử giờ chạy trên sân
	var d: float = lerpf(float(u.get("prev_row", u.row)), float(u.row), alpha)
	var s := sc(d)
	var g := gy(d)
	var a := 1.0 if u.alive else 0.35
	var base_x := xp(lerpf(float(u.get("prev_pos", u.pos)), float(u.pos), alpha))
	var melee: bool = u.sect == "the"
	var cx := base_x + _lunge(u.atk_t, 1.0, 18.0 if melee else -5.0)
	var by := g + (sin(clock * 2.4 + u.ord) * 1.5 if u.alive else 6.0)
	var rs: float = REALM_SCALE[clampi(int(u.u.realm), 0, 2)]
	bar(base_x - 26 * s, g - 98 * s * rs, 52 * s, u.hp / u.max_hp, Color(0.44, 0.81, 0.54), 5.0)
	foot(Vector2(cx, g), 48 * s, VK.EL_COLOR[u.el])
	var picked: bool = game != null and game.sel == u.u.id
	if picked:
		_draw_sel_aura(u.u, Vector2(cx, g), s, a, false)
	var mod := Color(1, 1, 1, a)
	if not u.alive:
		mod = Color(0.5, 0.5, 0.5, 0.4)
	elif u.hit_t > 0.0:
		mod = Color(1.6, 1.2, 1.2, a)
	draw_unit_body(u.u, cx, by, s, haze(d, mod))
	if picked:
		_draw_sel_aura(u.u, Vector2(cx, g), s, a, true)
	if u.inv_t > 0.0:
		draw_arc(Vector2(cx, by - 44 * s), 44 * s + sin(clock * 12.0) * 2.0, 0, TAU, 40, Color(1, 0.84, 0.42), 3.0)


## Thời điểm trong sheet walk: dừng thì đứng ở khung 0, đang đi thì lệch pha theo e.ord để bầy yêu không bước đều tăm tắp.
func _walk_at(e) -> float:
	var t := float(_walk_t.get(e.ord, 0.0))
	return t + float(e.ord) * 0.29 if t > 0.0 else 0.0


func _enemy_moving(e) -> bool:
	return e.alive and e.stun_t <= 0.0 and absf(e.pos - e.prev_pos) > 0.0001


func _enemy_depth(e, alpha: float) -> float:
	return lerpf(e.prev_row, e.row, alpha) if e.alive else e.row


func _draw_enemy(e, alpha: float) -> void:
	var d = VK.ENEMY[e.type]
	var pos: float = lerpf(e.prev_pos, e.pos, alpha) if e.alive else e.pos
	var depth := _enemy_depth(e, alpha)
	var s := sc(depth)
	var sz: float = float(d.size) * s
	var cx := ex(pos) + _lunge(e.atk_t, -1.0, 14.0)
	var by := gy(depth)
	if VK.anim(VK.enemy_tex(e.type), "walk").is_empty() and _enemy_moving(e): # chưa có sheet walk: nảy tay như cũ
		by -= absf(sin(clock * 7.0 + e.ord)) * 2.5
	var mod := Color.WHITE
	if not e.alive:
		var dp: float = e.death_t / 0.6
		mod = Color(1.6, 0.6, 0.5, dp)
		by += (1.0 - dp) * 12.0
		sz *= 0.8 + 0.2 * dp
	elif e.stun_t > 0.0:
		mod = Color(1.4, 1.3, 0.7)
	elif e.slow_t > 0.0:
		mod = Color(0.75, 0.95, 1.4)
	if e.alive and e.hit_t > 0.0:
		mod = Color(1.8, 1.5, 1.5)
	foot(Vector2(cx, by - 2), sz * 0.62, Color(VK.EL_COLOR[e.el], mod.a))
	if e.get("shell_t", 0.0) > 0.0: # Huyền Giáp
		draw_arc(Vector2(cx, by - sz * 0.45), sz * 0.5 + sin(clock * 8.0) * 3.0, 0, TAU, 48, Color(0.5, 0.83, 1.0, 0.8), 4.0)
	sprite(VK.enemy_tex(e.type), Vector2(cx, by), sz, haze(depth, mod), REALM_RIM[0], SPRITE_RIM, float(e.get("ord", 0)) * 0.53,
		"walk", _walk_at(e))
	if e.alive:
		bar(cx - sz * 0.3, by - sz - 4, sz * 0.6, e.hp / e.max_hp, Color(0.94, 0.48, 0.42), 4.0)
		if e.stun_t > 0.0:
			for k in 3:
				var ang := clock * 5.0 + k * TAU / 3.0
				draw_circle(Vector2(cx + cos(ang) * 14.0, by - sz - 12 + sin(ang) * 4.0), 3.0, Color(1, 0.84, 0.42))


func _draw_vfx(v) -> void:
	if v.get("px", false):
		return
	var p: float = 1.0 - v.life / v.max # tiến độ 0→1
	var a: float = clampf(v.life / v.max * 1.5, 0.0, 1.0)
	var col: Color = v.col
	var fr: float = float(v.get("fr", 1.0))
	var tr: float = float(v.get("tr", 1.0))
	match v.kind:
		"kiem", "dan":
			var s := Vector2(ux(v.from) + 18, uy(fr) - 10)
			var t := Vector2(ex(v.to) - 10, ey(tr))
			var hp: float = clampf(p / 0.6, 0.0, 1.0)
			var head := s.lerp(t, hp)
			var tail := s.lerp(t, maxf(0.0, hp - 0.35))
			draw_line(tail, head, Color(col, 0.35 * a), 9.0, true)
			draw_line(tail, head, Color(1, 1, 1, a), 2.5, true)
			if p > 0.55:
				var sp := (p - 0.55) / 0.45
				draw_arc(t, 18 + sp * 10, -2.4, -0.2, 16, Color(1, 1, 1, a), 3.0, true)
		"loi":
			if p < 0.7:
				var s := Vector2(ux(v.from) + 10, uy(fr) - 30)
				var t := Vector2(ex(v.to), ey(tr))
				var pts := PackedVector2Array([s])
				for i in range(1, 6):
					pts.append(s.lerp(t, float(i) / 6) + Vector2(randf_range(-6, 6), randf_range(-12, 12)))
				pts.append(t)
				draw_polyline(pts, Color(col, 0.5 * a), 7.0, true)
				draw_polyline(pts, Color(1, 1, 0.85, a), 2.0, true)
				draw_circle(t, 10 * (1.0 - p), Color(1, 1, 0.8, 0.6 * a))
		"the":
			if p > 0.35:
				var t := Vector2(ex(v.to) - 14, ey(tr))
				var rp := (p - 0.35) / 0.65
				draw_arc(t, 8 + rp * 22, 0, TAU, 24, Color(1, 0.9, 0.6, a), 4.0 * (1.0 - rp) + 1.0, true)
				for i in 6:
					var ang := i * TAU / 6.0 + 0.3
					draw_line(t + Vector2(cos(ang), sin(ang)) * (10 + rp * 10), t + Vector2(cos(ang), sin(ang)) * (16 + rp * 18), Color(1, 0.95, 0.7, a), 2.0, true)
		"heal":
			var t := Vector2(ux(v.to), uy(tr))
			for i in 5:
				var x := t.x + (i - 2) * 9.0 + sin(p * 6.0 + i) * 3.0
				var y := t.y + 20 - p * 50 - i * 6
				draw_circle(Vector2(x, y), 3.5, Color(col, a))
				draw_line(Vector2(x - 4, y), Vector2(x + 4, y), Color(1, 1, 1, a), 1.5)
				draw_line(Vector2(x, y - 4), Vector2(x, y + 4), Color(1, 1, 1, a), 1.5)
			draw_line(Vector2(ux(v.from), uy(fr) - 10), t + Vector2(0, -10), Color(col, 0.25 * a), 3.0, true)
		"claw":
			var t := Vector2(ux(v.to) + 16, uy(tr))
			var ln := 26.0 * clampf(p * 2.5, 0.0, 1.0)
			for i in 3:
				var o := Vector2(i * 7.0 - 7.0, i * -3.0)
				draw_line(t + o + Vector2(10, -14), t + o + Vector2(10 - ln * 0.5, -14 + ln), Color(1, 0.35, 0.3, a), 3.0, true)
		"van_kiem":
			var t := Vector2(ex(v.to), ey(tr))
			for i in 4:
				var sx := t.x + (i - 1.5) * 12.0
				var fall := clampf(p * 1.4 - i * 0.08, 0.0, 1.0)
				var top := Vector2(sx - 30, -20).lerp(t + Vector2((i - 1.5) * 6.0, 0), fall)
				draw_line(top - Vector2(-12, -34).normalized() * 30, top, Color(col, 0.4 * a), 7.0, true)
				draw_line(top - Vector2(-12, -34).normalized() * 30, top, Color(1, 1, 1, a), 2.0, true)
		"thien_loi":
			var t := Vector2(ex(v.to), ey(tr) + 10)
			if p < 0.5:
				var pts := PackedVector2Array([Vector2(t.x + randf_range(-20, 20), 0)])
				for i in range(1, 7):
					pts.append(Vector2(t.x + randf_range(-16, 16), t.y * i / 7.0))
				pts.append(t)
				draw_polyline(pts, Color(1, 0.95, 0.6, 0.5 * a), 10.0, true)
				draw_polyline(pts, Color(1, 1, 1, a), 3.0, true)
				draw_rect(Rect2(0, 0, W, H), Color(1, 1, 0.9, 0.12 * (1.0 - p * 2.0)))
		"enemy_die":
			var t := Vector2(ex(v.to), ey(tr))
			draw_arc(t, 6 + p * 34, 0, TAU, 28, Color(0.95, 0.85, 0.7, a * 0.8), 3.0 * (1.0 - p) + 0.5, true)
			for i in 8:
				var ang := i * TAU / 8.0
				draw_circle(t + Vector2(cos(ang), sin(ang)) * (10 + p * 30), 4.0 * (1.0 - p) + 0.5, Color(0.15, 0.12, 0.1, a))
		"unit_die":
			var t := Vector2(ux(v.to), uy(tr))
			for i in 6:
				var ang := i * TAU / 6.0
				draw_circle(t + Vector2(cos(ang), sin(ang) - 0.6) * (8 + p * 26), 7.0 * (1.0 - p) + 1.0, Color(0.6, 0.6, 0.6, 0.5 * a))
		"leak":
			draw_rect(Rect2(0, gy(tr) - 60, 150, 70), Color(col, 0.45 * a))
		"act_the":
			var c := Vector2(ux(v.from), gy(fr))
			draw_set_transform(c, 0.0, Vector2(1.0, 0.45))
			for k in 2:
				var rr := 20.0 + p * 1.5 * 76.0 * (1.0 - k * 0.3)
				draw_arc(Vector2.ZERO, rr, 0, TAU, 48, Color(1, 0.85, 0.5, a * (1.0 - k * 0.4)), 6.0 * (1.0 - p) + 1.0, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			for i in 8:
				var ang := -PI + i * PI / 7.0
				var rd := 20.0 + p * 70.0
				draw_circle(c + Vector2(cos(ang) * rd, sin(ang) * rd * 0.5 - p * 20.0), 4.0 * (1.0 - p) + 1.0, Color(0.6, 0.5, 0.35, a))
		"act_kiem":
			var t := Vector2(ex(v.to), ey(tr))
			var fp := clampf(p / 0.7, 0.0, 1.0)
			var start := Vector2(ux(v.from), uy(fr) - 80)
			var mid := Vector2((start.x + t.x) / 2.0, 20.0)
			var q := start.lerp(mid, fp).lerp(mid.lerp(t, fp), fp)
			var dir := (mid.lerp(t, fp) - start.lerp(mid, fp)).normalized()
			draw_line(q - dir * 46, q, Color(col, 0.4 * a), 12.0, true)
			draw_line(q - dir * 46, q, Color(1, 1, 1, a), 3.0, true)
			draw_circle(q, 5.0, Color(1, 1, 1, a))
			if p > 0.7:
				var sp := (p - 0.7) / 0.3
				draw_arc(t, 14 + sp * 30, 0, TAU, 32, Color(1, 1, 1, a), 4.0 * (1.0 - sp) + 1.0, true)
		"act_loi":
			var t := Vector2(ex(v.to), ey(tr))
			if p < 0.6:
				var pts := PackedVector2Array([Vector2(t.x + randf_range(-30, 30), 0)])
				for i in range(1, 6):
					pts.append(Vector2(t.x + randf_range(-14, 14), t.y * i / 6.0))
				pts.append(t)
				draw_polyline(pts, Color(0.6, 0.8, 1.0, 0.5 * a), 9.0, true)
				draw_polyline(pts, Color(1, 1, 1, a), 2.5, true)
			draw_arc(t, 12 + p * 22, 0, TAU, 24, Color(0.6, 0.85, 1.0, a), 3.0, true)
		"act_dan":
			var c := Vector2(ux(v.from), uy(fr))
			draw_circle(c, 20 + p * 260, Color(0.5, 0.95, 0.75, 0.12 * a))
			draw_arc(c, 20 + p * 260, 0, TAU, 64, Color(0.6, 1.0, 0.8, 0.6 * a), 3.0, true)
