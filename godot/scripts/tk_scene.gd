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
const Txt = preload("res://scripts/text.gd")
const Actives = preload("res://scripts/actives.gd")
const SkillVfx = preload("res://scripts/skill_vfx.gd")

const SHIFT := 0.25 # giây demo → giây cảnh: t = demo − SHIFT (demo hiện tên chiêu ở 0,25)
const DK := 0.52 # px demo (ở s = 1) → px sân ở sc = 1 (chibi demo 178·s, trên sân 88·sc)
const ROW_PX := 54.0 # px dọc một đơn vị độ sâu trên sân (gy 236 → 344 cho độ sâu 0 → 2)
const FLOOR_K := 0.42 # ry/rx của vòng nằm trên mặt sân (cùng độ dẹt với trận Đan sư)
const KIM := Color(0.878, 0.761, 0.353) # #E0C25A
const MOC := Color(0.361, 0.722, 0.361) # #5CB85C
const GREY := Color(0.81, 0.78, 0.72)
const ART := "res://assets/fx/tk_art/%s.png"
const POSE_DIR := "res://assets/characters_pose/%s.png"
## Tranh phụ kịch bản dùng (fx/tk_art; ho_lo_dan chỉ là dự phòng của demo khi thiếu tư thế cầm hồ lô — không dùng).
const ARTS := ["chuong_an", "kiem_sao_bang", "phu_tich_ta", "may_loi", "huong_hoa"]
## Tư thế thi triển: [ảnh, t0, t1 (giây demo), điểm tay trong ô 256 (null = tay mặc định), ngả, nhún].
const POSE := {
	"thu.thu_hong": ["../characters/ngu_thu", 0.4, 1.75, null, 0.04, 6.0],
	"thu.linh_khe": ["../characters/ngu_thu", 0.38, 1.35, Vector2(207, 58), 0.0, 0.0],
	"thu.an_hon": ["../characters/ngu_thu", 0.38, 1.35, Vector2(207, 58), 0.0, 0.0],
	"thu.hop_nhat": ["../characters/ngu_thu", 0.3, 1.5, Vector2(127, 10), 0.0, 4.0],
	"thu.phe_linh": ["../characters/ngu_thu", 0.38, 1.35, Vector2(207, 58), 0.0, 0.0],
	"thu.ho_anh": ["../characters/ngu_thu", 0.28, 1.45, Vector2(127, 10), 0.04, 4.0],
	"tran.phong_an": ["../characters/tran_su", 0.28, 1.1, Vector2(207, 60), 0.04, 0.0],
	"tran.cam_lo": ["../characters/tran_su", 0.28, 1.15, Vector2(207, 60), 0.0, 0.0],
	"tran.huyen_mon": ["../characters/tran_su", 0.38, 1.0, Vector2(207, 60), 0.0, 0.0],
	"khoi.thien_ti": ["../characters/khoi_loi", 0.3, 1.4, Vector2(207, 54), 0.04, 0.0],
	"khoi.lien_no": ["../characters/khoi_loi", 0.3, 1.75, Vector2(212, 58), 0.04, 0.0],
	"khoi.khien_hon": ["../characters/khoi_loi", 0.3, 1.4, Vector2(207, 54), 0.04, 0.0],
	"khoi.the_menh": ["../characters/khoi_loi", 0.3, 1.4, Vector2(207, 54), 0.04, 0.0],
	"khoi.bao_liet": ["../characters/khoi_loi", 0.3, 1.3, Vector2(212, 58), 0.04, 0.0],
	"khoi.co_quan": ["../characters/khoi_loi", 0.28, 1.6, Vector2(207, 54), 0.04, 0.0],
	"the.su_tu_hong": ["the_gam", 0.4, 1.75, null, 0.04, 6.0],
	"the.minh_vuong": ["the_an", 0.5, 5.0, null, 0.04, 0.0],
	"the.khang_long": ["the_chuong", 0.9, 1.9, Vector2(240, 82), 0.06, 0.0],
	"kiem.luu_tinh": ["kiem_thien", 0.28, 1.45, Vector2(127, 10), 0.04, 4.0],
	"kiem.dai_canh": ["kiem_ngu", 0.28, 1.6, Vector2(170, 36), 0.04, 0.0],
	"kiem.luc_mach": ["kiem_chi", 0.3, 1.75, Vector2(213, 82), 0.04, 0.0],
	"loi.tich_ta": ["loi_nem", 0.3, 1.4, Vector2(200, 60), 0.04, 0.0],
	"loi.loi_tran": ["loi_phu", 0.28, 1.1, Vector2(218, 92), 0.04, 0.0],
	"loi.ngu_loi": ["loi_dan", 0.28, 1.5, Vector2(172, 24), 0.04, 0.0],
	# Đan sư: mọi chiêu một tư thế kết ấn dẫn đan (gói Dan-Motion-Godot; bỏ dan_holo/dan_an/dan_nem), tay = quả đan tụ
	"dan.dai_hoan": ["dan_ket_an", 0.38, 1.35, Vector2(210, 82), 0.0, 0.0],
	"dan.tu_linh": ["dan_ket_an", 0.28, 1.15, Vector2(210, 82), 0.0, 0.0],
	"dan.nhuyen_can": ["dan_ket_an", 0.38, 1.0, Vector2(210, 82), 0.0, 0.0],
}
## Điểm trúng (số sát thương hiện) và hết pha đóng băng, giây demo. wait: chờ sự kiện sim tại giây demo ấy
## (từ giây demo sim_from trận chạy chậm wait_k — trước đó đứng hẳn): "strike" = thiên lôi giáng (vfx tk_ngu_loi, sim tụ
## lôi 0,5 s), "beams" = hết 6 đạo Lục Mạch (mỗi đạo 0,1 s trận). Hết chờ thì đóng băng thêm after giây.
# Chỉ ghép tên sự kiện mô phỏng. Cảnh giữ nguyên id tuyệt kĩ.
const VISUAL := {
	"tran.phong_an": "loi.loi_tran", "tran.cam_lo": "dan.tu_linh", "tran.huyen_mon": "dan.nhuyen_can",
}
const TIMING := {
	"thu.thu_hong": {"impact": 1.22, "end": 1.9},
	"thu.linh_khe": {"impact": 1.28, "end": 1.65},
	"thu.an_hon": {"impact": 1.28, "end": 1.65},
	"thu.hop_nhat": {"impact": 1.1, "end": 1.6},
	"thu.phe_linh": {"impact": 1.1, "end": 1.7},
	"thu.ho_anh": {"impact": 1.32, "end": 1.95},
	"tran.phong_an": {"impact": 0.9, "end": 1.5},
	"tran.cam_lo": {"impact": 1.02, "end": 1.5},
	"tran.huyen_mon": {"impact": 1.05, "end": 1.5},
	"khoi.thien_ti": {"impact": 1.18, "end": 1.75},
	"khoi.lien_no": {"impact": 1.0, "end": 1.65},
	"khoi.khien_hon": {"impact": 1.18, "end": 1.75},
	"khoi.the_menh": {"impact": 1.1, "end": 1.6},
	"khoi.bao_liet": {"impact": 0.95, "end": 1.4},
	"khoi.co_quan": {"impact": 0.95, "end": 1.5},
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
const OPEN := {}
const OWNS := ["tk_the_menh", "tk_bao_liet", "tk_hop_nhat", "tk_phe_linh", "tk_an_hon", "tk_khien_hon", "tk_linh_khe", "tk_ho_anh", "tk_thien_ti", "tk_lien_no", "tk_co_quan", "tk_thu_hong", "tk_thu_hong_echo", "tk_charge", "tk_su_tu_hong", "tk_minh_vuong_halo", "tk_minh_vuong_giap", "tk_dai_canh_tran", "tk_dai_canh_hit", "tk_loi_tran", "tk_khang_long_dash", "tk_khang_long_hit", "tk_luu_tinh", "tk_luc_mach",
	"tk_tich_ta", "tk_ngu_loi_tu", "tk_ngu_loi", "tk_ngu_loi_lan", "tk_dai_hoan_orb", "tk_tu_linh_lap", "tk_nhuyen_can_rac",
	"tk_dai_hoan", "tk_tu_linh", "tk_nhuyen_can"]

static var _glow: Texture2D
static var _rfill: Texture2D
static var _tex := {}

var view = null
var id := ""
var a: Dictionary = {}
var u = null # đệ tử ra chiêu (dict trận)
var tone := "vang"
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
var nodes: Array = [] # node shader của cảnh dưới view._tk_sh (bỏ ở dispose)
var ticks: Array = [] # Callable gọi mỗi khung sau advance (cập nhật node shader)
var quads := {} # nhóm → Array[ColorRect] shader dùng lại mỗi khung (Kiếm tu)


func _init(v, cast_u, skill: String, cast_vfx: Array, n: int, held_keys: Dictionary) -> void:
	view = v
	held = held_keys
	u = cast_u
	id = skill
	serial = n
	a = VK.ACTIVES[id]
	tone = VK.sect_tone(String(u.sect))
	col = VK.TONE.get(tone, Color.WHITE)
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
		# Giữ nhịp nghiêng, nhảy và điểm phát chiêu trên sprite đang dùng ngoài sân.
		var use_idle := VK.USE_CHIBI or String(q[0]).begins_with("../characters/")
		var tex: Texture2D = VK.tex(VK.SECT[u.sect].sprite) if use_idle else _load(POSE_DIR % q[0])
		if tex != null:
			poseq = {"tex": tex, "t0": float(q[1]) - SHIFT, "t1": float(q[2]) - SHIFT, "hand": q[3], "lean": float(q[4]), "hop": float(q[5])}
			poseq.use_idle = use_idle
	if has_method("_s_" + skill.get_slice(".", 1)):
		call("_s_" + skill.get_slice(".", 1))
	for o in vfxs: # vfx không do cảnh vẽ (trận đồ, khiên, khói…): hẹn lúc hiện
		if not OWNS.has(String(o.kind)):
			var ov: Dictionary = o
			at(float(OPEN.get(String(o.kind), SHIFT)), func(): view._tk_play(ov))
	ev.sort_custom(func(x, y): return x[0] < y[0])


# ======================================================================= khung
## Tiến dt giây cảnh (dt_real: giờ thật cho ngưng khung). Đang chờ sự kiện sim thì t đứng ở wait_t, hiệu ứng vẫn chạy.
# Chỉ tăng tốc đoạn trình diễn. Các nhịp duy trì vẫn theo đồng hồ trận.
func intro_rate() -> float:
	# Để thấy từng con lao qua. Sau khi hết đứng hình, cảnh tiếp tục theo nhịp trận.
	if id == "thu.thu_hong":
		return 1.5
	if a.sect in ["dan", "tran"] or id == "thu.linh_khe":
		return 4.6
	return 3.4 if id in ["loi.tich_ta", "khoi.thien_ti"] else 3.0


func advance(dt: float, dt_real: float) -> void:
	var d := dt
	if hitstop > 0.0:
		hitstop -= dt_real
		d *= 0.04
	if st.has("kt_fire"):
		for shot in st.kt_fire.values():
			shot.age += dt_real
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
		f.age = float(f.age) + (dt_real if f.get("is_st", false) else d)
		if f.has("quad") and is_instance_valid(f.quad):
			f.quad.visible = f.age < f.life
			if f.quad.visible:
				f.update.call(f.quad, float(f.age))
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
	for fn in ticks.duplicate():
		fn.call()
	punch *= pow(0.01, dt_real)


## Bỏ node shader của cảnh (view gọi khi cảnh hết hoặc xoá trận).
# Chỉ gọi khi bỏ hẳn cảnh. dispose() cũng được gọi giữa cảnh để tắt shader.
func finish() -> void:
	dispose()
	rec.erase("scene")
	ev.clear()
	fx.clear()
	looks.clear()
	st.clear()


func dispose() -> void:
	ticks.clear()
	for n in nodes:
		if is_instance_valid(n):
			n.queue_free()
	nodes.clear()
	quads.clear()
	st.erase("stu_spirit")
	st.erase("stu_waves")


## Pha đóng băng đã xong (trận chạy lại)?
func freeze_done() -> bool:
	return wait == "" and t >= end_t


## Còn gì để vẽ?
func alive() -> bool:
	if st.has("mv_bell") and not ticks.is_empty() and u.alive and float(u.get("mv_burst_r", 0.0)) > 0.0:
		return true
	return not fx.is_empty() or not parts.is_empty() or not ev.is_empty() or t < end_t or wait != ""


## Giây cảnh hiện số / phản ứng của một đích (đích lạ: điểm trúng chung).
func impact_for(e) -> float:
	if e == null:
		return impact
	return float(rel.get(view._rkey(e), impact))


## vfx sim của cảnh tới sau lúc ra chiêu (đạo Lục Mạch, thiên lôi giáng, tia lan). Trả true nếu cảnh vẽ thay.
func on_vfx(v: Dictionary) -> bool:
	match String(v.kind):
		"tk_thu_hong_echo":
			_pack(v, true)
			return true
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
		"tk_dai_canh_hit":
			_dc_hit(v)
			return true
	return false


## Kiểm tra sự kiện chờ mỗi khung (Lục Mạch: hết hàng đợi beams của người ra chiêu).
func poll(battle) -> void:
	if wait == "beams" and t >= wait_t - 1e-4:
		var busy := false
		for z in battle.zones:
			if String(z.kind) == "beams" and is_same(z.src, u):
				busy = true
		if not busy or not u.alive or battle.over != "":
			_wait_over()
	if wait == "strike" and (not u.alive or battle.over != ""):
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


## Sheet hoạt hình: key "tk2:<tên>" (assets/fx/tk2) hoặc "px:<prefix>:<kind>:<màu>" (pixelfx). o: x, y | follow (+fy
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
		if f.get("is_st", false) and String(f.txt) == text and float(f.age) < 1.0:
			var other := P(f.ent)
			var here := P(e)
			if absf(other.x - here.x) > 105.0 or absf(other.mid - here.mid) > 88.0:
				continue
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
	add({"z": "ui", "is_st": true, "ent": e, "txt": text, "col": cc, "life": 0.82, "x": pos.x, "y": pos.y, "draw": _draw_status})


func _draw_status(f: Dictionary, _age: float, k: float) -> void:
	var y: float = float(f.y) - _ease_out(k) * 22.0
	var al := 1.0 - (k - 0.7) / 0.3 if k > 0.7 else 1.0
	var fnt: Font = view.font()
	var cc: Color = f.col
	var size := fnt.get_string_size(f.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
	y = view._place_text(Vector2(float(f.x) + size.x * 0.5, y), size).y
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
	hitstop = maxf(hitstop, minf(d, 0.045))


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
		if poseq.use_idle:
			out.pose.use_idle = true
		if st.has("d25") and is_instance_valid(st.d25.sp): # tư thế 2.5D: view không vẽ ảnh tư thế, ghi chỗ vẽ vào d25.v
			out.pose["d25"] = st.d25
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
	if pass_name == "add": # người đang vận công: quầng màu quanh thân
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
	# Port output/Su-Tu-Hong-Godot-v2 (battle.gd + spirit/waves/dusk shader): Thể tu nén người tụ lực (vòng hổ phách
	# bằng bán kính chiêu, khí xoáy vào ngực), đầu sư tử linh hồn hiện dần phía trước rồi há miệng gầm ở 1,22: 3 vòng sóng
	# âm lan trên đất, sóng thổi từ miệng, bụi tung dưới chân, tia lửa phun theo hướng gầm, vệt khí thổi ngược; sư tử tan.
	# Giây demo = giây cảnh + SHIFT (điểm trúng demo 1,22 = TIMING). Px demo → px sân: × m (ô 256 demo cao 256·0,96).
	var pu := P(u)
	var k: float = pu.k
	var r_x: float = float(a.r) * 76.0 * pu.s
	var r_y: float = r_x * FLOOR_K # nằm theo mặt sân; theo ROW_PX thì gần tròn, trông như dựng đứng
	var hit := _targets()
	look_ents[view._rkey(u)] = u
	looks[view._rkey(u)] = func(tt: float) -> Dictionary:
		var dt := tt + SHIFT
		var ch := smoothstep(0.34, 1.06, dt) * (1.0 - smoothstep(1.06, 1.21, dt))
		var hh := smoothstep(1.09, 1.22, dt) * (1.0 - smoothstep(1.22, 1.69, dt))
		return {"squash": 0.14 * ch - 0.054 * hh, "glow": 0.5 * ch + 0.35 * hh, "glow_col": Color(1.0, 0.55, 0.15)}
	dim_to = 0.0
	at(0.35, func(): dim_to = 0.42) # demo nền tối: sân sáng thì tối bớt cho tranh cộng sáng khỏi cháy
	at(1.55, func(): dim_to = 0.0)
	at(0.4, func(): _stu_nodes(r_x, r_y))
	at(0.5, func(): shake(2.0))
	# khí xoáy vào ngực (62 tia, demo _draw) + vệt khí thổi ngược sau tiếng gầm (160 vệt)
	at(0.26, func(): add({"life": 1.7, "add": true, "draw": func(_f: Dictionary, _age: float, _kk: float):
		var clk := t + SHIFT
		var p := P(u)
		var m := _stu_m(p)
		var ft := Vector2(p.x, p.g)
		var ctr := ft + Vector2(0, -124) * m
		for j in 62:
			var q := clampf((clk - 0.26 - fmod(j * 0.617, 0.42)) / 0.56, 0.0, 1.0)
			if q <= 0.0 or q >= 1.0:
				continue
			var an := j * 2.4 + q * 0.73
			var rr := (1.0 - q * q) * 236.0 * m
			var pp := ctr + Vector2.from_angle(an) * rr
			var al := sin(PI * q)
			c.draw_line(pp, pp + Vector2.from_angle(an) * (2.0 + q * 19.0) * m, Color(1.0, 0.53, 0.08, al * 0.56), 1.6, true)
			c.draw_circle(pp, 2.1 * m * 2.0, Color(1.0, 0.94, 0.59, al))
		if clk > 1.38 and clk < 1.9:
			for j in 160:
				var q := clampf((clk - 1.38 - fmod(j * 0.141, 0.23)) / 0.29, 0.0, 1.0)
				if q <= 0.0 or q >= 1.0:
					continue
				var an := j * 2.4
				var pp := ft + (Vector2(505.0 + cos(an) * 180.0, 222.0 + sin(an * 3.2) * 111.0) - STU_FEET) * m
				var v := Vector2(-123.0 + sin(an) * 62.0, -54.0 + cos(an) * 92.0) * m
				c.draw_line(pp + v * q, pp + v * (q + 0.045), Color(1.0, 0.74, 0.24, 0.85 * sin(q * PI)), 1.7, true)
	}))
	at(1.22, func():
		var p := P(u)
		var m := _stu_m(p)
		var mo: Vector2 = st.get("stu_mouth", Vector2(p.x + 270.0 * m, p.g - 177.0 * m))
		burst(60, Vector2(p.x, p.g), {"col": Color(1.0, 0.97, 0.69), "shape": "dust", "add": false, "sp0": 240, "sp1": 790, "flat": 0.29, "drag": 3.5,
			"ay": -145, "l0": 0.4, "l1": 0.62, "s0": 5, "s1": 13, "z": "floor", "k": k})
		burst(40, mo, {"col": Color(1.0, 0.85, 0.45), "shape": "spark", "ang": 0.0, "spread": 0.75, "sp0": 240, "sp1": 790, "drag": 3.5,
			"ay": -145, "l0": 0.35, "l1": 0.62, "s0": 3, "s1": 7, "k": k})
		shake(11.0)
		flash(0.2, Color(1, 0.86, 0.6))
		stop(0.07)
		punch_at_p(Vector2(p.x, p.chest), 0.035)
		snd("ult_the", 0.8)
	)
	for e in hit:
		if not e.boss:
			knock(e, Vector2(float(a.push), 0.0), 1.22)
	at(1.4, func():
		for e in hit:
			status(e, Txt.t("fx.stun", {"n": _num(float(a.stun) * (0.5 if e.boss else 1.0))}), Color(1, 0.89, 0.48))
	)


const STU_FEET := Vector2(426, 463) # chân Thể tu trong demo Sư Tử Hống v2 (1120×630)
const STU_END := 1.95 # giây demo: bỏ node shader


## Px demo Sư Tử Hống → px sân ở hàng của người (ô 256 demo vẽ ở tỉ lệ 0,96; trên sân ô cao 88·sc).
func _stu_m(p: Dictionary) -> float:
	return 88.0 * float(p.s) / (256.0 * 0.96)


static var _shaders := {}


func _shader(name: String) -> Shader:
	if not _shaders.has(name):
		var path := "res://assets/fx/shader/%s.gdshader" % name
		_shaders[name] = load(path) if ResourceLoader.exists(path) else null
	return _shaders[name]


## Lớp shader phủ cả sân (ColorRect W×H dưới view._tk_sh, cộng sáng theo shader). null nếu thiếu shader.
func _sh_rect(name: String, gain := 1.0) -> ShaderMaterial:
	var sh := _shader(name)
	if sh == null or view._tk_sh == null:
		return null
	var wr := ColorRect.new()
	wr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wr.size = Vector2(view.W, view.H)
	var mt := ShaderMaterial.new()
	mt.shader = sh
	mt.set_shader_parameter("size", wr.size)
	mt.set_shader_parameter("gain", gain)
	wr.material = mt
	view._tk_sh.add_child(wr)
	nodes.append(wr)
	return mt


## Tranh tk_art vẽ qua shader trên Sprite2D (tâm ảnh = position) dưới view._tk_sh. null nếu thiếu ảnh/shader.
func _sh_sprite(art: String, name: String, gain := 1.0) -> Sprite2D:
	var tex: Texture2D = _load(ART % art)
	var sh := _shader(name)
	if tex == null or sh == null or view._tk_sh == null:
		return null
	var sp := Sprite2D.new()
	sp.texture = tex
	var mt := ShaderMaterial.new()
	mt.shader = sh
	mt.set_shader_parameter("img", tex)
	mt.set_shader_parameter("gain", gain)
	sp.material = mt
	view._tk_sh.add_child(sp)
	nodes.append(sp)
	return sp


## Tạo node shader (sư tử linh hồn + sóng âm) dưới view._tk_sh; cập nhật mỗi khung trong advance, bỏ ở STU_END/dispose.
func _stu_nodes(r_x: float, r_y: float) -> void:
	var mw := _sh_rect("su_tu_song", 0.9)
	if mw != null:
		st.stu_waves = mw
	var sp := _sh_sprite("su_tu_linh", "su_tu_linh", 0.67)
	if sp != null:
		st.stu_spirit = sp
	st.stu_r = Vector2(r_x, r_y)
	ticks.append(_stu_tick)
	_stu_tick()


func _stu_tick() -> void:
	var clk := t + SHIFT
	if clk >= STU_END:
		dispose()
		return
	var p := P(u)
	var m := _stu_m(p)
	var off: Vector2 = view._shake_off
	var hh := smoothstep(1.09, 1.22, clk) * (1.0 - smoothstep(1.22, 1.69, clk))
	var rise := smoothstep(0.53, 1.17, clk)
	var w := (280.0 + 263.0 * rise + 32.0 * hh) * 0.78
	var sp_pos := Vector2(p.x, p.g) + (Vector2(420.0 + 106.0 * rise + 28.0 * hh, 286.0 - 68.0 * rise + 9.0 * sin(clk * 29.0) * hh) - STU_FEET) * m
	var mouth := sp_pos + Vector2(0.26 * w, 0.12 * w) * m
	st.stu_mouth = mouth
	if st.has("stu_spirit"):
		var sp: Sprite2D = st.stu_spirit
		sp.visible = clk > 0.53 and clk < 1.9
		sp.position = sp_pos + off
		sp.scale = Vector2.ONE * w * m / float(sp.texture.get_width())
		(sp.material as ShaderMaterial).set_shader_parameter("t", clk)
	if st.has("stu_waves"):
		var mw: ShaderMaterial = st.stu_waves
		var rr: Vector2 = st.stu_r
		mw.set_shader_parameter("t", clk)
		mw.set_shader_parameter("feet", Vector2(p.x, p.g) + off)
		mw.set_shader_parameter("mouth", mouth + off)
		mw.set_shader_parameter("glow_at", Vector2(p.x, p.g) + (Vector2(482, 321) - STU_FEET) * m + off)
		mw.set_shader_parameter("m", m)
		mw.set_shader_parameter("ring", rr.x / m)
		mw.set_shader_parameter("asp", rr.x / maxf(1.0, rr.y))


func _s_minh_vuong() -> void:
	# Port output/minh-vuong-godot-v1 (GUARD): Thể tu kết ấn tụ lực, chuông đồng kim quang hiện từ dưới lên trùm người,
	# thành chuông ở 0,95 (cột sáng, sóng sát đất), ngân thêm 2 nhịp 2,14 / 3,36 rồi tan 4,53–4,95 — khớp 4 s giáp.
	# Giáp vỡ / người gục sớm thì chuông tan ngay. Chuông thay vòm + giáp pixelfx cũ (tk_minh_vuong_halo/giap trong OWNS).
	var pu := P(u)
	var k: float = pu.k
	_d25("the_an", Vector2(0.57, 0.43), "the_motion")
	look_ents[view._rkey(u)] = u
	looks[view._rkey(u)] = func(tt: float) -> Dictionary:
		var dt := _mv_clock(tt)
		var ch := smoothstep(0.18, 0.9, dt) * (1.0 - smoothstep(0.9, 1.1, dt))
		var hh := exp(-absf(dt - 0.95) * 14.0)
		return {"squash": 0.074 * ch - 0.045 * hh, "glow": 0.5 * ch + 0.35 * hh, "glow_col": Color(1.0, 0.6, 0.2)}
	at(0.3, func(): dim_to = 0.38)
	at(1.5, func(): dim_to = 0.0)
	at(0.3, func():
		st.mv_aura = _sh_rect("minh_vuong_khi", 0.9)
		st.mv_bell = _sh_sprite("minh_vuong_chuong", "minh_vuong_chuong", 0.85)
		ticks.append(_mv_tick)
		_mv_tick()
	)
	# khí xoáy vào ngực, đốm sáng bay lên quanh chuông, vệt khí bốc lên lúc chuông tan
	at(0.26, func(): add({"life": 4.8, "add": true, "draw": func(_f: Dictionary, _age: float, _kk: float):
		var clk := _mv_clock(t)
		if clk >= 4.95:
			return
		var p := P(u)
		var m := _kl_m(p)
		var ft := Vector2(p.x, p.g)
		var ctr := ft + Vector2(0, -130) * m
		for j in 88:
			var q := clampf((clk - 0.08 - fmod(j * 0.617, 0.36)) / 0.55, 0.0, 1.0)
			if q <= 0.0 or q >= 1.0:
				continue
			var an := j * 2.4 + q * 1.6
			var pp := ctr + Vector2.from_angle(an) * (1.0 - q * q) * 248.0 * m
			c.draw_line(pp, pp + Vector2.from_angle(an) * (2.0 + q * 16.0) * m, Color(1.0, 0.68, 0.16, sin(PI * q) * 0.73), 1.65, true)
		for j in 100:
			var q := fmod(clk * 0.39 + j * 0.618, 1.0)
			var an := j * 2.4 + clk * 1.1
			var pp := ft + Vector2(cos(an) * (250.0 - 67.0 * q), -q * 407.0 + 31.0 * sin(an)) * m
			var op := sin(PI * q) * smoothstep(0.26, 0.95, clk) * (1.0 - smoothstep(4.39, 4.95, clk))
			if op > 0.01:
				c.draw_circle(pp, (1.1 + j % 3 * 0.58) * maxf(1.0, m * 2.2), Color(1.0, 0.76, 0.28, op))
		if clk > 4.43:
			for j in 125:
				var q := clampf((clk - 4.43 - fmod(j * 0.141, 0.21)) / 0.31, 0.0, 1.0)
				if q <= 0.0 or q >= 1.0:
					continue
				var pp := ft + Vector2(cos(j * 2.4) * 192.0, -31.0 - fmod(j * 53.0, 327.0)) * m
				var v := Vector2(52.0 * sin(j), -162.0) * m
				c.draw_line(pp + v * q, pp + v * (q + 0.05), Color(1.0, 0.79, 0.34, 0.82 * sin(PI * q)), 1.7, true)
	}))
	at(0.95, func():
		var p := P(u)
		_mv_burst(p, k)
		flash(0.2, Color(1, 0.91, 0.66))
		shake(5.0)
		snd("ult_the", 0.6, 0.8)
		var sh := float(a.shield) * float(u.max_hp) * pw
		status(u, Txt.t("fx.shield", {"n": _num(sh)}), Color(1, 0.89, 0.48))
	)
	for tb in [2.14, 3.36]: # hai nhịp ngân sau (trận đã chạy lại)
		at(tb, func():
			if _mv_clock(t) >= 4.4:
				return
			_mv_burst(P(u), k)
			shake(2.0)
			snd("ult_the", 0.3, 0.8)
		)
	at(1.0, func():
		for e in view.battle.enemies:
			if e.alive and view.battle.dist(u, e) <= float(a.r) + 1e-6:
				status(e, "!", Color(1, 0.42, 0.29))
	)
	for e in view.battle.enemies:
		if e.alive and view.battle.dist(u, e) <= float(a.r) + 1e-6:
			mark(e, 1.0, 0.9, Color(1, 0.42, 0.29))


func _mv_burst(p: Dictionary, k: float) -> void:
	burst(50, Vector2(p.x, p.g), {"col": Color(1.0, 0.97, 0.69), "shape": "dust", "add": false, "sp0": 240, "sp1": 790, "flat": 0.29, "drag": 3.5,
		"ay": -190, "l0": 0.3, "l1": 0.46, "s0": 5, "s1": 12, "z": "floor", "k": k})
	burst(30, Vector2(p.x, p.g), {"col": Color(1.0, 0.85, 0.45), "shape": "spark", "ang": -PI / 2.0, "spread": 1.0, "sp0": 240, "sp1": 790, "drag": 3.5,
		"ay": -190, "l0": 0.3, "l1": 0.46, "s0": 3, "s1": 7, "k": k})


## Giây demo Minh Vương: giáp vỡ / người gục thì nhảy tới pha tan (4,53).
func _mv_clock(tt: float) -> float:
	var clk := tt + SHIFT
	# Bản Hoá giữ chuông đến đúng nhịp phản chấn, kể cả khi đồng hồ cảnh chạy trước trận.
	if u.alive and u.get("tk_hoa", false) and clk >= 0.95:
		return minf(clk, 4.52) if float(u.get("mv_burst_r", 0.0)) > 0.0 else 4.95
	if st.has("mv_cut"):
		return maxf(clk, 4.53 + clk - float(st.mv_cut)) if float(st.mv_cut) < 4.53 else clk
	return clk


func _mv_tick() -> void:
	var raw := t + SHIFT
	if not st.has("mv_cut") and raw > 1.3 and (not u.alive or float(u.get("tk_sh_t", 0.0)) <= 0.0):
		st.mv_cut = raw
	var clk := _mv_clock(t)
	if clk >= 4.95:
		dispose()
		return
	var p := P(u)
	var m := _kl_m(p)
	var off: Vector2 = view._shake_off
	var echo := exp(-absf(clk - 2.14) * 12.0) + exp(-absf(clk - 3.36) * 12.0) + exp(-absf(clk - 0.95) * 14.0)
	var bell = st.get("mv_bell")
	if bell != null:
		var sp: Sprite2D = bell
		sp.visible = clk > 0.15
		sp.position = Vector2(p.x, p.g) + Vector2(0.0, 295.0 - 505.0 - 42.0 * (1.0 - smoothstep(0.32, 0.95, clk))) * m + off
		sp.scale = Vector2(507.0 + 8.0 * echo * sin(clk * 54.0), 468.0) * m / sp.texture.get_size()
		(sp.material as ShaderMaterial).set_shader_parameter("t", clk)
		(sp.material as ShaderMaterial).set_shader_parameter("gain", lerpf(0.85, 0.45, smoothstep(1.4, 2.0, clk))) # trận chạy lại: chuông mờ bớt cho thấy người
	var au = st.get("mv_aura")
	if au != null:
		var mw: ShaderMaterial = au
		mw.set_shader_parameter("t", clk)
		mw.set_shader_parameter("feet", Vector2(p.x, p.g) + off)
		mw.set_shader_parameter("m", m)


## Px demo Kháng Long / Minh Vương → px sân (ô 256 demo vẽ ở tỉ lệ 0,88; trên sân ô cao 88·sc).
func _kl_m(p: Dictionary) -> float:
	return 88.0 * float(p.s) / (256.0 * 0.88)


func _s_khang_long() -> void:
	# Long Trảo — port output/khang-long-godot-v1: Thể tu lùi thế tụ khí ở chưởng, rồng vàng linh hồn hiện sau lưng rồi
	# lao cùng cú lướt (0,95–1,11, bóng lướt hổ phách, 5 vệt khí dọc đường), chưởng trúng 1,12: sóng chấn + tia lửa ở
	# đích, rồng xuyên qua rồi tan, vệt khí thổi về phía trước. Trục x demo co giãn: chỗ đứng đầu = 210, đích = 833.
	var dv := _vfx("tk_khang_long_dash")
	var hv := _vfx("tk_khang_long_hit")
	if hv.is_empty():
		return
	st.long_hanh = hv[0].has("long_hanh_target")
	var tg = hv[0].long_hanh_target if st.long_hanh else _find(float(hv[0].to), float(hv[0].get("tr", 1.0)))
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
		var ch := smoothstep(0.18, 0.9, dt) * (1.0 - smoothstep(0.9, 1.1, dt))
		var hh := exp(-absf(dt - 1.12) * 14.0)
		var m: float = 88.0 * view.sc(from.y) / (256.0 * 0.88)
		out.ox = -21.0 * m * ch
		out.squash = 0.074 * ch - 0.045 * hh
		out.glow = 0.5 * ch + 0.35 * hh
		out.glow_col = Color(1.0, 0.6, 0.2)
		var dash := smoothstep(0.95, 1.11, dt)
		var ga := dash * (1.0 - smoothstep(1.1, 1.37, dt))
		if ga > 0.01:
			out.ghost = [[-72.0 * m * dash, 0.38 * ga], [-144.0 * m * dash, 0.29 * ga], [-216.0 * m * dash, 0.2 * ga]]
		return out
	if tg != null:
		mark(tg, 0.35, 0.9, col)
		knock(tg, Vector2(float(a.boss_push) if tg.boss else float(a.push), 0.0), 1.12)
		rel[view._rkey(tg)] = 1.12 - SHIFT
	if bh != null:
		rel[view._rkey(bh)] = 1.3 - SHIFT
	st.kl_from = from
	st.kl_tg = tg
	st.kl_hit0 = Vector2(view.xp(dest.x) + 200.0 * k, view.gy(dest.y)) # dự phòng khi không tìm thấy đích
	at(0.3, func(): dim_to = 0.38)
	at(1.45, func(): dim_to = 0.0)
	at(0.25, func():
		st.kl_aura = _sh_rect("khang_long_khi", 0.9)
		st.kl_form = _sh_sprite("khang_long_linh", "khang_long_linh", 0.85)
		ticks.append(_kl_tick)
		_kl_tick()
	)
	# khí xoáy vào chưởng + vệt khí thổi về trước sau cú chưởng
	at(0.26, func(): add({"life": 1.55, "add": true, "draw": func(_f: Dictionary, _age: float, _kk: float):
		var clk := t + SHIFT
		var p := P(u)
		var m := _kl_m(p)
		var ctr := Vector2(p.x, p.g) + Vector2(91, -130) * m
		for j in 88:
			var q := clampf((clk - 0.08 - fmod(j * 0.617, 0.36)) / 0.55, 0.0, 1.0)
			if q <= 0.0 or q >= 1.0:
				continue
			var an := j * 2.4 + q * 1.6
			var pp := ctr + Vector2.from_angle(an) * (1.0 - q * q) * 248.0 * m
			c.draw_line(pp, pp + Vector2.from_angle(an) * (2.0 + q * 16.0) * m, Color(1.0, 0.68, 0.16, sin(PI * q) * 0.73), 1.65, true)
		if clk > 1.24 and clk < 1.76:
			var ha: Vector2 = st.get("kl_hit", st.kl_hit0)
			for j in 125:
				var q := clampf((clk - 1.24 - fmod(j * 0.141, 0.21)) / 0.31, 0.0, 1.0)
				if q <= 0.0 or q >= 1.0:
					continue
				var pp := ha + Vector2(-273.0 + fmod(j * 27.0, 422.0), -7.0 + sin(j * 1.63) * 104.0) * m
				var v := Vector2(153.0, sin(j) * 93.0) * m
				c.draw_line(pp + v * q, pp + v * (q + 0.05), Color(1.0, 0.79, 0.34, 0.82 * sin(PI * q)), 1.7, true)
	}))
	at(0.95, func(): snd("blade", 0.4, 0.7))
	at(1.12, func():
		var p := P(u)
		var m := _kl_m(p)
		var ha: Vector2 = st.get("kl_hit", st.kl_hit0)
		burst(50, Vector2(p.x, p.g) + Vector2(-50, 0) * m, {"col": Color(1.0, 0.97, 0.69), "shape": "dust", "add": false, "sp0": 240, "sp1": 790, "flat": 0.29,
			"drag": 3.5, "ay": -190, "l0": 0.3, "l1": 0.46, "s0": 5, "s1": 12, "z": "floor", "k": k})
		burst(40, ha, {"col": Color(1.0, 0.85, 0.45), "shape": "spark", "ang": 0.0, "spread": 1.0, "sp0": 240, "sp1": 790, "drag": 3.5,
			"ay": -190, "l0": 0.3, "l1": 0.46, "s0": 3, "s1": 7, "k": k})
		stop(0.1)
		shake(12.0)
		flash(0.3, Color(1, 0.9, 0.65))
		punch_at_p(ha, 0.045)
		snd("punch", 0.9, 0.8)
		snd("ult_the", 0.6)
	)
	at(1.2, func():
		if st.long_hanh or tg == null or bh == null:
			return
		add({"life": 0.25, "add": true, "draw": func(_f: Dictionary, _age: float, kk: float):
			var p0 := P(tg)
			var p1 := P(bh)
			var x := lerpf(p0.x, p1.x + 30.0 * k, _ease_out(kk))
			var hh := 14.0 * k
			var cc := Color(1.0, 0.7, 0.25)
			c.draw_polygon(PackedVector2Array([Vector2(p0.x, p0.chest - hh), Vector2(x, p0.chest - hh), Vector2(x, p0.chest + hh), Vector2(p0.x, p0.chest + hh)]),
				PackedColorArray([Color(cc, 0), Color(cc, 0.9 * (1.0 - kk)), Color(cc, 0.9 * (1.0 - kk)), Color(cc, 0)]))
		})
	)
	focus = Vector2(view.xp((from.x + dest.x) * 0.5 + 0.5), P(u).mid)


func _kl_tick() -> void:
	var clk := t + SHIFT
	if clk >= 1.82:
		dispose()
		return
	var p := P(u)
	var m := _kl_m(p)
	var off: Vector2 = view._shake_off
	var from: Vector2 = st.kl_from
	var xs: float = view.xp(from.x)
	var gs: float = view.gy(from.y)
	var ha: Vector2 = st.kl_hit0
	if st.kl_tg != null:
		var pt := P(st.kl_tg)
		ha = Vector2(pt.x, pt.g + (312.0 - 466.0) * m)
	var claw_at := ha # Móng bám theo thân yêu bị đẩy, sóng vàng ở lại điểm chạm.
	if clk < 1.12 or not st.has("kl_hit"): # chốt điểm trúng lúc chưởng (đích bị đẩy lùi sau đó)
		st.kl_hit = ha
	ha = st.kl_hit
	var ch := smoothstep(0.18, 0.9, clk) * (1.0 - smoothstep(0.9, 1.1, clk))
	var dash := smoothstep(0.95, 1.11, clk)
	var fm = st.get("kl_form")
	if fm != null:
		var sp: Sprite2D = fm
		var width := (310.0 + 460.0 * dash) * m
		var nose := lerpf(xs + 108.0 * m, ha.x, dash) + 208.0 * m * smoothstep(1.12, 1.58, clk)
		sp.visible = clk > 0.25 and clk < 1.69
		sp.position = Vector2(nose - width * 0.485, p.g + (318.0 - 466.0 + 16.0 * ch - 2.0 * dash) * m) + off
		sp.scale = Vector2.ONE * width / float(sp.texture.get_width())
		(sp.material as ShaderMaterial).set_shader_parameter("t", clk)
	var au = st.get("kl_aura")
	if au != null:
		var mw: ShaderMaterial = au
		mw.set_shader_parameter("t", clk)
		mw.set_shader_parameter("m", m)
		mw.set_shader_parameter("palm", Vector2(p.x, p.g) + Vector2(91, -130) * m + off)
		mw.set_shader_parameter("hit_at", ha + off)
		mw.set_shader_parameter("long_hanh", st.long_hanh)
		if st.long_hanh:
			mw.set_shader_parameter("claw_at", claw_at + off)
		mw.set_shader_parameter("xs", xs + off.x)
		mw.set_shader_parameter("xt", maxf(ha.x, xs + 60.0) + off.x)
		mw.set_shader_parameter("run_y", gs + (335.0 - 466.0) * m + off.y)
		mw.set_shader_parameter("glow_at", Vector2((xs + ha.x) * 0.5, gs - 145.0 * m) + off)


# ----------------------------------------------------------------------- Kiếm tu (port output/Kiem-Tu-Godot-v1)
# Ba chiêu chung một bộ: phi kiếm / tia kiếm (shader kiem_qi), trận ấn (kiem_an), chớp trúng (kiem_chop) trên ColorRect
# dưới view._tk_sh, đặt lại mỗi khung (_kt_hide rồi vẽ theo giây demo). Px demo → px sân: × 88·sc/256 (tư thế vẽ cỡ 256).
const KT_STAR := {"kiem.luu_tinh": Color("60c6ff"), "kiem.dai_canh": Color("ffb334"), "kiem.luc_mach": Color("46eadd")}
const KT_SPECTRUM := [Color("77f7ff"), Color("5eb4ff"), Color("a497ff"), Color("50ffe4"), Color("83ceff"), Color("ceb8ff")]
const KT_HIT := {"kiem.luu_tinh": 1.32, "kiem.dai_canh": 0.95, "kiem.luc_mach": 1.0}


func _kt_m(s: float) -> float:
	return 88.0 * s / 256.0


## Tay người ra chiêu theo điểm tay của tư thế (như demo, kể cả ngoài khung tư thế).
func _kt_hand() -> Vector2:
	var p := P(u)
	var cell := 88.0 * float(p.s)
	if POSE.has(id) and POSE[id][3] != null:
		var hp: Vector2 = POSE[id][3]
		return Vector2(p.x + (hp.x / 256.0 - 0.5) * cell, p.g - cell + hp.y / 256.0 * cell)
	return p.hand


func _quads(group: String, shader: String, n: int) -> Array:
	if quads.has(group):
		return quads[group]
	var out: Array = []
	var sh := _shader(shader)
	if sh != null and view._tk_sh != null:
		for i in n:
			var r := ColorRect.new()
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var mt := ShaderMaterial.new()
			mt.shader = sh
			r.material = mt
			r.visible = false
			view._tk_sh.add_child(r)
			nodes.append(r)
			out.append(r)
	quads[group] = out
	return out


func _kt_hide() -> void:
	for g in quads:
		for r in quads[g]:
			r.visible = false


## Phi kiếm khí (beam = tia): mũi ở tip, hướng dir, dài × rộng px sân (demo sword()).
func _kt_sword(i: int, tip: Vector2, dir: float, length: float, w: float, alpha: float, cc: Color, clk: float, beam := false) -> void:
	var bs := _quads("blade", "kiem_qi", 12)
	if alpha <= 0.001 or i >= bs.size():
		return
	var b: ColorRect = bs[i]
	b.visible = true
	b.size = Vector2(length, w)
	b.pivot_offset = Vector2(length * (1.0 if beam else 0.95), w * 0.5)
	b.position = tip - b.pivot_offset + view._shake_off
	b.rotation = dir
	var mt := b.material as ShaderMaterial
	mt.set_shader_parameter("hue", cc)
	mt.set_shader_parameter("energy", alpha)
	mt.set_shader_parameter("time", clk + i * 0.052)
	mt.set_shader_parameter("speed", 0.7)
	mt.set_shader_parameter("beam", beam)


## Trận ấn tròn bán kính r (px sân), dẹt aspect (demo seal()).
func _kt_seal(i: int, pos: Vector2, r: float, aspect: float, intensity: float, clk: float, arr: bool) -> void:
	var ds := _quads("seal", "kiem_an", 3)
	if intensity <= 0.0 or r < 1.0 or i >= ds.size():
		return
	var d: ColorRect = ds[i]
	d.size = Vector2(r * 2.0, r * 2.0 * aspect)
	d.position = pos - d.size * 0.5 + view._shake_off
	d.visible = true
	var mt := d.material as ShaderMaterial
	mt.set_shader_parameter("t", clk)
	mt.set_shader_parameter("hue", KT_STAR[id])
	mt.set_shader_parameter("strength", intensity)
	mt.set_shader_parameter("rotation_phase", clk * (-1.3 if i == 1 else 0.83))
	mt.set_shader_parameter("array_mode", arr)


## Chớp trúng (demo flash()): age 0 → 1.
func _kt_flash(i: int, pos: Vector2, age: float, r: float, cc: Color, angle: float) -> void:
	var fs := _quads("flash", "kiem_chop", 6)
	if age < 0.0 or age >= 1.0 or i >= fs.size():
		return
	var b: ColorRect = fs[i]
	b.visible = true
	b.size = Vector2.ONE * r * 2.0
	b.position = pos - b.size * 0.5 + view._shake_off
	var mt := b.material as ShaderMaterial
	mt.set_shader_parameter("hue", cc)
	mt.set_shader_parameter("age", age)
	mt.set_shader_parameter("angle", angle)


## Đèn điểm (demo point_light) trên lớp add.
func _kt_light(p: Vector2, hue: Color, kk: float, m: float) -> void:
	if kk <= 0.002:
		return
	for i in 7:
		c.draw_circle(p, (3.0 + i * 3.0) * m * 2.0, Color(hue, kk * 0.13))
	c.draw_circle(p, 4.0 * m * 2.0, Color(Color.WHITE, kk))


## Lớp vẽ tay chung: đèn ở tay lúc tụ khí + hạt khí xoáy vào tay; extra(clk, m) vẽ phần riêng của chiêu.
func _kt_draw(life: float, extra: Callable) -> void:
	at(0.26, func(): add({"life": life, "add": true, "draw": func(f: Dictionary, age: float, _kk: float):
		if st.get("kt_done", false):
			f.life = minf(float(f.life), age + 0.02)
			return
		var clk := t + SHIFT
		var m := _kt_m(float(P(u).s))
		var h := _kt_hand()
		var star: Color = KT_STAR[id]
		var hit: float = KT_HIT[id]
		_kt_light(h, star, smoothstep(0.1, 0.5, clk) * (1.0 - smoothstep(hit, hit + 0.19, clk)), m)
		for j in 44:
			var q := clampf((clk - 0.04 - fmod(j * 0.463, 0.38)) / 0.46, 0.0, 1.0)
			if q <= 0.0 or q >= 1.0:
				continue
			c.draw_circle(h + Vector2.from_angle(j * 2.4 + q * 1.1) * (1.0 - q) * 112.0 * m, 1.6 * maxf(1.0, m * 2.0), Color(star, sin(PI * q)))
		extra.call(clk, m, h)
	}))


func _kt_jet(p: Vector2, n: int, cc: Color, k: float) -> void:
	burst(n, p, {"col": cc, "shape": "spark", "ang": -PI / 2.0, "spread": 2.0, "sp0": 125, "sp1": 515, "ay": 430, "drag": 0.5, "l0": 0.3, "l1": 0.46, "s0": 2, "s1": 5, "k": k})


## Tư thế 2.5D (port output/Kiem-Tu-2.5D-Godot): Sprite2D shader chuyển động (nay *_motion, gói Trio-Godot) đè đúng chỗ view vẽ tư thế (view bỏ ảnh tư thế,
## ghi [chân, cỡ, xoay, nén, màu] vào d25.v mỗi khung — xem battle_view.draw_unit_body). Cần relief characters_pose/relief/<pose>.
## Đường cong như demo: tụ khí 0–0,82 (ánh trên đầu), kiếm giáng 1,05–1,32 (ánh hắt ngang, source_y theo kiếm rơi).
## Lục Mạch (kiem_chi, relief tự nướng bằng bake.gd của gói): nguồn sáng ở đầu ngón tay, mỗi đạo kiếm (st.kt_fire) loé một nhịp.
## Minh Vương (the_an, gói The-Tu-Godot-v2): shader the_motion, đồng hồ _mv_clock, 3 nhịp chuông.
func _d25(pose: String, src := Vector2(0.5, 0.03), shader := "kiem_motion") -> void:
	if poseq.is_empty() or poseq.use_idle or view._tk_sh == null:
		return
	var rel_tex: Texture2D = _load("res://assets/characters_pose/relief/%s.png" % pose)
	var sh := _shader(shader)
	if rel_tex == null or sh == null:
		return
	var sp := Sprite2D.new()
	sp.texture = poseq.tex
	sp.offset = Vector2(0.0, -float(poseq.tex.get_height()) * 0.5)
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sp.visible = false
	var mt := ShaderMaterial.new()
	mt.shader = sh
	mt.set_shader_parameter("relief", rel_tex)
	mt.set_shader_parameter("cast_pose", 1.0)
	mt.set_shader_parameter("wind", 1.0)
	mt.set_shader_parameter("lighting", 1.0)
	mt.set_shader_parameter("src", src)
	sp.material = mt
	view._tk_sh.add_child(sp)
	nodes.append(sp)
	st.d25 = {"sp": sp, "v": null}
	ticks.append(func():
		var d: Dictionary = st.d25
		var v = d.v
		d.v = null
		if not is_instance_valid(sp):
			return
		sp.visible = v != null
		if v == null:
			return
		var age := t + SHIFT
		sp.position = v[0] + view._shake_off
		sp.rotation = v[2]
		sp.scale = v[3] * float(v[1]) / float(sp.texture.get_width())
		sp.modulate = v[4]
		mt.set_shader_parameter("t", age)
		if pose == "dan_ket_an": # chỉ chuyển động: khí đan tụ dần, loé nhẹ lúc trúng (demo impact 0,36)
			var hit: float = float(TIMING[id].impact)
			mt.set_shader_parameter("charge", 0.25 + 0.65 * smoothstep(0.0, 1.15, age) * (1.0 - smoothstep(hit + 1.05, hit + 2.05, age)))
			mt.set_shader_parameter("impact", 0.36 * exp(-absf(age - hit) * 3.0))
		elif pose == "loi_dan": # Ngự Lôi: lửa bùa tụ dần, sét giáng (st.lt_strike) loé ánh sét hắt từ mây
			var sdt := age - float(st.lt_strike) if st.has("lt_strike") else -9.0
			mt.set_shader_parameter("charge", 0.35 + 0.55 * smoothstep(-0.3, 0.64, age))
			mt.set_shader_parameter("impact", exp(-absf(sdt) * 6.0) + 0.25 * pow(sin(age * 17.0), 6.0) * smoothstep(0.3, 0.9, age) * (0.0 if st.has("lt_strike") else 1.0))
			mt.set_shader_parameter("source_y", 0.05)
		elif pose == "the_an":
			var mc := _mv_clock(t)
			var imp := 0.0
			for beat in [0.95, 2.14, 3.36]:
				imp += exp(-absf(mc - beat) * 7.0)
			mt.set_shader_parameter("t", mc)
			mt.set_shader_parameter("charge", smoothstep(0.0, 0.85, mc) * (1.0 - smoothstep(4.45, 4.94, mc)))
			mt.set_shader_parameter("impact", imp)
			mt.set_shader_parameter("source_y", (1.0 - smoothstep(0.18, 0.97, mc)) * 0.95)
		elif pose == "kiem_thien":
			var falling := pow(clampf((age - 1.05) / 0.27, 0.0, 1.0), 2.0)
			mt.set_shader_parameter("charge", smoothstep(-0.02, 0.82, age) * (1.0 - smoothstep(1.17, 1.62, age)))
			mt.set_shader_parameter("impact", (0.32 * smoothstep(0.72, 1.32, age) + 0.68 * exp(-absf(age - 1.32) * 5.0)) * (1.0 - smoothstep(1.54, 2.6, age)))
			mt.set_shader_parameter("source_y", falling * 0.95)
		else: # tụ khí tới lúc đạo đầu, mỗi đạo đã phóng loé ánh hắt ngang
			var last := -9.0
			var fired: Dictionary = st.get("kt_fire", {})
			for fi in fired:
				last = maxf(last, float(fired[fi].t))
			mt.set_shader_parameter("charge", smoothstep(0.1, 0.9, age))
			mt.set_shader_parameter("impact", 0.2 * smoothstep(0.9, 1.1, age) + 0.6 * exp(-maxf(0.0, age - last) * 6.0))
			mt.set_shader_parameter("source_y", src.y)
	)


## Lưu Tinh Vũ V1: 10 khung ở 60 FPS giữa hai lần chạm. Cùng đích vẫn có đủ ba nhịp.
const RAIN_GAP := 10.0 / 60.0

func _s_luu_tinh_vu(lv: Array) -> void:
	var star: Color = KT_STAR[id]
	var first: float = KT_HIT[id]
	var last := first + RAIN_GAP * (lv.size() - 1)
	var offsets: Array[float] = []
	_d25("kiem_thien")
	_kt_draw(last + 0.8, func(_clk: float, _m: float, _h: Vector2): pass)
	at(0.3, func(): snd("blade", 0.5, 1.3); dim_to = 0.25)
	at(last + 0.05, func(): dim_to = 0.0)
	for i in lv.size():
		var target = lv[i].rain_target
		var land := first + i * RAIN_GAP
		var key = view._rkey(target)
		var same := 0
		var before := 0
		for j in lv.size():
			if is_same(lv[j].rain_target, target):
				same += 1
				if j < i:
					before += 1
		offsets.append((before - 0.5 * (same - 1)) * 90.0)
		if not rel.has(key):
			rel[key] = land - SHIFT
			mark(target, land - 0.62, 0.7, star)
		at(land, func():
			snd("ult_kiem", 0.7, 0.85 + i * 0.12)
			shake(4.0)
		)
	at(0.4, func():
		var blades := _quads("rain", "luu_tinh_vu", lv.size())
		ticks.append(func():
			var clk := t + SHIFT
			if clk >= last + 0.92:
				st.kt_done = true
				dispose()
				return
			for i in blades.size():
				var age := clk - first - i * RAIN_GAP
				var blade: ColorRect = blades[i]
				blade.visible = age > -0.84 and age < 0.92
				if not blade.visible:
					continue
				var p := P(lv[i].rain_target)
				var k := 88.0 * float(p.s) / 162.0
				var top: float = view.sky_y() - 34.0 * k
				var height := (float(p.chest) - top) / k
				blade.size = Vector2(268, height + 115.0) * k
				var spread := offsets[i] * (1.0 - smoothstep(-0.31, 0.0, age))
				blade.position = Vector2(p.x + (spread - 134.0) * k, top) + view._shake_off
				blade.material.set_shader_parameter("age", age)
				blade.material.set_shader_parameter("height", height)
		)
	)


func _s_luu_tinh() -> void:
	# Lưu Tinh Nhất Kiếm: cột khí từ tay lên trời, ấn trời mở trên đầu đích + ấn đất dưới chân, cự kiếm khí rơi
	# (1,05–1,32) cắm xuống đất: chớp, ấn lan, vết nứt, tia lửa; kiếm cắm mờ dần tới 2,84.
	var lv := _vfx("tk_luu_tinh")
	if lv.is_empty():
		return
	if lv[0].has("rain_target"):
		_s_luu_tinh_vu(lv)
		return
	var tg = _find(float(lv[0].to), float(lv[0].get("tr", 1.0)))
	if tg == null:
		return
	var star: Color = KT_STAR[id]
	var kt: float = P(tg).k
	_d25("kiem_thien")
	mark(tg, 0.7, 1.2, star)
	var lbl := Txt.t("fx.most_hp" if bool(u.get("tk_hoa", false)) else "fx.nearest_gate") # Lưu Tinh Vũ nhắm yêu nhiều máu
	at(0.72, func(): status(tg, lbl, star.lerp(Color.WHITE, 0.3)))
	at(0.3, func(): snd("blade", 0.5, 1.3); dim_to = 0.3)
	at(1.6, func(): dim_to = 0.0)
	at(1.05, func(): snd("ult_kiem", 0.5, 1.2))
	at(1.32, func():
		var tp: Vector2 = st.kt_field
		_kt_jet(tp, 60, star, kt)
		burst(20, tp, {"col": Color(0.79, 0.68, 0.53), "shape": "dust", "add": false, "sp0": 100, "sp1": 280, "flat": 0.35, "s0": 7, "s1": 14, "l0": 0.5, "l1": 1.0, "z": "floor", "k": kt})
		stop(0.11)
		shake(13.0)
		flash(0.4, star.lerp(Color.WHITE, 0.6))
		punch_at_p(tp, 0.05)
		snd("ult_kiem", 0.8)
		snd("punch", 0.6, 1.15)
	)
	at(0.25, func():
		ticks.append(func():
			var clk := t + SHIFT
			if clk >= 2.9:
				st.kt_done = true
				dispose()
				return
			if clk < 1.05 or not st.has("kt_field"): # chốt chỗ rơi lúc kiếm bắt đầu rơi
				var p := P(tg)
				st.kt_field = Vector2(p.x, p.g)
				st.kt_mt = _kt_m(float(p.s))
			var tp: Vector2 = st.kt_field
			var mt: float = st.kt_mt
			_kt_hide()
			var fall := pow(clampf((clk - 1.05) / 0.27, 0.0, 1.0), 2.0)
			var age := clk - 1.32
			var tip := Vector2(tp.x, lerpf(view.sky_y() + 60.0 * mt, tp.y + 4.0 * mt, fall))
			_kt_seal(0, tp, 177.0 * mt * smoothstep(0.52, 1.1, clk), 0.31, 1.0 - smoothstep(1.47, 1.96, clk), clk, false)
			_kt_seal(1, Vector2(tp.x, view.sky_y()), 205.0 * mt * smoothstep(0.29, 0.86, clk), 0.29, 1.0 - smoothstep(1.11, 1.39, clk), clk, false)
			var energy := smoothstep(0.62, 1.05, clk) * (1.0 - smoothstep(1.65, 2.84, clk))
			_kt_sword(0, tip, PI * 0.5, (444.0 - 46.0 * smoothstep(1.42, 2.6, clk)) * mt, 220.0 * mt, energy, star, clk)
			_kt_flash(0, tp, age / 0.66, 246.0 * mt, star, -PI * 0.5)
			var ka := clampf(age / 0.6, 0.0, 1.0)
			_kt_seal(2, tp, 342.0 * mt * (1.0 - pow(1.0 - ka, 3.0)), 0.35, sin(PI * ka), clk, false)
		)
		ticks[-1].call()
	)
	_kt_draw(2.7, func(clk: float, m: float, h: Vector2):
		var star2: Color = KT_STAR[id]
		var f := smoothstep(0.28, 0.65, clk) * (1.0 - smoothstep(1.05, 1.35, clk))
		for i in 3:
			if f > 0.0:
				c.draw_line(h, h - Vector2(0.0, 220.0 * m), Color(star2, f * (0.12 + i * 0.09)), (16.0 - i * 7.0) * m * 1.6, true)
		var q := smoothstep(1.32, 1.55, clk)
		if q > 0.0 and st.has("kt_field"):
			var tp: Vector2 = st.kt_field
			var mt: float = st.kt_mt
			var al := q * (1.0 - smoothstep(1.62, 2.42, clk))
			for j in 13:
				var tip := tp
				for i in 6:
					var nx := tip + Vector2.from_angle(j * 2.4 + 0.56 * cos(i * 3.9 + j * 1.7)) * q * (22.0 + 8.0 * sin(j * 2.0)) * mt
					c.draw_line(tp + (tip - tp) * Vector2(1.0, 0.41), tp + (nx - tp) * Vector2(1.0, 0.41), Color(star2, al), maxf(0.6, (3.0 - 0.38 * i) * mt * 1.6), true)
					tip = nx
	)
	focus = (Vector2(P(u).x, P(u).mid) + Vector2(P(tg).x, P(tg).mid)) * 0.5


func _s_dai_canh() -> void:
	# Đại Canh Kiếm Trận: 8 phi kiếm vút từ tay theo vòng cung tới vòng trận, trận ấn mở ở 0,95 rồi kiếm xoay quanh suốt
	# trận (3 s); mỗi nhát sim (vfx tk_dai_canh_hit, 0,3 s) là một tia chém chéo + chớp trên yêu trúng. Tan 3,83–4,22.
	var tv := _vfx("tk_dai_canh_tran")
	if tv.is_empty():
		return
	var cpos := Vector2(float(tv[0].to), float(tv[0].get("tr", 1.0)))
	var fc := Vector2(view.xp(cpos.x), view.gy(cpos.y))
	var mf := _kt_m(view.sc(cpos.y))
	var radius := float(tv[0].get("floor_r", a.r))
	var fixed: bool = u.tk == "kiem.dai_canh"
	if fixed:
		_open_array(tv[0], "kiem.dai_canh", 0.48)
	# Vành phi kiếm khớp viền ngoài trận đồ V2.
	var rx: float = radius * 76.0 / 0.88 if fixed else radius * 76.0 * view.sc(cpos.y)
	var star: Color = KT_STAR[id]
	st.kt_slash = []
	st.kt_nhit = 0
	# Chỉ Thiên La Cơ Trận dời tâm theo mục tiêu.
	var cur_fc := func() -> Vector2:
		if fixed:
			return fc
		return Vector2(view.xp(float(tv[0].to)), view.gy(float(tv[0].get("tr", 1.0))))
	var arr_pos := func(i: int, clk: float) -> Vector2:
		var an: float = i * TAU / 8.0 + (clk - 0.95) * 2.2
		return cur_fc.call() + Vector2(rx * 242.0 / 316.0 * cos(an), rx * 98.0 / 316.0 * sin(an) + (-107.0 + 9.0 * sin(clk * 5.0 + i)) * mf)
	at(0.3, func(): snd("blade", 0.6); dim_to = 0.25)
	at(1.5, func(): dim_to = 0.0)
	at(0.95, func():
		burst(20, fc, {"col": Color(0.16, 0.13, 0.09), "shape": "dust", "add": false, "sp0": 100, "sp1": 260, "flat": 0.34, "s0": 8, "s1": 16, "l0": 0.4, "l1": 0.8, "z": "floor", "k": k_at(cpos.y)})
		shake(4.0)
		snd("ult_kiem", 0.6, 0.85)
	)
	at(1.4, func():
		for e in view.battle.enemies:
			if e.alive and Vector2(float(e.pos) - cpos.x, float(e.row) - cpos.y).length() <= radius + 1e-6:
				status(e, Txt.t("fx.slow", {"n": _pct(float(a.slow))}), Color(0.62, 0.78, 1.0))
	)
	at(0.25, func():
		ticks.append(func():
			var clk := t + SHIFT
			if clk >= 4.25:
				st.kt_done = true
				dispose()
				return
			_kt_hide()
			var h := _kt_hand()
			var fade := 1.0 - smoothstep(3.83, 4.22, clk)
			var op := smoothstep(0.48, 0.95, clk)
			var fcn: Vector2 = cur_fc.call()
			if not fixed:
				_kt_seal(0, fcn, rx * op, 0.38, fade * op, clk, true)
			_kt_seal(1, fcn - Vector2(0.0, 192.0 * mf), rx * 264.0 / 316.0 * op, 0.32, 0.37 * fade * op, clk, true)
			for i in 8:
				var s0 := 0.3 + i * 0.05
				var uu := smoothstep(s0, 1.0, clk)
				var tgt: Vector2 = arr_pos.call(i, clk)
				var tip := h.lerp(tgt, uu) - Vector2(0.0, sin(PI * uu) * (125.0 + i * 8.0) * mf)
				var ang := lerp_angle((tgt - h).angle(), PI * 0.5 + 0.22 * cos(i * TAU / 8.0 + clk * 2.2), smoothstep(0.53, 1.0, uu))
				_kt_sword(i, tip, ang, 166.0 * mf, 80.0 * mf, fade * smoothstep(s0, s0 + 0.12, clk), star, clk)
			for sl in st.kt_slash:
				var dt: float = clk - float(sl.t)
				if dt < 0.0 or dt > 0.22:
					continue
				var j: int = sl.j
				var p: Vector2 = sl.p
				var th := (-0.73 if j % 2 == 0 else 0.72) + 0.16 * sin(j * 5.0)
				var kk := clampf((dt + 0.12) / 0.28, 0.0, 1.0)
				var ms: float = sl.m
				_kt_sword(8 + j % 4, p + Vector2.from_angle(th) * lerpf(-95.0, 239.0, kk) * ms, th, 258.0 * ms, 48.0 * ms, sin(kk * PI), Color("ffe998"), clk, true)
				_kt_flash(j % 6, p, dt / 0.28, 94.0 * ms, star, th)
		)
		ticks[-1].call()
	)
	_kt_draw(4.0, func(clk: float, _m: float, h: Vector2):
		for i in 8:
			var uu := smoothstep(0.3 + 0.05 * i, 1.0, clk)
			if uu <= 0.0 or uu >= 1.0:
				continue
			var from := h
			for j in 21:
				var kq := uu * j / 20.0
				var to: Vector2 = h.lerp(arr_pos.call(i, clk), kq) - Vector2(0.0, sin(PI * kq) * (125.0 + 8.0 * i) * mf)
				c.draw_line(from, to, Color(star, 0.6 * sin(PI * uu) * kq), 2.0, true)
				from = to
	)
	focus = (Vector2(P(u).x, P(u).mid) + Vector2(fc.x, fc.y - 30.0)) * 0.5


## Một nhát Đại Canh (vfx sim tk_dai_canh_hit): tia chém chéo + chớp ở thân yêu trúng; trước lúc trận mở thì hẹn 0,95.
func _dc_hit(v: Dictionary) -> void:
	var tg = _find(float(v.to), float(v.get("tr", 1.0)))
	var tr: float = float(v.get("tr", 1.0))
	var p := P(tg) if tg != null else {"x": view.xp(float(v.to)), "mid": view.gy(tr) - 30.0 * view.sc(tr), "s": view.sc(tr), "k": k_at(tr)}
	var j: int = st.get("kt_nhit", 0)
	st.kt_nhit = j + 1
	var clk := maxf(t + SHIFT, 0.95)
	if not st.has("kt_slash"):
		st.kt_slash = []
	st.kt_slash.append({"t": clk, "j": j, "p": Vector2(p.x, p.mid), "m": _kt_m(float(p.s))})
	var pk: float = p.k
	var pp := Vector2(p.x, p.mid)
	at_s(clk - SHIFT, func():
		_kt_jet(pp, 18, KT_STAR[id], pk)
		snd("blade", 0.5, randf_range(1.1, 1.3))
	)


func _s_luc_mach() -> void:
	# Lục Mạch Thần Kiếm: 6 mạch kiếm (sắc phổ) lần lượt hiện quanh tay, nối lục mang tinh; mỗi đạo sim (vfx tk_luc_mach)
	# là một tia kiếm từ tay tới đích + chớp, đạo có yêu ngay sau thì xuyên tiếp.
	var k: float = P(u).k
	st.kt_fire = {}
	st.i = 0
	_d25("kiem_chi", Vector2(213, 82) / 256.0)
	for i in int(a.n):
		var ii := i
		at(0.35 + i * 0.1, func(): snd("blade", 0.25, 1.6 + ii * 0.08))
	at(0.25, func():
		ticks.append(func():
			var clk := t + SHIFT
			var fired: Dictionary = st.kt_fire
			var last := -1.0
			for fi in fired:
				last = maxf(last, float(fired[fi].t))
			# sim ngừng bắn sớm (hết yêu trong tầm, đạo cuối không có đích): không còn hàng đợi beams của người này thì tan sau đạo cuối
			var more := false
			for z in view.battle.zones:
				if String(z.get("kind", "")) == "beams" and is_same(z.get("src"), u):
					more = true
					break
			if (fired.size() >= int(a.n) and clk > last + 0.3) or (not more and not st.get("pend", []).size() and clk > maxf(last, 0.6) + 0.3) or clk > 8.0 or (not u.alive and wait == ""):
				st.kt_done = true
				dispose()
				return
			_kt_hide()
			var m := _kt_m(float(P(u).s))
			var h := _kt_hand()
			var nds: Array = []
			for i in 6:
				var an := i * TAU / 6.0 + clk * 0.6
				# Tia đã bắn tự tắt dù đồng hồ tư thế đang chờ đạo kế tiếp.
				var dt := float(fired[i].age) if fired.has(i) else -1.0
				var s0 := 0.35 + i * 0.1
				var pt := h + Vector2.from_angle(an) * 93.0 * m * (1.0 - smoothstep(-0.12, 0.0, dt))
				var tint: Color = KT_SPECTRUM[i]
				var rd := smoothstep(s0, s0 + 0.09, clk) * (1.0 - smoothstep(-0.045, 0.04, dt))
				if rd > 0.0:
					nds.append([pt, tint, rd])
				if dt < 0.0:
					_kt_sword(i, pt + Vector2.from_angle(an) * 22.0 * m, an, 86.0 * m, 42.0 * m, rd, tint, clk)
				if dt < 0.0 or dt > 0.22:
					continue
				var fd: Dictionary = fired[i]
				var tp: Vector2 = fd.p
				var stg := 1.0 - smoothstep(0.025, 0.22, dt)
				var ang := (tp - h).angle()
				_kt_sword(i, tp + h.direction_to(tp) * 33.0 * m, ang, h.distance_to(tp) + 33.0 * m, 79.0 * m, stg, tint, clk, true)
				_kt_flash(i % 3, tp, dt / 0.26, 86.0 * m, tint, ang)
				if fd.has("q"):
					var bq: Vector2 = fd.q
					_kt_sword(6 + i, bq + Vector2(32.0 * m, 0.0), (bq - tp).angle(), tp.distance_to(bq) + 32.0 * m, 44.0 * m, stg * 0.76, tint, clk, true)
					_kt_flash(3 + i % 3, bq, dt / 0.19, 72.0 * m, tint, 0.0)
			st.kt_nodes = nds
		)
		ticks[-1].call()
	)
	_kt_draw(8.0, func(_clk: float, m: float, h: Vector2):
		var nds: Array = st.get("kt_nodes", [])
		for nd in nds:
			_kt_light(nd[0], nd[1], float(nd[2]) * 0.28, m)
			c.draw_arc(nd[0], 6.0 * m * 2.0, 0.0, TAU, 24, Color(nd[1], nd[2]), 1.5, true)
			c.draw_line(nd[0], h, Color(nd[1], 0.55 * float(nd[2])), 1.2, true)
		if nds.size() == 6:
			for i in 6:
				c.draw_line(nds[i][0], nds[(i + 2) % 6][0], Color(KT_STAR[id], 0.54 * float(nds[i][2])), 1.5, true)
	)
	var es: Array = view.battle.enemies.filter(func(e): return e.alive and view.battle.dist(u, e) <= float(u.range) + float(a.extra) + 1e-6)
	if not es.is_empty():
		var far: float = 0.0
		for e in es:
			far = maxf(far, float(e.pos))
		focus = (Vector2(P(u).x, P(u).mid) + Vector2(view.xp(far), P(u).mid)) * 0.5


## Một đạo Lục Mạch (vfx sim tới mỗi 0,1 s giây trận): tia kiếm tay → đích, chớp, tia lửa; yêu ngay sau cùng hàng bị xuyên.
func _beam(v: Dictionary) -> void:
	var tg = _find(float(v.to), float(v.get("tr", 1.0)))
	if tg == null:
		return
	var k: float = P(u).k
	var ki: int = st.get("i", 0)
	st.i = ki + 1
	var p := P(tg)
	var fd := {"t": t + SHIFT, "age": 0.0, "p": Vector2(p.x, p.chest)}
	var bh = null
	for o in view.battle.enemies:
		if not o.alive or is_same(o, tg) or absf(float(o.row) - float(tg.row)) > 0.5:
			continue
		var dx: float = float(o.pos) - float(tg.pos)
		if dx >= 0.0 and dx <= float(a.pierce_r) and (bh == null or float(o.pos) < float(bh.pos)):
			bh = o
	if bh != null:
		var q := P(bh)
		fd.q = Vector2(q.x, q.chest)
	if st.has("kt_fire"):
		st.kt_fire[ki % 6] = fd
	_kt_jet(Vector2(p.x, p.chest), 18, KT_SPECTRUM[ki % 6], k)
	shake(3.0)
	snd("blade", 0.4, 1.2 + ki * 0.06)


# ----------------------------------------------------------------------- Lôi tu (port output/Loi-Tu-Godot-v1)
# Trận ấn (loi_an), chớp (loi_chop), quầng giông (loi_bao, phủ sân), bùa (loi_bua trên phu_tich_ta), mây (loi_may trên
# may_loi); sét gấp khúc vẽ tay ở lớp add (_lt_bolt: 4 lượt nét như demo wire). Px demo → px sân × 88·sc/256.
const LT_HUE := {"loi.tich_ta": Color("ffbe39"), "loi.loi_tran": Color("42d9ff"), "loi.ngu_loi": Color("9965ff")}
const LT_BIG := Color("7962ff") # combo v2: sét to cùng một màu tím
var _lt_rng := RandomNumberGenerator.new()


func _lt_seal(i: int, pos: Vector2, r: float, aspect: float, alpha: float, pulse: float, clk: float) -> void:
	var ds := _quads("lt_seal", "loi_an", 3)
	if alpha <= 0.001 or r < 1.0 or i >= ds.size():
		return
	var d: ColorRect = ds[i]
	d.visible = true
	d.size = Vector2(2.0 * r, 2.0 * r * aspect)
	d.position = pos - d.size * 0.5 + view._shake_off
	var mt := d.material as ShaderMaterial
	mt.set_shader_parameter("hue", LT_HUE[id])
	mt.set_shader_parameter("t", 0.0) # combo v2: trận ấn đứng yên
	mt.set_shader_parameter("pulse", clampf(pulse, 0.0, 1.0))
	mt.set_shader_parameter("field", id == "loi.loi_tran")
	mt.set_shader_parameter("intensity", alpha)


func _lt_flash(i: int, pos: Vector2, age: float, r: float) -> void:
	var fs := _quads("lt_flash", "loi_chop", 3)
	if age < 0.0 or age > 1.0 or i >= fs.size():
		return
	var b: ColorRect = fs[i]
	b.visible = true
	b.size = Vector2.ONE * 2.0 * r
	b.position = pos - b.size * 0.5 + view._shake_off
	var mt := b.material as ShaderMaterial
	mt.set_shader_parameter("age", age)
	mt.set_shader_parameter("hue", LT_HUE[id])
	mt.set_shader_parameter("angle", 1.55 + i * 0.57)


## Quầng giông phủ sân (tạo một lần).
func _lt_storm(center: Vector2, cloud_at: Vector2, m: float, energy: float, fl: float, clk: float) -> void:
	if not st.has("lt_storm"):
		st.lt_storm = _sh_rect("loi_bao", 0.8)
	var mt = st.lt_storm
	if mt == null:
		return
	mt.set_shader_parameter("hue", LT_HUE[id])
	mt.set_shader_parameter("energy", energy)
	mt.set_shader_parameter("flash", fl)
	mt.set_shader_parameter("t", clk)
	mt.set_shader_parameter("center", center + view._shake_off)
	mt.set_shader_parameter("cloud_at", cloud_at + view._shake_off)
	mt.set_shader_parameter("m", m)


## Lá bùa i (Sprite2D shader loi_bua), cao sz px sân.
func _lt_tag(i: int, pos: Vector2, rot: float, alpha: float, sz: float, clk: float) -> void:
	if not st.has("lt_tags"):
		st.lt_tags = []
	var tags: Array = st.lt_tags
	while tags.size() <= i:
		tags.append(_sh_sprite("phu_tich_ta", "loi_bua"))
	var sp = tags[i]
	if sp == null:
		return
	sp.visible = alpha > 0.001
	sp.position = pos + view._shake_off
	sp.rotation = rot
	sp.scale = Vector2.ONE * sz / float(sp.texture.get_height())
	var mt := sp.material as ShaderMaterial
	mt.set_shader_parameter("t", clk + i * 0.19)
	mt.set_shader_parameter("hue", LT_HUE[id])
	mt.set_shader_parameter("intensity", alpha)


func _lt_hide() -> void:
	_kt_hide()
	for sp in st.get("lt_tags", []):
		if sp != null:
			sp.visible = false


func _lt_light(p: Vector2, cc: Color, kk: float, r: float) -> void:
	if kk < 0.002 or r < 0.5:
		return
	for j in 9:
		c.draw_circle(p, r * (1.0 - 0.105 * j), Color(cc, 0.012 * kk * (j + 1)))
	c.draw_circle(p, r * 0.093, Color(Color.WHITE, kk))


func _lt_wire(pts: PackedVector2Array, cc: Color, width: float, alpha: float) -> void:
	if alpha <= 0.002 or pts.size() < 2:
		return
	c.draw_polyline(pts, Color(cc, alpha * 0.069), width * 6.0, true)
	c.draw_polyline(pts, Color(cc, alpha * 0.25), width * 2.7, true)
	c.draw_polyline(pts, Color(cc, alpha * 0.75), width * 1.36, true)
	c.draw_polyline(pts, Color(cc.lerp(Color.WHITE, 0.87), alpha), maxf(0.7, width * 0.49), true)


## Sét gấp khúc demo bolt() (Loi-Tu-Combo-v2): đổi hình 42 lần/giây theo key, nét mịn (đoạn ~7 px demo), lệch êm theo
## sin + nhiễu nhỏ, nhọn hai đầu; tia to (width ≥ 2,5) màu tím 7962ff, nhánh dày hơn. width px demo (nhân wm).
func _lt_bolt(p: Vector2, q: Vector2, kk: float, width: float, key: int, clk: float, wm: float, branches := 0) -> void:
	if kk < 0.01 or p.distance_to(q) < 3.0:
		return
	var cc: Color = LT_BIG if width >= 2.5 else LT_HUE[id]
	var tick := int(clk * 42.0)
	_lt_rng.seed = 10213 * key + tick * 353
	var axis := q - p
	var length := axis.length()
	var side := axis.normalized().orthogonal()
	var n := clampi(int(length / (7.0 * maxf(wm, 0.5))), 5, 65)
	var pts := PackedVector2Array([p])
	var bias := 0.046 * sin(clk * 19.0 + key)
	for i in range(1, n):
		var uu := float(i) / n
		var bend := sin(PI * uu)
		var off := length * (bias + 0.047 * sin(key + uu * 11.0 + clk * 29.0) + 0.024 * sin(32.0 * uu - clk * 44.0)) * bend
		off += _lt_rng.randf_range(-1.0, 1.0) * minf(length * 0.051, 8.0 * wm * 2.0) * bend
		pts.append(p + axis * (uu + _lt_rng.randf_range(-0.52, 0.52) / n) + side * off)
	pts.append(q)
	_lt_wire(pts, cc, width * wm, kk)
	for j in branches:
		var idx := _lt_rng.randi_range(1, n - 1)
		var v := axis.rotated(_lt_rng.randf_range(0.42, 1.18) * (-1.0 if j % 2 == 0 else 1.0)) * _lt_rng.randf_range(0.065, 0.31)
		var small := PackedVector2Array([pts[idx]])
		for i in range(1, 7):
			small.append(pts[idx] + v * i / 6.0 + side * _lt_rng.randf_range(-0.14, 0.14) * v.length())
		_lt_wire(small, cc, width * 0.32 * wm, kk * 0.76)


## Lớp vẽ tay chung: đèn + 3 tia sét quanh tay lúc tụ lôi, 51 vệt khí xoáy vào tay; extra(clk, m, wm, h).
func _lt_draw(life: float, hit_dt: Callable, extra: Callable) -> void:
	at(0.26, func(): add({"life": life, "add": true, "draw": func(f: Dictionary, age: float, _kk: float):
		if st.get("lt_done", false):
			f.life = minf(float(f.life), age + 0.02)
			return
		var clk := t + SHIFT
		var m := _kt_m(float(P(u).s))
		var wm := maxf(0.5, m * 1.6)
		var h := _kt_hand()
		var cc: Color = LT_HUE[id]
		var dt: float = hit_dt.call(clk)
		var pw_ := smoothstep(0.08, 0.52, clk) * (1.0 - smoothstep(-0.19, 0.12, dt))
		_lt_light(h, cc, pw_, 56.0 * m)
		for j in 51:
			var q := clampf((clk - 0.06 - fmod(j * 0.311, 0.4)) / 0.44, 0.0, 1.0)
			if q <= 0.0 or q >= 1.0:
				continue
			var dir := Vector2.from_angle(j * 2.4 + q * 1.55)
			var pp := h + dir * (1.0 - q) * 128.0 * m
			c.draw_line(pp, pp + dir * 9.0 * m, Color(cc, sin(PI * q) * 0.86), 1.7, true)
		for i in 3:
			_lt_bolt(h, h + Vector2.from_angle(clk * 4.0 + i * 2.1) * 52.0 * m, pw_ * 0.78, 1.75, 52 + i, clk, wm)
		extra.call(clk, m, wm, h, pw_)
	}))


func _lt_jet(p: Vector2, n: int, k: float) -> void:
	_kt_jet(p, n, LT_HUE[id].lerp(Color.WHITE, 0.53), k)


func _s_tich_ta() -> void:
	# Tịch Tà Thần Lôi: 3 lá bùa xoè ở tay rồi bay vòng cung tới trên đầu 3 yêu; ấn sét mở dưới chân, sét giáng từ trời
	# xuống ngực rồi xuống đất (1,18 + 0,09·i), chớp (Loi-Tu-Combo-v2: bỏ ấn dưới chân và vòng xích trói).
	var tv := _vfx("tk_tich_ta")
	var tgs: Array = []
	for v in tv:
		var e = _find(float(v.to), float(v.get("tr", 1.0)))
		if e != null and not tgs.has(e):
			tgs.append(e)
	if tgs.is_empty():
		return
	tgs = tgs.slice(0, 3)
	var k: float = P(u).k
	for i in tgs.size():
		rel[view._rkey(tgs[i])] = 1.18 + i * 0.14 - SHIFT
	at(0.3, func(): snd("arc", 0.4, 1.1); dim_to = 0.25)
	at(0.82, func(): snd("arc", 0.4, 0.85))
	at(1.7, func(): dim_to = 0.0)
	for i in tgs.size():
		var ii := i
		at(1.18 + i * 0.14, func():
			var p := P(tgs[ii])
			_lt_jet(Vector2(p.x, p.chest), 24, p.k)
			shake(6.0)
			flash(0.15, Color(1, 0.93, 0.7))
			snd("arc", 0.5, randf_range(0.9, 1.1))
			if ii == 0:
				snd("ult_loi", 0.6)
		)
	at(1.5, func():
		for e in tgs:
			status(e, Txt.t("fx.slow", {"n": _pct(float(a.slow))}), Color(1, 0.89, 0.54))
	)
	at(0.25, func():
		ticks.append(func():
			var clk := t + SHIFT
			if clk >= 3.6:
				st.lt_done = true
				dispose()
				return
			_lt_hide()
			var m := _kt_m(float(P(u).s))
			var h := _kt_hand()
			var tagp: Array = []
			for i in tgs.size():
				var p := P(tgs[i])
				var mt := _kt_m(float(p.s))
				var life := clk - 1.18 - 0.14 * i
				var uu := smoothstep(0.8 + 0.03 * i, 1.12 + 0.03 * i, clk)
				var p0 := h + Vector2(65.0 + i * 48.0, -92.0 + absf(i - 1) * 29.0 + sin(clk * 8.0 + i) * 7.0) * m
				var pp := p0.lerp(Vector2(p.x, p.chest) - Vector2(0.0, 89.0 * mt), uu) - Vector2(0.0, 98.0 * sin(PI * uu) * m)
				var al := smoothstep(0.15 + i * 0.1, 0.47 + i * 0.1, clk) * (1.0 - smoothstep(0.0, 0.17, life))
				_lt_tag(i, pp, (i - 1) * 0.32 + sin(uu * PI) * 1.3, al, (97.0 - 23.0 * uu) * m, clk)
				tagp.append([pp, al])
				_lt_flash(i, Vector2(p.x, p.chest), life / 0.28, (112.0 if i == 0 else 78.0) * mt)
			st.lt_tagp = tagp
			var p0 := P(tgs[0])
			var m0 := _kt_m(float(p0.s))
			var c0 := Vector2(p0.x, p0.g - 81.0 * m0)
			_lt_storm(c0, Vector2(c0.x, view.sky_y()), m0, smoothstep(0.22, 0.92, clk) * (1.0 - smoothstep(2.75, 3.35, clk)), exp(-absf(clk - 1.18) * 9.0) * 0.23, clk)
		)
		ticks[-1].call()
	)
	_lt_draw(3.4, func(clk: float) -> float: return clk - 1.18, func(clk: float, _m: float, wm: float, h: Vector2, pw_: float):
		var tagp: Array = st.get("lt_tagp", [])
		for i in tgs.size():
			var p := P(tgs[i])
			var mt := _kt_m(float(p.s))
			var ch := Vector2(p.x, p.chest)
			var life := clk - 1.18 - 0.14 * i
			var act := smoothstep(-0.04, 0.0, life) * (1.0 - smoothstep(0.045, 0.31, life))
			var top := Vector2(p.x + 47.0 * sin(i * 3.75 + 1.2) * mt, view.sky_y())
			_lt_bolt(top, ch, act * (1.0 if i == 0 else 0.64), 3.1, 30 + i, clk, wm, 4)
			_lt_bolt(ch, Vector2(p.x, p.g), act * 0.72, 2.2, 80 + i, clk, wm, 2)
			if i < tagp.size() and float(tagp[i][1]) > 0.001:
				_lt_light(tagp[i][0], LT_HUE[id], 0.31, 63.0 * mt)
				if clk < 0.8:
					_lt_bolt(h, tagp[i][0], pw_ * 0.6, 1.5, 10 + i, clk, wm)
	)
	focus = (Vector2(P(u).x, P(u).mid) + Vector2(P(tgs[0]).x, P(tgs[0]).mid)) * 0.5


func _s_loi_tran() -> void:
	# Lôi Trận: lá bùa xoay bay vào giữa trận (0,7–0,9), trận ấn sét mở; 8 cột sét quanh vành nối vòng; mỗi nhát sim
	# (0,5 s) giật một nhịp: sét từ trời + từ cột xuống yêu trong trận, chớp. Nhịp theo sim: nhát đầu lúc mở (0,9), các
	# nhát sau tính từ lúc hết đóng băng (TIMING end) + 0,5·k. Tan khi trận (dur) hết.
	var tv := _vfx("tk_loi_tran")
	if tv.is_empty():
		return
	var cpos := Vector2(float(tv[0].to), float(tv[0].get("tr", 1.0)))
	var fc := Vector2(view.xp(cpos.x), view.gy(cpos.y))
	var mf := _kt_m(view.sc(cpos.y))
	var rx: float = float(a.r) * 76.0 * view.sc(cpos.y)
	var sr := rx / 0.86 # vành ấn (0,86 bán kính quad) = bán kính trận
	var beats: Array = [0.0]
	var t_end: float = float(TIMING[id].end)
	var n_b := int(round(float(a.dur) / float(a.every)))
	for kb in range(1, n_b):
		beats.append(t_end - 0.9 + float(a.every) * kb)
	var fin: float = t_end - 0.9 + float(a.dur) # dt trận hết
	var pulse_of := func(dt: float) -> Array: # [tuổi nhịp gần nhất, số nhịp]
		if dt < 0.0:
			return [absf(dt), 0]
		var last := 0.0
		var nb := 0
		for bt in beats:
			if dt >= float(bt):
				last = float(bt)
				nb += 1
		return [dt - last, nb]
	var in_zone := func() -> Array:
		var out: Array = []
		for e in view.battle.enemies:
			if e.alive and Vector2(float(e.pos) - cpos.x, float(e.row) - cpos.y).length() <= float(a.r) + 0.01:
				out.append(e)
		return out.slice(0, 3)
	at(0.3, func(): snd("arc", 0.35, 1.5); dim_to = 0.25)
	at(0.45, func(): snd("arc", 0.3, 1.7))
	at(0.6, func(): snd("arc", 0.3, 1.9))
	at(1.5, func(): dim_to = 0.0)
	at(0.9, func():
		shake(5.0)
		flash(0.2, LT_HUE[id].lerp(Color.WHITE, 0.6))
		snd("ult_loi", 0.6, 0.8)
	)
	for kb in range(1, beats.size()):
		var bt: float = beats[kb]
		at(0.9 + bt, func():
			for e in in_zone.call():
				var p := P(e)
				_lt_jet(Vector2(p.x, p.chest), 13, p.k)
			snd("arc", 0.3, randf_range(1.0, 1.3))
		)
	at(0.25, func():
		ticks.append(func():
			var clk := t + SHIFT
			var dt := clk - 0.9
			if dt >= fin + 0.35:
				st.lt_done = true
				dispose()
				return
			_lt_hide()
			var m := _kt_m(float(P(u).s))
			var h := _kt_hand()
			var uu := smoothstep(0.7, 0.9, clk)
			_lt_tag(0, h.lerp(fc, uu) - Vector2(0.0, 111.0 * sin(PI * uu) * m), uu * TAU, smoothstep(0.22, 0.52, clk) * (1.0 - smoothstep(0.0, 0.09, dt)), 82.0 * m, clk)
			var power := smoothstep(-0.04, 0.16, dt) * (1.0 - smoothstep(fin - 0.3, fin, dt))
			var pa: Array = pulse_of.call(dt)
			var pulse: float = pa[0]
			_lt_seal(0, fc, sr * smoothstep(-0.07, 0.23, dt), 0.395, power * 0.56, pulse * 2.0, clk)
			_lt_seal(1, Vector2(fc.x, view.sky_y()), sr * 247.0 / 337.0, 0.26, power * 0.22, 1.0, clk)
			if dt >= 0.0 and dt < fin:
				var es: Array = in_zone.call()
				for i in es.size():
					var p := P(es[i])
					_lt_flash(i, Vector2(p.x, p.chest), pulse / 0.27, 86.0 * _kt_m(float(p.s)))
			var cg := fc - Vector2(0.0, 81.0 * mf)
			_lt_storm(cg, Vector2(cg.x, view.sky_y()), mf, smoothstep(0.22, 0.92, clk) * (1.0 - smoothstep(fin - 0.35, fin + 0.25, dt)), exp(-pulse * 9.0) * 0.23 * power, clk)
			st.lt_pulse = pa
		)
		ticks[-1].call()
	)
	_lt_draw(fin + 1.3, func(clk: float) -> float: return clk - 0.9, func(clk: float, _m: float, wm: float, _h: Vector2, _pw: float):
		var dt := clk - 0.9
		var live := smoothstep(-0.04, 0.16, dt) * (1.0 - smoothstep(fin - 0.3, fin, dt))
		if live < 0.005:
			return
		var pa: Array = st.get("lt_pulse", [1.0, 0])
		var beat := exp(-float(pa[0]) * 9.0) * (1.0 - smoothstep(fin - 0.2, fin, dt)) if dt >= 0.0 else 0.0
		var cc: Color = LT_HUE[id]
		var pts := PackedVector2Array()
		var orx := sr * 277.0 / 337.0
		for i in 8:
			var an := i * PI / 4.0 # combo v2: cột trận đứng yên
			var pos := fc + Vector2(orx * cos(an), orx * 0.39 * sin(an))
			var tip := pos - Vector2(0.0, (145.0 + 26.0 * sin(clk * 3.0 + i)) * mf)
			pts.append(tip)
			_lt_light(pos, cc, live, 18.0 * mf)
			_lt_light(tip, cc, live, 15.0 * mf)
			_lt_bolt(pos, tip, live * 0.24 + beat * 0.31, 1.7, 20 + i, clk, wm, 1)
		for i in 8:
			_lt_bolt(pts[i], pts[(i + 1) % 8], live * 0.48, 1.35, 33 + i, clk, wm)
		if dt >= 0.0 and dt < fin:
			var es: Array = in_zone.call()
			for j in es.size():
				var p := P(es[j])
				var mt := _kt_m(float(p.s))
				var end := Vector2(p.x, p.chest)
				var start := Vector2(end.x - 36.0 * sin(j * 4.0 + float(pa[1])) * mt, view.sky_y())
				_lt_bolt(start, end, beat * 0.72, 3.0, 61 + j, clk, wm, 2)
				_lt_bolt(end, Vector2(p.x, p.g), beat * 0.85, 2.8, 130 + j, clk, wm, 2) # ngực → đất
				_lt_bolt(pts[(j * 3 + int(pa[1])) % 8], end, beat * 0.46, 1.65, 87 + j, clk, wm)
				_lt_light(end, cc, beat, 59.0 * mt)
	)
	focus = (Vector2(P(u).x, P(u).mid) + Vector2(fc.x, fc.y - 30.0)) * 0.5


func _s_ngu_loi() -> void:
	# Ngự Lôi Chân Quyết: mây giông xoáy (loi_may) mọc trên đầu yêu nhiều máu nhất, sét từ tay + 6 tia quanh vành tụ về
	# tâm mây; khi sim giáng (vfx tk_ngu_loi → _strike): cột sét lớn mây → đất, 2 tia phụ, chớp, sét lan sang yêu cạnh
	# (_lan), vết sét trên đất, 3 đốm choáng trên đầu; mây tan (Loi-Tu-Combo-v2: bỏ ấn dưới chân, đốm không xoay).
	var k: float = P(u).k
	_d25("loi_dan", Vector2(0.67, 0.09), "loi_motion")
	var reach: float = float(u.range) + float(a.extra)
	var cands: Array = view.battle.in_range(u, view.battle.enemies, reach)
	var tg = null
	for e in cands:
		if tg == null or float(e.hp) > float(tg.hp) + 1e-6:
			tg = e
	st.tg = tg
	st.lt_lan = []
	if tg != null:
		mark(tg, 0.3, 0.8, LT_HUE[id])
		at(0.32, func(): status(tg, Txt.t("fx.most_hp"), LT_HUE[id].lerp(Color.WHITE, 0.3)))
	at(0.3, func(): dim_to = 0.3; snd("arc", 0.4, 0.6))
	at(0.5, func(): snd("arc", 0.3, 0.8))
	at(0.75, func(): snd("arc", 0.3, 1.0))
	var sdt := func(clk: float) -> float: return clk - float(st.lt_strike) if st.has("lt_strike") else -1.0
	var cloud_c := func() -> Vector2:
		var e = st.tg
		if e == null:
			return Vector2(P(u).x + 200.0 * k, view.sky_y())
		var p := P(e)
		return Vector2(p.x, view.sky_y())
	at(0.25, func():
		st.lt_cloud = _sh_sprite("may_loi", "loi_may")
		ticks.append(func():
			var clk := t + SHIFT
			var dt: float = sdt.call(clk)
			if (st.has("lt_strike") and dt >= 1.5) or clk >= 6.0 or (not st.has("lt_strike") and not u.alive and wait == ""):
				st.lt_done = true
				dispose()
				return
			_lt_hide()
			var e = st.tg
			var cc: Vector2 = cloud_c.call()
			var size := smoothstep(0.25, 0.94, clk) * (1.0 - smoothstep(0.25, 0.86, dt))
			var cl = st.get("lt_cloud")
			var pe := P(e) if e != null else P(u)
			var mt := _kt_m(float(pe.s))
			if cl != null:
				var sp: Sprite2D = cl
				sp.visible = size > 0.001
				sp.position = cc + view._shake_off
				sp.scale = Vector2(0.92, 0.78) * (0.64 + 0.36 * size) * mt
				var cm := sp.material as ShaderMaterial
				cm.set_shader_parameter("t", clk)
				cm.set_shader_parameter("intensity", size)
				cm.set_shader_parameter("pulse", 0.24 * pow(sin(clk * 17.0), 6.0) + (0.81 * exp(-absf(dt) * 10.0) if st.has("lt_strike") else 0.0))
			if e != null:
				if st.has("lt_strike"):
					_lt_flash(0, Vector2(pe.x, pe.chest), dt / 0.65, 219.0 * mt)
					var ln: Array = st.lt_lan
					for i in mini(ln.size(), 2):
						var q := P(ln[i])
						_lt_flash(1 + i, Vector2(q.x, q.chest), (dt - 0.08) / 0.4, 104.0 * mt)
				var cg := Vector2(pe.x, pe.g - 81.0 * mt)
				var en := smoothstep(0.22, 0.92, clk) * (1.0 - smoothstep(0.6, 1.2, dt))
				_lt_storm(cg, cc, mt, en, exp(-absf(dt) * 9.0) if st.has("lt_strike") else 0.0, clk)
		)
		ticks[-1].call()
	)
	_lt_draw(6.0, func(clk: float) -> float: return sdt.call(clk) if st.has("lt_strike") else -1.0, func(clk: float, _m: float, wm: float, h: Vector2, _pw: float):
		var e = st.tg
		var cc: Vector2 = cloud_c.call()
		var hit := st.has("lt_strike")
		var dt: float = sdt.call(clk)
		var pe := P(e) if e != null else P(u)
		var mt := _kt_m(float(pe.s))
		var pre := smoothstep(0.26, 0.92, clk) * (1.0 - smoothstep(0.0, 0.3, dt))
		_lt_bolt(h, cc, pre * 0.69, 2.7, 81, clk, wm, 6)
		for j in 6:
			var an := j * 1.047 + clk * 1.7
			_lt_bolt(cc + Vector2(cos(an) * 245.0, sin(an) * 68.0) * mt, cc, pre * 0.68, 2.35, 18 + j, clk, wm, 3)
		_lt_light(cc, LT_HUE[id], pre, 102.0 * mt)
		if not hit or e == null:
			return
		var ft := Vector2(pe.x, pe.g)
		var ch := Vector2(pe.x, pe.chest)
		var en := (1.0 - smoothstep(0.13, 0.57, dt)) * (0.74 + 0.26 * cos(48.0 * dt))
		_lt_bolt(cc, ft, en, 8.5, 100, clk, wm, 12)
		for i in [-1, 1]:
			_lt_bolt(cc + Vector2(i * 108.0, -13.0) * mt, ch, en * 0.42, 2.5, 103 + i, clk, wm, 6)
		_lt_light(ch, LT_HUE[id], en, 110.0 * mt)
		var spread := smoothstep(0.01, 0.09, dt) * (1.0 - smoothstep(0.19, 0.58, dt))
		var ln: Array = st.lt_lan
		for j in ln.size():
			var q := P(ln[j])
			_lt_bolt(ch, Vector2(q.x, q.chest), spread * 0.52, 2.5, 120 + j, clk, wm, 2)
		var gr := 1.0 - smoothstep(0.2, 0.95, dt)
		for i in 13:
			var line := PackedVector2Array([ft])
			var v := ft
			for j in 5:
				v += Vector2.from_angle(i * 2.4 + 0.58 * sin(j * 5.0 + i)) * Vector2(36.0, 14.0) * mt * smoothstep(0.0, 0.18, dt)
				line.append(v)
			_lt_wire(line, LT_HUE[id], 1.85 * wm, gr * 0.8)
		var stun := smoothstep(0.16, 0.32, dt) * (1.0 - smoothstep(0.8, 1.0, dt))
		for j in 3:
			var an := j * TAU / 3.0
			_lt_light(ch + Vector2(cos(an) * 46.0, sin(an) * 14.0 - 74.0) * mt, LT_HUE[id], stun, 12.0 * mt)
	)
	if tg != null:
		focus = (Vector2(P(u).x, P(u).mid) + Vector2(P(tg).x, P(tg).mid)) * 0.5 - Vector2(0.0, 40.0) # nhìn lên mây


## Thiên lôi giáng (vfx sim tk_ngu_loi tới sau 0,5 s tụ lôi): cột sét mây → đất (vẽ trong _s_ngu_loi theo lt_strike).
func _strike(v: Dictionary) -> void:
	var tg = _find(float(v.to), float(v.get("tr", 1.0)))
	if tg == null:
		_wait_over()
		return
	st.tg = tg
	st.lt_strike = t + SHIFT
	var p := P(tg)
	var kt: float = p.k
	impact = t + 0.1 # số / phản ứng của thiên lôi hiện khi cột sét đã giáng
	rel.clear()
	_lt_jet(Vector2(p.x, p.chest), 58, kt)
	burst(22, Vector2(p.x, p.g), {"col": Color(0.73, 0.65, 0.54), "shape": "dust", "add": false, "sp0": 80, "sp1": 240, "flat": 0.35, "s0": 8, "s1": 16, "l0": 0.6, "l1": 1.2, "z": "floor", "k": kt})
	flash(0.7, LT_HUE[id].lerp(Color.WHITE, 0.7))
	stop(0.13)
	shake(16.0)
	punch_at_p(Vector2(p.x, p.g - 60.0 * kt), 0.06)
	dim_to = 0.0
	status(tg, Txt.t("fx.stun", {"n": _num(float(a.stun) * (0.5 if tg.boss else 1.0))}), Color(1, 0.89, 0.48))
	snd("ult_loi", 0.9, 0.7)
	snd("punch", 0.7, 0.5)
	focus = focus.lerp(Vector2(p.x, p.mid - 20.0), 0.6) # đòn đã giáng: khung lia về phía đích
	_wait_over()


## Sét lan (vfx sim tk_ngu_loi_lan): thêm đích vào lt_lan, vẽ trong _s_ngu_loi.
func _lan(v: Dictionary) -> void:
	var b0 = _find(float(v.to), float(v.get("tr", 1.0)))
	if b0 == null:
		return
	if not st.has("lt_lan"):
		st.lt_lan = []
	if not st.lt_lan.has(b0):
		st.lt_lan.append(b0)


# ----------------------------------------------------------------------- Đan sư (port output/Dan-Su-Godot-v1)
# Viên đan (dan_vien) bay từ tay, vòng trận (dan_tran), khí bao người (dan_khi), khói hương (dan_huong, Nhuyễn Cân);
# đèn, vệt đuôi đan, lá, hạt, mũi tên lên/xuống vẽ tay ở lớp add. Màu cố định theo demo. Px demo → px sân × 88·sc/256.
const DS_HUE := {"dan.dai_hoan": Color("ffb12e"), "dan.tu_linh": Color("44ffb4"), "dan.nhuyen_can": Color("e679ff")}
const DS_KIND := {"dan.dai_hoan": 0, "dan.tu_linh": 1, "dan.nhuyen_can": 2}


func _ds_quad(group: String, shader: String, n: int, i: int, pos: Vector2, dim: Vector2, gain: float, age: float, extra := {}) -> void:
	var qs := _quads(group, shader, n)
	if gain <= 0.001 or i >= qs.size():
		return
	var q: ColorRect = qs[i]
	q.visible = true
	q.size = dim
	q.position = pos - dim * 0.5 + view._shake_off
	var mt := q.material as ShaderMaterial
	mt.set_shader_parameter("t", t + SHIFT)
	mt.set_shader_parameter("gain", gain)
	mt.set_shader_parameter("age", age)
	mt.set_shader_parameter("kind", int(DS_KIND[id]))
	mt.set_shader_parameter("hue", DS_HUE[id])
	for kk in extra:
		mt.set_shader_parameter(kk, extra[kk])


## Đời một hiệu ứng bám người/trận theo tuổi demo (mở 0,23 s, tan 4,58–5 s) × phần còn lại của trạng thái sim.
func _ds_life(age: float, left := 99.0) -> float:
	return smoothstep(-0.04, 0.23, age) * (1.0 - smoothstep(4.58, 5.0, age)) * clampf(left / 0.4, 0.0, 1.0)


func _ds_glow(p: Vector2, r: float, gain: float) -> void:
	if gain < 0.001 or r < 0.5:
		return
	for j in 9:
		c.draw_circle(p, r * (1.0 - j * 0.108), Color(DS_HUE[id], gain * 0.017 * (j + 1)))


func _ds_leaf(p: Vector2, ang: float, size: float, alpha: float) -> void:
	if alpha <= 0.002:
		return
	xf(p, ang, Vector2.ONE * size)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-8, 0), Vector2(-4, -3), Vector2(2, -3), Vector2(9, 0), Vector2(3, 3), Vector2(-2, 3)]), Color(DS_HUE[id], alpha * 0.71))
	c.draw_line(Vector2(-7, 0), Vector2(6, 0), Color(1.0, 0.99, 0.76, alpha), 1.0, true)
	xf()


## Vệt đuôi viên đan: 3 sợi theo đường bay pt(clk) trong 0,24 s trước.
func _ds_ribbon(pt: Callable, clk: float, uu: float, m: float) -> void:
	if uu < 0.001:
		return
	var hue: Color = DS_HUE[id]
	for j in 3:
		var prev: Vector2 = pt.call(clk)
		for n in range(1, 28):
			var q := n / 27.0
			var p: Vector2 = pt.call(clk - q * 0.24)
			p.y += q * 14.0 * m * sin(8.0 * q - clk * 15.0 + j * 2.09)
			var kk := uu * (1.0 - q)
			c.draw_line(prev, p, Color(hue, kk * 0.13), 9.0 * m, true)
			c.draw_line(prev, p, Color(hue.lerp(Color.WHITE, j * 0.26), kk * 0.74), maxf(1.0, 2.0 * m), true)
			prev = p


## Hạt khí xoáy vào tay + đèn tay lúc luyện đan.
func _ds_hand(h: Vector2, clk: float, m: float) -> void:
	_ds_glow(h, 48.0 * m, smoothstep(0.04, 0.41, clk) * (1.0 - smoothstep(0.69, 1.15, clk)))
	for j in 45:
		var uu := clampf((clk - 0.05 - fmod(j * 0.617, 0.37)) / 0.42, 0.0, 1.0)
		if uu <= 0.0 or uu >= 1.0:
			continue
		c.draw_circle(h + Vector2.from_angle(j * 2.4 + uu * 1.83) * (1.0 - uu) * 122.0 * m, 1.95 * maxf(0.6, m * 1.6), Color(DS_HUE[id], sin(PI * uu)))


## Khí quanh một người: đèn, mũi tên (lên = buff, xuống = suy yếu) hoặc chữ thập hồi máu + sóng nhịp (Tụ Linh), 20 hạt/lá.
func _ds_aura(p: Dictionary, a_: float, energy: float, clk: float, i: int, beat_a := 0.0) -> void:
	if energy <= 0.001:
		return
	var kd: int = DS_KIND[id]
	var hue: Color = DS_HUE[id]
	var mt := _kt_m(float(p.s))
	var ft := Vector2(p.x, p.g)
	var cc := Vector2(p.x, p.g - 88.0 * mt)
	var rise := fposmod(a_ * 1.34, 1.0)
	_ds_glow(cc, 86.0 * mt, energy * 0.19)
	if kd == 1:
		var beat := fposmod(beat_a * 2.0, 1.0)
		for j in 3:
			var uu := fposmod(beat * 0.5 + floor(beat_a * 2.0) * 0.5 + j * 0.31, 1.0)
			var pos := ft + Vector2(61.0 * cos(j * 2.1 + i + uu), -18.0 - uu * 214.0) * mt
			var tint := Color(0.58, 1.0, 0.73, energy * sin(PI * uu))
			c.draw_line(pos - Vector2(6, 0) * mt, pos + Vector2(6, 0) * mt, tint, 3.0 * mt, true)
			c.draw_line(pos - Vector2(0, 6) * mt, pos + Vector2(0, 6) * mt, tint, 3.0 * mt, true)
		xf(ft, 0.0, Vector2(1.0, 0.37))
		c.draw_arc(Vector2.ZERO, (32.0 + 74.0 * beat) * mt, 0, TAU, 64, Color(hue, (1.0 - beat) * energy), maxf(1.0, 2.0 * mt), true)
		xf()
	else:
		var sy := -1.0 if kd == 0 else 1.0
		var kk := energy * sin(PI * rise)
		for j in 2:
			var pos := cc + Vector2(0.0, (-129.0 if kd == 0 else -153.0) + sy * (rise * 32.0 + j * 11.0)) * mt
			c.draw_polyline(PackedVector2Array([pos + Vector2(-11, 0) * mt, pos + Vector2(0, sy * 7.0) * mt, pos + Vector2(11, 0) * mt]), Color(hue.lerp(Color.WHITE, 0.46), kk), maxf(1.0, 3.0 * mt), true)
	for j in 20:
		var uu := fposmod(clk * (0.43 + 0.1 * sin(j)) + j * 0.618 + i * 0.31, 1.0)
		var th := j * 2.4 + clk * 1.64
		var pp := ft + Vector2(cos(th) * 86.0, -224.0 * (1.0 - uu if kd == 2 else uu) + sin(th) * 15.0) * mt
		var fade := energy * sin(PI * uu)
		if kd != 0 and j % 3 == 0:
			_ds_leaf(pp, th, (0.72 + sin(j) * 0.22) * mt * 1.6, fade)
		else:
			c.draw_circle(pp, (1.15 + j % 3 * 0.53) * maxf(0.6, mt * 1.6), Color(hue, fade))


func _ds_hide() -> void:
	_kt_hide()
	var bl = st.get("ds_bloom")
	if bl != null:
		bl.visible = false


func _s_dai_hoan() -> void:
	_d25("dan_ket_an", Vector2(0.5, 0.5), "dan_motion")
	# Đại Hoàn Đan: 3 viên đan vàng xoè ở tay rồi bay vòng cung (0,9–1,28 + 0,07·i) vào ngực 3 đồng đội công cao nhất;
	# vòng ấn vàng mở dưới chân, khí vàng xoắn quanh người, mũi tên đi lên, hạt bay — tới khi buff (dh_t) hết.
	var ov := _vfx("tk_dai_hoan_orb")
	var chosen: Array = []
	for v in ov:
		var o = _find(float(v.to), float(v.get("tr", 1.0)), true)
		if o != null and not chosen.has(o):
			chosen.append(o)
	if chosen.is_empty():
		return
	chosen = chosen.slice(0, 3)
	var k: float = P(u).k
	var gold := Color(1, 0.84, 0.37)
	var t_end: float = float(TIMING[id].end)
	for i in chosen.size():
		rel[view._rkey(chosen[i])] = 1.28 + i * 0.07 - SHIFT
	var hand := func() -> Vector2: return _kt_hand() - Vector2(0.0, 14.0 * _kt_m(float(P(u).s)))
	var pt := func(i: int, clk: float) -> Vector2:
		var m := _kt_m(float(P(u).s))
		var q := P(chosen[i])
		var uu := smoothstep(0.9 + 0.07 * i, 1.28 + 0.07 * i, clk)
		var st0: Vector2 = hand.call() + Vector2(46.0 + i * 52.0, -42.0 + absf(i - 1) * 34.0) * m * smoothstep(0.29, 0.71, clk)
		return st0.lerp(Vector2(q.x, q.g - 88.0 * _kt_m(float(q.s))), uu) - Vector2(0.0, (117.0 + i * 12.0) * m * sin(PI * uu))
	at(0.4, func(): snd("dew", 0.5); dim_to = 0.2)
	at(1.6, func(): dim_to = 0.0)
	for i in chosen.size():
		var ii := i
		at(1.28 + i * 0.07, func():
			var q := P(chosen[ii])
			_kt_jet(Vector2(q.x, q.g - 36.0 * _kt_m(float(q.s))), 37, DS_HUE[id].lerp(Color.WHITE, 0.38), q.k)
			snd("dew", 0.35, 1.3 + ii * 0.1)
			if ii == 0:
				snd("ult_dan", 0.5, 1.2)
		)
		at(1.32 + i * 0.07, func():
			status(chosen[ii], Txt.t("fx.buff", {"atk": _pct(float(a.atk) * pw), "aspd": _pct(float(a.aspd) * pw)}), gold)
			var last: Dictionary = fx[fx.size() - 1]
			if last.get("is_st", false):
				last.y = float(last.y) - ii * 14.0
		)
	var left_of := func(o) -> float: # giây buff còn lại (trong lúc đứng hình dh_t chưa trôi)
		return float(o.get("dh_t", 0.0)) if o.alive else 0.0
	at(0.25, func():
		ticks.append(func():
			var clk := t + SHIFT
			var any := clk < t_end + 0.5
			_ds_hide()
			for i in chosen.size():
				var o = chosen[i]
				var q := P(o)
				var mt := _kt_m(float(q.s))
				var a_ := clk - 1.28 - 0.07 * i
				var lf: float = left_of.call(o)
				var act := _ds_life(a_, lf)
				if act > 0.001:
					any = true
				var m := _kt_m(float(P(u).s))
				_ds_quad("ds_pill", "dan_vien", 3, i, pt.call(i, clk), Vector2.ONE * 87.0 * m, smoothstep(0.18 + i * 0.1, 0.47 + i * 0.1, clk) * (1.0 - smoothstep(0.0, 0.14, a_)), a_)
				_ds_quad("ds_veil", "dan_khi", 3, i, Vector2(q.x, q.g - 88.0 * mt), Vector2(209, 285) * mt, act * 0.86, a_, {"seed": i * 2.1})
				_ds_quad("ds_ring", "dan_tran", 3, i, Vector2(q.x, q.g), Vector2(248, 101) * mt * (0.34 + 0.66 * smoothstep(-0.04, 0.43, a_)), act, a_)
			if not any:
				st.ds_done = true
				dispose()
		)
		ticks[-1].call()
	)
	at(0.26, func(): add({"life": t_end + 6.0, "add": true, "draw": func(f: Dictionary, age: float, _kk: float):
		if st.get("ds_done", false):
			f.life = minf(float(f.life), age + 0.02)
			return
		var clk := t + SHIFT
		var m := _kt_m(float(P(u).s))
		_ds_hand(hand.call(), clk, m)
		for i in chosen.size():
			var a_ := clk - 1.28 - 0.07 * i
			_ds_ribbon(func(cl: float) -> Vector2: return pt.call(i, cl), clk, smoothstep(0.82, 1.15, clk) * (1.0 - smoothstep(0.0, 0.32, a_)), m)
			_ds_aura(P(chosen[i]), a_, _ds_life(a_, left_of.call(chosen[i])), clk, i)
	}))
	var sx := 0.0
	for o in chosen:
		sx += P(o).x
	focus = Vector2((P(u).x + sx / chosen.size()) * 0.5, P(u).mid)


func _s_tu_linh() -> void:
	_d25("dan_ket_an", Vector2(0.5, 0.5), "dan_motion")
	# Tụ Linh Trận: viên đan ngọc bay vòng cung vào tâm trận (0,53–1,02), trận ngọc mở; mỗi nhịp sim (0,5 s) sóng xanh
	# lan, khí xanh bốc trên đồng đội đứng trong trận, chữ thập hồi máu bay lên. Nhịp như Lôi Trận: nhát đầu lúc mở,
	# các nhát sau từ lúc hết đóng băng + 0,5·k. Tan khi trận (dur) hết.
	var tv := _vfx("tk_tu_linh")
	if tv.is_empty():
		return
	var cpos := Vector2(float(tv[0].to), float(tv[0].get("tr", 1.0)))
	var fc := Vector2(view.xp(cpos.x), view.gy(cpos.y))
	var rx: float = float(a.r) * 76.0 * view.sc(cpos.y)
	var R := rx / 0.885 # vành ngoài trận (0,885 bán kính quad) = bán kính trận
	var IMP := 1.02
	var t_end: float = float(TIMING[id].end)
	var beats: Array = [0.0]
	for kb in range(1, int(round(float(a.dur) / float(a.every)))):
		beats.append(t_end - IMP + float(a.every) * kb)
	var fin: float = t_end - IMP + float(a.dur)
	var beat_age := func(dt: float) -> float: # tuổi giả để fract(2·age) = thời gian từ nhịp gần nhất ×2
		if dt < 0.0:
			return dt
		var last := 0.0
		var nb := 0
		for bt in beats:
			if dt >= float(bt):
				last = float(bt)
				nb += 1
		return (nb - 1) * 0.5 + minf(dt - last, 0.4999)
	var in_zone := func() -> Array:
		return view.battle.units.filter(func(o): return o.alive and Vector2(float(o.pos) - cpos.x, float(o.row) - cpos.y).length() <= float(a.r) + 0.01).slice(0, 4)
	var pt := func(clk: float) -> Vector2:
		var m := _kt_m(float(P(u).s))
		var kk := smoothstep(0.53, IMP, clk)
		return _kt_hand().lerp(fc, kk) - Vector2(0.0, sin(kk * PI) * 147.0 * m)
	at(0.4, func(): dim_to = 0.2; snd("dew", 0.4, 1.2))
	at(1.5, func(): dim_to = 0.0)
	at(IMP, func():
		flash(0.2, Color(0.85, 1.0, 0.82))
		snd("ult_dan", 0.7)
		for o in in_zone.call():
			var q := P(o)
			_kt_jet(Vector2(q.x, q.g - 36.0 * _kt_m(float(q.s))), 10, DS_HUE[id].lerp(Color.WHITE, 0.38), q.k)
	)
	for kb in range(1, beats.size()):
		at(IMP + float(beats[kb]), func():
			for o in in_zone.call():
				var q := P(o)
				_kt_jet(Vector2(q.x, q.g - 36.0 * _kt_m(float(q.s))), 10, DS_HUE[id].lerp(Color.WHITE, 0.38), q.k)
		)
	at(0.25, func():
		ticks.append(func():
			var clk := t + SHIFT
			var dt := clk - IMP
			if dt >= fin + 0.4:
				st.ds_done = true
				dispose()
				return
			_ds_hide()
			var m := _kt_m(float(P(u).s))
			var live := smoothstep(-0.04, 0.23, dt) * (1.0 - smoothstep(fin - 0.4, fin, dt))
			var ba: float = beat_age.call(dt)
			_ds_quad("ds_pill", "dan_vien", 1, 0, pt.call(clk), Vector2.ONE * 118.0 * m, smoothstep(0.18, 0.47, clk) * (1.0 - smoothstep(0.0, 0.14, dt)), dt)
			_ds_quad("ds_ring", "dan_tran", 1, 0, fc, Vector2(2.0 * R, 2.0 * R * 0.423) * (0.08 + 0.92 * smoothstep(-0.16, 0.33, dt)), live * (0.42 + 0.4 * (1.0 - smoothstep(0.08, 0.32, dt))), ba)
			var es: Array = in_zone.call()
			for i in es.size():
				var q := P(es[i])
				var mt := _kt_m(float(q.s))
				_ds_quad("ds_veil", "dan_khi", 4, i, Vector2(q.x, q.g - 88.0 * mt), Vector2(209, 285) * mt, live * (0.14 + 0.16 * exp(-maxf(dt, 0.0) * 2.0)), ba, {"seed": i * 2.1})
			st.ds_ba = ba
			st.ds_live = live
		)
		ticks[-1].call()
	)
	at(0.26, func(): add({"life": fin + 2.0, "add": true, "draw": func(f: Dictionary, age: float, _kk: float):
		if st.get("ds_done", false):
			f.life = minf(float(f.life), age + 0.02)
			return
		var clk := t + SHIFT
		var dt := clk - IMP
		var m := _kt_m(float(P(u).s))
		_ds_hand(_kt_hand(), clk, m)
		_ds_ribbon(pt, clk, smoothstep(0.49, 0.99, clk) * (1.0 - smoothstep(0.0, 0.32, dt)), m)
		var live: float = st.get("ds_live", 0.0)
		var es: Array = in_zone.call()
		for i in es.size():
			_ds_aura(P(es[i]), dt, live, clk, i, float(st.get("ds_ba", 0.0)))
	}))
	focus = (Vector2(P(u).x, P(u).mid) + Vector2(fc.x, fc.y - 30.0)) * 0.5


func _s_nhuyen_can() -> void:
	_d25("dan_ket_an", Vector2(0.5, 0.5), "dan_motion")
	# Thập Hương Nhuyễn Cân Tán: viên đan tím bay vòng cung vào giữa bầy (0,53–1,05) vỡ thành đoá hoa hương xoay nở,
	# khói hương tím loang, vòng trận tím, 10 lá xoay quanh vành; khí tím quấn quanh từng yêu trúng, mũi tên đi xuống,
	# lá rơi — tới khi suy yếu (nc_t) hết.
	var rv := _vfx("tk_nhuyen_can_rac")
	if rv.is_empty():
		return
	var cpos := Vector2(float(rv[0].to), float(rv[0].get("tr", 1.0)))
	var fc := Vector2(view.xp(cpos.x), view.gy(cpos.y))
	var rx: float = float(a.r) * 76.0 * view.sc(cpos.y)
	var R := maxf(rx / 0.885, 150.0 * view.sc(cpos.y))
	var f := R / 388.5 # px sân mỗi px demo trong vùng trận
	var IMP := 1.05
	var t_end: float = float(TIMING[id].end)
	var hits: Array = []
	for v in _vfx("tk_nhuyen_can"):
		var e = _find(float(v.to), float(v.get("tr", 1.0)))
		if e != null and not hits.has(e):
			hits.append(e)
	hits = hits.slice(0, 6)
	var left_of := func(e) -> float:
		return float(e.get("nc_t", 0.0)) if e.alive else 0.0
	var pt := func(clk: float) -> Vector2:
		var m := _kt_m(float(P(u).s))
		var kk := smoothstep(0.53, IMP, clk)
		return _kt_hand().lerp(fc - Vector2(0.0, 89.0 * f), kk) - Vector2(0.0, sin(kk * PI) * 147.0 * m)
	at(0.4, func(): snd("blade", 0.25, 0.6); dim_to = 0.2)
	at(1.5, func(): dim_to = 0.0)
	at(IMP, func():
		shake(3.0)
		snd("dew", 0.6)
		snd("ult_dan", 0.5, 0.8)
		for e in hits:
			var q := P(e)
			_kt_jet(Vector2(q.x, q.chest), 37, DS_HUE[id].lerp(Color.WHITE, 0.38), q.k)
	)
	at(IMP + 0.05, func():
		for e in hits:
			if e.alive:
				var amt := minf(float(a.cap), float(a.amt) * pw) * (0.5 if e.boss else 1.0)
				status(e, Txt.t("fx.weaken_boss" if e.boss else "fx.weaken", {"n": _pct(amt)}), Color(0.85, 0.66, 0.94))
	)
	at(0.25, func():
		var tex := img("huong_hoa")
		if tex != null and view._tk_sh != null:
			var bl := Sprite2D.new()
			bl.texture = tex
			var cm := CanvasItemMaterial.new()
			cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			bl.material = cm
			bl.visible = false
			view._tk_sh.add_child(bl)
			nodes.append(bl)
			st.ds_bloom = bl
		ticks.append(func():
			var clk := t + SHIFT
			var dt := clk - IMP
			var any := clk < t_end + 0.5
			_ds_hide()
			var m := _kt_m(float(P(u).s))
			var zl := smoothstep(-0.04, 0.23, dt) * (1.0 - smoothstep(4.58, 5.0, dt - (t_end - IMP)))
			_ds_quad("ds_pill", "dan_vien", 1, 0, pt.call(clk), Vector2.ONE * 91.0 * m, smoothstep(0.18, 0.47, clk) * (1.0 - smoothstep(0.0, 0.14, dt)), dt)
			_ds_quad("ds_ring", "dan_tran", 1, 0, fc, Vector2(2.0 * R, 2.0 * R * 0.423) * (0.08 + 0.92 * smoothstep(-0.16, 0.33, dt)), zl * 0.55, dt)
			_ds_quad("ds_smoke", "dan_huong", 1, 0, fc - Vector2(0.0, 64.0 * f), Vector2(785, 395) * f * (0.26 + 0.74 * smoothstep(-0.07, 0.45, dt)), zl * (0.16 + 0.32 * exp(-maxf(dt, 0.0) * 2.0)), dt)
			if zl > 0.001:
				any = true
			for i in hits.size():
				var q := P(hits[i])
				var mt := _kt_m(float(q.s))
				var act := _ds_life(dt, left_of.call(hits[i]))
				if act > 0.001:
					any = true
				_ds_quad("ds_veil", "dan_khi", 6, i, Vector2(q.x, q.g - 88.0 * mt), Vector2(209, 285) * mt, act * (0.18 + 0.26 * exp(-maxf(dt, 0.0) * 2.0)) / sqrt(maxf(1.0, hits.size() * 0.5)), dt, {"seed": i * 2.1})
			var bl = st.get("ds_bloom")
			if bl != null and dt > -0.1 and dt < 1.06:
				var sp: Sprite2D = bl
				sp.visible = true
				sp.position = fc - Vector2(0.0, (100.0 - dt * 42.0) * f) + view._shake_off
				sp.scale = Vector2(2.7, 1.55) * smoothstep(-0.1, 0.84, dt) * f
				sp.rotation = dt * 0.41
				sp.modulate = Color(1, 1, 1, smoothstep(-0.1, 0.16, dt) * (1.0 - smoothstep(0.31, 1.06, dt)))
			st.ds_zl = zl
			if not any:
				st.ds_done = true
				dispose()
		)
		ticks[-1].call()
	)
	at(0.26, func(): add({"life": t_end + 6.0, "add": true, "draw": func(fd: Dictionary, age: float, _kk: float):
		if st.get("ds_done", false):
			fd.life = minf(float(fd.life), age + 0.02)
			return
		var clk := t + SHIFT
		var dt := clk - IMP
		var m := _kt_m(float(P(u).s))
		var hue: Color = DS_HUE[id]
		_ds_hand(_kt_hand(), clk, m)
		_ds_ribbon(pt, clk, smoothstep(0.49, 0.99, clk) * (1.0 - smoothstep(0.0, 0.32, dt)), m)
		if clk > 0.49 and dt < 0.34: # vệt hạt + lá theo sau viên đan
			var uu := smoothstep(0.52, 0.96, clk)
			for j in 80:
				var lag := fmod(j * 0.618, 0.33)
				var p: Vector2 = pt.call(clk - lag) + Vector2.from_angle(j * 2.4 + lag * 4.0) * lag * 152.0 * uu * m
				var kk := uu * (1.0 - smoothstep(0.0, 0.33, dt)) * (1.0 - lag * 2.55)
				if j % 9 == 0:
					_ds_leaf(p, clk * 7.0 + j, 0.97 * m * 1.6, kk)
				elif kk > 0.002:
					c.draw_circle(p, (1.0 + j % 3 * 0.73) * maxf(0.6, m * 1.6), Color(hue, kk))
		for i in hits.size():
			_ds_aura(P(hits[i]), dt, _ds_life(dt, left_of.call(hits[i])), clk, i)
		var zl: float = st.get("ds_zl", 0.0)
		if dt > 0.0 and zl > 0.001:
			for j in 10:
				var th := TAU * j / 10.0 + dt * 0.9
				var pos := fc + Vector2(282.0 * cos(th), 113.0 * sin(th)) * f * smoothstep(0.0, 0.73, dt)
				_ds_glow(pos, 32.0 * f, zl * 0.72)
				_ds_leaf(pos, th, 1.35 * f, zl)
	}))
	focus = (Vector2(P(u).x, P(u).mid) + Vector2(fc.x, fc.y - 30.0)) * 0.5


# ======================================================================= tiện ích
## Đích của lần ra chiêu = người có số (giữ lại) hoặc phản ứng nhận đòn trong khung ra chiêu (view ghi held_keys).
func _targets() -> Array:
	var out: Array = []
	for e in view.battle.enemies:
		if held.has(view._rkey(e)):
			out.append(e)
	return out


func _num(x: float) -> String:
	var r := snappedf(x, 0.1)
	return str(int(r)) if is_equal_approx(r, roundf(r)) else String.num(r, 1).replace(".", Txt.t("fmt.decimal"))


func _pct(x: float) -> String:
	return "%d%%" % roundi(x * 100.0)


func _s_thu_hong() -> void:
	for v in _vfx("tk_thu_hong"):
		_pack(v, false)
	for v in _vfx("tk_thu_hong_echo"):
		_pack(v, true)


func _s_linh_khe() -> void:
	_target_signs("tk_linh_khe", Color("65ffbf"))


func _s_ho_anh() -> void:
	_target_signs("tk_ho_anh", Color("ff87bd"))


func _open_array(v: Dictionary, skill: String, start: float) -> void:
	at(start, func():
		v.array_id = skill
		v.upgraded = bool(u.get("tk_hoa", false))
		v.rt = 0.0
	)


func _formation(kind: String, skill: String) -> void:
	var events := _vfx(kind)
	if events.is_empty():
		return
	var field: Dictionary = events[0]
	field.targets = []
	for mark_v in _vfx("tk_nhuyen_can"):
		if mark_v.has("ent"):
			field.targets.append(mark_v.ent)
	var land := impact + SHIFT
	_open_array(field, skill, land - 0.43)
	_array_intro(field, skill)
	var center := Vector2(view.xp(field.to), view.gy(field.tr))
	focus = focus.lerp(center, 0.5)
	at(0.2, func():
		dim_to = 0.17
		var hand: Vector2 = P(u).hand
		burst(16, hand, {"col": Color("ffe3a1"), "shape": "spark", "sp0": 20, "sp1": 80, "l0": 0.2, "l1": 0.5, "s0": 1, "s1": 3})
	)
	at(land, func(): snd("heal" if skill == "tran.cam_lo" else "blade", 0.65, 0.85))
	at(land + 0.22, func(): dim_to = 0.0)


func _s_phong_an() -> void:
	_formation("tk_loi_tran", "tran.phong_an")


func _s_cam_lo() -> void:
	_formation("tk_tu_linh", "tran.cam_lo")


func _s_huyen_mon() -> void:
	_formation("tk_nhuyen_can_rac", "tran.huyen_mon")


func _s_thien_ti() -> void:
	_puppet_intro("tk_thien_ti", 2, 0.82)


const COPPER := Color("ff9947")
const JADE := Color("56efe5")


# Nét khí có mép mềm, lõi mảnh. Các điểm đều theo tọa độ sân.
func _stroke(points: PackedVector2Array, hue: Color, alpha: float, width := 1.5) -> void:
	if alpha < 0.01:
		return
	c.draw_polyline(points, Color(hue, alpha * 0.24), width * 3.4, true)
	c.draw_polyline(points, Color(hue.lightened(0.46), alpha), width, true)


func _ignite(pos: Vector2, hue: Color, n := 14) -> void:
	burst(n, pos, {"col": hue, "shape": "spark", "sp0": 36, "sp1": 145, "l0": 0.13, "l1": 0.38, "s0": 1, "s1": 3})


# Mỗi vật thể có đồng hồ riêng. Các quad được dọn cùng cảnh, kể cả khi huỷ trận.
func _spirit(shader: String, mode: int, life: float, update: Callable) -> Dictionary:
	var group := _quads("spirit_%d" % nodes.size(), shader, 1)
	if group.is_empty():
		return {}
	var quad: ColorRect = group[0]
	quad.material.set_shader_parameter("mode", mode)
	return add({"z":"shader", "life":life, "quad":quad, "update":update})


func _place_spirit(q: ColorRect, center: Vector2, size: Vector2, age: float, charge: float, alpha: float, angle := 0.0) -> void:
	q.visible = alpha > 0.001
	if not q.visible:
		return
	q.size = size
	q.pivot_offset = size * 0.5
	q.position = center - q.pivot_offset + view._shake_off
	q.rotation = angle
	q.material.set_shader_parameter("clock_s", age)
	q.material.set_shader_parameter("charge", charge)
	q.material.set_shader_parameter("opacity", alpha)


func _pack(v: Dictionary, echo: bool) -> void:
	var origin := Vector2(view.xp(v.to), view.gy(v.tr))
	var reach := float(v.reach) * 76.0
	var lead := 0.0 if echo else 0.42
	var travel := 1.07 if echo else 1.32
	var hue := JADE if echo else Color("ffb443")
	if not echo:
		focus = origin + Vector2(reach * 0.44, -39)
		if bool(u.get("tk_hoa", false)):
			# Giữ cảnh để nhận nhịp sau từ mô phỏng.
			add({"z":"wait_echo", "life":end_t + 0.85})
		for hit in v.hits:
			var land := lead + float(hit[1]) * travel
			rel[view._rkey(hit[0])] = land
			var at_pos := origin + Vector2(reach * float(hit[1]), view.gy(hit[0].row) - origin.y - 22)
			at_s(land, func(): _ignite(at_pos, hue, 12))
		at_s(lead, func(): snd("ult_the", 0.65, 1.14))
	else:
		snd("ult_the", 0.42, 1.35)
		for hit in v.hits:
			var spot := origin + Vector2(reach * float(hit[1]), view.gy(hit[0].row) - origin.y - 22)
			at_s(t + travel * float(hit[1]), func(): _ignite(spot, hue, 14))
	for i in 5:
		var lane: float = [-58,-26,0,56,36][i]
		var delay: float = travel * [0.09,0.37,0,0.14,0.43][i]
		var size := 86.0
		var life := lead+travel*1.17+delay
		var fx_fox := _spirit("linh_lang",i,life,func(q,age):
			var k: float = (age-lead-delay)/travel
			var alpha := smoothstep(-0.12,0.09,k)*(1.0-smoothstep(1.07,1.17,k))
			var phase: float = age*(3.2 if echo else 2.8)+i*0.31
			var pos := origin+Vector2(reach*k-0.22*size,lane*smoothstep(-0.14,0.22,k)-size*0.42-8*pow(sin(phase*PI),2))

			q.material.set_shader_parameter("phase",phase*TAU)
			_place_spirit(q,pos-Vector2(size*0.49,0),Vector2(2.34,1.35)*size,age,1,alpha)
		)
		if fx_fox.is_empty():
			continue
		fx_fox.quad.material.set_shader_parameter("sheet",preload("res://assets/enemies_chibi/phong_ho.png"))
		fx_fox.quad.material.set_shader_parameter("hue",Vector3(0.06,0.9,0.95) if echo else Vector3(1,0.54,0.08))
		add({"life":life,"draw":func(_f,age,_k):
			var k: float = (age-lead-delay)/travel
			if k < 0 or k > 1.15:
				return
			var foot := origin+Vector2(reach*k-size*0.38,lane*smoothstep(-0.14,0.22,k))
			for j in 6:
				var d := fposmod(age*3.1+j*0.173,1.0)
				var point := foot+Vector2(-100*d,-d*(13+j%5*9))
				_stroke([point,point-Vector2(3+j%5,1)],hue,(1-d)*0.86,1.3)
		})


func _target_signs(kind: String, hue: Color) -> void:
	var tame := id == "thu.linh_khe"
	for v in _vfx(kind):
		var target = v.get("ent")
		var success := bool(v.get("success", true))
		if target == null:
			continue
		var land := impact
		rel[view._rkey(target)] = land
		var p := P(target)
		focus = focus.lerp(Vector2(p.x, p.mid), 0.4)
		_spirit("ngu_thu", 1 if tame else 2, land + 0.48, func(q, age):
			var anchor := P(target)
			var center := Vector2(anchor.x, anchor.mid)
			var k := smoothstep(0, land, age)
			var fade := smoothstep(land, land + 0.46, age)
			var alpha := smoothstep(0, 0.2, age) * (1 - fade)
			if tame:
				center += Vector2(0, -43 + k * 32 - fade * 23)
				q.modulate = Color.WHITE if success or age < land else Color(1.0, 0.18, 0.18)
				_place_spirit(q, center, Vector2.ONE * (52 + 13 * k), age, minf(1, k * 1.6), alpha)
			else:
				center += Vector2(64 * sin(k * PI), -74 * (1 - smoothstep(0.44, 1, k)))
				_place_spirit(q, center, Vector2.ONE * (94 - 28 * k + 15 * fade), age, minf(1, k * 2.8), alpha, 0.28 * sin(k * TAU))
		)
		add({"life":land + 0.48, "draw":func(_f, age, _k):
			var q := P(target)
			var center := Vector2(q.x, q.mid)
			var k := smoothstep(0, land, age)
			var alpha := smoothstep(0, 0.25, age) * (1.0 - smoothstep(land, land + 0.46, age))
			if tame:
				for i in 2:
					var arc: float = age * 5 + PI * i
					c.draw_arc(center, 31, arc, arc + 2.3, 28, Color(hue, alpha * 0.72), 2, true)
			else:
				for i in range(-1, 2):
					var last := center
					for j in 16:
						var s := clampf(k - j * 0.021 + maxf(age - land, 0) * 1.6, 0, 1)
						var tip := center + Vector2(64 * sin(s * PI) + i * 40 * (1 - s), -74 * (1 - smoothstep(0.44, 1, s)) - j * 2)
						if j > 0:
							_stroke([last, tip], hue, alpha * (1 - j / 16.0), 1 + 2 * sin(j * PI / 16))
						last = tip
		})
		at(land + SHIFT, func():
			var q := P(target)
			var tint := hue if success else Color("ff5340")
			_ignite(Vector2(q.x, q.mid), tint, 18)
			status(target, Txt.t(("fx.tamed" if success else "fx.tame_fail") if tame else "fx.hunt"), tint)
			snd("heal" if tame and success else "blade", 0.5, 1.25 if success else 0.65)
		)


## Một ấn shader siết vào từng yêu trúng chiêu: con thoi tơ (Khiên Hồn) hoặc ấn vuốt (Ấn Hồn).
func _seal_targets(kind: String, shader: String, mode: int, hue: Color, size: float, text: String) -> void:
	for v in _vfx(kind):
		var target = v.get("ent")
		if target == null:
			continue
		rel[view._rkey(target)] = impact
		var p := P(target)
		focus = focus.lerp(Vector2(p.x, p.mid), 0.4)
		_spirit(shader, mode, impact + 0.48, func(q, age):
			var o := P(target)
			var k := smoothstep(0, impact, age)
			var fade := smoothstep(impact, impact + 0.46, age)
			var alpha := smoothstep(0, 0.2, age) * (1 - fade)
			_place_spirit(q, Vector2(o.x, o.mid), Vector2.ONE * size * (1.4 - 0.4 * k), age, k, alpha, (1 - k) * PI * 0.5)
		)
		at(impact + SHIFT, func():
			var o := P(target)
			_ignite(Vector2(o.x, o.mid), hue, 16)
			status(target, text, hue)
		)
	at(impact + SHIFT, func(): snd("blade", 0.6, 1.2))


func _s_khien_hon() -> void:
	_seal_targets("tk_khien_hon", "khoi_loi", 0, JADE, 92, Txt.t("fx.thread"))


func _s_an_hon() -> void:
	_seal_targets("tk_an_hon", "ngu_thu", 3, Color("ffb443"), 78, Txt.t("fx.soul_mark"))


func _array_intro(field: Dictionary, skill: String) -> void:
	var center := Vector2(view.xp(field.to), view.gy(field.tr))
	var hue: Color = {"tran.cam_lo":JADE, "tran.phong_an":Color("ff795a"), "tran.huyen_mon":Color("c38cff")}[skill]
	var span := Vector2(76, 54) * float(field.get("floor_r", a.r))
	add({"life":impact + 0.28, "draw":func(_f, age, _k):
		var k := smoothstep(0, impact, age)
		var alpha := smoothstep(0, 0.14, age) * (1 - smoothstep(impact, impact + 0.27, age))
		for i in 8:
			var dir := Vector2.from_angle(i * PI / 4)
			var p := center + dir * span * 0.78
			match skill:
				"tran.cam_lo":
					p.y -= (1 - k) * (60 + 13 * (i % 3))
					_stroke([p, p - Vector2(0, 16)], hue, alpha, 2)
					glow(p, 12, hue, alpha)
				"tran.phong_an":
					p += dir * 32 * (1 - k)
					var wing := dir.orthogonal() * 11
					_stroke([p + wing, p - dir * 13, p - wing], hue, alpha, 2)
					star4(p, 6, Color(hue, alpha))
				"tran.huyen_mon":
					var top := p - Vector2(0, 56 * k)
					_stroke([p, top, top + dir.orthogonal() * 10], hue, alpha)
					star4(top, 8, Color(hue, alpha))
	})


func _s_lien_no() -> void:
	_puppet_intro("tk_lien_no", 1, 1.4)


func _puppet_intro(kind: String, mode: int, pitch: float) -> void:
	for v in _vfx(kind):
		var pet = v.ent
		var center := Vector2(view.xp(pet.pos), view.gy(pet.row) - 34)
		focus = focus.lerp(center, 0.6)
		_spirit("khoi_loi", mode, impact + 0.56, func(q, age):
			var k := smoothstep(0, impact, age)
			var pos := Vector2(view.xp(pet.pos), view.gy(pet.row) - 34)
			var fade := smoothstep(impact, impact + 0.54, age)
			_place_spirit(q, pos, Vector2.ONE * (146 - 44 * k), age, k, k * (1 - fade))
		)
		at(impact + SHIFT, func():
			_ignite(center, COPPER, 22)
			snd("blade", 0.65, pitch)
		)


func _s_co_quan() -> void:
	for v in _vfx("tk_co_quan"):
		var center := Vector2(view.xp(v.to), view.gy(v.tr))
		_spirit("khoi_loi", 2, impact + 0.85, func(q, age):
			var k := smoothstep(0, impact, age)
			var alpha := k * (1 - smoothstep(impact, impact + 0.8, age))
			_place_spirit(q, center, Vector2(238, 136) * (0.4 + k * 0.6), age, k, alpha * 0.64)
		)
		at(impact + SHIFT, func():
			for pet in view.battle.companions:
				if pet.alive and pet.owner.sect == "khoi":
					_ignite(Vector2(view.xp(pet.pos), view.gy(pet.row) - 24), JADE)
			snd("heal", 0.6, 0.84)
		)


## Thế Mệnh Khôi: bánh răng đồng khép vào người được gắn; giáp rối thường trực do battle_view_fx._tm_update vẽ.
func _s_the_menh() -> void:
	for v in _vfx("tk_the_menh"):
		var target = v.ent
		rel[view._rkey(target)] = impact
		var p := P(target)
		focus = focus.lerp(Vector2(p.x, p.mid), 0.5)
		_spirit("khoi_loi", 2, impact + 0.4, func(q, age):
			var o := P(target)
			var k := smoothstep(0, impact, age)
			var alpha := smoothstep(0, 0.2, age) * (1 - smoothstep(impact, impact + 0.38, age))
			_place_spirit(q, Vector2(o.x, o.mid), Vector2.ONE * (170 - 74 * k), age, k, alpha, (1 - k) * PI)
		)
		at(impact + SHIFT, func():
			var o := P(target)
			_ignite(Vector2(o.x, o.mid), COPPER, 20)
			status(target, Txt.t("fx.substitute_on"), COPPER)
			snd("heal", 0.6, 0.8)
		)


func _s_bao_liet() -> void:
	_puppet_intro("tk_bao_liet", 2, 0.7)


const FOX := "res://assets/characters/linh_ho.png"


## Linh hồ phóng từ a tới b (giây t0 → t1), để lại bóng mờ. squeeze: thu nhỏ và tan vào đích.
func _fox_leap(from: Callable, to: Callable, t0: float, t1: float, arc: float, squeeze := false) -> void:
	var tex: Texture2D = VK.tex(FOX)
	if tex == null:
		return
	add({"life": t1 + 0.16, "draw": func(_f, age, _k):
		if age < t0:
			return
		var a0: Vector2 = from.call()
		var b0: Vector2 = to.call()
		var face := 1.0 if b0.x >= a0.x else -1.0
		for j in range(4, -1, -1):
			var k := clampf((age - t0 - j * 0.035) / (t1 - t0), 0.0, 1.0)
			var p := a0.lerp(b0, k * k * (3.0 - 2.0 * k)) - Vector2(0, arc * sin(k * PI))
			var size := 56.0 * (1.0 - 0.55 * smoothstep(0.6, 1.0, k) if squeeze else 1.0)
			var alpha := (0.95 if j == 0 else 0.3 - 0.06 * j) * smoothstep(0.0, 0.12, age - t0) * (1.0 - smoothstep(t1, t1 + 0.15, age))
			c.draw_texture_rect(tex, Rect2(p - Vector2(size * 0.5 * face, size * 0.6), Vector2(size * face, size)), false, Color(0.72, 1.0, 0.88, alpha) if j > 0 else Color(1, 1, 1, alpha))
	})


## Nhân Thú Hợp Nhất: linh hồ lao vào chủ nhân, mặt nạ hồ hiện trên đầu; bóng hồ sau lưng do battle_view_fx._hn_draw vẽ.
func _s_hop_nhat() -> void:
	var events := _vfx("tk_hop_nhat")
	if events.is_empty():
		return
	var center := func() -> Vector2:
		var p := P(u)
		return Vector2(p.x, p.mid)
	rel[view._rkey(u)] = impact # bóng hồ sau lưng chờ tới lúc nhập (_hn_draw)
	var start := func() -> Vector2: return center.call() + Vector2(118, 24)
	_fox_leap(start, center, 0.12, impact, 46.0, true)
	_spirit("ngu_thu", 2, impact + 0.5, func(q, age):
		var p := P(u)
		var k := smoothstep(impact - 0.3, impact, age)
		var fade := smoothstep(impact + 0.1, impact + 0.48, age)
		_place_spirit(q, Vector2(p.x, p.top - 20.0 * k), Vector2.ONE * (58 + 34 * k + 16 * fade), age, k, k * (1 - fade))
	)
	at(impact + SHIFT, func():
		_ignite(center.call(), Color("ff87bd"), 24)
		status(u, Txt.t("fx.merged"), Color("83ffd5"))
		snd("ult_the", 0.5, 1.3)
	)


## Phệ Linh: linh hồ vồ yêu, để lại vệt móng ngọc.
func _s_phe_linh() -> void:
	for v in _vfx("tk_phe_linh"):
		var target = v.ent
		rel[view._rkey(target)] = impact
		rel[view._rkey(u)] = impact # chữ "Phệ ×N" chờ cú cắn (_pl_stacks)
		var mid := func() -> Vector2:
			var o := P(target)
			return Vector2(o.x, o.mid)
		var start := func() -> Vector2:
			var p := P(u)
			return Vector2(p.x + 14, p.mid + 10)
		focus = focus.lerp(mid.call(), 0.5)
		_fox_leap(start, mid, 0.3, impact, 38.0)
		_spirit("yeu_claw", 0, impact + 0.7, func(q, age):
			_place_spirit(q, mid.call(), Vector2(150, 133), age, 1.0, 1.0 if age > impact - 0.1 else 0.0)
			q.material.set_shader_parameter("age", age - impact)
			q.material.set_shader_parameter("jade", 1.0)
		)
		at(impact + SHIFT, func():
			_ignite(mid.call(), JADE, 20)
			snd("claw", 0.8, 0.9)
		)
