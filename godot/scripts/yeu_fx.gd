extends Node2D
## Kĩ năng yêu thú — port output/Yeu-Thu-v3.zip (mục 10–17: Tự Bạo, Hồi Phục, Huyết Trảo, Huyết Lang Quang, Vĩ Phong Quét,
## Cửu Vĩ Hiệu Lệnh, Địa Chấn, Huyền Giáp — Huyết Lang Quang thay bằng Huyet-Lang-Quang-v5) và đánh thường 9 loài (mục 01–09, vfx claw / enemy_bolt: mục s = 100 + loài,
## vệt trúng shader yeu_impact + dải khí + đá vụn). Chỉ hình ảnh, đọc battle.vfx / trạng thái yêu, không đổi sim.
## Mỗi chiêu đang chạy thành một mục {s, u, k, a, f, b, …}: s = mã chiêu demo (9..16), u = giây demo so với lúc trúng
## (âm = tụ lực), k = px sân / px demo, a/f/b = tâm thân / chân người ra chiêu / đích trong toạ độ demo (= px sân / k).
## Nút này nằm trong lớp battle_view._atk_sh (theo camera), vật liệu yeu_qi (hoà cộng) cho dải khí vẽ ở _draw; lớp hồn khí
## yeu_spirit là ColorRect con (vẽ trên dải). Đá văng (hoà thường) battle_view gọi draw_rubble() trên canvas của nó.

const SPIRIT := "res://assets/fx/shader/yeu_spirit.gdshader"
const IMPACT := "res://assets/fx/shader/yeu_impact.gdshader"
## Huyết Trảo v3 (output/Huyet-Trao-v3.zip): ba vệt móng shader yeu_claw (quad 520×460 px demo quanh đích).
const CLAW := "res://assets/fx/shader/yeu_claw.gdshader"
## Địa Chấn v3 (output/Dia-Chan-v3.zip): đất nứt yeu_fault (quad 960×340 px demo, chỗ dậm ở 0,75 ngang), đá nhô, sóng nứt.
const FAULT := "res://assets/fx/shader/yeu_fault.gdshader"
## Huyết Lang Quang v5 (output/Huyet-Lang-Quang-v5.zip): lõi + luồng phóng yeu_blood (quad động quanh miệng, demo 980×424),
## đốm linh khí tụ về miệng yeu_mote (hoà cộng), quầng đỏ sàn, tia dọc luồng + văng ở đích + tia lửa sát đất ở _draw.
const BLOOD := "res://assets/fx/shader/yeu_blood.gdshader"
const MOTE := "res://assets/fx/shader/yeu_mote.gdshader"
## Tốc độ đầu luồng (px demo / giây).
const BEAM_SPEED := 11400.0
const BEAM_HALF0 := 0.6 # nửa bề rộng (độ sâu) ứng với cỡ luồng gốc của demo; hình phóng theo Battle.BEAM_HALF
## Chỗ dậm (demo STAMP 720,422) so với chân Huyền Quy (demo 810,420): trước mặt rùa 90 px demo.
const STAMP_OFF := Vector2(-90, 2)
## Nhịp sóng nứt lan theo khoảng cách (giây / px demo).
const QUAKE_LAG := 0.00069
## Đánh thường: loài → mã demo (0..8) hoặc mã riêng 9 Song Ảnh Trảo / 10 Triền Ti / 11 U Hỏa / 12 Độc Nha,
## màu, rộng khung bite demo; 3 Hắc Nha / 5 Yêu Vu / 10 / 11 bắn xa, 2 / 8 nặng (rung đất).
const ATK := {"lang": 0, "ho": 1, "quy": 2, "nha": 3, "thi": 4, "vu": 5, "lang_vuong": 6, "ho_vuong": 7, "huyen_quy": 8,
	"bang_lang": 0, "hoa_ho": 0, "ngoc_quy": 0, "tu_lang": 0, "kim_ho": 0, "anh_bao": 9, "chu_mau": 10, "u_minh_loc": 11, "nhen_con": 12}
const ATK_COL := [Color("ff5932"), Color("35efcf"), Color("ffab38"), Color("9951ff"), Color("ed5322"), Color("8cff39"),
	Color("ff1645"), Color("46ffd9"), Color("ffbc43"),
	Color("c9d4ea"), Color("d9c2ff"), Color("35e6c8"), Color("b45cff")]
const ATK_W := [180.0, 221.0, 216.0, 166.0, 153.0, 164.0, 257.0, 253.0, 269.0, 190.0, 200.0, 210.0, 150.0]
const SH_KIND := [0, 1, 2, 5, 4, 5, 6, 7, 8, 4, 5, 5, 0] # mã đòn → kiểu trong yeu_impact.gdshader; mọi đòn xa là viên khí tròn không đuôi (5)
const RANGED := [3, 5, 10, 11]
## Điểm phát so với chân yêu (px demo, khung ATK_W): mỏ, gậy, miệng nhện, giữa hai sừng.
const MUZZLE := {3: Vector2(-92, -92), 5: Vector2(-83, -124), 10: Vector2(-52, -84), 11: Vector2(-38, -172)}
const QI := "res://assets/fx/shader/yeu_qi.gdshader"
const COL := {9: Color("ff6112"), 10: Color("33ff90"), 11: Color("ff123c"), 12: Color("ff194d"), 13: Color("42ffcc"),
	14: Color("53ffe2"), 15: Color("ff9620"), 16: Color("3daaff")}
## Khung lớp hồn khí (px demo) theo chiêu; tâm khung như demo special_update.
const EXTENT := {9: Vector2(596, 570), 10: Vector2(220, 300), 11: Vector2(430, 430), 12: Vector2(923, 381),
	13: Vector2(712, 354), 14: Vector2(612, 580), 15: Vector2(1090, 540), 16: Vector2(465, 421)}
## Chiều rộng khung bite trong demo theo loài (để quy px demo ra px sân theo cỡ yêu thật).
const DEMO_W := {"lang_vuong": 264.0, "ho_vuong": 260.0, "huyen_quy": 268.0, "thi": 158.0, "vu": 167.0}
## Thời lượng hiển thị kéo dài (chỉ để vẽ) cho chiêu sim ghi ngắn.
const EXT_LIFE := {"thi_boom": 0.9, "vu_heal": 0.9, "claw": 0.65, "enemy_bolt": 0.8, "dia_chan": 3.0} # dia_chan: vết cháy đất nứt tắt hẳn ở ~2,9 s

var view
var items: Array = []
var _veils: Array = []
var _spirit: Shader
var _imps: Array = [] # ColorRect vệt trúng đánh thường (yeu_impact)
var _impact: Shader
var _claws: Array = [] # ColorRect vệt móng Huyết Trảo (yeu_claw)
var _claw_sh: Shader
var _fault_vp: SubViewport = null # đất nứt Địa Chấn: render ở SubViewport, battle_view vẽ ở lớp sàn (dưới nhân vật)
var _fault_rect: ColorRect = null
var _bloods: Array = [] # ColorRect lõi + luồng Huyết Lang Quang (yeu_blood)
var _blood_sh: Shader
var _motes: Node2D = null # đốm linh khí tụ khí Huyết Lang Quang (yeu_mote)


func setup(v) -> void:
	view = v
	var qs: Shader = load(QI)
	if qs != null:
		var m := ShaderMaterial.new()
		m.shader = qs
		material = m
	_spirit = load(SPIRIT)
	_impact = load(IMPACT)
	_claw_sh = load(CLAW)
	_blood_sh = load(BLOOD)
	var ms: Shader = load(MOTE)
	if ms != null:
		_motes = Node2D.new()
		var mm := ShaderMaterial.new()
		mm.shader = ms
		_motes.material = mm
		_motes.draw.connect(_draw_motes)
		add_child(_motes)


## Giây demo (0 = lúc trúng) của một vfx kĩ năng yêu, NAN nếu không phải.
static func u_of(v) -> float:
	var age: float = float(v.max) - float(v.life)
	match String(v.kind):
		"thi_boom", "dia_chan", "huyen_giap", "lang_beam":
			return age
		"vu_heal":
			return age - 0.2
		"huyet_trao":
			return age - 0.1
		"vi_phong":
			return age - 0.25
		"ho_hieu_lenh":
			return age - 0.7
		"claw": # đòn trúng lúc sim ghi vfx: bắt đầu từ lúc vuốt vươn tới
			return age - 0.1
		"enemy_bolt": # viên khí bay ~0,25 s rồi trúng
			return age - 0.25
	return NAN


## Tư thế thân boss theo output/Boss-Motion-v2 (boss.gd sample, mục 11–16): [lệch x px demo (âm = lao về trái), nhấc y px demo,
## xoay rad, khung bite 0..3 hoặc −1, effort (lực ra đòn cho shader boss_motion; âm = thu cổ vào mai)]. u = giây demo so lúc trúng.
static func _jaw_phase(u: float, start: float, hit: float, release: float, end: float) -> float:
	if u <= start or u >= end:
		return -1.0
	return smoothstep(start, start + 0.10, u) + smoothstep(hit - 0.06, hit + 0.06, u) + smoothstep(release, release + 0.15, u)


static func body_pose(kind: String, u: float) -> Array:
	match kind:
		"huyet_trao":
			var spring := smoothstep(-0.25, -0.015, u) * (1.0 - smoothstep(0.1, 0.56, u))
			var prep := smoothstep(-0.48, -0.28, u) * (1.0 - smoothstep(-0.28, -0.16, u))
			var dy := 9.0 * prep - 45.0 * sin(PI * clampf((u + 0.245) / 0.31, 0.0, 1.0)) - 13.0 * sin(PI * smoothstep(0.13, 0.5, u))
			var idx := _jaw_phase(u, -0.31, -0.12, 0.13, 0.51)
			return [24.0 * prep - 99.0 * spring, -dy, 0.13 * prep - 0.13 * spring + 0.13 * sin(PI * smoothstep(-0.25, 0.0, u)), idx, spring]
		"lang_beam": # tụ khí −1,4 s → phun (0) → thu miệng
			var recoil := smoothstep(0.0, 0.06, u) * (1.0 - smoothstep(0.06, 0.31, u))
			var idx := _jaw_phase(u, -1.4, -0.08, 0.65, 0.94)
			return [9.0 * recoil + 7.0 * sin(PI * smoothstep(-1.4, -0.1, u)), 0.0,
				0.077 * sin(PI * smoothstep(-1.35, -0.12, u)) - 0.028 * recoil, idx,
				smoothstep(-1.4, -0.1, u) * (1.0 - smoothstep(0.51, 1.0, u))]
		"vi_phong":
			var ef := smoothstep(-0.43, -0.06, u) * (1.0 - smoothstep(0.23, 0.73, u))
			var idx := _jaw_phase(u, -0.33, -0.12, 0.19, 0.52)
			return [-45.0 * ef, 20.0 * sin(PI * smoothstep(-0.29, 0.21, u)), 0.16 * sin((u + 0.3) * 9.0) * exp(-u * u * 5.0), idx, ef]
		"ho_hieu_lenh": # dáng hú (ảnh ho_vuong_hu) do battle_view chọn; ở đây chỉ nghiêng + effort
			var ef := smoothstep(-0.7, -0.06, u) * (1.0 - smoothstep(0.44, 1.13, u))
			return [0.0, 0.0, 0.012 * ef, -1, ef]
		"dia_chan":
			var ef := smoothstep(-0.7, -0.14, u) * (1.0 - smoothstep(-0.14, 0.0, u))
			var idx := _jaw_phase(u, -0.68, -0.07, 0.17, 0.55)
			return [12.0 * ef, 4.0 * ef, 0.025 * ef - 0.044 * exp(-pow((u - 0.057) * 15.0, 2.0)), idx, ef]
		"huyen_giap": # thu cổ vào mai suốt 4 s
			var ef := -smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(3.62, 4.0, u))
			return [0.0, 0.0, 0.041 * ef, -1, ef]
	return [0.0, 0.0, 0.0, -1, 0.0]


## Đầu _draw_battle: dựng danh sách chiêu đang chạy, đặt lớp hồn khí.
func update() -> void:
	items.clear()
	var bt = view.battle
	if bt != null:
		for v in bt.vfx:
			var u := u_of(v)
			if is_nan(u):
				continue
			var it := _item(v, u)
			if not it.is_empty():
				it.kind = String(v.kind)
				items.append(it)
		for e in bt.enemies: # Địa Chấn đang tụ lực (chưa có vfx): nhấc mình + quầng nóng
			if e.alive and e.boss and String(e.get("s2", "")) == "dia_chan" and float(e.get("s2_c", 0.0)) > 0.0:
				var it := _caster(15, e.pos, e.row, String(e.type), -float(e.s2_c))
				items.append(it)
			# Huyết Lang Quang đang tụ khí: theo bộ đếm beam_c của boss, không theo tuổi vfx — boss bị choáng thì bộ đếm dừng,
			# vfx chạy tiếp sẽ phun tia giả trước tia thật.
			if e.alive and e.boss and float(e.get("beam_c", 0.0)) > 0.0:
				var it := _item({"kind": "lang_charge", "from": e.pos, "fr": e.row}, minf(view._beam_u(e), -0.001))
				if not it.is_empty():
					it.kind = "lang_charge"
					items.append(it)
	_place_veils()
	_place_impacts()
	_place_claws()
	_place_bloods()
	if _motes != null:
		move_child(_motes, -1) # trên cùng như demo
		_motes.queue_redraw()
	queue_redraw()


func _sz(type: String, row: float) -> float:
	return float(view.VK.ENEMY[type].size) * view.sc(row)


## Mục chiêu đặt quanh người ra chiêu (yêu ở pos, row): k theo cỡ yêu thật / khung demo.
func _caster(s: int, pos: float, row: float, type: String, u: float) -> Dictionary:
	var key := type if DEMO_W.has(type) else ("vu" if s == 10 else "thi")
	var k: float = _sz(type, row) / float(DEMO_W[key]) if view.VK.ENEMY.has(type) else view.sc(row)
	var ft := Vector2(view.ex(pos), view.gy(row))
	return {"s": s, "u": u, "k": k, "f": ft / k, "a": ft / k - Vector2(0, 65)}


func _item(v, u: float) -> Dictionary:
	var fr: float = float(v.get("fr", 1.0))
	var tr: float = float(v.get("tr", 1.0))
	var e = v.get("ent")
	match String(v.kind):
		"claw", "enemy_bolt": # đánh thường: toạ độ demo theo đệ tử bị đánh (151 px demo)
			if e == null or not ATK.has(String(e.type)):
				return {}
			var kd: int = ATK[String(e.type)]
			if e.get("scratch", false) and kd < 9: # loài mới giữ hình riêng cả khi cào
				kd = 4
			var k: float = 88.0 * view.sc(tr) / 151.0
			var b := Vector2(view.ux(float(v.to)), view.gy(tr)) / k - Vector2(0, 63)
			var side := -1.0 if float(v.from) < float(v.to) - 0.05 and not e.boss else 1.0 # yêu đứng sau lưng: lật hướng
			var it := {"s": 100 + kd, "u": u, "k": k, "b": b, "d": side}
			if kd in RANGED: # điểm phát trên thân yêu
				var sz: float = float(view.VK.ENEMY[e.type].size) * view.sc(fr)
				var off: Vector2 = MUZZLE[kd] * Vector2(side, 1.0)
				it.o = (Vector2(view.ex(float(v.from)), view.gy(fr)) + off * sz / ATK_W[kd]) / k
			return it
		"thi_boom": # cỡ theo bán kính nổ THI_R (vòng chân 155 px demo)
			var k: float = absf(view.xp(float(v.to) + view.VK.THI_R) - view.xp(float(v.to))) / 155.0
			var ft := Vector2(view.ex(float(v.to)), view.gy(tr))
			var a := ft - Vector2(0, 0.45 * float(view.VK.ENEMY.thi.size) * view.sc(tr))
			return {"s": 9, "u": u, "k": k, "f": ft / k, "a": a / k}
		"vu_heal": # vòng VU_R (388 px demo); cột lá + tia ở từng yêu trong tầm
			var k: float = absf(view.xp(float(v.to) + view.VK.VU_R) - view.xp(float(v.to))) / 388.0
			var ft := Vector2(view.ex(float(v.to)), view.gy(tr))
			var szv: float = float(view.VK.ENEMY.vu.size) * view.sc(tr)
			var al: Array = []
			for o in view.battle.enemies:
				if o.alive and Vector2(float(o.pos) - float(v.to), float(o.row) - tr).length() <= view.VK.VU_R + 0.01:
					al.append([Vector2(view.ex(float(o.pos)), view.gy(float(o.row))), float(view.VK.ENEMY[o.type].size) * view.sc(float(o.row))])
			return {"s": 10, "u": u, "k": k, "f": ft / k, "src": ft - Vector2(0.3, 0.8) * szv, "allies": al}
		"huyet_trao": # quanh đích, cỡ theo đệ tử (151 px demo); bf/bk/br = chân, tỉ lệ (px demo boss → px mục), xoay của Lang Vương
			var k: float = 88.0 * view.sc(tr) / 151.0
			var b := Vector2(view.ux(float(v.to)), view.gy(tr)) / k - Vector2(0, 63)
			var it := {"s": 11, "u": u, "k": k, "b": b}
			if e != null and e.alive:
				var kb: float = _sz(String(e.type), float(e.row)) / float(DEMO_W.get(String(e.type), 260.0))
				var bp := body_pose("huyet_trao", u)
				it.bf = Vector2(view.ex(float(e.pos)) + float(bp[0]) * kb, view.gy(float(e.row)) - float(bp[1]) * kb) / k
				it.bk = kb / k
				it.br = float(bp[2])
			return it
		"lang_charge", "lang_beam":
			var bs = _boss_at(v, "lang_vuong")
			var pos: float = float(bs.pos) if bs != null else float(v.from)
			var row: float = float(bs.row) if bs != null else fr
			var sz := _sz("lang_vuong", row)
			var k := sz / 260.0
			# miệng: khung bite 2 (_lang_mouth) + nhún đầu theo demo v5 wolf_update (ngẩng khi tụ, giật khi phun)
			var kick := smoothstep(0.0, 0.06, u) * (1.0 - smoothstep(0.06, 0.31, u))
			var tilt := sin(PI * smoothstep(-1.35, -0.12, u))
			var p: Vector2 = view._lang_mouth(view.ex(pos), view.gy(row), sz, 2) / k + Vector2(9.0 * kick + 11.0 * tilt, -9.0 * tilt)
			var gate: float = view.xp(0.0) - 60.0
			var tg: Array = []
			if String(v.kind) == "lang_beam":
				for un in view.battle.units:
					if un.alive and float(un.pos) <= pos + 0.01 and absf(float(un.row) - row) <= view.Battle.BEAM_HALF + 0.01:
						tg.append(Vector2(view.ux(float(un.pos)) / k - 26.0, (view.gy(float(un.row)) - 46.0 * view.sc(float(un.row))) / k))
			return {"s": 12, "u": u, "k": k, "p": p, "len": maxf(60.0, p.x - gate / k), "tg": tg, "g": view.gy(row) / k - 2.0}
		"vi_phong":
			var it := _caster(13, float(e.pos) if e != null else float(v.from), float(e.row) if e != null else fr, "ho_vuong", u)
			it.b = Vector2(view.ux(float(v.to)), view.gy(tr) - 46.0 * view.sc(tr)) / float(it.k)
			return it
		"ho_hieu_lenh":
			if e == null or not e.alive:
				return {}
			return _caster(14, float(e.pos), float(e.row), String(e.type), u)
		"dia_chan":
			return _caster(15, float(v.from), fr, "huyen_quy", u)
		"huyen_giap":
			if e == null or not e.alive:
				return {}
			return _caster(16, float(e.pos), float(e.row), String(e.type), u)
	return {}


func _boss_at(v, type: String):
	for e in view.battle.enemies:
		if e.alive and String(e.type) == type and absf(float(e.pos) - float(v.from)) < 0.6:
			return e
	return null


# ---------------- lớp hồn khí (spirit.gdshader) ----------------
func _place_veils() -> void:
	var want: Array = [] # [s, u, k, tâm demo, extent, anchor]
	for it in items:
		var s: int = it.s
		if s >= 100 or s == 11 or s == 12: # đánh thường (_place_impacts), Huyết Trảo (_place_claws), Huyết Lang Quang (_place_bloods)
			continue
		var k: float = it.k
		match s:
			10:
				for al in it.allies: # mỗi yêu được hồi một cột lá (khung hẹp, cột x = 0)
					var ka: float = float(al[1]) / 124.0
					want.append([s, it.u, ka, al[0] / ka, EXTENT[10], Vector2(110, 250)])
			_:
				var ext: Vector2 = EXTENT[s]
				var off := ext * 0.5
				if s == 15:
					off.x = 817.0
				var c: Vector2
				match s:
					9:
						c = it.a
					11:
						c = it.b
					13:
						c = it.a
					14:
						c = it.a - Vector2(0, 40)
					15:
						c = it.f + STAMP_OFF
					_:
						c = it.a - Vector2(0, 26)
				want.append([s, it.u, k, c, ext, off])
	while _veils.size() < want.size() and _spirit != null:
		var cr := ColorRect.new()
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = _spirit
		cr.material = m
		add_child(cr)
		_veils.append(cr)
	for i in _veils.size():
		var cr: ColorRect = _veils[i]
		cr.visible = i < want.size()
		if not cr.visible:
			continue
		var w: Array = want[i]
		var k: float = w[2]
		var ext: Vector2 = w[4]
		var off: Vector2 = w[5]
		cr.position = (w[3] - off) * k
		cr.size = ext * k
		var m: ShaderMaterial = cr.material
		m.set_shader_parameter("skill", int(w[0]))
		m.set_shader_parameter("t", float(w[1]))
		m.set_shader_parameter("extent", ext)
		m.set_shader_parameter("anchor", off)


# ---------------- Huyết Lang Quang v5: lõi + luồng (blood.gdshader), đốm linh khí (mote.gdshader) ----------------
## Quad dưới dải khí (show_behind_parent) nhưng trên nhân vật, như demo đặt veil ngay sau stage. Quad dài theo làn tới cổng.
func _place_bloods() -> void:
	var want: Array = []
	for it in items:
		if int(it.s) == 12:
			want.append(it)
	while _bloods.size() < want.size() and _blood_sh != null:
		var cr := ColorRect.new()
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cr.show_behind_parent = true
		var m := ShaderMaterial.new()
		m.shader = _blood_sh
		cr.material = m
		add_child(cr)
		_bloods.append(cr)
	for i in _bloods.size():
		var cr: ColorRect = _bloods[i]
		cr.visible = i < want.size()
		if not cr.visible:
			continue
		var it: Dictionary = want[i]
		var k: float = it.k
		var ln: float = it.len
		var ext := Vector2(ln + 245.0, 424.0)
		var anc := Vector2(ln, 212.0)
		cr.position = (it.p - anc) * k
		cr.size = ext * k
		var tc := [-1e5, -1e5, -1e5, -1e5]
		var ds: Array = []
		for q in it.tg:
			ds.append(float(it.p.x) - float(q.x) - 26.0)
		ds.sort()
		for j in mini(4, ds.size()):
			tc[j] = ds[j]
		var m: ShaderMaterial = cr.material
		m.set_shader_parameter("age", float(it.u))
		m.set_shader_parameter("extent", ext)
		m.set_shader_parameter("anchor", anc)
		m.set_shader_parameter("reach", ln)
		m.set_shader_parameter("wide", float(view.Battle.BEAM_HALF) / BEAM_HALF0)
		m.set_shader_parameter("touch", Vector4(tc[0], tc[1], tc[2], tc[3]))


## Demo draw_motes: 49 đốm bay theo quỹ đạo cong từ quanh đầu sói vào miệng, nhỏ dần, trong lúc tụ khí (−1,4..0 s).
func _draw_motes() -> void:
	for it in items:
		if int(it.s) != 12:
			continue
		var u: float = it.u
		if u < -1.4 or u >= 0.0:
			continue
		var k: float = it.k
		var p: Vector2 = it.p
		for j in 49:
			var start := -1.4 + 0.945 * pow(j / 48.0, 0.85)
			var dur := minf(-start - 0.025, 0.55 + 0.135 * sin(j * 17.0))
			var f := (u - start) / dur
			if f < 0.0 or f >= 1.0:
				continue
			var ang := 1.13 + fposmod(j * 2.4, 4.17) + sin(f * PI) * 0.19 * sin(j * 4.0)
			var v := Vector2.from_angle(ang) * Vector2(202.0, 158.0) * (0.87 + 0.14 * cos(j * 11.0))
			var q := p + v * (1.0 - pow(f, 1.54))
			var rad := lerpf(9.5 + 3.7 * sin(j * 41.0), 1.45, pow(f, 0.81))
			var st := smoothstep(0.0, 0.12, f) * (1.0 - smoothstep(0.88, 1.0, f))
			_dot(q * k, rad * k, st)
			if j % 3 == 0:
				_dot((q + v.orthogonal() * 0.079) * k, rad * 0.38 * k, st * 0.74)


func _dot(pos: Vector2, r: float, a: float) -> void:
	var uv := PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
	var pts := PackedVector2Array()
	for c in uv:
		pts.append(pos + (c * 2.0 - Vector2.ONE) * r * 3.0)
	_motes.draw_primitive(pts, PackedColorArray([Color(1, 1, 1, a)]), uv)


# ---------------- Huyết Trảo v3: vệt móng (claw.gdshader) ----------------
## Vệt móng dưới dải khí (show_behind_parent: vẽ trước _draw của nút này) nhưng trên nhân vật, như demo đặt veil sau stage.
func _place_claws() -> void:
	var want: Array = []
	for it in items:
		if int(it.s) == 11:
			want.append(it)
	while _claws.size() < want.size() and _claw_sh != null:
		var cr := ColorRect.new()
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cr.show_behind_parent = true
		var m := ShaderMaterial.new()
		m.shader = _claw_sh
		cr.material = m
		add_child(cr)
		_claws.append(cr)
	for i in _claws.size():
		var cr: ColorRect = _claws[i]
		cr.visible = i < want.size()
		if not cr.visible:
			continue
		var it: Dictionary = want[i]
		var k: float = it.k
		cr.position = (it.b - Vector2(260, 230)) * k
		cr.size = Vector2(520, 460) * k
		(cr.material as ShaderMaterial).set_shader_parameter("age", float(it.u))


# ---------------- lớp sàn (battle_view gọi trước khi vẽ nhân vật) ----------------
## Huyết Trảo: quầng đỏ dưới chân đích. Địa Chấn: đất nứt (yeu_fault qua SubViewport) + hai hàng đá nhô theo sóng nứt.
func draw_floor(c) -> void:
	for it in items:
		var s: int = it.s
		var u: float = it.u
		var k: float = it.k
		if s == 11:
			var amount := smoothstep(-0.175, 0.0, u) * (1.0 - smoothstep(0.11, 0.68, u))
			if amount > 0.001:
				c._xf((it.b + Vector2(0, 62)) * k, 0.0, Vector2(k, 0.22 * k))
				for i in 18:
					c.draw_circle(Vector2.ZERO, 153.0 - i * 8.0, Color(0.87, 0.013, 0.05, 0.042 * amount))
		elif s == 12: # Huyết Lang Quang v5 (wolf_floor): quầng dưới miệng khi tụ, vệt đỏ dọc làn khi phun
			var light := smoothstep(-1.34, -0.04, u) * (1.0 - smoothstep(0.48, 0.99, u))
			var beam := smoothstep(0.0, 0.05, u) * (1.0 - smoothstep(0.39, 0.97, u))
			var p: Vector2 = it.p
			var ln: float = it.len
			var wide: float = float(view.Battle.BEAM_HALF) / BEAM_HALF0
			for j in 2:
				var pw := light if j == 0 else beam
				if pw <= 0.001:
					continue
				var ctr := Vector2(p.x + 4.0, it.g) if j == 0 else Vector2(p.x - ln * 0.52, it.g)
				var sx := 1.0 if j == 0 else ln / 735.0
				c._xf(ctr * k, 0.0, Vector2(k * sx, k * (0.28 if j == 0 else 0.104 * wide / sx)))
				for i in 17:
					c.draw_circle(Vector2.ZERO, (162.0 if j == 0 else 450.0) * (1.0 - i * 0.055), Color(0.98, 0.041, 0.057, pw * 0.039))
		elif s == 15:
			var sp: Vector2 = it.f + STAMP_OFF
			var ft := _fault_tex(u, k)
			if ft != null:
				c._xf(Vector2.ZERO)
				c.draw_texture_rect(ft, Rect2((sp - Vector2(720, 170)) * k, Vector2(960, 340) * k), false)
			_terrain(c, sp, u, k)
	c._xf(Vector2.ZERO)


func _fault_tex(age: float, k: float) -> Texture2D:
	if _fault_vp == null:
		var src: Shader = load(FAULT) if ResourceLoader.exists(FAULT) else null
		if src == null:
			return null
		var sh := Shader.new() # nền trong suốt: tắt blend để màu không bị nhân alpha hai lần
		sh.code = src.code.replace("render_mode unshaded;", "render_mode unshaded,blend_disabled;")
		_fault_vp = SubViewport.new()
		_fault_vp.transparent_bg = true
		_fault_vp.disable_3d = true
		_fault_rect = ColorRect.new()
		var m := ShaderMaterial.new()
		m.shader = sh
		_fault_rect.material = m
		_fault_vp.add_child(_fault_rect)
		add_child(_fault_vp)
	var sz := Vector2i(clampi(ceili(960.0 * k), 64, 1200), clampi(ceili(340.0 * k), 24, 425))
	_fault_vp.size = sz
	_fault_rect.size = Vector2(sz)
	(_fault_rect.material as ShaderMaterial).set_shader_parameter("age", age)
	_fault_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	return _fault_vp.get_texture()


## Hai hàng đá nhô (demo terrain/crag): hàng sau rồi hàng trước, mọc theo sóng nứt rồi lún. sp = chỗ dậm (px demo).
func _terrain(c, sp: Vector2, u: float, k: float) -> void:
	c._xf(Vector2.ZERO)
	for row in 2:
		for i in 14:
			var x := 28.0 + i * 41.0 + sin(i * 23.0 + row) * 14.0
			var p := sp + Vector2(-x, (-1.0 if row == 0 else 1.0) * (22.0 + x * 0.088 + 15.0 * sin(i * 14.0)))
			var age := u - x * QUAKE_LAG - 0.032 * row
			var f := (1.0 - pow(1.0 - clampf(age / 0.17, 0.0, 1.0), 3.0)) * (1.0 - smoothstep(0.31, 1.33, age))
			var h := (77.0 + 27.0 * cos(i * 19.71) + 26.0 * sin(i * 5.0)) * f
			if row == 1:
				h *= 0.51
			_crag(c, p * k, (15.0 + (i % 4) * 3.0) * k, h * k, 0.26 + 0.28 * sin(i * 4.0), exp(-maxf(0.0, age) * 3.0), smoothstep(0.0, 0.15, f))


func _crag(c, p: Vector2, w: float, h: float, tilt: float, heat: float, alpha: float) -> void:
	if h < 1.0 or alpha < 0.01:
		return
	var l := p + Vector2(-w, 0)
	var r := p + Vector2(w, 0)
	var tip := p + Vector2(-tilt * h, -h)
	var peak := tip + Vector2(w * 0.94, h * 0.13)
	var shoulder := p + Vector2(w * 0.79 - tilt * h * 0.46, -h * 0.51)
	var spine := p + Vector2(-w * 0.18, 4.0 * w / 15.0)
	var notch := tip + Vector2(-w * 0.17, h * 0.23)
	var edge := Color("ffc257").lerp(Color("fff1ae"), heat)
	_facet(c, [l, notch, tip, spine], Color("70402d").lerp(Color("e97d29"), heat), alpha)
	_facet(c, [tip, peak, shoulder, r, spine], Color("302434").lerp(Color("743029"), heat), alpha)
	_facet(c, [tip, peak, shoulder], Color("b46831"), alpha)
	_facet(c, [notch, tip, peak, tip.lerp(spine, 0.25)], edge, alpha)
	_facet(c, [l, notch, tip.lerp(spine, 0.54)], Color("482735"), alpha * 0.74)
	var lw := maxf(0.8, 1.6 * w / 15.0)
	c.draw_polyline(PackedVector2Array([spine, tip, peak, shoulder]), Color(edge, alpha * (0.42 + 0.58 * heat)), lw, true)
	c.draw_line(tip.lerp(spine, 0.64), shoulder, Color(edge, alpha * 0.65), lw * 0.8, true)


func _facet(c, pts: Array, col: Color, alpha: float) -> void:
	var pv := PackedVector2Array(pts)
	if Geometry2D.triangulate_polygon(pv).is_empty(): # mảnh suy biến (đá còn thấp): bỏ, tránh lỗi tam giác hoá
		return
	c.draw_colored_polygon(pv, Color(col, alpha))


## Đệ tử bị sóng nứt hất (demo quake_kick): lệch px sân cho đệ tử đứng ở x (px sân), trong tầm nứt trước mặt rùa.
func unit_kick(x: float) -> Vector2:
	var out := Vector2.ZERO
	for it in items:
		if int(it.s) != 15 or float(it.u) < 0.0:
			continue
		var k: float = it.k
		var dx: float = (it.f + STAMP_OFF).x - x / k
		if dx < -40.0 or dx > 680.0:
			continue
		var age: float = float(it.u) - dx * QUAKE_LAG
		var f := clampf(age / 0.39, 0.0, 1.0)
		out += Vector2(-30.0 * smoothstep(0.0, 0.08, age) * (1.0 - smoothstep(0.18, 0.68, age)), -4.0 * f * (1.0 - f) * 31.0) * k
	return out


# ---------------- đánh thường (demo update_attack / regular / bodies) ----------------
static func _flight(it: Dictionary, f: float) -> Vector2:
	var b: Vector2 = it.b
	return (it.o as Vector2).lerp(b, f) + Vector2(0, -sin(PI * f) * (34.0 if int(it.s) == 103 else 58.0))


func _place_impacts() -> void:
	var want: Array = []
	for it in items:
		if int(it.s) >= 100:
			want.append(it)
	while _imps.size() < want.size() and _impact != null:
		var cr := ColorRect.new()
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = _impact
		cr.material = m
		add_child(cr)
		_imps.append(cr)
	for i in _imps.size():
		var cr: ColorRect = _imps[i]
		cr.visible = i < want.size()
		if not cr.visible:
			continue
		var it: Dictionary = want[i]
		var kd: int = int(it.s) - 100
		var u: float = it.u
		var k: float = it.k
		var ranged := kd in RANGED
		var contact: Vector2 = it.b + Vector2(12.0 * float(it.d), 0)
		if kd == 2 or kd == 8:
			contact.y = it.b.y + 53.0
		var h := smoothstep(-0.12, -0.01, u) * (1.0 - smoothstep(0.05, 0.245, u))
		if ranged:
			contact = _flight(it, clampf((u + 0.36) / 0.36, 0.0, 1.0))
			h = smoothstep(-0.5, -0.35, u) * (1.0 - smoothstep(0.0, 0.095, u))
		elif kd == 2 or kd == 8:
			h = smoothstep(-0.03, 0.01, u) * (1.0 - smoothstep(0.08, 0.33, u))
		cr.visible = h > 0.002
		var half := 105.0 if kd == 12 else 180.0 # nhện con bé: vết cắn nhỏ
		cr.position = (contact - Vector2(half, half)) * k
		cr.size = Vector2(half, half) * 2.0 * k
		var m: ShaderMaterial = cr.material
		m.set_shader_parameter("power", h * (0.0 if kd == 9 else (0.4 if kd == 12 else 1.0))) # Song Ảnh Trảo chỉ có một vệt vuốt
		m.set_shader_parameter("kind", SH_KIND[kd])
		m.set_shader_parameter("tint", ATK_COL[kd])
		m.set_shader_parameter("age", u)


## Dải khí đánh thường (demo regular), toạ độ demo dưới phép phóng k.
func _draw_atk(it: Dictionary) -> void:
	var kd: int = int(it.s) - 100
	var u: float = it.u
	var b: Vector2 = it.b
	_c = ATK_COL[kd]
	var h := smoothstep(-0.145, -0.01, u) * (1.0 - smoothstep(0.045, 0.215, u))
	var ranged := kd in RANGED
	var heavy := kd == 2 or kd == 8
	var center := b + Vector2(0, 48 if heavy else 0)
	var f := clampf(u / 0.34, 0.0, 1.0)
	var big := kd in [6, 7, 8]
	_burst(center, 165.0 if big else (62.0 if kd == 12 else 106.0), f, 27 if big else 15, 0.49 if heavy else 0.84)
	if u >= 0.0 and kd != 4 and kd != 9: # đòn cào chỉ một nét
		_stroke(center - Vector2(81, -17), center + Vector2(81, -17), Vector2.ZERO, 36, _c, 1.0 - smoothstep(0.01, 0.103, u))
	if ranged:
		if u >= 0.0:
			if kd != 10: # Triền Ti: mạng tơ vẽ ở _web
				_arc(b, Vector2(63, 68) * sqrt(f), 0.0, TAU, 14, 1.0 - f)
		var gather := 1.0 - smoothstep(-0.36, -0.26, u)
		if gather > 0.001:
			var clk: float = view.clock
			var o: Vector2 = it.o
			for i in 16:
				var g := fposmod(clk * 2.0 + i * 0.347, 1.0)
				var v := Vector2.from_angle(i * 2.4) * 52.0
				_stroke(o + v * g, o + v * (g + 0.16), Vector2.ZERO, 4, _c, sin(g * PI) * gather)
	elif heavy:
		for i in 2:
			_arc(center, Vector2(129, 33) * (1.0 - pow(1.0 - f, 3.0)) * (1.0 - 0.28 * i), 0.0, TAU, 10, 1.0 - f)
		var jaw := b + Vector2(17, -22 if kd == 8 else 7)
		_stroke(jaw + Vector2(66, -7), jaw - Vector2(33, 0), Vector2(-12, 4), 34, _c, h)
		_burst(jaw, 114, f, 16)
		if f > 0.0 and f < 1.0:
			for j in 7:
				var q := center + Vector2((j - 3) * 15, 9 * sin(j * 2.0))
				var top := q + Vector2(-28, -(24.0 + 21.0 * cos(j * 4.0))) * sin(PI * f)
				_strip([q, top.lerp(q, 0.4), top], 12, _c, 1.0 - f)
	elif kd == 1 or kd == 7:
		for j in 3:
			var g := smoothstep(-0.17, 0.16, u - j * 0.024)
			_arc(b + Vector2(58, 0), Vector2(105 + j * 9, 51 + j * 6), g * 4.0, g * 4.0 + 2.7, 21 - j * 4, h)
	elif kd == 4:
		var g := smoothstep(-0.13, 0.076, u)
		_stroke(b + Vector2(80, -39), b + Vector2(80 - 144 * g, -39 + 92 * g), Vector2(-12, -28), 14, _c, h)
	elif kd == 9: # Song Ảnh Trảo: một vệt chéo (viền khói mực ở _ink_claws)
		var g := smoothstep(-0.1, 0.05, u)
		var p := b + Vector2(76, -54)
		_stroke(p, p.lerp(b + Vector2(-76, 54), g), Vector2(0, 16), 17, _c, smoothstep(-0.1, 0.0, u) * (1.0 - smoothstep(0.05, 0.24, u)))
	elif kd == 12: # Độc Nha: hai nanh cắm xuống, bọt độc nổi lên
		for j in [-1, 1]:
			var p := b + Vector2(16 * j, -44)
			_stroke(p, p.lerp(b + Vector2(7 * j, 14), smoothstep(-0.1, 0.02, u)), Vector2(8 * j, 0), 13, _c, h)
		if u >= 0.0:
			for i in 6:
				_arc(b + Vector2(28 * sin(i * 2.4), 10.0 - f * (24.0 + 9.0 * i)), Vector2.ONE * (4.0 + i % 3 * 2.0), 0.0, TAU, 3, 1.0 - f)
	else: # Yêu Lang / Lang Vương: hai vệt nanh ở miệng (thân demo áp sát đích)
		var w: float = ATK_W[kd]
		var q := Vector2(b.x + 0.11 * w + 10.0, b.y + 63.0 - 0.38 * w)
		for j in [-1, 1]:
			_stroke(q + Vector2(83, 18 * j), q + Vector2(-16, j * 7), Vector2(0, 22 * j), 14, _c, h)


# ---------------- dải khí (qi.gdshader) — hàm vẽ như demo, toạ độ demo dưới phép phóng k ----------------
var _c := Color.WHITE


func _strip(points: Array, w: float, col: Color, alpha: float, tip := 0.03) -> void:
	if alpha <= 0.001 or points.size() < 2:
		return
	var l := Vector2.ZERO
	var r := Vector2.ZERO
	var n := points.size() - 1
	for i in n + 1:
		var f := float(i) / n
		var d: Vector2 = points[mini(i + 1, n)] - points[maxi(i - 1, 0)]
		var v := d.normalized().orthogonal() * w * lerpf(tip, 1.0, sin(f * PI))
		var x: Vector2 = points[i] + v
		var y: Vector2 = points[i] - v
		if i > 0:
			var g := float(i - 1) / n
			if (l - x).length_squared() + (r - y).length_squared() > 0.01:
				draw_primitive(PackedVector2Array([l, r, y, x]), PackedColorArray([Color(col, alpha)]),
					PackedVector2Array([Vector2(g, 0), Vector2(g, 1), Vector2(f, 1), Vector2(f, 0)]))
		l = x
		r = y


func _stroke(p: Vector2, q: Vector2, bend: Vector2, w: float, col: Color, h: float) -> void:
	if h <= 0.001:
		return
	var pts: Array = []
	for j in 17:
		var f := j / 16.0
		pts.append(p.lerp(q, f) + bend * 4.0 * f * (1.0 - f))
	_strip(pts, w, col, h)


func _arc(p: Vector2, s: Vector2, start: float, end: float, w: float, h: float) -> void:
	if h <= 0.001 or s.length() < 0.5:
		return
	var pts: Array = []
	for i in 49:
		pts.append(p + s * Vector2.from_angle(lerpf(start, end, i / 48.0)))
	_strip(pts, w, _c, h)


func _burst(p: Vector2, r: float, f: float, num := 22, flat := 0.72) -> void:
	if f < 0.0 or f >= 1.0:
		return
	for i in num:
		var d := Vector2.from_angle(i * 2.4) * Vector2(1, flat) * r * (0.67 + 0.3 * sin(i * 43.0))
		var q := p + d * (1.0 - pow(1.0 - f, 3.0))
		_strip([q - d * (0.23 * (1.0 - f) + 0.05), q - d * 0.04, q], 3.0 + i % 6, _c, 1.0 - f * f)


func _flash(p: Vector2, w: float, h: float) -> void:
	if h <= 0.001 or w < 0.5:
		return
	for i in 3:
		var d := Vector2.from_angle(i * PI / 3.0) * w
		_stroke(p - d, p + d, Vector2.ZERO, w * 0.47, _c, h)


func _draw() -> void:
	var mt := material as ShaderMaterial
	if mt != null:
		mt.set_shader_parameter("clock", float(view.clock))
	for it in items:
		var s: int = it.s
		var u: float = it.u
		var k: float = it.k
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
		if s >= 100:
			if float(it.d) < 0.0 and not (s - 100) in RANGED: # đánh từ sau lưng: soi gương quanh người trúng
				draw_set_transform(Vector2(2.0 * float(it.b.x) * k, 0), 0.0, Vector2(-k, k))
			_draw_atk(it)
			continue
		_c = COL[s]
		var hit := clampf(u / 0.43, 0.0, 1.0)
		var h := smoothstep(-0.19, 0.0, u) * (1.0 - smoothstep(0.0, 0.34, u))
		match s:
			9: # Tự Bạo
				var a: Vector2 = it.a
				_flash(a, 112, h)
				_burst(a, 216, u / 0.5, 45)
				for j in 7:
					var v := Vector2.from_angle(j * TAU / 7.0 + hit) * 131.0
					_stroke(a + v * hit, a + v * (hit + 0.25), v.orthogonal() * 0.25, 29, _c, h)
				_arc(it.f, Vector2(155, 46) * sqrt(hit), 0.0, TAU, 18, h)
			10: # Hồi Phục: vòng tầm hồi; tia từ Yêu Vu tới từng yêu, khí bốc lên ở chân yêu được hồi
				var f := clampf(u / 0.6, 0.0, 1.0)
				_arc(it.f, Vector2(388, 96) * sqrt(f), 0.0, TAU, 13, 1.0 - f)
				var g := smoothstep(-0.23, 0.17, u)
				for al in it.allies:
					var ka: float = float(al[1]) / 124.0
					draw_set_transform(Vector2.ZERO, 0.0, Vector2(ka, ka))
					var p: Vector2 = al[0] / ka
					var src: Vector2 = it.src / ka
					var dest := p - Vector2(0, 57)
					if (al[0] - it.src).length() > 8.0:
						_stroke(src, src.lerp(dest, g), Vector2(0, -61 * g), 17, _c, sin(g * PI))
					for i in 8:
						var q := p + Vector2(50 * cos(i * 2.4 + f * 3.0), -f * (120.0 + 45.0 * sin(i * 9.0)))
						_stroke(q, q + Vector2(6, -31), Vector2(4, 0), 6, _c, sin(f * PI))
					_arc(p - Vector2(0, f * 98.0), Vector2(64, 18), f * 5.0, f * 5.0 + 5.0, 12, sin(f * PI))
			11: # Huyết Trảo v3 (demo rake): móng tụ lực ở bàn chân Lang Vương, vệt lao, loé đầu móng, tia máu + vệt trượt ở đích
				var b: Vector2 = it.b
				if it.has("bf"):
					var bf: Vector2 = it.bf
					var bk: float = it.bk
					var br: float = it.br
					var load_up := smoothstep(-0.46, -0.17, u) * (1.0 - smoothstep(-0.12, 0.025, u))
					for i in 3:
						var paw := bf + Vector2(-84 + i * 10, -22 + i * 3).rotated(br) * bk
						_stroke(paw + Vector2(48, -33) * bk, paw + Vector2(-14, 6) * bk, Vector2(-13, -6) * bk, 13.0 * bk, _c, load_up)
					var lunge := smoothstep(-0.26, -0.095, u) * (1.0 - smoothstep(-0.055, 0.19, u))
					for i in 4:
						var st := bf + Vector2(3, -107 + i * 21) * bk
						_stroke(st, st + Vector2(188 - i * 18, 35 + i * 9) * bk, Vector2(5, -22) * bk, (12.0 - i * 2) * bk, _c, lunge * 0.61)
				for i in 3:
					var v := clampf((u - 0.014 * (i - 1) + 0.115) / 0.205, 0.0, 1.0)
					var j := float(i - 1)
					var g := smoothstep(0.0, 1.0, v)
					var y := g * (218.0 - 40.0 * absf(j)) - 145.0 + 19.0 * absf(j) - 11.0 * j
					var x := j * (36.0 - g * 10.0) + (53.0 + 9.0 * j) * pow(2.0 * g - 1.0, 2.0) - 21.0 + 17.0 * (1.0 - g)
					if v > 0.0 and v < 1.0:
						_flash(b + Vector2(0.8 * x - 0.6 * y, 0.6 * x + 0.8 * y), 21, sin(PI * v) * 0.51)
				if u >= 0.0:
					_stroke(b - Vector2(90, -12), b + Vector2(79, -12), Vector2.ZERO, 27, Color("ff7847"), 1.0 - smoothstep(0.0, 0.14, u))
					for i in 47:
						var f := clampf((u - 0.004 * (i % 9)) / (0.31 + 0.037 * (i % 11)), 0.0, 1.0)
						if f <= 0.0 or f >= 1.0:
							continue
						var v := Vector2(-87.0 - 114.0 * absf(sin(i * 17.0)), sin(i * 2.4) * 118.0 - 27.0)
						var q := b + v * (1.0 - pow(1.0 - f, 2.0)) + Vector2(0, 119.0 * f * f)
						var tail := Vector2(-v.x * (1.0 - f), -v.y * (1.0 - f) - 119.0 * f) * (0.19 + 0.08 * sin(i))
						_strip([q, q + tail * 0.27, q + tail], 4.0 + i % 7, Color("ff823b") if i % 3 == 0 else _c, 1.0 - f)
					for j in 3:
						var origin := b + Vector2(-46 + j * 30, 62 + j * 3)
						var f := clampf((u - 0.045 - j * 0.014) / 0.66, 0.0, 1.0)
						if f > 0.0 and f < 1.0:
							var d := Vector2(-104.0 + 13 * j, 20.0 + 7 * j)
							_stroke(origin, origin + d * (1.0 - pow(1.0 - f, 5.0)), Vector2(0, 4), 13, _c, 1.0 - f)
							_burst(origin, 91, f, 9, 0.39)
			12: # Huyết Lang Quang v5 (demo wolf_cast): tia chạy dọc luồng, văng máu ở từng đích khi đầu luồng tới, tia lửa sát đất
				if u >= 0.0:
					var p: Vector2 = it.p
					var ln: float = it.len
					var wide: float = float(view.Battle.BEAM_HALF) / BEAM_HALF0
					var hold := smoothstep(-1.4, -0.12, u) * (1.0 - smoothstep(0.44, 0.9, u))
					for j in 12:
						var f := fposmod(u * 2.7 + j * 0.381, 1.0)
						var x := f * (ln - 17.0)
						if x > u * BEAM_SPEED:
							continue
						var q := p + Vector2(-x, (1.0 if j % 2 else -1.0) * (6.0 + j % 5 * 3.0) * wide)
						_strip([q, q + Vector2(19, 0), q + Vector2(64, 0)], 3, _c, hold * sin(PI * f) * 0.8)
					for tq in it.tg:
						var arr: float = u - (p.x - float(tq.x)) / BEAM_SPEED
						if arr < 0.0:
							continue
						_burst(tq, 153, arr / 0.41, 23, 1.05)
						for i in 24:
							var f := fposmod(arr * 2.6 + i * 0.618, 1.0)
							if f > arr * 2.6:
								continue
							var v := Vector2(-35.0 - 99.0 * absf(sin(i * 16.0)), (1.0 if i % 2 else -1.0) * (31.0 + 99.0 * absf(cos(i * 13.0))))
							var q: Vector2 = tq + v * f + Vector2(0, 55.0 * f * f)
							_strip([q, q + v * 0.056, q + v * 0.17], 4 + i % 5, Color("ff8238"), sin(PI * f) * hold)
					for j in 42:
						var g := (u - j * 0.007) / 0.74
						if g < 0.0 or g > 1.0 or j * 14.0 > ln:
							continue
						var q := Vector2(p.x - 10.0 - j * 14.0 - 128.0 * g, float(it.g) - 5.0 + sin(j * 71.0) * 12.0 - 4.0 * g * (1.0 - g) * (13.0 + j % 6 * 8.0))
						_strip([q, q + Vector2(10, -2), q + Vector2(24, -4)], 4 + j % 4, _c, sin(g * PI))
			13: # Vĩ Phong Quét: ba cung gió quét quanh thân
				for i in 3:
					var f := clampf((u + 0.32 - i * 0.045) / 0.82, 0.0, 1.0)
					_arc(it.a, Vector2(239 - i * 10, 81 - i * 8), f * 6.0 - 1.4, f * 6.0 + 1.5, 22 - i * 4, sin(f * PI) * (0.86 if i == 0 else 0.44))
				_burst(it.b, 112, hit)
			14: # Cửu Vĩ Hiệu Lệnh: chín luồng khí dựng lên như đuôi, ba cung sóng hú (hồ con thật do sim thả)
				var a: Vector2 = it.a
				for i in 9:
					var v := Vector2.from_angle(-PI * 0.5 + (i - 4) * 0.337 + 0.09 * sin(u * 6.0 + i - 4))
					var f := smoothstep(-0.7, -0.04, u) * (1.0 - smoothstep(0.06, 0.97, u))
					_stroke(a - Vector2(0, 40), a - Vector2(0, 40) + v * 225.0 * f, v.orthogonal() * 24.0, 24, _c, f * 0.42)
				for i in 3:
					var f := clampf((u - i * 0.12) / 0.86, 0.0, 1.0)
					_arc(a + Vector2(-74, -68), Vector2(260, 219) * f, 2.0, 4.6, 18, 1.0 - f)
			15: # Địa Chấn v3 (demo quake_light): khí tụ quanh chỗ dậm, loé dậm + bảy tia, ba cung sóng, cột khí + mảnh văng dọc vết nứt
				var sp: Vector2 = it.f + STAMP_OFF
				var clk: float = view.clock
				var charge := smoothstep(-0.68, -0.05, u) * (1.0 - smoothstep(0.0, 0.17, u))
				if charge > 0.001:
					for j in 21:
						var g := fposmod(j * 0.381 + clk * 1.5, 1.0)
						var v := Vector2.from_angle(j * 2.4) * Vector2(132, 42)
						var p := sp + v * (1.0 - g)
						_stroke(p, p + v * 0.22, Vector2(0, -8), 6, _c, charge * sin(g * PI))
				if u >= 0.0:
					var inten := 1.0 - smoothstep(0.016, 0.24, u)
					_stroke(sp - Vector2(144, 0), sp + Vector2(107, 0), Vector2(0, -4), 62, _c, inten)
					for i in 7:
						var tip := Vector2(-132 + 28 * i, -94.0 - 44.0 * cos(i * 5.0))
						_stroke(sp, sp + tip * (0.34 + u * 3.0), Vector2(11, -15), 31, _c, inten)
					_burst(sp, 188, u / 0.42, 31)
					for i in 3:
						var g := clampf((u - i * 0.061) / 0.5, 0.0, 1.0)
						_arc(sp, Vector2(633, 142) * g, 2.31, 3.97, 23 - i * 5, sin(PI * g) * 0.86)
					for i in 13:
						var x := 36.0 + i * 44.0
						var p := sp + Vector2(-x, sin(i * 7.0) * 28.0)
						var f := (u - x * QUAKE_LAG) / 0.54
						if f <= 0.0 or f >= 1.0:
							continue
						var v := Vector2(-52, -96.0 - 45.0 * sin(i * 9.0))
						_stroke(p, p + v * (1.0 - pow(1.0 - f, 4.0)), Vector2(7, 0), 27, _c, 1.0 - smoothstep(0.05, 0.58, f))
						for j in 10:
							var d := Vector2(-82.0 + 66.0 * sin(j * 71.0 + i), -41.0 - 138.0 * absf(sin(j * 3.7 + i)))
							var q := p + d * f + Vector2(0, 117.0 * f * f)
							_strip([q, q + d * 0.038, q + d * 0.088], 3 + j % 5, _c, 1.0 - f)
			16: # Huyền Giáp: vòm giáp, vòng chân, ba vòng quét dọc thân
				var f := smoothstep(0.0, 0.29, u) * (1.0 - smoothstep(3.63, 4.0, u))
				var p: Vector2 = it.a - Vector2(0, 26)
				_arc(p, Vector2(167, 142), PI * 0.14, PI * 2.14, 18, f)
				_arc(it.f, Vector2(162, 42), 0.0, TAU, 15, f)
				for i in 3:
					var q := fposmod(u * 0.78 + i * 0.333, 1.0)
					_arc(p + Vector2(0, 128 - q * 256), Vector2(155, 26) * sin(PI * q), 0.0, PI, 9, f * sin(q * PI) * 0.52)
				_burst(p, 202, u / 0.48)
	draw_set_transform(Vector2.ZERO)


## Đá văng (hoà thường, vẽ sau nhân vật) của Tự Bạo và Địa Chấn — vẽ lên canvas của battle_view c (dùng c._xf).
func draw_rubble(c) -> void:
	for it in items:
		var s: int = it.s
		if s >= 100:
			_atk_debris(c, it)
			if int(it.s) == 109:
				_ink_claws(c, it)
			elif int(it.s) == 110:
				_web(c, it)
			continue
		if s != 9 and s != 15:
			continue
		var u: float = it.u
		var k: float = it.k
		var base: Vector2 = it.f + STAMP_OFF if s == 15 else it.f
		var rng := RandomNumberGenerator.new()
		rng.seed = 382
		var poly0 := PackedVector2Array([Vector2(-1, 0.1), Vector2(-0.5, -0.8), Vector2(0.86, -0.61), Vector2(0.7, 1.0)])
		for i in range(58 if s == 15 else 31):
			var x := rng.randf_range(-557.0, -14.0) if s == 15 else rng.randf_range(-148.0, 142.0)
			var y := rng.randf_range(-54.0, 55.0)
			var f := clampf((u - (absf(x) * QUAKE_LAG if s == 15 else 0.0)) / rng.randf_range(0.42, 0.89), 0.0, 1.0)
			var radius := rng.randf_range(3.0, 15.0) * sin(f * PI)
			var hj := rng.randf_range(38.0, 155.0)
			if f <= 0.0 or f >= 1.0 or radius * k < 0.6:
				continue
			var pt := base + Vector2(x * (1.0 if s == 15 else sqrt(f)), y - 4.0 * f * (1.0 - f) * hj)
			c._xf(pt * k, f * 9.0 + i, Vector2(k, k)) # phép phóng camera + rung của view
			var poly := poly0.duplicate()
			for j in 4:
				poly[j] *= radius
			c.draw_colored_polygon(poly, Color("713f36"))
			c.draw_colored_polygon(PackedVector2Array([poly[0], poly[1], poly[2], Vector2.ZERO]), Color("ffa449"))
	c._xf(Vector2.ZERO)


## Viền khói mực của Song Ảnh Trảo: lớp dải khí hoà cộng không vẽ được màu tối nên vẽ thường ở dưới nó.
func _ink_claws(c, it: Dictionary) -> void:
	var k: float = it.k
	var b: Vector2 = it.b
	var m := Vector2(float(it.d), 1.0)
	c._xf(Vector2.ZERO, 0.0, Vector2(k, k))
	var w: float = it.u
	var g := smoothstep(-0.1, 0.05, w)
	var a := smoothstep(-0.1, 0.0, w) * (1.0 - smoothstep(0.08, 0.34, w))
	if a > 0.01 and g > 0.05:
		var top := PackedVector2Array()
		var low := PackedVector2Array()
		for i in 17:
			var f := i / 16.0
			var p := b + (Vector2(76, -54).lerp(Vector2(-76, 54), f * g) + Vector2(0, 16) * 4.0 * f * (1.0 - f)) * m
			var n := Vector2(-54.0 * m.x, -76.0).normalized() * (sin(PI * f) * (15.0 + 3.0 * sin(i * 2.3)) + 0.6)
			top.append(p + n)
			low.append(p - n)
		var ink := PackedColorArray([Color(0.07, 0.06, 0.13, 0.82 * a)])
		for i in 16: # từng ô một: vệt còn ngắn thì đa giác liền tự cắt
			c.draw_primitive(PackedVector2Array([top[i], top[i + 1], low[i + 1], low[i]]), ink, PackedVector2Array())
	c._xf(Vector2.ZERO)


## Triền Ti: búi tơ bung thành mạng trên người trúng, sợi ngang võng giữa các nan, viền tối cho rõ trên nền cát.
func _web(c, it: Dictionary) -> void:
	var u: float = it.u
	if u < 0.0:
		return
	var k: float = it.k
	var b: Vector2 = it.b
	var g := 1.0 - pow(1.0 - clampf(u / 0.18, 0.0, 1.0), 3.0)
	var a := 1.0 - smoothstep(0.3, 0.54, u)
	if a <= 0.01 or g <= 0.05:
		return
	c._xf(Vector2.ZERO, 0.0, Vector2(k, k))
	for layer in [[6.5, Color(0.25, 0.14, 0.4, 0.55 * a)], [2.6, Color(0.96, 0.92, 1.0, a)]]:
		var tips: Array = []
		for i in 8:
			var t := Vector2.from_angle(i * PI / 4.0 + 0.2) * Vector2(66, 76) * g * (1.0 + 0.16 * sin(i * 3.7))
			tips.append(t)
			c.draw_line(b, b + t * 1.12, layer[1], layer[0], true)
		for r in [0.35, 0.65, 0.95]:
			for i in 8:
				var p: Vector2 = tips[i] * r
				var q: Vector2 = tips[(i + 1) % 8] * r
				var arc := PackedVector2Array()
				for j in 7:
					var f := j / 6.0
					arc.append(b + p.lerp(q, f) * (1.0 - 0.2 * 4.0 * f * (1.0 - f)))
				c.draw_polyline(arc, layer[1], layer[0] * 0.75, true)
	c._xf(Vector2.ZERO)


## Đá / mảnh vụn văng ở chỗ trúng đánh thường (demo bodies): loài nặng (Thạch Quy, Lang Vương, Huyền Quy) đá nâu, còn lại theo màu.
func _atk_debris(c, it: Dictionary) -> void:
	var kd: int = int(it.s) - 100
	var u: float = it.u
	var k: float = it.k
	var b: Vector2 = it.b
	var brute := kd == 2 or kd == 6 or kd == 8
	var col: Color = ATK_COL[kd]
	var rng := RandomNumberGenerator.new()
	rng.seed = 134 + kd
	var v0 := PackedVector2Array([Vector2(-1, 0), Vector2(-0.34, -0.85), Vector2(0.76, -0.64), Vector2(0.96, 0.45), Vector2(-0.3, 0.72)])
	for i in range(22 if brute else 12):
		var f := clampf((u - rng.randf_range(0.0, 0.056)) / 0.53, 0.0, 1.0)
		var dx := rng.randf_range(-128.0, 63.0)
		var dy := rng.randf_range(22.0, 93.0)
		var radius := rng.randf_range(2.0, 10.0) * (1.0 - f) * smoothstep(0.0, 0.08, f)
		if radius * k < 0.5:
			continue
		var p := Vector2(b.x + dx * pow(f, 0.72), b.y + 60.0 - 4.0 * dy * f * (1.0 - f))
		c._xf(p * k, f * dx * 0.07, Vector2(k, k))
		var v := v0.duplicate()
		for j in v.size():
			v[j] *= radius
		c.draw_colored_polygon(v, Color("594235") if brute else col.darkened(0.47))
		c.draw_colored_polygon(PackedVector2Array([v[0], v[1], v[2], Vector2.ZERO]), col.lightened(0.33))
	c._xf(Vector2.ZERO)
