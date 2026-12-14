extends RefCounted
## Trình diễn một lần ra tuyệt kĩ trong trận — chỉ hình ảnh/âm thanh, không đụng sim (tất định giữ nguyên).
## Port kịch bản demo output/tuyet-ky-demo-v4/scenes.js (+ tư thế, nhịp âm scenes_extra.js): tư thế thi triển
## (assets/characters_pose), khí tụ, vòng báo, tranh phụ (assets/fx/tk_art), sheet tk2 / pixelfx, vòng sóng, hạt,
## vết nứt, sét gấp khúc, chớp/rung/ngưng khung/phóng giật/tối sân, chữ trạng thái lệch phải.
## battle_view tạo một cảnh khi thấy vfx tk_charge (_tk_new_cast). Lúc cảnh đang phát trận ĐÓNG BĂNG: thời gian cảnh
## t chạy theo giờ thật × min(tốc trận, 2); số sát thương / phản ứng nhận đòn của lần ra chiêu được giữ lại tới điểm
## trúng (impact_for) của kịch bản. Hết pha đóng băng (end_t) thì trận chạy tiếp, cảnh vẽ nốt phần dư theo giờ trận.
## Toạ độ = toạ độ sân 900×380 (view.xp/gy/sc); số px của demo nhân K = DK·sc(hàng); bán kính theo vị trí/hàng của sim
## đổi bằng 76·sc (ngang) và ROW_PX (dọc).
## Lớp vẽ: "floor" (dưới chân, view), "mid" (xếp theo độ sâu cùng nhân vật), "top" (trên nhân vật, view), "add"
## (z top + add: lớp con hoà cộng sáng của view), "ui" (lớp con trên cùng: chữ trạng thái, nhãn, chớp màn).

const VK = preload("res://scripts/data.gd")
const Actives = preload("res://scripts/actives.gd")
const SkillVfx = preload("res://scripts/skill_vfx.gd")

const SHIFT := 0.25 # giây demo → giây cảnh: t = demo − SHIFT (demo hiện tên chiêu ở 0,25)
const DK := 0.52 # px demo (ở s = 1) → px sân ở sc = 1 (chibi demo 178·s, trên sân 88·sc)
const ROW_PX := 54.0 # px dọc một đơn vị độ sâu trên sân (gy 236 → 344 cho độ sâu 0 → 2)
const KIM := Color(0.878, 0.761, 0.353) # #E0C25A
const MOC := Color(0.361, 0.722, 0.361) # #5CB85C
const GREY := Color(0.81, 0.78, 0.72)
const ART := "res://assets/fx/tk_art/%s.png"
const POSE_DIR := "res://assets/characters_pose/%s.png"
## Tranh phụ kịch bản dùng (fx/tk_art; ho_lo_dan chỉ là dự phòng của demo khi thiếu tư thế cầm hồ lô — không dùng).
const ARTS := ["chuong_an", "kiem_sao_bang", "phu_tich_ta", "may_loi", "huong_hoa"]
## Tư thế thi triển: [ảnh, t0, t1 (giây demo), điểm tay trong ô 256 (null = tay mặc định), ngả, nhún].
const POSE := {
	"the.su_tu_hong": ["the_gam", 0.4, 1.75, null, 0.04, 6.0],
	"the.minh_vuong": ["the_an", 0.5, 5.0, null, 0.04, 0.0],
	"the.khang_long": ["the_chuong", 0.9, 1.9, Vector2(240, 82), 0.06, 0.0],
	"kiem.luu_tinh": ["kiem_thien", 0.28, 1.45, Vector2(127, 10), 0.04, 4.0],
	"kiem.dai_canh": ["kiem_ngu", 0.28, 1.6, Vector2(170, 36), 0.04, 0.0],
	"kiem.luc_mach": ["kiem_chi", 0.3, 1.75, Vector2(213, 82), 0.04, 0.0],
	"loi.tich_ta": ["loi_nem", 0.3, 1.4, Vector2(200, 60), 0.04, 0.0],
	"loi.loi_tran": ["loi_phu", 0.28, 1.1, Vector2(218, 92), 0.04, 0.0],
	"loi.ngu_loi": ["loi_dan", 0.28, 1.5, Vector2(172, 24), 0.04, 0.0],
	"dan.dai_hoan": ["dan_holo", 0.38, 1.35, Vector2(178, 40), 0.04, 0.0],
	"dan.tu_linh": ["dan_an", 0.28, 1.15, Vector2(159, 119), 0.04, 0.0],
	"dan.nhuyen_can": ["dan_nem", 0.38, 1.0, Vector2(226, 74), 0.05, 0.0],
}
## Điểm trúng (số sát thương hiện) và hết pha đóng băng, giây demo. wait: chờ sự kiện sim tại giây demo ấy
## (từ giây demo sim_from trận chạy chậm wait_k — trước đó đứng hẳn): "strike" = thiên lôi giáng (vfx tk_ngu_loi, sim tụ
## lôi 0,5 s), "beams" = hết 6 đạo Lục Mạch (mỗi đạo 0,1 s trận). Hết chờ thì đóng băng thêm after giây.
const TIMING := {
	"the.su_tu_hong": {"impact": 1.22, "end": 1.9},
	"the.minh_vuong": {"impact": 0.95, "end": 1.6},
	"the.khang_long": {"impact": 1.12, "end": 1.8},
	"kiem.luu_tinh": {"impact": 1.32, "end": 1.95},
	"kiem.dai_canh": {"impact": 0.95, "end": 1.5},
	"kiem.luc_mach": {"impact": 1.0, "end": 1.0, "wait": "beams", "wait_at": 1.0, "sim_from": 1.0, "wait_k": 0.8, "after": 0.4},
	"loi.tich_ta": {"impact": 1.18, "end": 1.75},
	"loi.loi_tran": {"impact": 0.9, "end": 1.5},
	"loi.ngu_loi": {"impact": 0.95, "end": 0.95, "wait": "strike", "wait_at": 0.95, "sim_from": 0.6, "wait_k": 0.8, "after": 0.65},
	"dan.dai_hoan": {"impact": 1.28, "end": 1.65},
	"dan.tu_linh": {"impact": 1.02, "end": 1.5},
	"dan.nhuyen_can": {"impact": 1.05, "end": 1.5},
}
## Kind vfx sim mà cảnh tự vẽ (bỏ đường phát cũ). Kind khác của lần ra chiêu (trận đồ, buff/khiên/khói bám người —
## kéo dài theo giờ sim) vẫn phát như cũ nhưng cảnh hẹn lúc hiện (OPEN, giây demo; mặc định ngay).
const OPEN := {"tk_minh_vuong_halo": 0.92, "tk_minh_vuong_giap": 0.92, "tk_dai_canh_tran": 0.95, "tk_dai_canh_hit": 0.95,
	"tk_loi_tran": 0.9, "tk_tu_linh": 1.02, "tk_dai_hoan": 1.3, "tk_nhuyen_can": 1.0}
const OWNS := ["tk_charge", "tk_su_tu_hong", "tk_khang_long_dash", "tk_khang_long_hit", "tk_luu_tinh", "tk_luc_mach",
	"tk_tich_ta", "tk_ngu_loi_tu", "tk_ngu_loi", "tk_ngu_loi_lan", "tk_dai_hoan_orb", "tk_tu_linh_lap", "tk_nhuyen_can_rac"]

static var _glow: Texture2D
static var _rfill: Texture2D
static var _tex := {}

var view = null
var id := ""
var a: Dictionary = {}
var u = null # đệ tử ra chiêu (dict trận)
var el := "Kim"
var col := Color.WHITE
var pw := 1.0
var serial := 0
var t := 0.0
var ev: Array = [] # [t, Callable] theo thứ tự
var fx: Array = []
var parts: Array = []
var vfxs: Array = [] # vfx sim của lần ra chiêu (cùng khung)
var impact := 1.0
var rel := {} # _rkey(đích) → giây cảnh hiện số / phản ứng của đích đó
var end_t := 1.5
var wait := ""
var wait_t := 0.0
var wait_k := 0.6
var after := 0.4
var sim_from := 0.0
var held := {} # _rkey → true: người có số / phản ứng nhận đòn bị giữ lại trong khung ra chiêu
var rec: Dictionary = {} # bản ghi lần ra chiêu của view (vfx, số, phản ứng giữ lại)
var hitstop := 0.0
var dim := 0.0
var dim_to := 0.0
var punch := 0.0
var punch_at := Vector2.ZERO
var focus := Vector2.ZERO
var poseq: Dictionary = {}
var looks := {} # _rkey → Callable(t) -> Dictionary (squash, glow, glow_col, at, ox, ghost)
var look_ents := {} # _rkey → người
var kbs := {} # _rkey → {from: Vector2(pos,row), t0, d}
var c: CanvasItem = null # canvas đang vẽ
var st := {} # trạng thái dùng chung giữa các lambda của kịch bản


func _init(v, cast_u, skill: String, cast_vfx: Array, n: int, held_keys: Dictionary) -> void:
	view = v
	held = held_keys
	u = cast_u
	id = skill
	serial = n
	a = VK.ACTIVES[id]
	el = String(u.el)
	col = VK.EL_COLOR.get(el, Color.WHITE)
	pw = Actives.power(int(u.get("tk_lv", 1)))
	vfxs = cast_vfx
	var tm: Dictionary = TIMING.get(id, {})
	impact = float(tm.get("impact", 1.0)) - SHIFT
	end_t = float(tm.get("end", 1.5)) - SHIFT
	wait = String(tm.get("wait", ""))
	wait_t = float(tm.get("wait_at", 0.0)) - SHIFT
	after = float(tm.get("after", 0.4))
	sim_from = float(tm.get("sim_from", 0.0)) - SHIFT
	wait_k = float(tm.get("wait_k", 0.6))
	var pu := P(u)
	focus = Vector2(pu.x, pu.mid)
	if POSE.has(id):
		var q: Array = POSE[id]
		var tex: Texture2D = _load(POSE_DIR % q[0])
		if tex != null:
			poseq = {"tex": tex, "t0": float(q[1]) - SHIFT, "t1": float(q[2]) - SHIFT, "hand": q[3], "lean": float(q[4]), "hop": float(q[5])}
	if has_method("_s_" + id.get_slice(".", 1)):
		call("_s_" + id.get_slice(".", 1))
	for o in vfxs: # vfx không do cảnh vẽ (trận đồ, khiên, khói…): hẹn lúc hiện
		if not OWNS.has(String(o.kind)):
			var ov: Dictionary = o
			at(float(OPEN.get(String(o.kind), SHIFT)), func(): view._tk_play(ov))
	ev.sort_custom(func(x, y): return x[0] < y[0])


# ======================================================================= khung
## Tiến dt giây cảnh (dt_real: giờ thật cho ngưng khung). Đang chờ sự kiện sim thì t đứng ở wait_t, hiệu ứng vẫn chạy.
func advance(dt: float, dt_real: float) -> void:
	var d := dt
	if hitstop > 0.0:
		hitstop -= dt_real
		d *= 0.04
	var nt := t + d
	if wait != "" and nt > wait_t:
		nt = maxf(t, wait_t)
	t = nt
	while not ev.is_empty() and float(ev[0][0]) <= t:
		var e: Array = ev.pop_front()
		e[1].call()
	if st.has("pend") and t >= wait_t - 1e-4:
		var pend: Array = st.pend
		st.erase("pend")
		for v in pend:
			_beam(v)
	for f in fx:
		f.age = float(f.age) + d
	fx = fx.filter(func(f): return float(f.age) < float(f.life))
	for p in parts:
		p.age = float(p.age) + d
		var dr := exp(-float(p.get("drag", 2.5)) * d)
		var vv: Vector2 = p.v * dr + Vector2(0.0, float(p.get("ay", 0.0))) * d
		if p.has("home"):
			vv += (Vector2(p.home) - Vector2(p.p)) * 18.0 * d
		p.v = vv
		p.p = Vector2(p.p) + vv * d
		p.rot = float(p.get("rot", 0.0)) + float(p.get("vr", 0.0)) * d
	parts = parts.filter(func(p): return float(p.age) < float(p.life))
	dim += (dim_to - dim) * minf(1.0, d * 6.0)
	punch *= pow(0.01, dt_real)


## Pha đóng băng đã xong (trận chạy lại)?
func freeze_done() -> bool:
	return wait == "" and t >= end_t


## Còn gì để vẽ?
func alive() -> bool:
	return not fx.is_empty() or not parts.is_empty() or not ev.is_empty() or t < end_t or wait != ""


## Giây cảnh hiện số / phản ứng của một đích (đích lạ: điểm trúng chung).
func impact_for(e) -> float:
	if e == null:
		return impact
	return float(rel.get(view._rkey(e), impact))


## vfx sim của cảnh tới sau lúc ra chiêu (đạo Lục Mạch, thiên lôi giáng, tia lan). Trả true nếu cảnh vẽ thay.
func on_vfx(v: Dictionary) -> bool:
	match String(v.kind):
		"tk_luc_mach":
			if t < wait_t - 1e-4: # đạo tới sớm (cùng khung ra chiêu): chờ lục mạch tụ xong
				if not st.has("pend"):
					st.pend = []
				st.pend.append(v)
			else:
				_beam(v)
			return true
		"tk_ngu_loi":
			_strike(v)
			return true
		"tk_ngu_loi_lan":
			_lan(v)
			return true
	return false


## Kiểm tra sự kiện chờ mỗi khung (Lục Mạch: hết hàng đợi beams của người ra chiêu).
func poll(battle) -> void:
	if wait == "beams" and t >= wait_t - 1e-4:
		var busy := false
		for z in battle.zones:
			if String(z.kind) == "beams" and is_same(z.src, u):
				busy = true
		if not busy or not u.alive:
			_wait_over()
	if wait == "strike" and not u.alive:
		_wait_over()


func _wait_over() -> void:
	if wait == "":
		return
	wait = ""
	end_t = t + after


# ======================================================================= toạ độ
func k_at(row: float) -> float:
	return DK * view.sc(row)


## Vị trí màn của một người (đệ tử / yêu): x, y (chân), g (mặt đất), s, k, top, mid, chest, hand.
func P(e) -> Dictionary:
	var al: float = view._alpha
	var unit: bool = e.get("is_unit", false)
	var pos: float
	var row: float
	if unit:
		pos = lerpf(float(e.get("prev_pos", e.pos)), float(e.pos), al)
		row = lerpf(float(e.get("prev_row", e.row)), float(e.row), al)
	else:
		pos = lerpf(float(e.prev_pos), float(e.pos), al) if e.alive else float(e.pos)
		row = view._enemy_depth(e, al)
	var ov: Vector2 = view._tk_place(e, Vector2(pos, row))
	pos = ov.x
	row = ov.y
	var s: float = view.sc(row)
	var x: float = view.xp(pos)
	var g: float = view.gy(row)
	var k := DK * s
	var out := {"x": x, "g": g, "s": s, "k": k, "pos": pos, "row": row}
	if unit:
		var cell := 88.0 * s
		var y := g - cell * 0.078
		var h := cell * 0.82
		out.y = y
		out.top = y - h
		out.mid = y - h * 0.5
		out.chest = y - h * 0.62
		out.hand = Vector2(x + 26.0 * k, y - h * 0.55)
		if not poseq.is_empty() and is_same(e, u) and poseq.hand != null and t >= float(poseq.t0) and t <= float(poseq.t1) + 0.1:
			var hp: Vector2 = poseq.hand
			out.hand = Vector2(x + (hp.x / 256.0 - 0.5) * cell, g - cell + hp.y / 256.0 * cell)
	else:
		var sz: float = float(VK.ENEMY[e.type].size) * s
		var top: float = g - sz * (1.0 - view._sprite_top(VK.enemy_tex(e.type)))
		var h := g - top
		out.y = g
		out.top = top
		out.mid = g - h * 0.5
		out.chest = g - h * 0.55
		out.hand = Vector2(x - 10.0 * k, out.chest)
	return out


func _find(pos: float, row: float, units := false):
	var best = null
	var bd := INF
	for e in (view.battle.units if units else view.battle.enemies):
		if not e.alive and not units:
			continue
		var d := Vector2(float(e.pos) - pos, float(e.row) - row).length()
		if d < bd:
			bd = d
			best = e
	return best


func _vfx(kind: String) -> Array:
	return vfxs.filter(func(v): return String(v.kind) == kind)


# ======================================================================= dựng
func at(demo_t: float, fn: Callable) -> void:
	ev.append([demo_t - SHIFT, fn])


## Sự kiện chèn giữa chừng (giây cảnh, giữ thứ tự).
func at_s(ts: float, fn: Callable) -> void:
	var i := ev.size()
	while i > 0 and float(ev[i - 1][0]) > ts:
		i -= 1
	ev.insert(i, [ts, fn])


func every(t0: float, t1: float, step: float, fn: Callable) -> void:
	var i := 0
	var tt := t0
	while tt <= t1 + 1e-6:
		var ki := i
		at(tt, func(): fn.call(ki))
		i += 1
		tt += step


## fx: {life, z ("floor"/"top"/"ui"/"mid"), add, row (z mid), draw: Callable(f, age, k)}.
func add(f: Dictionary) -> Dictionary:
	f.age = 0.0
	if not f.has("z"):
		f.z = "top"
	if not f.has("add"):
		f.add = false
	fx.append(f)
	return f


func part(p: Dictionary) -> void:
	p.age = 0.0
	if not p.has("shape"):
		p.shape = "dot"
	if not p.has("col"):
		p.col = col
	if not p.has("z"):
		p.z = "top"
	if not p.has("add"):
		p.add = true
	parts.append(p)


## Bùng n hạt tại p. o: ang/spread, sp0/sp1 (px demo/s), jx/jy, flat, l0/l1, s0/s1, col, shape, drag, ay, add, z, k.
func burst(n: int, p: Vector2, o: Dictionary) -> void:
	var k: float = o.get("k", 0.5)
	for i in n:
		var ang: float = float(o.ang) + randf_range(-float(o.get("spread", 0.0)), float(o.get("spread", 0.0))) if o.has("ang") else randf_range(0.0, TAU)
		var sp: float = randf_range(float(o.get("sp0", 60.0)), float(o.get("sp1", 260.0))) * k
		var jx: float = float(o.get("jx", 0.0)) * k
		var jy: float = float(o.get("jy", 0.0)) * k
		part({"p": p + Vector2(randf_range(-jx, jx), randf_range(-jy, jy)), "v": Vector2(cos(ang) * sp, sin(ang) * sp * float(o.get("flat", 1.0))),
			"life": randf_range(float(o.get("l0", 0.35)), float(o.get("l1", 0.8))), "size": randf_range(float(o.get("s0", 2.0)), float(o.get("s1", 5.0))) * k,
			"col": o.get("col", col), "shape": String(o.get("shape", "dot")), "drag": float(o.get("drag", 2.5)), "ay": float(o.get("ay", 0.0)) * k,
			"add": bool(o.get("add", true)), "z": String(o.get("z", "top")), "rot": randf_range(0.0, TAU), "vr": randf_range(-8.0, 8.0),
			"grow": float(o.get("grow", 0.0)), "alpha": float(o.get("alpha", 1.0))})


## Vòng (demo ring): x, y, r0, r1, life, w, col, ry_k (= ry/rx, mặc định 0,34), core, fill, alpha, ease_in, z, add.
func ring(o: Dictionary) -> void:
	var f := o.duplicate()
	if not f.has("life"):
		f.life = 0.5
	if not f.has("z"):
		f.z = "floor"
	if not f.has("add"):
		f.add = f.z != "floor"
	f.draw = _draw_ring
	add(f)


func _draw_ring(f: Dictionary, _age: float, k: float) -> void:
	var e := _ease_in(k) if f.get("ease_in", false) else _ease_out(k)
	var r := lerpf(float(f.get("r0", 0.0)), float(f.r1), e)
	var al: float = float(f.get("alpha", 1.0)) * (1.0 - k)
	var cc: Color = f.get("col", col)
	var ry := r * float(f.get("ry_k", 0.34))
	var ctr := Vector2(float(f.x), float(f.y))
	if f.get("fill", false):
		xf(ctr, 0.0, Vector2(r, ry) / 32.0)
		c.draw_texture_rect(_ringfill(), Rect2(-32, -32, 64, 64), false, Color(cc, 0.32 * al))
		xf()
	var w: float = float(f.get("w", 4.0)) * (1.0 - k * 0.6)
	var pts := ell(ctr.x, ctr.y, maxf(1.0, r), maxf(1.0, ry), 64)
	c.draw_polyline(pts, Color(cc, al), w, true)
	if f.get("core", false):
		c.draw_polyline(pts, Color(1, 1, 1, al * 0.8), maxf(1.0, w * 0.35), true)


## Sheet hoạt hình: key "tk2:<tên>" (assets/fx/tk2) hoặc "px:<prefix>:<kind>:<hành>" (pixelfx). o: x, y | follow (+fy
## "top"/"chest"/"feet", fyo), scale (× px sheet, đã gồm K), sx, sy, anchor ("c"/"b"/"p"), alpha, tint (Color), glow,
## add, hold, loop [a, b], slow, rot, x2/y2 (kéo giãn từ x,y tới x2,y2; h = cao, over, back), z, row (z mid).
func sheet(key: String, o: Dictionary) -> void:
	var sh := _sheet(key)
	if sh.is_empty():
		return
	var f := o.duplicate()
	f.sh = sh
	if not f.has("life"):
		f.life = float(o.hold) if o.has("hold") else float(sh.n) / float(sh.fps) * float(o.get("slow", 1.0))
	f.draw = _draw_sheet
	add(f)
	if float(o.get("glow", 0.0)) > 0.0: # quầng cộng sáng: cùng hình, lớp add, độ đục × glow
		var g := f.duplicate()
		g.add = true
		g.z = "top" if String(f.get("z", "top")) != "floor" else "floor"
		g.alpha = float(o.get("alpha", 1.0)) * float(o.glow)
		g.glow = 0.0
		g.age = 0.0
		fx.append(g)


func _sheet(key: String) -> Dictionary:
	if _tex.has(key):
		return _tex[key]
	var out := {}
	var parts_k := key.split(":")
	if parts_k[0] == "tk2":
		var s: Dictionary = SkillVfx.tk2_sheet("tk_" + parts_k[1], "center")
		if not s.is_empty():
			out = {"tex": s.tex, "rects": s.rects, "fw": float(s.fw), "fh": float(s.fh), "n": int(s.frames), "fps": float(s.fps),
				"pivot": Vector2(s.fw, s.fh) * 0.5}
	elif parts_k[0] == "px" and parts_k.size() >= 4:
		var s: Dictionary = SkillVfx.sheet(parts_k[2], parts_k[3], parts_k[1])
		if not s.is_empty():
			out = {"tex": s.tex, "cols": int(s.cols), "fw": float(s.fw), "fh": float(s.fh), "n": int(s.frames), "fps": float(s.fps),
				"pivot": Vector2(s.pivot)}
	_tex[key] = out
	return out


func _frame(f: Dictionary, age: float) -> int:
	var sh: Dictionary = f.sh
	var i := int(age * float(sh.fps) / float(f.get("slow", 1.0)))
	var lp: Array = f.get("loop", [])
	if lp.size() == 2 and i > int(lp[1]):
		i = int(lp[0]) + (i - int(lp[1]) - 1) % (int(lp[1]) - int(lp[0]) + 1)
	return clampi(i, 0, int(sh.n) - 1)


func _src(sh: Dictionary, i: int) -> Rect2:
	if sh.has("rects"):
		return sh.rects[i]
	var cols: int = sh.cols
	return Rect2((i % cols) * sh.fw, (i / cols) * sh.fh, sh.fw, sh.fh)


func _draw_sheet(f: Dictionary, age: float, k: float) -> void:
	var sh: Dictionary = f.sh
	var src := _src(sh, _frame(f, age))
	var x: float = float(f.get("x", 0.0))
	var y: float = float(f.get("y", 0.0))
	if f.has("follow"):
		var p := P(f.follow)
		x = p.x + float(f.get("fxo", 0.0))
		var fy := String(f.get("fy", "feet"))
		y = (p.top if fy == "top" else (p.chest if fy == "chest" else p.y)) + float(f.get("fyo", 0.0))
	var al: float = float(f.get("alpha", 1.0))
	if f.has("hold"):
		al *= clampf((float(f.life) - age) / 0.3, 0.0, 1.0)
	var mod := Color(f.get("tint", Color.WHITE), clampf(al, 0.0, 1.0))
	var scl: float = float(f.get("scale", 1.0))
	if f.has("x2"):
		var d := Vector2(float(f.x2) - x, float(f.y2) - y)
		var hh: float = float(f.get("h", sh.fh))
		var back: float = float(f.get("back", 0.0))
		var ln := d.length() + back + float(f.get("over", 0.0))
		xf(Vector2(x, y), d.angle())
		c.draw_texture_rect_region(sh.tex, Rect2(-back, -hh * 0.5, ln, hh), src, mod)
		xf()
		return
	var sw: float = sh.fw * scl * float(f.get("sx", 1.0))
	var shh: float = sh.fh * scl * float(f.get("sy", 1.0))
	var o := Vector2(-sw * 0.5, -shh * 0.5)
	match String(f.get("anchor", "c")):
		"b": o.y = -shh * float(f.get("foot", 0.96))
		"p": o = -Vector2(sh.pivot) * Vector2(scl * float(f.get("sx", 1.0)), scl * float(f.get("sy", 1.0)))
	xf(Vector2(x, y), float(f.get("rot", 0.0)))
	c.draw_texture_rect_region(sh.tex, Rect2(o, Vector2(sw, shh)), src, mod)
	xf()


## Chữ trạng thái (choáng / chậm / −% công…): lệch phải đích, thấp hơn số; trùng chữ trong 1 s thì bỏ; tránh băng tên.
func status(e, text: String, cc: Color) -> void:
	for f in fx:
		if f.get("is_st", false) and is_same(f.ent, e) and String(f.txt) == text and float(f.age) < 1.0:
			return
	var n := 0
	for f in fx:
		if f.get("is_st", false) and is_same(f.ent, e) and float(f.age) < 0.5:
			n += 1
	var p := P(e)
	var pos := Vector2(p.x + 22.0 * p.s, p.mid - 6.0 - n * 13.0)
	var br: Rect2 = view._hl_name_rect()
	if br.has_area() and Rect2(pos - Vector2(0, 12), Vector2(70, 16)).intersects(br):
		pos.x = br.end.x + 4.0
	add({"z": "ui", "is_st": true, "ent": e, "txt": text, "col": cc, "life": 1.3, "x": pos.x, "y": pos.y, "draw": _draw_status})


func _draw_status(f: Dictionary, _age: float, k: float) -> void:
	var y: float = float(f.y) - _ease_out(k) * 22.0
	var al := 1.0 - (k - 0.7) / 0.3 if k > 0.7 else 1.0
	var fnt: Font = view.font()
	var cc: Color = f.col
	xf()
	c.draw_string_outline(fnt, Vector2(float(f.x), y), String(f.txt), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color(0.12, 0.055, 0.03, 0.9 * al))
	c.draw_string(fnt, Vector2(float(f.x), y), String(f.txt), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(cc, al))


## Vòng đánh dấu mục tiêu (4 cung xoay quanh chân) trong dur giây cảnh từ demo t0.
func mark(e, t0: float, dur: float, cc: Color) -> void:
	at(t0, func(): add({"z": "floor", "life": dur, "draw": func(_f: Dictionary, age: float, k: float):
		var p := P(e)
		var al: float = minf(1.0, (dur - age) * 2.0) * minf(1.0, age * 8.0)
		var r: float = (120.0 if e.get("boss", false) else 46.0) * p.k
		for i in 4:
			var a0: float = age * 2.0 + i * PI / 2.0
			c.draw_polyline(ell(p.x, p.g, r, r * 0.34, 12, a0, a0 + 0.9), Color(cc, 0.9 * al), 2.0, true)
	}))


## Đẩy lùi hiển thị: sim đã đẩy e đi d (pos, độ sâu) lúc ra chiêu → trước điểm trúng vẽ ở chỗ cũ, rồi trượt tới.
func knock(e, d: Vector2, demo_t: float, dur := 0.28) -> void:
	kbs[view._rkey(e)] = {"d": d, "t0": demo_t - SHIFT, "dur": dur}


func shake(amt: float) -> void:
	view.shake = maxf(view.shake, amt / 14.0)


func flash(amt: float, cc := Color.WHITE) -> void:
	view._flash = maxf(view._flash, minf(1.0, amt * 1.1))
	view._flash_col = cc


func stop(d: float) -> void:
	hitstop = maxf(hitstop, d)


func punch_at_p(p: Vector2, amt: float) -> void:
	punch = maxf(punch, amt)
	punch_at = p


func snd(name: String, vol := 1.0, pitch := 1.0) -> void:
	view.snd(name, pitch, linear_to_db(maxf(vol, 0.05)))


# ======================================================================= trình bày người
## Diện mạo người trong cảnh (view đọc khi vẽ): pose {tex, k, lean, hop}, squash, glow, glow_col, at (pos, độ sâu), ghost.
func look(e) -> Dictionary:
	var out := {}
	var key: String = view._rkey(e)
	if looks.has(key):
		out = looks[key].call(t)
	if is_same(e, u) and not poseq.is_empty() and t >= float(poseq.t0) and t <= float(poseq.t1) + 0.1:
		var pk := minf(1.0, (t - float(poseq.t0)) / 0.08) * minf(1.0, (float(poseq.t1) + 0.1 - t) / 0.1)
		var hop := 0.0
		if float(poseq.hop) > 0.0:
			var hk := (t - float(poseq.t0)) / 0.35
			if hk >= 0.0 and hk <= 1.0:
				hop = sin(PI * hk) * float(poseq.hop)
		out.pose = {"tex": poseq.tex, "k": pk, "lean": float(poseq.lean), "hop": hop}
	return out


## Chỗ vẽ (pos, độ sâu) sau đẩy lùi của cảnh; base = chỗ sim đang vẽ.
func place(e, base: Vector2) -> Vector2:
	var key: String = view._rkey(e)
	var out := base
	if looks.has(key):
		var lk: Dictionary = looks[key].call(t)
		if lk.has("at"):
			out = lk.at
	if kbs.has(key):
		var kb: Dictionary = kbs[key]
		var kk := clampf((t - float(kb.t0)) / float(kb.dur), 0.0, 1.0)
		out -= Vector2(kb.d) * (1.0 - _ease_out(kk))
	return out


# ======================================================================= vẽ
func xf(p := Vector2.ZERO, rot := 0.0, scl := Vector2.ONE) -> void:
	if c == view:
		view._xf(p, rot, scl)
	else:
		c.draw_set_transform(p + view._shake_off, rot, scl)


## Vẽ một lớp: "floor", "top" (không cộng sáng), "add" (top cộng sáng), "ui".
func draw_pass(canvas: CanvasItem, pass_name: String) -> void:
	c = canvas
	for f in fx:
		var z := String(f.z)
		var ok := false
		match pass_name:
			"floor": ok = z == "floor"
			"top": ok = z == "top" and not f.add
			"add": ok = z == "top" and f.add
			"ui": ok = z == "ui"
		if ok:
			f.draw.call(f, float(f.age), clampf(float(f.age) / float(f.life), 0.0, 1.0))
	if pass_name == "add": # người đang vận công: quầng màu hành quanh thân
		for key in looks:
			var lk: Dictionary = looks[key].call(t)
			if float(lk.get("glow", 0.0)) > 0.01 and look_ents.has(key):
				var pe := P(look_ents[key])
				glow(Vector2(pe.x, pe.mid), 46.0 * pe.k * 1.6, lk.get("glow_col", col), clampf(float(lk.glow), 0.0, 1.0) * 0.6)
	for p in parts:
		var z := String(p.z)
		var ok := false
		match pass_name:
			"floor": ok = z == "floor"
			"top": ok = z == "top" and not p.add
			"add": ok = z == "top" and p.add
		if ok:
			_draw_part(p)
	xf()


## Mục z "mid": [độ sâu, f] để view xếp cùng nhân vật.
func mid_items() -> Array:
	var out: Array = []
	for f in fx:
		if String(f.z) == "mid":
			out.append([float(f.get("row", 1.0)), f])
	return out


func draw_mid(canvas: CanvasItem, f: Dictionary) -> void:
	c = canvas
	f.draw.call(f, float(f.age), clampf(float(f.age) / float(f.life), 0.0, 1.0))
	xf()


func _draw_part(p: Dictionary) -> void:
	var k: float = float(p.age) / float(p.life)
	var al: float = (p.fade.call(k) if p.has("fade") else (1.0 - k)) * float(p.get("alpha", 1.0))
	al = clampf(al, 0.0, 1.0)
	var s: float = float(p.size) * (1.0 + float(p.get("grow", 0.0)) * k)
	var pp: Vector2 = p.p
	var cc: Color = p.col
	match String(p.shape):
		"spark":
			var dir: Vector2 = Vector2(p.v).normalized()
			if dir == Vector2.ZERO:
				dir = Vector2.RIGHT
			c.draw_line(pp - dir * s * 2.6, pp + dir * s * 0.6, Color(cc, al), maxf(1.0, s * 0.45), true)
		"dust":
			c.draw_circle(pp, s * (1.0 + k), Color(cc, al * 0.55))
		"petal":
			c.draw_colored_polygon(ell(pp.x, pp.y, s, s * 0.45, 10, 0.0, TAU, float(p.rot)), Color(cc, al))
		"leaf":
			var rot: float = p.rot
			var pts := PackedVector2Array()
			for i in 9:
				var q := float(i) / 8.0
				pts.append(Vector2(lerpf(-s, s, q), -sin(q * PI) * s * 0.5))
			for i in range(7, 0, -1):
				var q := float(i) / 8.0
				pts.append(Vector2(lerpf(-s, s, q), sin(q * PI) * s * 0.5))
			for i in pts.size():
				pts[i] = pp + pts[i].rotated(rot)
			c.draw_colored_polygon(pts, Color(cc, al))
		"shard":
			var rot: float = p.rot
			var pts := PackedVector2Array([Vector2(0, -s), Vector2(s * 0.45, 0), Vector2(0, s * 1.3), Vector2(-s * 0.45, 0)])
			for i in pts.size():
				pts[i] = pp + pts[i].rotated(rot)
			c.draw_colored_polygon(pts, Color(cc, al))
		"star":
			star4(pp, s, Color(cc, al))
		_:
			glow(pp, s * 2.2, cc, al)


func glow(p: Vector2, r: float, cc: Color, al := 1.0) -> void:
	if r <= 0.1 or al <= 0.002:
		return
	c.draw_texture_rect(glow_tex(), Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(cc, 0.85 * al))
	var rc := r * 0.32
	c.draw_texture_rect(glow_tex(), Rect2(p - Vector2(rc, rc), Vector2(rc, rc) * 2.0), false, Color(1, 1, 1, al))


func star4(p: Vector2, s: float, cc: Color) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		var an := float(i) / 16.0 * TAU - PI / 2.0
		var cusp := absf(sin(an * 2.0))
		var r := lerpf(s * 0.16, s, pow(1.0 - cusp, 3.0)) if true else s
		pts.append(p + Vector2(cos(an), sin(an)) * r)
	c.draw_colored_polygon(pts, cc)


## Sét gấp khúc tất định (demo jag): seed + số đoạn + biên độ.
static func jag(a0: Vector2, b0: Vector2, seed: int, segs := 9, amp := 18.0) -> PackedVector2Array:
	var pts := PackedVector2Array([a0])
	var s := maxi(1, seed)
	var d := b0 - a0
	var ln := maxf(d.length(), 1.0)
	var nrm := Vector2(-d.y / ln, d.x / ln)
	for i in range(1, segs):
		s = (s * 48271) % 2147483647
		var r := float(s) / 2147483647.0 - 0.5
		var k := float(i) / segs
		pts.append(a0 + d * k + nrm * (r * amp * 2.0 * sin(PI * k)))
	pts.append(b0)
	return pts


## Nét sét 3 lượt (quầng màu rộng, thân màu, lõi trắng) — gọi ở lớp add.
func bolt(pts: PackedVector2Array, cc: Color, w: float, al := 1.0) -> void:
	if pts.size() < 2:
		return
	c.draw_polyline(pts, Color(cc, 0.22 * al), w * 4.0, true)
	c.draw_polyline(pts, Color(cc, 0.7 * al), w * 1.6, true)
	c.draw_polyline(pts, Color(1, 1, 1, 0.95 * al), maxf(1.0, w * 0.55), true)


static func ell(cx: float, cy: float, rx: float, ry: float, n := 48, a0 := 0.0, a1 := TAU, rot := 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		var an := lerpf(a0, a1, float(i) / n)
		var v := Vector2(cos(an) * rx, sin(an) * ry)
		if rot != 0.0:
			v = v.rotated(rot)
		pts.append(Vector2(cx, cy) + v)
	return pts


## Vòng nét đứt xoay (vòng báo bán kính chiêu).
func dashed(cx: float, cy: float, rx: float, ry: float, off: float, cc: Color, w := 2.0) -> void:
	var n := 72
	for i in n:
		if (i + int(off)) % 5 >= 3:
			continue
		var a0 := float(i) / n * TAU
		var a1 := float(i + 1) / n * TAU
		c.draw_line(Vector2(cx + cos(a0) * rx, cy + sin(a0) * ry), Vector2(cx + cos(a1) * rx, cy + sin(a1) * ry), cc, w, true)


func img(name: String) -> Texture2D:
	return _load(ART % name)


static func _load(path: String) -> Texture2D:
	if _tex.has(path):
		return _tex[path]
	var t: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_tex[path] = t
	return t


static func glow_tex() -> Texture2D:
	if _glow == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 64
		gt.height = 64
		_glow = gt
	return _glow


static func _ringfill() -> Texture2D:
	if _rfill == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 64
		gt.height = 64
		_rfill = gt
	return _rfill


static func _ease_out(k: float) -> float:
	return 1.0 - pow(1.0 - clampf(k, 0.0, 1.0), 3.0)


static func _ease_in(k: float) -> float:
	return pow(clampf(k, 0.0, 1.0), 2.2)


static func _ease_io(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return 4.0 * k * k * k if k < 0.5 else 1.0 - pow(-2.0 * k + 2.0, 3.0) / 2.0


static func _bell(k: float) -> float:
	return sin(PI * clampf(k, 0.0, 1.0))


# ======================================================================= lớp dùng chung (demo)
## Khí tụ về một điểm (getp: Callable → Vector2).
func gather(getp: Callable, cc: Color, t0: float, dur: float, n := 26, rad := 120.0, k := 0.5) -> void:
	every(t0, t0 + dur * 0.8, dur / 10.0, func(_i: int):
		var p: Vector2 = getp.call()
		for i in n / 10 + 1:
			var ang := randf_range(0.0, TAU)
			var r := randf_range(rad * 0.6, rad) * k
			var q := p + Vector2(cos(ang) * r, sin(ang) * r * 0.55)
			var life := randf_range(0.3, 0.45)
			part({"p": q, "v": (p - q) / life, "life": life, "size": randf_range(1.6, 3.2) * k, "col": cc,
				"shape": "spark" if i % 2 == 1 else "dot", "drag": 0.0, "fade": func(kk: float) -> float: return minf(1.0, kk * 3.0) * (1.0 - kk * 0.5)}))


## Quầng sáng phồng lên tại getp.
func orb(getp: Callable, cc: Color, t0: float, life: float, r0: float, r1: float, fade_in := false) -> void:
	at(t0, func(): add({"life": life, "add": true, "draw": func(_f: Dictionary, age: float, k: float):
		var p: Vector2 = getp.call()
		var r := lerpf(r0, r1, _ease_out(k)) * (1.0 + 0.06 * sin(age * 30.0))
		var al := minf(1.0, k * 3.0) if fade_in else minf(1.0, k * 4.0) * (1.0 - _ease_in(k))
		glow(p, r, cc, 0.9 * al)
	}))


## Vòng báo bán kính chiêu trên đất: nét đứt xoay + quầng mờ.
func telegraph(x: float, y: float, rx: float, ry: float, cc: Color, t0: float, life: float) -> void:
	at(t0, func(): add({"z": "floor", "life": life, "draw": func(_f: Dictionary, age: float, _k: float):
		var al := minf(1.0, age * 5.0) * minf(1.0, (life - age) * 4.0) * 0.8
		xf(Vector2(x, y), 0.0, Vector2(rx, ry) / 32.0)
		c.draw_texture_rect(_ringfill(), Rect2(-32, -32, 64, 64), false, Color(cc, 0.2 * al))
		xf()
		dashed(x, y, rx, ry, age * 12.0, Color(cc, al), 2.0)
	}))


## Vết nứt đất (tia gấp khúc dẹt từ tâm) mọc nhanh rồi phai.
func crack(x: float, y: float, rx: float, cc: Color, t0: float, life: float, n := 9) -> void:
	var rays: Array = []
	for i in n:
		rays.append([float(i) / n * TAU + randf_range(-0.25, 0.25), randf_range(0.55, 1.0), randi_range(1, 9999)])
	at(t0, func(): add({"z": "floor", "life": life, "draw": func(_f: Dictionary, age: float, k: float):
		var grow := _ease_out(minf(1.0, age / 0.18))
		var al := 1.0 - _ease_in(k)
		for r in rays:
			var pts := jag(Vector2.ZERO, Vector2(cos(r[0]), sin(r[0])) * rx * r[1] * grow, r[2], 6, 10.0 * rx / 100.0)
			for i in pts.size():
				pts[i] = Vector2(x + pts[i].x, y + pts[i].y * 0.34)
			c.draw_polyline(pts, Color(0.2, 0.13, 0.08, 0.75 * al), 3.0, true)
			c.draw_polyline(pts, Color(cc.lightened(0.4), 0.9 * al * maxf(0.0, 1.0 - age * 1.4)), 1.4, true)
	}))


## Tranh phụ vẽ xoay/phóng quanh p (lớp mix + lượt cộng sáng).
func art_at(tex: Texture2D, p: Vector2, sz: Vector2, rot: float, tint: Color, al: float, add_k := 0.0) -> void:
	if tex == null:
		return
	xf(p, rot)
	c.draw_texture_rect(tex, Rect2(-sz * 0.5, sz), false, Color(tint, al))
	xf()


func _hand() -> Vector2:
	return P(u).hand


# ======================================================================= 12 kịch bản
func _s_su_tu_hong() -> void:
	var pu := P(u)
	var k: float = pu.k
	var r_x: float = float(a.r) * 76.0 * pu.s
	var r_y: float = float(a.r) * ROW_PX
	var hit := _targets()
	telegraph(pu.x, pu.g, r_x, r_y, KIM, 0.35, 1.9)
	look_ents[view._rkey(u)] = u
	looks[view._rkey(u)] = func(tt: float) -> Dictionary:
		var dt := tt + SHIFT
		var sq := 0.12 * _ease_out((dt - 0.4) / 0.5) if dt > 0.4 and dt < 1.1 else 0.0
		var gl := 0.45 * _ease_out((dt - 0.5) / 0.6) if dt > 0.5 and dt < 1.25 else maxf(0.0, 0.45 - (dt - 1.25) * 1.8)
		return {"squash": sq, "glow": gl, "glow_col": KIM}
	gather(func(): var p := P(u); return Vector2(p.x + 10.0 * p.k, p.chest), KIM, 0.4, 0.7, 34, 150.0, k)
	orb(func(): var p := P(u); return Vector2(p.x + 12.0 * p.k, p.chest), KIM, 0.45, 0.7, 4.0 * k, 34.0 * k, true)
	at(0.5, func(): shake(2.0))
	at(1.1, func():
		var p := P(u)
		sheet("tk2:su_tu_hong", {"x": p.x + 104.0 * k, "y": p.y - 58.0 * k, "scale": 0.9 * k, "alpha": 0.92}) # đầu sư tử to ngang người
		for i in 3:
			var ii := i
			at(1.1 + i * 0.09, func(): ring({"x": p.x, "y": p.g, "r0": 20.0 * k, "r1": r_x * 1.05, "life": 0.55, "w": 5.0 - ii, "col": KIM, "ry_k": r_y / r_x, "core": true}))
		ring({"x": p.x + 14.0 * k, "y": p.chest, "r0": 10.0 * k, "r1": 150.0 * k, "life": 0.4, "w": 2.0, "col": Color.WHITE, "ry_k": 1.0, "z": "top", "alpha": 0.7})
		burst(30, Vector2(p.x, p.g), {"col": Color(0.85, 0.75, 0.6), "shape": "dust", "add": false, "sp0": 120, "sp1": 330, "flat": 0.35, "l0": 0.5, "l1": 1.0, "s0": 7, "s1": 14, "z": "floor", "k": k})
		burst(20, Vector2(p.x + 14.0 * k, p.chest), {"col": Color(1, 0.91, 0.63), "shape": "spark", "sp0": 200, "sp1": 420, "l0": 0.2, "l1": 0.45, "k": k})
		shake(11.0)
		flash(0.35, Color(1, 0.95, 0.78))
		stop(0.07)
		punch_at_p(Vector2(p.x, p.chest), 0.035)
		snd("ult_the", 0.8)
	)
	for e in hit:
		if not e.boss:
			knock(e, Vector2(float(a.push), 0.0), 1.22)
	at(1.4, func():
		for e in hit:
			status(e, "Choáng %ss" % _num(float(a.stun) * (0.5 if e.boss else 1.0)), Color(1, 0.89, 0.48))
	)
	at(1.6, func(): var p := P(u); burst(16, Vector2(p.x, p.y - 10.0 * k), {"col": KIM, "sp0": 20, "sp1": 70, "ay": -40, "l0": 0.8, "l1": 1.4, "s0": 1.5, "s1": 3, "k": k}))


func _s_minh_vuong() -> void:
	var pu := P(u)
	var k: float = pu.k
	var r_x: float = float(a.r) * 76.0 * pu.s
	var r_y: float = float(a.r) * ROW_PX
	gather(func(): var p := P(u); return Vector2(p.x, p.chest), KIM, 0.5, 0.45, 20, 100.0, k)
	at(0.92, func():
		var p := P(u)
		add({"life": 0.5, "add": true, "draw": func(_f: Dictionary, _age: float, kk: float):
			var w := 46.0 * k * (1.0 - kk)
			var top: float = p.g - 300.0
			c.draw_polygon(PackedVector2Array([Vector2(p.x - w / 2, top), Vector2(p.x + w / 2, top), Vector2(p.x + w / 2, p.g), Vector2(p.x - w / 2, p.g)]),
				PackedColorArray([Color(1, 0.9, 0.55, 0), Color(1, 0.9, 0.55, 0), Color(1, 0.9, 0.55, 0.8 * (1.0 - kk)), Color(1, 0.9, 0.55, 0.8 * (1.0 - kk))]))
		})
		flash(0.25, Color(1, 0.91, 0.66))
		shake(5.0)
		ring({"x": p.x, "y": p.g, "r0": 10.0 * k, "r1": r_x, "life": 0.6, "w": 4.0, "col": KIM, "ry_k": r_y / r_x, "core": true})
		snd("ult_the", 0.6, 0.8)
	)
	at(0.95, func():
		var sh := float(a.shield) * float(u.max_hp) * pw
		status(u, "+%s giáp" % _num(sh), Color(1, 0.89, 0.48))
	)
	at(1.0, func():
		for e in view.battle.enemies:
			if e.alive and view.battle.dist(u, e) <= float(a.r) + 1e-6:
				status(e, "!", Color(1, 0.42, 0.29))
	)
	for e in view.battle.enemies:
		if e.alive and view.battle.dist(u, e) <= float(a.r) + 1e-6:
			mark(e, 1.0, 0.9, Color(1, 0.42, 0.29))


func _s_khang_long() -> void:
	var dv := _vfx("tk_khang_long_dash")
	var hv := _vfx("tk_khang_long_hit")
	if hv.is_empty():
		return
	var tg = _find(float(hv[0].to), float(hv[0].get("tr", 1.0)))
	var from := Vector2(float(dv[0].from), float(dv[0].get("fr", 1.0))) if not dv.is_empty() else Vector2(float(u.pos), float(u.row))
	var dest := Vector2(float(u.pos), float(u.row))
	var hit := _targets()
	var bh = null
	for e in hit:
		if not is_same(e, tg):
			bh = e
	var k: float = k_at(from.y)
	var t_dash := 0.95 - SHIFT
	look_ents[view._rkey(u)] = u
	looks[view._rkey(u)] = func(tt: float) -> Dictionary:
		var dt := tt + SHIFT
		var out := {}
		var kk := clampf((tt - t_dash) / 0.16, 0.0, 1.0)
		out.at = from.lerp(dest, _ease_io(kk))
		if dt > 0.35 and dt < 0.95:
			out.ox = -10.0 * k * _ease_out((dt - 0.35) / 0.5)
			out.squash = 0.1
			out.glow = 0.4 * _ease_out((dt - 0.35) / 0.5)
			out.glow_col = col
		if kk > 0.0 and kk < 1.0:
			out.ghost = [[-50.0 * k, 0.35], [-100.0 * k, 0.2], [-150.0 * k, 0.1]]
		elif kk >= 1.0 and tt - t_dash < 0.45:
			var g := maxf(0.0, 1.0 - (tt - t_dash - 0.16) / 0.3)
			out.ghost = [[-50.0 * k, 0.35 * g], [-100.0 * k, 0.2 * g], [-150.0 * k, 0.1 * g]]
		return out
	if tg != null:
		mark(tg, 0.35, 0.9, col)
		knock(tg, Vector2(float(a.boss_push) if tg.boss else float(a.push), 0.0), 1.12)
		rel[view._rkey(tg)] = 1.12 - SHIFT
	if bh != null:
		rel[view._rkey(bh)] = 1.3 - SHIFT
	at(0.35, func(): add({"life": 0.65, "add": true, "draw": func(_f: Dictionary, age: float, kk: float):
		var p := P(u)
		for i in 26:
			var an := age * 9.0 + i * 0.5
			var r := (70.0 * (1.0 - kk * 0.5) - i * 1.2) * k
			glow(Vector2(p.x + cos(an) * r, p.mid + sin(an) * r * 0.35 - i * 2.0 * k + 30.0 * k), (7.0 - i * 0.15) * k, col, 0.7 * minf(1.0, age * 4.0))
	}))
	at(0.4, func():
		var tex := img("chuong_an")
		add({"life": 0.6, "add": true, "draw": func(_f: Dictionary, _age: float, kk: float):
			var h := _hand()
			var s := (40.0 + 70.0 * _ease_out(kk)) * k
			var al := 0.55 * minf(1.0, kk * 3.0)
			if tex != null:
				art_at(tex, h + Vector2(14.0 * k, 0), Vector2(s, s), PI / 2.0, col, al)
			else:
				glow(h, s * 0.5, col, al)
		})
	)
	crack(view.xp(from.x), view.gy(from.y), 60.0 * k, col, 0.6, 1.2, 6)
	at(0.95, func():
		if tg == null:
			return
		var x0: float = view.xp(from.x)
		var y0: float = view.gy(from.y)
		var p := P(tg)
		sheet("tk2:khang_long_dash", {"x": x0 - 30.0 * k, "y": y0 - 60.0 * k, "x2": p.x + 30.0 * k, "y2": p.g - 60.0 * k, "h": 150.0 * k, "tint": col, "over": 40.0 * k, "glow": 0.35})
		for i in 10:
			part({"p": Vector2(randf_range(x0, p.x), y0 - randf_range(20.0, 110.0) * k), "v": Vector2(900.0 * k, 0), "life": 0.2, "size": randf_range(3.0, 6.0) * k, "col": Color.WHITE, "shape": "spark", "drag": 0.0})
		snd("sword", 0.4, 0.7)
	)
	at(1.12, func():
		if tg == null:
			return
		var p := P(tg)
		sheet("tk2:khang_long_hit", {"x": p.x - 10.0 * k, "y": p.chest, "scale": 0.8 * k, "tint": col, "glow": 0.3})
		var tex := img("chuong_an")
		add({"life": 0.35, "add": true, "draw": func(_f: Dictionary, _age: float, kk: float):
			var s := (150.0 + 60.0 * kk) * k
			if tex != null:
				art_at(tex, Vector2(p.x - 40.0 * k, p.chest), Vector2(s, s), PI / 2.0, col, 1.0 - kk)
			else:
				glow(Vector2(p.x - 30.0 * k, p.chest), s * 0.5, col, 1.0 - kk)
		})
		stop(0.1)
		shake(12.0)
		flash(0.4)
		punch_at_p(Vector2(p.x, p.chest), 0.045)
		burst(24, Vector2(p.x, p.chest), {"col": col, "shape": "shard", "sp0": 150, "sp1": 420, "l0": 0.3, "l1": 0.6, "s0": 3, "s1": 7, "k": k})
		ring({"x": p.x, "y": p.g, "r0": 10.0 * k, "r1": 120.0 * k, "life": 0.5, "w": 4.0, "col": col, "core": true})
		snd("punch", 0.9, 0.8)
		snd("ult_the", 0.6)
	)
	at(1.2, func():
		if tg == null or bh == null:
			return
		add({"life": 0.25, "add": true, "draw": func(_f: Dictionary, _age: float, kk: float):
			var p0 := P(tg)
			var p1 := P(bh)
			var x := lerpf(p0.x, p1.x + 30.0 * k, _ease_out(kk))
			var hh := 14.0 * k
			c.draw_polygon(PackedVector2Array([Vector2(p0.x, p0.chest - hh), Vector2(x, p0.chest - hh), Vector2(x, p0.chest + hh), Vector2(p0.x, p0.chest + hh)]),
				PackedColorArray([Color(col, 0), Color(col, 0.9 * (1.0 - kk)), Color(col, 0.9 * (1.0 - kk)), Color(col, 0)]))
		})
	)
	at(1.5, func(): var p := P(u); burst(14, Vector2(p.x, p.y - 30.0 * k), {"col": col, "sp0": 20, "sp1": 80, "ay": -50, "l0": 0.8, "l1": 1.3, "s0": 1.5, "s1": 3, "k": k}))
	focus = Vector2(view.xp((from.x + dest.x) * 0.5 + 0.5), P(u).mid)


func _s_luu_tinh() -> void:
	var lv := _vfx("tk_luu_tinh")
	if lv.is_empty():
		return
	var tg = _find(float(lv[0].to), float(lv[0].get("tr", 1.0)))
	if tg == null:
		return
	var k: float = P(u).k
	var kt: float = P(tg).k
	var sky: float = _sky(tg)
	var tint := col.lerp(Color.WHITE, 0.3)
	var tex := img("kiem_sao_bang")
	at(0.3, func():
		add({"life": 0.45, "add": true, "draw": func(_f: Dictionary, _age: float, kk: float):
			var h := _hand()
			var top := lerpf(h.y, sky - 60.0, _ease_out(minf(1.0, kk * 2.0)))
			var w := 5.0 * k
			c.draw_polygon(PackedVector2Array([Vector2(h.x - w, top), Vector2(h.x + w, top), Vector2(h.x + w, h.y), Vector2(h.x - w, h.y)]),
				PackedColorArray([Color(col, 0), Color(col, 0), Color(col, 0.9 * (1.0 - kk)), Color(col, 0.9 * (1.0 - kk))]))
			glow(h, 22.0 * k, col, 1.0 - kk)
		})
		snd("sword", 0.5, 1.3)
	)
	mark(tg, 0.7, 1.2, col)
	at(0.72, func(): status(tg, "gần tông môn nhất", col.lerp(Color.WHITE, 0.3)))
	at(0.7, func(): add({"z": "floor", "life": 0.62, "draw": func(_f: Dictionary, _age: float, kk: float):
		var p := P(tg)
		var r := lerpf(70.0, 26.0, _ease_in(kk)) * kt
		c.draw_colored_polygon(ell(p.x, p.g, r, r * 0.34, 24), Color(0.12, 0.08, 0.12, 0.15 + 0.35 * kk))
	}))
	at(0.75, func(): add({"life": 0.4, "add": true, "draw": func(_f: Dictionary, _age: float, kk: float):
		var p := P(tg)
		star4(Vector2(p.x, sky), (8.0 + 20.0 * _bell(kk)) * kt, Color.WHITE)
		glow(Vector2(p.x, sky), (30.0 * _bell(kk) + 4.0) * kt, col, 0.9)
	}))
	var st_hit := {"x": 0.0, "y": 0.0}
	at(1.05, func():
		var p := P(tg)
		st_hit.x = p.x
		st_hit.y = p.g - 10.0 * kt
		var h := 380.0 * kt
		var w := h * 192.0 / 640.0
		var y0 := sky - 120.0
		for pass_add in [false, true]:
			var pa: bool = pass_add
			add({"life": 0.27, "add": pa, "draw": func(_f: Dictionary, _age: float, kk: float):
				var y := lerpf(y0, float(st_hit.y), _ease_in(kk))
				if not pa:
					var tl := 320.0 * kt
					var x: float = st_hit.x
					c.draw_polygon(PackedVector2Array([Vector2(x - 3, y - tl), Vector2(x + 3, y - tl), Vector2(x + 18.0 * kt, y - 40.0 * kt), Vector2(x - 18.0 * kt, y - 40.0 * kt)]),
						PackedColorArray([Color(col, 0), Color(col, 0), Color(col, 0.6), Color(col, 0.6)]))
				if tex != null:
					xf()
					c.draw_texture_rect(tex, Rect2(float(st_hit.x) - w / 2.0, y - h * 0.95, w, h), false, Color(tint, 0.5 if pa else 1.0))
			})
		every(1.06, 1.3, 0.03, func(_i: int):
			var y := lerpf(y0, float(st_hit.y), _ease_in((t + SHIFT - 1.05) / 0.27))
			part({"p": Vector2(float(st_hit.x) + randf_range(-12, 12) * kt, y - randf_range(40, 160) * kt), "v": Vector2(randf_range(-30, 30), -40) * kt,
				"life": randf_range(0.3, 0.6), "size": randf_range(2, 4) * kt, "col": col, "shape": "star"}))
		snd("ult_kiem", 0.5, 1.2)
	)
	at(1.32, func():
		var p := P(tg)
		sheet("tk2:luu_tinh", {"x": p.x, "y": p.g - 30.0 * kt, "scale": 1.0 * kt, "tint": tint, "glow": 0.4})
		stop(0.11)
		shake(13.0)
		flash(0.5)
		punch_at_p(Vector2(p.x, p.g), 0.05)
		ring({"x": p.x, "y": p.g, "r0": 10.0 * kt, "r1": 160.0 * kt, "life": 0.55, "w": 5.0, "col": col, "core": true})
		ring({"x": p.x, "y": p.g, "r0": 10.0 * kt, "r1": 240.0 * kt, "life": 0.8, "w": 2.0, "col": Color.WHITE, "alpha": 0.6})
		burst(26, Vector2(p.x, p.g), {"col": Color(0.79, 0.68, 0.53), "shape": "dust", "add": false, "sp0": 100, "sp1": 280, "flat": 0.35, "s0": 7, "s1": 14, "l0": 0.5, "l1": 1.0, "z": "floor", "k": kt})
		burst(18, Vector2(p.x, p.g - 10.0 * kt), {"col": col, "shape": "shard", "sp0": 150, "sp1": 380, "ay": 600, "l0": 0.4, "l1": 0.8, "s0": 3, "s1": 6, "ang": -PI / 2.0, "spread": 1.2, "k": kt})
		snd("ult_kiem", 0.8)
		snd("punch", 0.6, 1.15)
	)
	crack(view.xp(float(tg.pos)), view.gy(float(tg.row)), 90.0 * kt, Color.WHITE, 1.32, 1.8, 10)
	at(1.34, func():
		var p := P(tg)
		add({"z": "mid", "row": float(tg.row) - 0.01, "life": 1.6, "draw": func(_f: Dictionary, _age: float, kk: float):
			if tex == null:
				return
			var al := 1.0 if kk < 0.6 else 1.0 - (kk - 0.6) / 0.4
			var h := 380.0 * kt
			var w := h * 192.0 / 640.0
			var top: float = p.g + 26.0 * kt - h
			var vis := clampf((p.g - 2.0 - top) / h, 0.0, 1.0) # cắt phần cắm dưới đất
			xf()
			c.draw_texture_rect_region(tex, Rect2(p.x - w / 2.0, top, w, h * vis), Rect2(0, 0, 192, 640 * vis), Color(tint, al))
		})
		add({"life": 1.6, "add": true, "draw": func(_f: Dictionary, age: float, kk: float):
			if tex == null:
				return
			var al := (1.0 if kk < 0.6 else 1.0 - (kk - 0.6) / 0.4) * (0.35 + 0.15 * sin(age * 9.0))
			var h := 380.0 * kt
			var w := h * 192.0 / 640.0
			var top: float = p.g + 26.0 * kt - h
			var vis := clampf((p.g - 2.0 - top) / h, 0.0, 1.0)
			c.draw_texture_rect_region(tex, Rect2(p.x - w / 2.0, top, w, h * vis), Rect2(0, 0, 192, 640 * vis), Color(col, al))
		})
		every(1.9, 2.6, 0.08, func(_i: int): part({"p": Vector2(p.x + randf_range(-8, 8) * kt, p.g - randf_range(10, 120) * kt), "v": Vector2(randf_range(-10, 10), randf_range(-60, -25)) * kt,
			"life": randf_range(0.6, 1.1), "size": randf_range(1.5, 3) * kt, "col": col}))
	)
	focus = (Vector2(P(u).x, P(u).mid) + Vector2(P(tg).x, P(tg).mid)) * 0.5


func _s_dai_canh() -> void:
	var tv := _vfx("tk_dai_canh_tran")
	if tv.is_empty():
		return
	var cpos := Vector2(float(tv[0].to), float(tv[0].get("tr", 1.0)))
	var cx: float = view.xp(cpos.x)
	var cy: float = view.gy(cpos.y)
	var kc: float = k_at(cpos.y)
	var rx: float = float(a.r) * 76.0 * view.sc(cpos.y)
	var k: float = P(u).k
	var n := 8
	var open_t := 0.95
	# phi kiếm xuất vỏ → cong tới chỗ trên vòng kiếm trận (vòng tiếp theo vẽ ở battle_view._draw_tran theo giờ trận đồ)
	var tex: Texture2D = SkillVfx.sword_tex()
	add({"life": 1.0 - SHIFT + 0.05, "draw": func(_f: Dictionary, _age: float, _kk: float):
		if tex == null:
			return
		var dt := t + SHIFT
		for i in n:
			var t0 := 0.3 + i * 0.05
			if dt < t0:
				continue
			var kk := _ease_io((dt - t0) / (1.0 - t0))
			var q: Vector2 = view.dai_canh_sword(cx, cy, rx, kc, (dt - open_t), i)
			var h0 := _hand()
			var x := lerpf(h0.x, q.x, kk)
			var y := lerpf(h0.y, q.y, kk) - sin(kk * PI) * 120.0 * k
			var rot := atan2(q.y - h0.y - 120.0 * k * cos(kk * PI), q.x - h0.x)
			view.draw_flying_sword(c, Vector2(x, y), rot, kc, 1.0)
	})
	at(0.3, func(): snd("sword", 0.6))
	at(open_t, func():
		burst(20, Vector2(cx, cy), {"col": Color(0.16, 0.13, 0.09), "shape": "dust", "add": false, "sp0": 100, "sp1": 260, "flat": 0.34, "s0": 8, "s1": 16, "l0": 0.4, "l1": 0.8, "z": "floor", "k": kc})
		shake(4.0)
		snd("ult_kiem", 0.6, 0.85)
	)
	at(1.4, func():
		for e in view.battle.enemies:
			if e.alive and Vector2(float(e.pos) - cpos.x, float(e.row) - cpos.y).length() <= float(a.r) + 1e-6:
				status(e, "Chậm %s" % _pct(float(a.slow)), Color(0.62, 0.78, 1.0))
	)
	focus = (Vector2(P(u).x, P(u).mid) + Vector2(cx, cy - 30.0)) * 0.5


func _s_luc_mach() -> void:
	var k: float = P(u).k
	st.nodes = []
	st.i = 0
	for i in int(a.n):
		var ii := i
		at(0.35 + i * 0.1, func():
			st.nodes.append({"i": ii, "on": true})
			var f := _fp()
			burst(5, f, {"col": col, "sp0": 40, "sp1": 100, "l0": 0.2, "l1": 0.4, "s0": 1.5, "s1": 2.5, "k": k})
			snd("sword", 0.25, 1.6 + ii * 0.08)
		)
	add({"life": 3.0, "add": true, "draw": func(_f: Dictionary, age: float, _kk: float):
		var f := _fp()
		var R := 30.0 * k
		var pts := PackedVector2Array()
		var on: Array = []
		for nd in st.nodes:
			var an: float = -PI / 2.0 + float(nd.i) / 6.0 * TAU + age * 0.6
			pts.append(f + Vector2(cos(an) * R, sin(an) * R * 0.8))
			on.append(nd.on)
		if pts.size() > 1:
			var line := pts.duplicate()
			if pts.size() == 6:
				line.append(pts[0])
			c.draw_polyline(line, Color(col, 0.7), 1.5, true)
		var dt := t + SHIFT
		if pts.size() == 6 and dt < 1.0:
			for i in 6:
				c.draw_line(pts[i], pts[(i + 2) % 6], Color(col, 0.35), 1.2, true)
		for i in pts.size():
			if on[i]:
				glow(pts[i], 9.0 * k, col, 1.0)
		if dt < 1.05:
			glow(f, (10.0 + st.nodes.size() * 3.0) * k, col, 0.8)
		var any_on := false
		for o in on:
			any_on = any_on or o
		if not any_on and pts.size() == 6:
			_f.life = minf(float(_f.life), age + 0.05)
	})
	var es: Array = view.battle.enemies.filter(func(e): return e.alive and view.battle.dist(u, e) <= float(u.range) + float(a.extra) + 1e-6)
	if not es.is_empty():
		var far: float = 0.0
		for e in es:
			far = maxf(far, float(e.pos))
		focus = (Vector2(P(u).x, P(u).mid) + Vector2(view.xp(far), P(u).mid)) * 0.5


func _fp() -> Vector2:
	var h := _hand()
	var k: float = P(u).k
	return h + Vector2(6.0 * k, -2.0 * k)


## Một đạo Lục Mạch (vfx sim tới mỗi 0,1 s giây trận): tranh tk2 kéo giãn từ đầu ngón tới đích, loé đầu ngón, nổ chí mạng.
func _beam(v: Dictionary) -> void:
	var tg = _find(float(v.to), float(v.get("tr", 1.0)))
	if tg == null:
		return
	var k: float = P(u).k
	var ki: int = st.get("i", 0)
	st.i = ki + 1
	for nd in st.get("nodes", []):
		if int(nd.i) == ki:
			nd.on = false
	var f := _fp()
	var p := P(tg)
	sheet("tk2:luc_mach", {"x": f.x, "y": f.y, "x2": p.x, "y2": p.chest, "h": 70.0 * k, "tint": col, "over": 20.0 * k, "glow": 0.5})
	add({"life": 0.1, "add": true, "draw": func(_f: Dictionary, _age: float, kk: float): glow(f, 26.0 * k, col, 1.0 - kk)})
	sheet("px:skill:sk_crit_hit:" + el, {"x": p.x, "y": p.chest, "scale": 0.45 * p.k * 1.6, "anchor": "p"})
	burst(6, Vector2(p.x, p.chest), {"col": col, "shape": "spark", "sp0": 140, "sp1": 300, "l0": 0.15, "l1": 0.3, "ang": 0.0, "spread": 0.8, "k": k})
	shake(3.0)
	snd("sword", 0.4, 1.2 + ki * 0.06)
	var bh = null
	for o in view.battle.enemies:
		if not o.alive or is_same(o, tg) or absf(float(o.row) - float(tg.row)) > 0.5:
			continue
		var dx: float = float(o.pos) - float(tg.pos)
		if dx >= 0.0 and dx <= float(a.pierce_r) and (bh == null or float(o.pos) < float(bh.pos)):
			bh = o
	if bh != null:
		var q := P(bh)
		add({"life": 0.14, "add": true, "draw": func(_f: Dictionary, _age: float, kk: float): c.draw_line(Vector2(p.x, p.chest), Vector2(q.x + 20.0 * k, q.chest), Color(col, 1.0 - kk), 2.0, true)})


func _s_tich_ta() -> void:
	var tv := _vfx("tk_tich_ta")
	var tgs: Array = []
	for v in tv:
		var e = _find(float(v.to), float(v.get("tr", 1.0)))
		if e != null and not tgs.has(e):
			tgs.append(e)
	var k: float = P(u).k
	var gold := Color(0.96, 0.9, 0.63)
	var tex := img("phu_tich_ta")
	var talis: Array = []
	for i in tgs.size():
		talis.append({"i": i, "e": tgs[i], "burnt": false})
		rel[view._rkey(tgs[i])] = 1.18 + i * 0.09 - SHIFT
	at(0.3, func(): snd("pop", 0.4, 1.4))
	add({"life": 1.6 - SHIFT, "draw": func(_f: Dictionary, _age: float, _kk: float):
		var dt := t + SHIFT
		if dt < 0.3:
			return
		var h := _hand()
		for ta in talis:
			if ta.burnt:
				continue
			var ii := float(ta.i) - float(talis.size() - 1) * 0.5
			var fan := Vector2(h.x + ii * 22.0 * k, h.y - 30.0 * k + absf(ii) * 6.0 * k)
			var rot0 := ii * 0.35
			var q := P(ta.e)
			var dest := Vector2(q.x, q.top - 30.0 * k)
			var pos: Vector2
			var rot := 0.0
			var s := 1.0
			if dt < 0.8:
				var kk := _ease_out((dt - 0.3) / 0.4)
				pos = h.lerp(fan, kk)
				rot = rot0 * kk
				s = 0.5 + 0.5 * kk
			elif dt < 1.15:
				var kk := _ease_io((dt - 0.8 - float(ta.i) * 0.03) / 0.32)
				pos = fan.lerp(dest, kk) - Vector2(0, sin(PI * clampf(kk, 0.0, 1.0)) * 70.0 * k)
				rot = rot0 + kk * TAU
			else:
				pos = dest + Vector2(0, sin(dt * 5.0 + float(ta.i)) * 3.0)
				rot = sin(dt * 3.0 + float(ta.i)) * 0.15
			var sz := Vector2(32.0, 56.0) * k * s
			if tex != null:
				art_at(tex, pos, sz, rot, Color.WHITE, 1.0)
			else:
				xf(pos, rot)
				c.draw_rect(Rect2(-sz * 0.4, sz * 0.8), Color(0.91, 0.78, 0.38))
				xf()
	})
	add({"life": 1.6 - SHIFT, "add": true, "draw": func(_f: Dictionary, _age: float, _kk: float):
		var dt := t + SHIFT
		if dt < 0.3:
			return
		for ta in talis:
			if ta.burnt:
				continue
			var q := P(ta.e)
			var p0 := _hand() if dt < 0.8 else Vector2(q.x, q.top - 30.0 * k)
			if dt >= 0.8 and dt < 1.15:
				continue
			glow(p0, 30.0 * k, Color(0.91, 0.78, 0.38), 0.35 + 0.2 * sin(dt * 10.0))
	})
	at(0.82, func(): snd("pop", 0.4, 1.1))
	at(1.1, func():
		for e in tgs:
			var ee = e
			add({"z": "floor", "life": 2.2, "draw": func(_f: Dictionary, age: float, kk: float):
				var p := P(ee)
				var al := minf(1.0, age * 6.0) * (1.0 - _ease_in(kk))
				var r: float = 40.0 * p.k
				var r2: float = 26.0 * p.k
				c.draw_polyline(ell(p.x, p.g, r, r * 0.34, 32), Color(gold, 0.9 * al), 1.6, true)
				for i in 8:
					var an := float(i) / 8.0 * TAU + age * 1.5
					c.draw_line(Vector2(p.x + cos(an) * r2, p.g + sin(an) * r2 * 0.34), Vector2(p.x + cos(an + 0.4) * r, p.g + sin(an + 0.4) * r * 0.34), Color(gold, 0.9 * al), 1.4, true)
			})
	)
	for i in tgs.size():
		var ii := i
		at(1.18 + i * 0.09, func():
			var e = tgs[ii]
			talis[ii].burnt = true
			var p := P(e)
			sheet("tk2:tich_ta", {"x": p.x, "y": p.g + 4.0 * p.k, "anchor": "b", "scale": 0.78 * p.k, "glow": 0.25})
			burst(12, Vector2(p.x, p.top - 30.0 * k), {"col": Color(0.48, 0.35, 0.23), "shape": "dust", "add": false, "sp0": 20, "sp1": 80, "ay": -60, "l0": 0.6, "l1": 1.1, "s0": 2, "s1": 4, "k": k})
			burst(10, Vector2(p.x, p.g), {"col": gold, "shape": "spark", "sp0": 120, "sp1": 280, "l0": 0.2, "l1": 0.4, "flat": 0.4, "k": k})
			shake(6.0)
			flash(0.18, Color(1, 0.96, 0.78))
			snd("zap", 0.5, randf_range(0.9, 1.1))
			if ii == 0:
				snd("ult_loi", 0.6)
		)
	at(1.5, func():
		for e in tgs:
			status(e, "Chậm %s" % _pct(float(a.slow)), Color(1, 0.89, 0.54))
	)
	add({"life": 2.6 - SHIFT, "draw": func(_f: Dictionary, _age: float, _kk: float): pass}) # giữ cảnh tới hết xích điện
	add({"life": 2.6 - SHIFT, "add": true, "draw": func(_f: Dictionary, age: float, _kk: float):
		var dt := t + SHIFT
		if dt < 1.3:
			return
		for e in tgs:
			if float(e.slow_t) <= 0.0 or not e.alive:
				continue
			var p := P(e)
			var al := minf(1.0, float(e.slow_t) * 2.0) * minf(1.0, (dt - 1.3) * 5.0)
			var pts := PackedVector2Array()
			for i in 15:
				var an := float(i) / 14.0 * TAU
				pts.append(Vector2(p.x + cos(an) * 30.0 * p.k, p.g - 6.0 * p.k + sin(an) * 10.0 * p.k + (-5.0 if i % 2 == 1 else 4.0) * p.k * sin(age * 40.0 + i)))
			bolt(pts, gold, 1.2, al)
	})
	if not tgs.is_empty():
		focus = (Vector2(P(u).x, P(u).mid) + Vector2(P(tgs[0]).x, P(tgs[0]).mid)) * 0.5


func _s_loi_tran() -> void:
	var tv := _vfx("tk_loi_tran")
	if tv.is_empty():
		return
	var cpos := Vector2(float(tv[0].to), float(tv[0].get("tr", 1.0)))
	var cx: float = view.xp(cpos.x)
	var cy: float = view.gy(cpos.y)
	var rx: float = float(a.r) * 76.0 * view.sc(cpos.y)
	var ry: float = float(a.r) * ROW_PX
	var k: float = P(u).k
	at(0.3, func():
		add({"life": 0.75, "add": true, "draw": func(_f: Dictionary, _age: float, kk: float):
			var p := P(u)
			var o := Vector2(p.hand.x + 20.0 * k, p.top - 10.0 * k)
			var path := [Vector2(0, 0), Vector2(18, -14), Vector2(8, 2), Vector2(30, -6), Vector2(16, 14), Vector2(36, 18)]
			var nn := mini(path.size(), int(kk * 1.6 * path.size()) + 1)
			var pts := PackedVector2Array()
			for i in nn:
				pts.append(o + path[i] * k * 1.4)
			bolt(pts, col, 2.2 * k, minf(1.0, (1.0 - kk) * 3.0))
		})
		snd("zap", 0.35, 1.5)
	)
	at(0.45, func(): snd("zap", 0.3, 1.7))
	at(0.6, func(): snd("zap", 0.3, 1.9))
	at(0.7, func():
		var h := _hand()
		var top: float = P(u).top
		add({"life": 0.2, "draw": func(_f: Dictionary, _age: float, kk: float):
			var x := lerpf(h.x, cx, _ease_in(kk))
			var y := lerpf(top, cy - 20.0, kk) - sin(kk * PI) * 60.0 * k
			xf(Vector2(x, y), kk * 12.0)
			c.draw_rect(Rect2(-7.0 * k, -12.0 * k, 14.0 * k, 24.0 * k), Color(0.91, 0.78, 0.38))
			xf()
		})
		add({"life": 0.2, "add": true, "draw": func(_f: Dictionary, _age: float, kk: float):
			var x := lerpf(h.x, cx, _ease_in(kk))
			var y := lerpf(top, cy - 20.0, kk) - sin(kk * PI) * 60.0 * k
			glow(Vector2(x, y), 20.0 * k, col, 0.8)
		})
	)
	at(0.9, func():
		flash(0.25)
		shake(5.0)
		ring({"x": cx, "y": cy, "r0": 10.0, "r1": rx * 1.1, "life": 0.4, "w": 4.0, "col": col, "ry_k": ry / rx, "core": true})
		snd("ult_loi", 0.6, 0.8)
	)
	focus = (Vector2(P(u).x, P(u).mid) + Vector2(cx, cy - 30.0)) * 0.5


func _s_ngu_loi() -> void:
	var k: float = P(u).k
	var reach: float = float(u.range) + float(a.extra)
	var cands: Array = view.battle.in_range(u, view.battle.enemies, reach)
	var tg = null
	for e in cands:
		if tg == null or float(e.hp) > float(tg.hp) + 1e-6:
			tg = e
	st.tg = tg
	var sky: float = _sky(tg) - NGU_LOI_LIFT * k
	if tg != null:
		mark(tg, 0.3, 0.8, col)
		at(0.32, func(): status(tg, "nhiều máu nhất", col.lerp(Color.WHITE, 0.3)))
	at(0.3, func():
		dim_to = 0.22
		var h := _hand()
		sheet("tk2:ngu_loi_tu", {"x": h.x + 8.0 * k, "y": h.y - 10.0 * k, "scale": 0.55 * k, "tint": col, "glow": 0.4})
		snd("zap", 0.4, 0.6)
	)
	var cloud := img("may_loi")
	at(0.3, func():
		var dcol := col.lerp(Color(0.235, 0.235, 0.29), 0.82)
		for pass_add in [false, true]:
			var pa: bool = pass_add
			add({"life": 2.4, "add": pa, "draw": func(_f: Dictionary, age: float, _kk: float):
				var e = st.tg
				if e == null:
					return
				var tx: float = P(e).x
				var grow := _ease_out(minf(1.0, age / 0.6))
				var fade := 1.0 - (age - 1.6) / 0.8 if age > 1.6 else 1.0
				var w := 560.0 * k * (0.5 + 0.5 * grow)
				var hh := w * 288.0 / 768.0
				if cloud != null:
					if not pa:
						art_at(cloud, Vector2(tx, sky), Vector2(w, hh), age * 0.25, dcol, 0.9 * grow * fade)
					else:
						art_at(cloud, Vector2(tx, sky), Vector2(w, hh) * 0.7, -age * 0.25, col, 0.25 * grow * fade)
				if pa and age < 0.7:
					var sd := int(age * 18.0)
					if sd % 3 == 0:
						bolt(jag(Vector2(tx - 120.0 * k + (sd * 37) % 240 * k, sky - 10.0), Vector2(tx - 60.0 * k + (sd * 53) % 120 * k, sky + 30.0 * k), sd + 1, 5, 14.0 * k), col, 1.2, 0.8 * fade)
			})
	)
	gather(func(): var h := _hand(); return h + Vector2(8.0 * k, -10.0 * k), col, 0.3, 0.6, 26, 110.0, k)
	at(0.5, func(): snd("zap", 0.3, 0.8))
	at(0.75, func(): snd("zap", 0.3, 1.0))
	if tg != null:
		focus = (Vector2(P(u).x, P(u).mid) + Vector2(P(tg).x, P(tg).mid)) * 0.5 - Vector2(0.0, 40.0) # nhìn lên mây


## Thiên lôi giáng (vfx sim tk_ngu_loi tới sau 0,5 s tụ lôi): cột sét tk2 + nổ pixelfx theo hành, chớp, rung, vết nứt.
func _strike(v: Dictionary) -> void:
	var tg = _find(float(v.to), float(v.get("tr", 1.0)))
	if tg == null:
		_wait_over()
		return
	st.tg = tg
	var p := P(tg)
	var kt: float = p.k
	var sky: float = _sky(tg) - NGU_LOI_LIFT * kt
	var colh: float = (p.g + 10.0 * kt) - sky
	var scl: float = colh / 640.0 * 1.02
	impact = t + 0.1 # số / phản ứng của thiên lôi hiện khi cột sét đã giáng
	rel.clear()
	sheet("tk2:ngu_loi", {"x": p.x, "y": p.g + 10.0 * kt, "anchor": "b", "scale": scl, "sx": 1.6, "tint": col, "glow": 0.55})
	sheet("tk2:ngu_loi", {"x": p.x, "y": p.g + 10.0 * kt, "anchor": "b", "scale": scl, "sx": 1.25, "tint": col.lerp(Color.WHITE, 0.7), "add": true, "alpha": 0.8})
	sheet("px:tk:tk_ngu_loi_no:" + el, {"x": p.x, "y": p.g, "anchor": "p", "scale": 1.1 * kt})
	sheet("px:tk:tk_ngu_loi_dat:" + el, {"x": p.x, "y": p.g, "anchor": "p", "scale": 1.1 * kt, "z": "floor"})
	flash(0.9)
	stop(0.13)
	shake(16.0)
	punch_at_p(Vector2(p.x, p.g - 60.0 * kt), 0.06)
	dim_to = 0.0
	status(tg, "Choáng %ss" % _num(float(a.stun) * (0.5 if tg.boss else 1.0)), Color(1, 0.89, 0.48))
	ring({"x": p.x, "y": p.g, "r0": 10.0 * kt, "r1": 200.0 * kt, "life": 0.6, "w": 5.0, "col": col, "core": true})
	var rx: float = float(a.splash_r) * 76.0 * p.s
	ring({"x": p.x, "y": p.g, "r0": 10.0 * kt, "r1": rx, "life": 0.45, "w": 3.0, "col": Color.WHITE, "ry_k": ROW_PX / (76.0 * p.s), "fill": true})
	burst(30, Vector2(p.x, p.g - 10.0 * kt), {"col": col, "shape": "spark", "sp0": 200, "sp1": 520, "l0": 0.25, "l1": 0.55, "ang": -PI / 2.0, "spread": 1.4, "k": kt})
	burst(22, Vector2(p.x, p.g), {"col": Color(0.73, 0.65, 0.54), "shape": "dust", "add": false, "sp0": 80, "sp1": 240, "flat": 0.35, "s0": 8, "s1": 16, "l0": 0.6, "l1": 1.2, "z": "floor", "k": kt})
	var ts := t + SHIFT
	crack(p.x, p.g, 120.0 * kt, Color.WHITE.lerp(KIM, 0.3), ts, 2.2, 11)
	var tx: float = p.x
	var ty: float = p.g
	every(ts + 0.4, ts + 1.6, 0.12, func(_i: int):
		var ang := randf_range(0.0, TAU)
		var r := randf_range(20.0, 110.0) * kt
		var q := Vector2(tx + cos(ang) * r, ty + sin(ang) * r * 0.34)
		var sd := randi_range(1, 9999)
		var q2 := q + Vector2(randf_range(-30, 30), randf_range(-8, 8)) * kt
		add({"life": 0.12, "add": true, "draw": func(_f: Dictionary, _age: float, kk: float): bolt(jag(q, q2, sd, 4, 6.0 * kt), col, 1.0, 1.0 - kk)})
		part({"p": Vector2(tx + randf_range(-30, 30) * kt, ty - randf_range(0, 20) * kt), "v": Vector2(randf_range(-10, 10), randf_range(-50, -30)) * kt,
			"life": randf_range(1.0, 1.6), "size": randf_range(10, 18) * kt, "col": Color(0.42, 0.38, 0.35), "shape": "dust", "add": false, "drag": 0.5, "grow": 1.5}))
	snd("ult_loi", 0.9, 0.7)
	snd("punch", 0.7, 0.5)
	focus = focus.lerp(Vector2(p.x, p.mid - 20.0), 0.6) # đòn đã giáng: khung lia về phía đích
	_wait_over()


func _lan(v: Dictionary) -> void:
	var a0 = _find(float(v.from), float(v.get("fr", 1.0)))
	var b0 = _find(float(v.to), float(v.get("tr", 1.0)))
	if a0 == null or b0 == null:
		return
	var p0 := P(a0)
	var p1 := P(b0)
	sheet("tk2:ngu_loi_lan", {"x": p0.x, "y": p0.chest, "x2": p1.x, "y2": p1.chest, "h": 80.0 * p0.k, "tint": col, "glow": 0.5})


func _s_dai_hoan() -> void:
	var ov := _vfx("tk_dai_hoan_orb")
	var chosen: Array = []
	for v in ov:
		var o = _find(float(v.to), float(v.get("tr", 1.0)), true)
		if o != null and not chosen.has(o):
			chosen.append(o)
	var k: float = P(u).k
	var gold := Color(1, 0.84, 0.37)
	for i in chosen.size():
		var o = chosen[i]
		var rank := i
		mark(o, 0.35, 1.0, KIM)
		at(0.35, func(): add({"z": "ui", "life": 0.9, "draw": func(_f: Dictionary, age: float, _kk: float):
			var p := P(o)
			var al := minf(1.0, age * 5.0) * minf(1.0, (0.9 - age) * 5.0)
			var txt := "công %s  #%d" % [_num(float(o.dmg)), rank + 1]
			var fnt: Font = view.font()
			xf()
			c.draw_string_outline(fnt, Vector2(p.x - 60, p.top - 14.0), txt, HORIZONTAL_ALIGNMENT_CENTER, 120, 10, 4, Color(0.08, 0.04, 0.02, 0.85 * al))
			c.draw_string(fnt, Vector2(p.x - 60, p.top - 14.0), txt, HORIZONTAL_ALIGNMENT_CENTER, 120, 10, Color(gold, al))
		}))
	at(0.4, func():
		snd("pop", 0.5)
		add({"life": 1.1, "add": true, "draw": func(_f: Dictionary, age: float, _kk: float):
			var h := _hand()
			glow(h - Vector2(0, 14.0 * k), (22.0 + 6.0 * sin(age * 12.0)) * k, KIM, 0.7 * minf(1.0, age * 5.0) * minf(1.0, (1.1 - age) * 4.0))
		})
	)
	for i in chosen.size():
		var o = chosen[i]
		var ii := i
		var t0 := 0.9 + i * 0.07
		at(t0, func():
			var from := _hand() - Vector2(0, 16.0 * k)
			add({"life": 0.38, "add": true, "draw": func(_f: Dictionary, _age: float, kk: float):
				var q := P(o)
				var x := lerpf(from.x, q.x, _ease_io(kk))
				var y := lerpf(from.y, q.chest, _ease_io(kk)) - sin(kk * PI) * 80.0 * k
				glow(Vector2(x, y), 14.0 * k, KIM, 1.0)
			})
			add({"life": 0.38, "draw": func(_f: Dictionary, _age: float, kk: float):
				var q := P(o)
				var x := lerpf(from.x, q.x, _ease_io(kk))
				var y := lerpf(from.y, q.chest, _ease_io(kk)) - sin(kk * PI) * 80.0 * k
				c.draw_circle(Vector2(x, y), 4.0 * k, Color(1, 0.88, 0.54))
			})
			every(t0, t0 + 0.35, 0.03, func(_j: int):
				var q := P(o)
				var kk := clampf((t + SHIFT - t0) / 0.38, 0.0, 1.0)
				part({"p": Vector2(lerpf(from.x, q.x, _ease_io(kk)), lerpf(from.y, q.chest, _ease_io(kk)) - sin(kk * PI) * 80.0 * k), "v": Vector2(0, 10),
					"life": 0.4, "size": 2.4 * k, "col": KIM}))
		)
		at(1.28 + i * 0.07, func():
			sheet("tk2:dai_hoan_orb", {"follow": o, "fy": "chest", "scale": 0.5 * k, "glow": 0.3})
			snd("pop", 0.35, 1.3 + ii * 0.1)
			if ii == 0:
				snd("ult_dan", 0.5, 1.2)
		)
		at(1.32 + i * 0.07, func():
			var txt := "+%s công · +%s tốc" % [_pct(float(a.atk) * pw), _pct(float(a.aspd) * pw)]
			status(o, txt, gold)
			var last: Dictionary = fx[fx.size() - 1]
			if last.get("is_st", false):
				last.y = float(last.y) - ii * 14.0
		)
		rel[view._rkey(o)] = 1.28 + i * 0.07 - SHIFT
	focus = Vector2(P(u).x, P(u).mid)
	if not chosen.is_empty():
		var sx := 0.0
		for o in chosen:
			sx += P(o).x
		focus = Vector2((P(u).x + sx / chosen.size()) * 0.5, P(u).mid)


func _s_tu_linh() -> void:
	var tv := _vfx("tk_tu_linh")
	if tv.is_empty():
		return
	var cpos := Vector2(float(tv[0].to), float(tv[0].get("tr", 1.0)))
	var cx: float = view.xp(cpos.x)
	var cy: float = view.gy(cpos.y)
	var kc: float = k_at(cpos.y)
	var k: float = P(u).k
	gather(func(): return _hand(), MOC, 0.3, 0.6, 30, 110.0, k)
	at(0.85, func():
		var h := _hand()
		add({"life": 0.2, "add": true, "draw": func(_f: Dictionary, _age: float, kk: float):
			var x := lerpf(h.x, cx, _ease_out(kk))
			var y := lerpf(h.y, cy - 10.0, kk) - sin(kk * PI) * 60.0 * k
			glow(Vector2(x, y), 16.0 * k, MOC, 1.0)
		})
	)
	at(1.02, func():
		sheet("px:tk:tk_tu_linh_lap:Mộc", {"x": cx, "y": cy, "anchor": "p", "scale": 1.2 * kc * 1.4})
		flash(0.2, Color(0.85, 1.0, 0.82))
		snd("ult_dan", 0.7)
	)
	focus = (Vector2(P(u).x, P(u).mid) + Vector2(cx, cy - 30.0)) * 0.5


func _s_nhuyen_can() -> void:
	var rv := _vfx("tk_nhuyen_can_rac")
	if rv.is_empty():
		return
	var cpos := Vector2(float(rv[0].to), float(rv[0].get("tr", 1.0)))
	var cx: float = view.xp(cpos.x)
	var cy: float = view.gy(cpos.y)
	var kc: float = k_at(cpos.y)
	var rx: float = float(a.r) * 76.0 * view.sc(cpos.y)
	var ry: float = float(a.r) * ROW_PX
	var k: float = P(u).k
	var lilac := Color(0.71, 0.48, 0.84)
	at(0.4, func():
		var h := _hand()
		snd("sword", 0.25, 0.6)
		add({"life": 0.5, "draw": func(_f: Dictionary, _age: float, kk: float):
			var x := lerpf(h.x, cx, kk)
			var y := lerpf(h.y, cy - 60.0 * kc, kk) - sin(kk * PI) * 110.0 * k
			xf(Vector2(x, y), kk * 10.0)
			c.draw_colored_polygon(ell(0, 0, 9.0 * k, 11.0 * k, 16), Color(0.77, 0.54, 0.9))
			c.draw_rect(Rect2(-4.0 * k, -14.0 * k, 8.0 * k, 5.0 * k), Color(0.91, 0.83, 0.96))
			xf()
		})
	)
	at(0.9, func():
		sheet("tk2:nhuyen_can_rac", {"x": cx, "y": cy - 60.0 * kc, "scale": 0.95 * kc})
		shake(3.0)
		snd("pop", 0.6)
		snd("ult_dan", 0.5, 0.8)
		var tex := img("huong_hoa")
		if tex != null:
			add({"life": 1.6, "draw": func(_f: Dictionary, _age: float, kk: float):
				var s := (160.0 + 260.0 * _ease_out(kk)) * kc
				art_at(tex, Vector2(cx, cy - 70.0 * kc + 30.0 * kc * kk), Vector2(s, s), kk * 0.8, Color.WHITE, minf(1.0, kk * 6.0) * (1.0 - _ease_in(kk)))
			})
		for i in 26:
			var an := randf_range(0.0, TAU)
			var sp := randf_range(60.0, 220.0) * kc
			part({"p": Vector2(cx, cy - 60.0 * kc), "v": Vector2(cos(an) * sp, sin(an) * sp * 0.6 - 60.0 * kc), "ay": 50.0 * kc, "life": randf_range(1.2, 2.2),
				"size": randf_range(4, 8) * kc, "col": Color(0.85, 0.66, 0.94) if randf() < 0.7 else Color(0.75, 0.91, 0.86), "shape": "petal", "add": false, "drag": 1.6, "vr": randf_range(-6, 6)})
	)
	at(0.95, func(): add({"z": "floor", "life": 2.2, "draw": func(_f: Dictionary, age: float, kk: float):
		var open := _ease_out(minf(1.0, age / 0.5))
		var al := minf(1.0, (2.2 - age) / 0.6)
		for i in 6:
			var an := age * 0.4 + i
			var o := Vector2(cos(an), sin(an) * ry / rx) * rx * 0.3
			var rr := rx * 0.8 * open
			xf(Vector2(cx, cy) + o, 0.0, Vector2(rr, rr * ry / rx) / 32.0)
			c.draw_texture_rect(glow_tex(), Rect2(-32, -32, 64, 64), false, Color(lilac, 0.3 * al))
		xf()
		dashed(cx, cy, rx * open, ry * open, age * 6.0, Color(0.85, 0.66, 0.94, 0.6 * al * open), 1.5)
	}))
	at(1.05, func():
		for e in view.battle.enemies:
			if e.alive and float(e.get("nc_t", 0.0)) > 0.0 and Vector2(float(e.pos) - cpos.x, float(e.row) - cpos.y).length() <= float(a.r) + 1e-6:
				var amt := minf(float(a.cap), float(a.amt) * pw) * (0.5 if e.boss else 1.0)
				status(e, "−%s công/tốc%s" % [_pct(amt), " (boss nửa)" if e.boss else ""], Color(0.85, 0.66, 0.94))
	)
	every(1.2, 2.4, 0.2, func(_i: int): part({"p": Vector2(cx + randf_range(-rx, rx) * 0.8, cy - randf_range(0, 30) * kc), "v": Vector2(randf_range(-10, 10), randf_range(-30, -12)) * kc,
		"life": randf_range(1.0, 1.6), "size": randf_range(8, 14) * kc, "col": Color(0.79, 0.63, 0.9), "shape": "dust", "add": false, "drag": 0.4, "grow": 1.2, "alpha": 0.6}))
	focus = (Vector2(P(u).x, P(u).mid) + Vector2(cx, cy - 30.0)) * 0.5


# ======================================================================= tiện ích
## Đích của lần ra chiêu = người có số (giữ lại) hoặc phản ứng nhận đòn trong khung ra chiêu (view ghi held_keys).
func _targets() -> Array:
	var out: Array = []
	for e in view.battle.enemies:
		if held.has(view._rkey(e)):
			out.append(e)
	return out


## Độ cao "trời" cho mây / sao trên đích (mép trên sân bị cắt khi phóng khung: không lên cao quá).
## Ngự Lôi: mây giông và gốc cột sét đặt cao hơn _sky chừng này (px × cỡ người).
const NGU_LOI_LIFT := 50.0

func _sky(e = null) -> float:
	if e == null:
		return 112.0
	return maxf(124.0, float(P(e).top) - 80.0)


func _num(x: float) -> String:
	var r := snappedf(x, 0.1)
	return str(int(r)) if is_equal_approx(r, roundf(r)) else String.num(r, 1).replace(".", ",")


func _pct(x: float) -> String:
	return "%d%%" % roundi(x * 100.0)
