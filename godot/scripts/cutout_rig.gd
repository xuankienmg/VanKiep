## Rối xương cho đệ tử: một ảnh nhân vật → lưới tam giác phủ phần đục, mỗi đỉnh gắn trọng số theo xương (Gauss quanh
## đoạn xương), biến dạng trên CPU rồi vẽ bằng RenderingServer.canvas_item_add_triangle_array — gọi được trong _draw
## của bất kỳ CanvasItem nào nên giữ đúng thứ tự sâu như battle_view.sprite().
## Không cắt ảnh thành lớp rời (không có phần bị che để vẽ lại): biến dạng một lưới liền nên không thủng lỗ; vì vậy chỉ hợp
## cử động vừa phải. Mảnh rời theo alpha (kiếm bay) thành mảnh riêng, gắn cứng vào một xương.
## Tóc / tay áo / vạt áo là chuỗi xương có lò xo: ngọn đuổi theo chỗ đáng lẽ phải tới → bay trễ theo quán tính, kể cả khi
## cả người bị dời / nghiêng từ ngoài (ext_rot, ext_sq, dời center_bottom giữa hai lần vẽ).
## Cấu hình: data/rigs/<tên ảnh>.json (xương, mảnh, nhịp đứng yên thêm, nhịp đánh). Dữ liệu lưới dùng chung giữa các
## thể hiện cùng ảnh (cache tĩnh); mỗi đệ tử giữ trạng thái xương/lò xo riêng. Chỉ hình ảnh, không đụng sim.
extends RefCounted

const DIR := "res://data/rigs/"
const ATTACK_DUR := 0.42
const STEP_T := 0.6 # chu kì bước (giây đồng hồ bước)
const TRAIL_LIFE := 0.09
const ACT_FADE := 0.15 # giây tắt êm khi động tác rảnh bị ngắt
const MAX_SHIFT := 14.0 # dời quá số px ảnh này giữa hai lần vẽ (dịch chỗ, kéo thả nhanh) thì không truyền quán tính

const WEIGHT_MIN := 0.04 # trọng số (đã chuẩn hoá) nhỏ hơn thì bỏ
const RIM4 := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]
const RIM_DIAG := [Vector2(0.7, 0.7), Vector2(-0.7, 0.7), Vector2(0.7, -0.7), Vector2(-0.7, -0.7)]

static var _data := {} # đường dẫn ảnh → dữ liệu dùng chung ({} = không có rối)

var d: Dictionary # dữ liệu dùng chung: tex_size, pieces, bone_defs, attack, idle, trail
var bones: Array = []
var idx := {}
var t := 0.0
var atk_t := -1.0 # giây kể từ lúc ra đòn, < 0 = không đánh
var act_i := -1 # động tác rảnh đang diễn (chỉ số trong d.acts), -1 = không
var act_t := 0.0 # giây kể từ lúc bắt đầu động tác
var act_w := 1.0 # độ đậm: 1 khi diễn, giảm về 0 khi bị ngắt
var act_off := false # đang bị ngắt
var walk_at := -1.0 # đồng hồ bước (giây), < 0 = đứng
var ext_rot := 0.0 # nghiêng cả người quanh chân (rad) — battle_view _rot
var ext_sq := Vector2.ONE # nén thân quanh chân — battle_view _sq
var trail: Array = [] # bóng lướt của mảnh bay: [[M, tuổi]]
var _last_cb := Vector2.INF
var _last_k := 0.0
var last_clock := -1.0


## Rối cho ảnh nhân vật (đường dẫn sprite môn, vd res://assets/characters/kiem_tu.png). null nếu không có cấu hình.
static func for_sprite(path: String) -> RefCounted:
	var name := path.get_file().get_basename()
	if not _data.has(name):
		var p := DIR + name + ".json"
		_data[name] = _build(p) if FileAccess.file_exists(p) else {}
	if _data[name].is_empty():
		return null
	var r = load("res://scripts/cutout_rig.gd").new()
	r._init_from(_data[name])
	return r


static var _warm_done := false


## Dựng sẵn dữ liệu rối kế tiếp chưa dựng (mỗi môn ~0,1 s một lần) — main gọi mỗi khung lúc chưa giao chiến để vào trận
## không bị khựng. Trả false khi đã dựng hết (gọi tiếp gần như không tốn gì).
static func warm_next() -> bool:
	if _warm_done:
		return false
	for f in DirAccess.get_files_at(DIR):
		if not f.ends_with(".json"):
			continue
		var name := f.get_basename()
		if not _data.has(name):
			_data[name] = _build(DIR + f)
			return true
	_warm_done = true
	return false


static func has_rig(path: String) -> bool:
	return FileAccess.file_exists(DIR + path.get_file().get_basename() + ".json")


func _init_from(data: Dictionary) -> void:
	d = data
	for bd in d.bone_defs:
		var b: Dictionary = bd.duplicate()
		b.merge({"rot": 0.0, "off": Vector2.ZERO, "scl": Vector2.ONE, "M": Transform2D.IDENTITY,
			"tip": Vector2.ZERO, "tip_v": Vector2.ZERO, "init": false, "lag": 0.0})
		idx[b.name] = bones.size()
		bones.append(b)


# ---------------- dựng dữ liệu (một lần mỗi ảnh) ----------------
static func _build(path: String) -> Dictionary:
	var j = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (j is Dictionary):
		push_warning("cutout_rig: không đọc được " + path)
		return {}
	var defs := []
	var names := {}
	for bd in j.bones:
		var b := {"name": bd.name, "parent": names.get(bd.get("parent", ""), -1),
			"a": Vector2(bd.a[0], bd.a[1]), "b": Vector2(bd.b[0], bd.b[1]), "r": float(bd.get("r", 0)), "s": float(bd.get("s", 1)),
			"chain": bool(bd.get("chain", false)), "k": float(bd.get("k", 140)), "c": float(bd.get("c", 13)),
			"wa": float(bd.get("wa", 0)), "wp": float(bd.get("wp", 0)), "lmax": float(bd.get("lmax", 0.35))}
		names[b.name] = defs.size()
		defs.append(b)
	var src: Texture2D = load(j.src)
	var img: Image = src.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	if img.has_mipmaps():
		img.clear_mipmaps()
	var lab := _label(img)
	var comp_piece := {}
	for c in lab[1]:
		comp_piece[c] = "body"
		for pd in j.get("pieces", []):
			if pd.has("min_cx") and float(lab[1][c]) >= float(pd.min_cx):
				comp_piece[c] = pd.name
	# mảnh cắt theo khung "rect" [x0, y0, x1, y1]: đạo cụ chỉ chạm nhẹ vào thân (bát quái, viên đan) → nhãn riêng
	var labels: PackedInt32Array = lab[0]
	for pd in j.get("pieces", []):
		if pd.has("rect"):
			var id := comp_piece.size() + 1
			comp_piece[id] = pd.name
			for y in range(int(pd.rect[1]), int(pd.rect[3]) + 1):
				for x in range(int(pd.rect[0]), int(pd.rect[2]) + 1):
					if labels[y * img.get_width() + x] != 0:
						labels[y * img.get_width() + x] = id
	var cell := int(j.get("cell", 6))
	var pieces := []
	var trail_piece := -1
	var plist := [["body", -1]]
	for pd in j.get("pieces", []):
		plist.append([pd.name, names.get(pd.bone, -1)])
	for pl in plist:
		var p := _build_piece(img, labels, comp_piece, pl[0], cell, pl[1], defs)
		if p.is_empty():
			continue
		if pl[1] >= 0:
			trail_piece = pieces.size()
		pieces.append(p)
	var atk: Dictionary = j.get("attack", {})
	var tracks := _tracks(atk.get("keys", {}), names)
	var acts := [] # động tác rảnh: {name, dur, tracks, fx: [{kind, t, dur, bone, a, b, c}]}
	for ad in j.get("acts", []):
		var fxs := []
		for f in ad.get("fx", []):
			var fa := Vector2(f.a[0], f.a[1])
			fxs.append({"kind": f.kind, "t": float(f.t), "dur": float(f.dur), "bone": int(names.get(f.get("bone", "root"), 0)),
				"a": fa, "b": Vector2(f.b[0], f.b[1]) if f.has("b") else fa, "c": Color(f.get("c", "ffffff"))})
		acts.append({"name": ad.name, "dur": float(ad.dur), "tracks": _tracks(ad.keys, names), "fx": fxs})
	var idle := [] # [chỉ số xương, kênh, biên độ, tần số, pha]
	for s in j.get("idle", []):
		if names.has(s[0]):
			idle.append([names[s[0]], s[1], float(s[2]), float(s[3]), float(s[4])])
	var tr: Array = atk.get("trail", [])
	return {"tex_size": Vector2(img.get_size()), "pieces": pieces, "bone_defs": defs, "wind_w": float(j.get("wind_w", 2.4)),
		"tracks": tracks, "acts": acts, "idle": idle, "trail_piece": trail_piece if tr.size() == 2 else -1,
		"trail_from": float(tr[0]) if tr.size() == 2 else 0.0, "trail_to": float(tr[1]) if tr.size() == 2 else 0.0}


## {"xương.kênh": khoá} → [[chỉ số xương, kênh, khoá], ...]
static func _tracks(src: Dictionary, names: Dictionary) -> Array:
	var out := []
	for key in src:
		var parts: PackedStringArray = key.split(".")
		if names.has(parts[0]):
			out.append([names[parts[0]], parts[1], src[key]])
	return out


## Đánh nhãn mảnh liền (alpha > 8/255, 8 hướng) trên mảng byte RGBA. Trả [nhãn mỗi điểm, {nhãn: tâm ngang}].
static func _label(img: Image) -> Array:
	var w := img.get_width()
	var h := img.get_height()
	var px := img.get_data()
	var lab := PackedInt32Array()
	lab.resize(w * h)
	var cxs := {}
	var n := 0
	for i in w * h:
		if lab[i] != 0 or px[i * 4 + 3] <= 8:
			continue
		n += 1
		var st := PackedInt32Array([i])
		lab[i] = n
		var sx := 0.0
		var cnt := 0
		while not st.is_empty():
			var q := st[st.size() - 1]
			st.resize(st.size() - 1)
			var qx := q % w
			var qy := q / w
			sx += qx
			cnt += 1
			for dy in [-1, 0, 1]:
				var ny: int = qy + dy
				if ny < 0 or ny >= h:
					continue
				for dx in [-1, 0, 1]:
					var nx: int = qx + dx
					if nx < 0 or nx >= w:
						continue
					var ni := ny * w + nx
					if lab[ni] == 0 and px[ni * 4 + 3] > 8:
						lab[ni] = n
						st.append(ni)
		cxs[n] = sx / cnt
	return [lab, cxs]


static func _build_piece(img: Image, lab: PackedInt32Array, comp_piece: Dictionary, pname: String, cell: int, bone: int, defs: Array) -> Dictionary:
	var w := img.get_width()
	var h := img.get_height()
	var mine := PackedByteArray()
	mine.resize(w * h)
	for i in w * h:
		if lab[i] != 0 and comp_piece[lab[i]] == pname:
			mine[i] = 1
	var verts := {}
	var rest := PackedVector2Array()
	var ind := PackedInt32Array()
	var gw := ceili(float(w) / cell)
	var gh := ceili(float(h) / cell)
	for gy in gh:
		for gx in gw:
			var hit := false
			for y in range(maxi(gy * cell - 1, 0), mini((gy + 1) * cell + 1, h)):
				for x in range(maxi(gx * cell - 1, 0), mini((gx + 1) * cell + 1, w)):
					if mine[y * w + x] == 1:
						hit = true
						break
				if hit:
					break
			if not hit:
				continue
			var q := []
			for c in [Vector2i(gx, gy), Vector2i(gx + 1, gy), Vector2i(gx + 1, gy + 1), Vector2i(gx, gy + 1)]:
				var key: int = c.y * 4096 + c.x
				if not verts.has(key):
					verts[key] = rest.size()
					rest.append(Vector2(c.x * cell, c.y * cell))
				q.append(verts[key])
			ind.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
	if ind.is_empty():
		return {}
	# ảnh riêng của mảnh: điểm thuộc mảnh khác thành trong suốt; bóng phẳng trắng giữ alpha (viền, bóng lướt)
	var pd := img.get_data()
	var sd := PackedByteArray()
	sd.resize(w * h * 4)
	for i in w * h:
		if lab[i] == 0:
			continue
		if mine[i] == 0:
			pd[i * 4] = 0
			pd[i * 4 + 1] = 0
			pd[i * 4 + 2] = 0
			pd[i * 4 + 3] = 0
		else:
			sd[i * 4] = 255
			sd[i * 4 + 1] = 255
			sd[i * 4 + 2] = 255
			sd[i * 4 + 3] = pd[i * 4 + 3]
	var pim := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, pd)
	var sim := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, sd)
	pim.generate_mipmaps()
	sim.generate_mipmaps()
	var size := Vector2(w, h)
	var uv := PackedVector2Array()
	var bi := PackedInt32Array()
	var bw := PackedFloat32Array()
	var nb := PackedInt32Array() # số xương thật sự dùng mỗi đỉnh (đã tỉa trọng số nhỏ)
	for v in rest:
		uv.append(v / size)
		var ws := _weights(v, bone, defs)
		bi.append_array(ws[0])
		bw.append_array(ws[1])
		nb.append(ws[2])
	return {"name": pname, "tex": ImageTexture.create_from_image(pim), "sil": ImageTexture.create_from_image(sim),
		"rest": rest, "uv": uv, "ind": ind, "bi": bi, "bw": bw, "nb": nb, "bone": bone}


## 4 xương ảnh hưởng mạnh nhất tới điểm v: s · exp(−1,5 (d/r)²), d = khoảng cách tới đoạn xương. Gauss không cắt cứng ở r
## → hai đỉnh liền nhau không nhảy sang hai xương khác hẳn nhau (cắt cứng từng xé lưới thành răng cưa ở mép vạt áo).
static func _weights(v: Vector2, bone: int, defs: Array) -> Array:
	if bone >= 0:
		return [PackedInt32Array([bone, 0, 0, 0]), PackedFloat32Array([1, 0, 0, 0]), 1]
	var cand := []
	for i in defs.size():
		var b: Dictionary = defs[i]
		if b.r <= 0.0:
			continue
		var q: float = v.distance_to(Geometry2D.get_closest_point_to_segment(v, b.a, b.b)) / b.r
		cand.append([b.s * exp(-1.5 * q * q), i])
	cand.sort_custom(func(x, y): return x[0] > y[0])
	cand = cand.slice(0, 4)
	var sum := 0.0
	for c in cand:
		sum += c[0]
	# tỉa xương góp < WEIGHT_MIN (lệch tối đa vài phần trăm độ dời, không thấy được) → đa số đỉnh chỉ còn 1–2 xương, biến dạng nhanh hơn
	var keep := cand.filter(func(c): return c[0] / maxf(sum, 1e-9) >= WEIGHT_MIN)
	if keep.is_empty():
		keep = [cand[0]]
	sum = 0.0
	for c in keep:
		sum += c[0]
	var ii := PackedInt32Array([0, 0, 0, 0])
	var ww := PackedFloat32Array([0, 0, 0, 0])
	for k in keep.size():
		ii[k] = keep[k][1]
		ww[k] = keep[k][0] / maxf(sum, 1e-9)
	return [ii, ww, keep.size()]


# ---------------- tư thế ----------------
## Bắt đầu nhịp đánh (gọi lúc attack_started đổi).
func attack() -> void:
	atk_t = 0.0


## Diễn động tác rảnh thứ i (mục "acts" trong JSON). Đang diễn dở thì bỏ qua.
func play_act(i: int) -> void:
	if act_i >= 0 or i < 0 or i >= d.acts.size():
		return
	act_i = i
	act_t = 0.0
	act_w = 1.0
	act_off = false


## Ngắt động tác rảnh: về đứng yên trong ACT_FADE giây.
func stop_act() -> void:
	act_off = true


## Nội suy theo khoá [[giây, giá trị], ...], mỗi đoạn êm (smoothstep) — vận tốc 0 ở mỗi khoá.
static func keys(k: Array, u: float) -> float:
	if u <= float(k[0][0]):
		return float(k[0][1])
	for i in range(1, k.size()):
		if u <= float(k[i][0]):
			var a: float = k[i - 1][0]
			var e := smoothstep(0.0, 1.0, (u - a) / (float(k[i][0]) - a))
			return lerpf(float(k[i - 1][1]), float(k[i][1]), e)
	return float(k[-1][1])


func _add(i: int, ch: String, v: float) -> void:
	if i < 0:
		return
	var b: Dictionary = bones[i]
	match ch:
		"rot": b.rot += v
		"x": b.off.x += v
		"y": b.off.y += v
		"sx": b.scl.x *= 1.0 + v
		"sy": b.scl.y *= 1.0 + v


## Đặt tư thế (đứng yên luôn chạy nền + bước + đánh) rồi giải xương và lò xo. dt: giây.
func update(dt: float) -> void:
	dt = clampf(dt, 0.0, 0.1)
	t += dt
	for b in bones:
		b.rot = 0.0
		b.off = Vector2.ZERO
		b.scl = Vector2.ONE
	# đứng yên: thở (ngực giãn dọc quanh eo), đầu gật trễ nhịp, tay khẽ nâng; phần riêng từng nhân vật trong JSON "idle"
	_add(idx.get("chest", -1), "sy", 0.014 * sin(t * 2.2))
	_add(idx.get("head", -1), "rot", 0.025 * sin(t * 2.2 - 0.9))
	_add(idx.get("head", -1), "y", -0.7 * sin(t * 2.2 - 0.5))
	_add(idx.get("arm1", -1), "rot", 0.05 * sin(t * 2.2 - 0.4))
	_add(idx.get("arm2", -1), "rot", 0.06 * sin(t * 2.2 - 0.8))
	for s in d.idle:
		_add(s[0], s[1], s[2] * sin(t * s[3] + s[4]))
	for b in bones: # gió: chuỗi xương lượn sóng từ gốc ra ngọn
		if b.chain:
			b.rot += b.wa * sin(t * d.wind_w - b.wp)
	if walk_at >= 0.0: # bước: nhún hai nhịp, nghiêng nhẹ, chân so le nhấc lên
		var ph := TAU * walk_at / STEP_T
		var bob := absf(sin(ph))
		_add(idx.get("root", -1), "rot", 0.03 * sin(ph))
		_add(idx.get("root", -1), "y", -2.5 * bob)
		_add(idx.get("chest", -1), "rot", -0.02 * sin(ph))
		var fl: int = idx.get("foot_l", -1)
		var fr: int = idx.get("foot_r", -1)
		_add(fl, "x", 3.0 * sin(ph))
		_add(fl, "y", 2.5 * bob - 5.0 * maxf(0.0, sin(ph)))
		_add(fr, "x", -3.0 * sin(ph))
		_add(fr, "y", 2.5 * bob - 5.0 * maxf(0.0, -sin(ph)))
	if atk_t >= 0.0:
		atk_t += dt
		for tr in d.tracks:
			_add(tr[0], tr[1], keys(tr[2], atk_t))
		if atk_t >= ATTACK_DUR:
			atk_t = -1.0
	if act_i >= 0:
		act_t += dt
		if act_off:
			act_w -= dt / ACT_FADE
		if act_t >= d.acts[act_i].dur or act_w <= 0.0:
			act_i = -1
		else:
			for tr in d.acts[act_i].tracks:
				_add(tr[0], tr[1], keys(tr[2], act_t) * act_w)
	# nghiêng / nén từ ngoài (trúng đòn, nhún…): đặt vào xương gốc để lò xo cảm được
	var root: int = idx.get("root", -1)
	if root >= 0:
		bones[root].rot += ext_rot
		bones[root].scl *= ext_sq
	_solve(dt)
	if d.trail_piece >= 0:
		for g in trail:
			g[1] += dt
		trail = trail.filter(func(g): return g[1] < TRAIL_LIFE)
		if atk_t > d.trail_from and atk_t < d.trail_to:
			trail.append([bones[d.pieces[d.trail_piece].bone].M, 0.0])


func _solve(dt: float) -> void:
	var steps := clampi(ceili(dt / (1.0 / 120.0)), 1, 12)
	var h := dt / steps
	for b in bones:
		var P: Transform2D = Transform2D.IDENTITY if b.parent < 0 else bones[b.parent].M
		var D := Transform2D(0.0, b.off + b.a) * Transform2D(b.rot, Vector2.ZERO) * Transform2D.IDENTITY.scaled(b.scl) * Transform2D(0.0, -b.a)
		var M := P * D
		if b.chain:
			var pivot: Vector2 = M * b.a
			var want: Vector2 = M * b.b
			var len := want.distance_to(pivot)
			if not b.init:
				b.tip = want
				b.tip_v = Vector2.ZERO
				b.init = true
			for i in steps:
				var acc: Vector2 = b.k * (want - b.tip) - b.c * b.tip_v
				b.tip_v += acc * h
				b.tip += b.tip_v * h
			b.tip = pivot + (b.tip - pivot).normalized() * len
			b.lag = clampf((want - pivot).angle_to(b.tip - pivot), -b.lmax, b.lmax)
			M = Transform2D(0.0, pivot) * Transform2D(b.lag, Vector2.ZERO) * Transform2D(0.0, -pivot) * M
		b.M = M


# ---------------- vẽ ----------------
## Vẽ như battle_view.sprite(): ảnh cỡ size×size, đáy ảnh ở cb. rim_w > 0: viền bóng phẳng (8 hướng nếu rim8, không thì 4).
## inertia = true: dời cb so với lần vẽ trước thì ngọn lò xo ở lại phía sau (tóc/áo bay khi lao tới, né, bị đẩy).
## xf(pos): đặt transform vẽ dời tới pos (battle_view._xf — giữ camera + rung màn); trống = ci.draw_set_transform.
## Lưới chỉ biến dạng một lần (toạ độ quanh cb); viền / thân chỉ đổi transform → không cộng lại từng đỉnh mỗi hướng viền.
## mist: phủ màu này lên thân (độ phủ = alpha ở chân, giảm dần về 0 ở ngực) để hoà vào nền; trong suốt = không.
## Xong thì trả transform về xf(Vector2.ZERO).
func draw(ci: CanvasItem, cb: Vector2, size: float, mod := Color.WHITE, rim_col := Color(0.08, 0.06, 0.05, 0.9), rim_w := 0.0, rim8 := true, inertia := true, xf := Callable(), mist := Color.TRANSPARENT) -> void:
	var ts: Vector2 = d.tex_size
	var k := size / ts.y
	if inertia:
		if _last_cb != Vector2.INF and is_equal_approx(k, _last_k):
			var sh := (cb - _last_cb) / k
			if sh.length() < MAX_SHIFT:
				for b in bones:
					if b.chain:
						b.tip -= sh * 0.8
		_last_cb = cb
		_last_k = k
	var at := func(pos: Vector2) -> void:
		if xf.is_valid():
			xf.call(pos)
		else:
			ci.draw_set_transform(pos)
	var o := -Vector2(ts.x * 0.5, ts.y) * k
	var rid := ci.get_canvas_item()
	var dirs: Array = RIM4 + (RIM_DIAG if rim8 else [])
	var none_i := PackedInt32Array()
	var none_f := PackedFloat32Array()
	for pi in d.pieces.size():
		var p: Dictionary = d.pieces[pi]
		var pts := _skin(p, o, k)
		if rim_w > 0.0 and mod.a > 0.05:
			var cols := _fill(pts.size(), Color(rim_col, rim_col.a * mod.a))
			for dv in dirs:
				at.call(cb + dv * rim_w)
				RenderingServer.canvas_item_add_triangle_array(rid, p.ind, pts, cols, p.uv, none_i, none_f, p.sil.get_rid())
		at.call(cb)
		if pi == d.trail_piece: # bóng lướt khi chém
			for g in trail:
				var gp := PackedVector2Array()
				for v in p.rest:
					gp.append(o + (g[0] * v) * k)
				RenderingServer.canvas_item_add_triangle_array(rid, p.ind, gp, _fill(gp.size(), Color(0.85, 0.95, 1.0, 0.6 * (1.0 - g[1] / TRAIL_LIFE) * mod.a)),
					p.uv, none_i, none_f, p.sil.get_rid())
		RenderingServer.canvas_item_add_triangle_array(rid, p.ind, pts, _fill(pts.size(), mod), p.uv, none_i, none_f, p.tex.get_rid())
		if mist.a > 0.0:
			var mc := PackedColorArray()
			mc.resize(pts.size())
			for i in pts.size():
				mc[i] = Color(mist, mist.a * mod.a * smoothstep(0.4, 0.92, p.rest[i].y / ts.y))
			RenderingServer.canvas_item_add_triangle_array(rid, p.ind, pts, mc, p.uv, none_i, none_f, p.sil.get_rid())
	if act_i >= 0:
		at.call(cb)
		for f in d.acts[act_i].fx:
			var u: float = (act_t - f.t) / f.dur
			if u > 0.0 and u < 1.0:
				_draw_act_fx(ci, f, u, o, k, mod.a * act_w)
	at.call(Vector2.ZERO)


## Hiệu ứng nhỏ kèm động tác rảnh. u: 0 → 1; toạ độ ảnh theo xương f.bone; o, k như _skin.
func _draw_act_fx(ci: CanvasItem, f: Dictionary, u: float, o: Vector2, k: float, alpha: float) -> void:
	var M: Transform2D = bones[f.bone].M
	var a: Vector2 = o + (M * f.a) * k
	var b: Vector2 = o + (M * f.b) * k
	match f.kind:
		"glint": # sao bốn cánh trượt dọc a → b (ánh thép)
			var c := a.lerp(b, smoothstep(0.0, 1.0, u))
			var r := 22.0 * k * sin(u * PI)
			if r < 0.3:
				return
			ci.draw_circle(c, r * 0.45, Color(Color(0.75, 0.9, 1.0) * f.c, 0.35 * alpha))
			for q in [[Vector2(0, 1), 1.0], [Vector2(1, 0), 0.7]]:
				var ax: Vector2 = q[0] * r * q[1]
				var sd := Vector2(-q[0].y, q[0].x) * r * 0.13
				ci.draw_colored_polygon(PackedVector2Array([c - ax, c + sd, c + ax, c - sd]), Color(f.c.lerp(Color.WHITE, 0.5), 0.95 * alpha))
		"wind": # ba vệt gió nhọn hai đầu lao từ a tới b
			var dir := (b - a).normalized()
			var nor := Vector2(-dir.y, dir.x)
			for i in 3:
				var off := nor * (i - 1) * 13.0 * k
				var head := a.lerp(b, smoothstep(0.0, 0.7, u)) + off - dir * absf(i - 1) * 8.0 * k
				var tail := a.lerp(b, smoothstep(0.25, 1.0, u)) + off - dir * absf(i - 1) * 8.0 * k
				if head.distance_to(tail) < 0.5:
					continue
				var mid := head.lerp(tail, 0.35)
				var w := nor * 4.0 * k
				ci.draw_colored_polygon(PackedVector2Array([tail, mid + w, head, mid - w]), Color(1, 0.97, 0.88, 0.9 * (1.0 - u * u) * alpha))
		"spark": # tia sét nhỏ toé quanh a, dài tối đa |b − a|, đổi hình 14 lần/giây
			var rad := a.distance_to(b)
			var seed_n := int(act_t * 14.0)
			var fade := sin(u * PI)
			for i in 5:
				var ang := TAU * (i + _h(seed_n * 7 + i)) / 5.0
				var dir := Vector2.from_angle(ang)
				var pts := PackedVector2Array([a + dir * rad * 0.3])
				for n in [1, 2, 3]:
					var side := (_h(seed_n * 31 + i * 5 + n) - 0.5) * rad * 0.45
					pts.append(a + dir * rad * (0.3 + 0.23 * n * (0.6 + 0.4 * _h(seed_n + i * 3))) + dir.orthogonal() * side)
				ci.draw_polyline(pts, Color(f.c, 0.45 * fade * alpha), 5.0 * k)
				ci.draw_polyline(pts, Color(1, 1, 0.92, 0.95 * fade * alpha), 2.0 * k)
		"ring": # vòng âm / vòng sáng lan từ a ra bán kính |b − a|
			var e := 1.0 - (1.0 - u) * (1.0 - u)
			var r := a.distance_to(b) * (0.25 + 0.75 * e)
			ci.draw_arc(a, r, 0, TAU, 40, Color(f.c, 0.35 * (1.0 - u) * alpha), 6.0 * k, true)
			ci.draw_arc(a, r, 0, TAU, 40, Color(f.c.lerp(Color.WHITE, 0.6), 0.9 * (1.0 - u) * alpha), 2.2 * k, true)
		"puff": # khói bay từ a lên b, uốn nhẹ, nở dần
			for i in 26:
				var v := u * 1.6 - i * 0.024
				if v <= 0.0 or v >= 1.0:
					continue
				var c := a.lerp(b, v) + Vector2(sin(v * 8.0 - u * 5.0) * 7.0 * v * k, 0)
				ci.draw_circle(c, (1.8 + 5.5 * v) * k, Color(f.c, 0.16 * (1.0 - 0.6 * v) * sin(v * PI) * alpha))
		"glow": # quầng sáng mềm quanh a, bán kính |b − a|
			var r := a.distance_to(b)
			for i in 12:
				ci.draw_circle(a, r * (1.0 - i / 12.0), Color(f.c, 0.045 * sin(u * PI) * alpha))
		"dust": # bụi toè hai bên bàn chân
			var e := 1.0 - (1.0 - u) * (1.0 - u)
			for i in 14:
				var side := -1.0 if i % 2 == 0 else 1.0
				var far := 8.0 + 3.4 * i
				var c := a + Vector2(side * far * e, -(3.0 + 2.5 * ((i * 5) % 7)) * e) * k
				ci.draw_circle(c, (3.0 + (3.0 + i % 4 * 2.0) * e) * k, Color(0.85, 0.76, 0.6, 0.34 * (1.0 - u) * alpha))


## Số giả ngẫu nhiên 0–1 cố định theo n.
static func _h(n: int) -> float:
	return fposmod(sin(n * 12.9898) * 43758.5453, 1.0)


static func _fill(n: int, c: Color) -> PackedColorArray:
	var a := PackedColorArray()
	a.resize(n)
	a.fill(c)
	return a


## Toạ độ màn của lưới: Σ trọng số · (T_xương · đỉnh), T đã gộp sẵn cỡ k và gốc o.
func _skin(p: Dictionary, o: Vector2, k: float) -> PackedVector2Array:
	var rest: PackedVector2Array = p.rest
	var bi: PackedInt32Array = p.bi
	var bw: PackedFloat32Array = p.bw
	var nb: PackedInt32Array = p.nb
	var S := Transform2D(0.0, Vector2(k, k), 0.0, o)
	var Ts := []
	for b in bones:
		Ts.append(S * b.M)
	var out := PackedVector2Array()
	out.resize(rest.size())
	for i in rest.size():
		var v := rest[i]
		var j := i * 4
		match nb[i]:
			1:
				out[i] = Ts[bi[j]] * v
			2:
				out[i] = (Ts[bi[j]] * v) * bw[j] + (Ts[bi[j + 1]] * v) * bw[j + 1]
			_:
				var acc: Vector2 = Vector2.ZERO
				for m in nb[i]:
					acc += (Ts[bi[j + m]] * v) * bw[j + m]
				out[i] = acc
	return out


## Lớp gỡ lỗi: xương (gốc → ngọn sau biến dạng) và lưới tam giác của thân.
func draw_debug(ci: CanvasItem, cb: Vector2, size: float) -> void:
	var ts: Vector2 = d.tex_size
	var k := size / ts.y
	var o := cb - Vector2(ts.x * 0.5, ts.y) * k
	if not d.pieces.is_empty():
		var p: Dictionary = d.pieces[0]
		var pts := _skin(p, o, k)
		var ind: PackedInt32Array = p.ind
		for i in range(0, ind.size(), 3):
			ci.draw_polyline(PackedVector2Array([pts[ind[i]], pts[ind[i + 1]], pts[ind[i + 2]], pts[ind[i]]]), Color(0.4, 0.9, 1.0, 0.18), 1.0)
	for b in bones:
		var a: Vector2 = o + (b.M * b.a) * k
		var e: Vector2 = o + (b.M * b.b) * k
		var col := Color(1.0, 0.55, 0.2) if b.chain else Color(1.0, 0.95, 0.3)
		ci.draw_line(a, e, col, 3.0)
		ci.draw_circle(a, 4.0, col)
