extends Control
## Lớp cha của battle_view.gd: hình bị động / thần thông / công pháp port từ gói demo (output/*-demo-v*).
## Mỗi kiểu vfx một hàm _xx_update (pool ColorRect shader trong _atk_sh), cùng các lớp _xx_aura / _xx_floor / _xx_stacks;
## battle_view._draw_battle gọi theo thứ tự vẽ. Chỉ hình ảnh, đọc battle.vfx / trạng thái người & yêu, không đổi sim.
## Cùng một đối tượng với battle_view (chuỗi kế thừa như ui_base → … → main): biến/hằng dùng chung khai báo ở đây,
## hàm của battle_view mà lớp này cần thì khai báo rỗng ở cuối file (mục "HÀM KHAI BÁO TRƯỚC") và battle_view ghi đè.

# ---------------- dùng chung với battle_view.gd ----------------
const VK = preload("res://scripts/data.gd")
const Txt = preload("res://scripts/text.gd")
const Actives = preload("res://scripts/actives.gd")
var _shake_off := Vector2.ZERO # độ rung màn của khung đang vẽ (số sát thương đặt transform riêng rồi trả về)
const W := 900.0
const H := 380.0
## Ngoại hình theo cảnh giới (Luyện Khí / Trúc Cơ / Kết Đan): mọi cảnh giới chung một ảnh và một cỡ người,
## chỉ khác vòng trận pháp/hào quang sau lưng (xem draw_unit_body).
const REALM_SCALE := [1.0, 1.0, 1.0]
var battle = null:
	set(v):
		if v == null and battle != null: # hết trận / bỏ ván (UI gán thẳng null): dọn cảnh tuyệt kĩ, node shader của cảnh
			battle = null
			_hl_reset()
			_fx_hide_all()
		battle = v
var clock := 0.0
var acc := 0.0 # giây đã trôi từ bước sim gần nhất (0..0,1)
var _atk_sh: Node2D = null # lớp con: vòng chém shader của đánh thường Kiếm tu (_chem_update)
var _arrays := preload("res://scripts/tran_fx.gd").new()
var _ebar_y := {} # _rkey(yêu) → toạ độ y thanh máu khung trước (dấu Kiếm Vực đặt ngay trên)
## Hình bị động (chỉ hiển thị, luật vẫn chạy): false = không phát sprite sk_*, hình riêng công pháp Trúc Cơ (PASSIVE_VFX),
## trận đồ bị động Trận tu (kind "tran.*") và các hình thường trực Vạn Hoa / Lăng Ba / Long Tượng / Trận Nhãn / Phục Ma /
## Dịch Cân. Giữ: tên bị động nét bút, chữ "Lôi ấn ×N", thần thông Kết Đan.
static var PASSIVE_FX := false
const PASSIVE_VFX := ["phuc_ma", "lang_ba", "long_tuong", "ho_phap", "dich_can", "bao_khi", "chuong_tam_loi", "loi_nguc", "tru_tien", "tru_tien_cut"]


static func is_passive_vfx(kind: String) -> bool:
	return kind.begins_with("sk_") or kind.begins_with("tran.") or kind in PASSIVE_VFX

# ---------------- hình bị động / thần thông ----------------
const _PFX = preload("res://scripts/passive_fx.gd") # chỉ đọc (kin_count) cho hình Vạn Hoa Kiếm Trận
var _kv_dom: Array = [] # ColorRect ranh giới vực thường trực quanh Kiếm tu Kiếm Vực (_kv_domain, v2)
var _kv_mk: Array = [] # ColorRect (+ Label) dấu kiếm chéo "+20%" trên yêu trong vực (_kv_domain, v2)
var _lk_bolt: Array = [] # ColorRect cột sét Lôi Kiếp (_lk_update)
var _lk_vp: SubViewport = null # mây giông Lôi Kiếp, vẽ ở lớp sàn (_lk_floor)
var _lk_cloud: ColorRect = null
var _lb_au: Array = [] # ColorRect hào quang thường trực Lôi Bạo Thể (_lb_aura, v2)
var _vl: Array = [] # ColorRect sóng ngọc Vạn Linh Đan Hải (_vl_update)
var _vl_heal: Array = [] # ColorRect vòng hồi trên người được hồi (_vl_update)
var _dc_ring: Array = [] # ColorRect vòng hồi Dịch Cân Kinh (_dc_update)
var _dc: Dictionary = {} # _rkey(đệ tử) → trạng thái giáp Dịch Cân {cr, t0, hit, broken, last, full} (_dc_update)
var _dc_b = null # trận đang theo dõi (đổi trận thì xoá trạng thái)
var _dh: Array = [] # ColorRect nhát chém Nhất Kiếm Đoạn Hồn (_dh_update)
var _hg_ring: Array = [] # ColorRect vòng trận thường trực quanh người Hộ Giáo (_hg_aura, v2)
var _hg_av: Array = [] # [SubViewport, Sprite2D] pháp tướng vàng sau lưng người Hộ Giáo (_hg_floor, v2)
var _hg: Array = [] # ColorRect khiên + luồng Hộ Giáo Pháp Tướng (_hg_update)
var _lb: Array = [] # ColorRect vòng nổ lan Lôi Bạo Thể mỗi vfx loi_bao_hit (_lb_update)
var _bt_vp: Array = [] # [SubViewport, ColorRect] đất nứt Bàn Thạch Trấn Địa (_bt_floor)
var _bt_dust: Array = [] # ColorRect bụi Bàn Thạch (_bt_update)
var _ncm: Array = [] # ColorRect dấu dễ vỡ Nhuyễn Cân Thực Cốt (_ncm_update)
var _tm := {} # _rkey(đệ tử) → {cr, t0, hit, hp, u}: giáp rối Thế Mệnh Khôi (_tm_update)
var _tm_b = null
var _tc: Array = [] # ColorRect vệt móng linh hồ khi hợp thể (_tc_update)
var _tld: Array = [] # ColorRect hút máu Tụ Linh Phản Sát (_tld_update)
var _ltp: Array = [] # ColorRect tia kéo Lôi Trận Hấp Dẫn (_ltp_update)
var _lmc: Array = [] # ColorRect nổ chí mạng Lục Mạch Quy Nhất (_lmc_update)
var _ct: Array = [] # mỗi vfx Chưởng Tâm Lôi: [ColorRect cánh sét, Label "Lôi ấn ×N"] (_ct_update)
var _tt: Array = [] # ColorRect Tru Tiên hoàn hồi chiêu (_tt_update)
var _tt_cut: Array = [] # ColorRect kiếm kết liễu Tru Tiên (_tt_update, v2)
var _vh: Array = [] # ColorRect ấn Vạn Hoa Kiếm Trận trên đầu Kiếm tu đang cộng hưởng (_vh_update)
var _ln: Array = [] # ColorRect Cửu Thiên Lôi Ngục: ấn sét ở hai đầu + sét giáng yêu (_ln_update)
var _bk: Array = [] # ColorRect hương Bạo Khí Đan Hương (_bk_update)
var _hpk: Array = [] # mỗi lần nạp Hộ Pháp Kim Thân: [ColorRect thanh, ColorRect chân] (_hpk_update)
var _lv: Array = [] # mỗi Kiếm tu đang Lăng Ba: [ColorRect sóng, 4 Sprite2D bóng mờ] (_lv_update)
var _lv_in: Dictionary = {} # _rkey(đệ tử) → battle.t lúc bắt đầu đứng một mình (bóng mờ hiện dần)
var _pm: Array = [] # ColorRect Phục Ma (_pm_update)
var _lt: Array = [] # ColorRect khiên Long Tượng (_lt_update)
var _dk: Array = [] # ColorRect bùng độc Độc Kinh (_dk_update)
var _kv: Array = [] # mỗi vfx Kiếm Vực: [ColorRect vòng trận, 8 ColorRect kiếm] (_kv_update)
## Hộ Giáo Pháp Tướng (output/ho-giao-demo-v1, shader ho_giao): vfx "ho_giao" (from = người Hộ Giáo, to = đồng đội được che,
## sống HG_DUR) → khiên vàng trên đồng đội + luồng sáng chạy về người Hộ Giáo. Demo: ảnh nhân vật cao 220 px, khung 768×384
## quanh tâm ảnh đồng đội (528,192), người Hộ Giáo bên trái 354 px; ở đây khung nới để chứa người Hộ Giáo ở bất kì đâu.
## v2 (output/ho-giao-demo-v2): thêm vòng trận vàng thường trực (shader ho_giao_ring, bán kính = bán kính che 1,5) và pháp tướng
## vàng (ảnh người Hộ Giáo qua shader ho_giao_avatar, cao 320/207 ảnh thật, lệch (−36,−193) so với chân, render SubViewport, vẽ
## ở lớp sàn sau lưng nhân vật) quanh mỗi đệ tử còn sống có thần thông ho_giao trong trận; cả hai loé khi vừa che đòn (pulse theo
## vfx ho_giao gần nhất có ent = người đó). Khiên (ho_giao.gdshader) không đổi so với v1; luồng nối đồng đội → người Hộ Giáo tắt
## (uniform link = 0, không vẽ dây liên kết giữa đồng đội).
const HG_DUR := 0.8
const HG_RING := "res://assets/fx/shader/ho_giao_ring.gdshader"
const HG_AVATAR := "res://assets/fx/shader/ho_giao_avatar.gdshader"


## Người Hộ Giáo đang đứng trong trận: [[đệ tử, pulse], ...].
func _hg_guards() -> Array:
	var out: Array = []
	if battle == null:
		return out
	for u in battle.units:
		if not u.alive or String(u.get("ult", "")) != "ho_giao":
			continue
		var age := 99.0
		for v in battle.vfx:
			if v.kind == "ho_giao" and v.get("ent") == u:
				age = minf(age, float(v.max) - float(v.life))
		out.append([u, exp(-absf(age - 0.49) * 9.0)])
	return out


func _hg_aura() -> void:
	var gs := _hg_guards()
	while _hg_ring.size() < gs.size():
		if not ResourceLoader.exists(HG_RING):
			return
		_hg_ring.append(_kv_rect(HG_RING))
	var r: float = float(VK.ULTS.ho_giao.r)
	for n in _hg_ring.size():
		var cr: ColorRect = _hg_ring[n]
		cr.visible = n < gs.size()
		if not cr.visible:
			continue
		var u = gs[n][0]
		var row: float = float(u.row)
		var kr := r * 76.0 / 321.0 # vòng trận khớp bán kính che
		var kc := 88.0 * sc(row) / 207.0 # theo cỡ ảnh nhân vật
		var feet := Vector2(ux(float(u.pos)), gy(row))
		cr.size = Vector2(700, 456) * kr
		cr.position = feet - Vector2(350, 362) * kr
		var mt: ShaderMaterial = cr.material
		mt.set_shader_parameter("phase", clock)
		mt.set_shader_parameter("pulse", gs[n][1])
		mt.set_shader_parameter("hoff", Vector2(36, 222) * kc / kr)


func _hg_floor() -> void:
	var gs := _hg_guards()
	while _hg_av.size() < gs.size():
		if not ResourceLoader.exists(HG_AVATAR):
			return
		var sh := Shader.new() # nền trong suốt: tắt blend để màu không bị cộng/nhân alpha hai lần
		sh.code = (load(HG_AVATAR) as Shader).code.replace("render_mode unshaded, blend_add;", "render_mode unshaded, blend_disabled;")
		var vp := SubViewport.new()
		vp.transparent_bg = true
		vp.disable_3d = true
		var sp := Sprite2D.new()
		sp.centered = false
		sp.region_enabled = true
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var m := ShaderMaterial.new()
		m.shader = sh
		sp.material = m
		vp.add_child(sp)
		add_child(vp)
		_hg_av.append([vp, sp])
	_xf(Vector2.ZERO)
	for n in gs.size():
		var u = gs[n][0]
		var row: float = float(u.row)
		var kc := 88.0 * sc(row) / 207.0
		var an: Dictionary = VK.anim(unit_sprite(u), "idle")
		var tex: Texture2D
		var reg: Rect2
		var grid := Vector2.ONE
		if not an.is_empty():
			var fr: int = posmod(int(floor(clock * float(an.fps))), int(an.n))
			tex = an.tex
			reg = Rect2((fr % int(an.cols)) * float(an.w), (fr / int(an.cols)) * float(an.h), float(an.w), float(an.h))
			grid = Vector2(float(tex.get_width()) / float(an.w), float(tex.get_height()) / float(an.h))
		else:
			tex = VK.tex(unit_sprite(u))
			if tex == null:
				continue
			reg = Rect2(Vector2.ZERO, tex.get_size())
		var hgt := 320.0 * kc
		var wdt := hgt * reg.size.x / reg.size.y
		var vp: SubViewport = _hg_av[n][0]
		var sp: Sprite2D = _hg_av[n][1]
		vp.size = Vector2i(maxi(8, ceili(wdt)), maxi(8, ceili(hgt)))
		sp.texture = tex
		sp.region_rect = reg
		sp.scale = Vector2.ONE * hgt / reg.size.y
		var mt: ShaderMaterial = sp.material
		mt.set_shader_parameter("phase", clock)
		mt.set_shader_parameter("pulse", gs[n][1])
		mt.set_shader_parameter("grid", grid)
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var c := Vector2(ux(float(u.pos)), gy(row)) + Vector2(-36.0, -193.0 + 4.0 * sin(clock * 2.0)) * kc
		draw_texture_rect(vp.get_texture(), Rect2(c - Vector2(wdt, hgt) * 0.5, Vector2(wdt, hgt)), false)


const HG_SHADER := "res://assets/fx/shader/ho_giao.gdshader"


func _hg_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "ho_giao" and not v.get("hid", false):
				live.append(v)
	while _hg.size() < live.size():
		var sh: Shader = _hg[0].material.shader if not _hg.is_empty() else load(HG_SHADER)
		if sh == null:
			return
		var cr := ColorRect.new()
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mt := ShaderMaterial.new()
		mt.shader = sh
		cr.material = mt
		_atk_sh.add_child(cr)
		_hg.append(cr)
	for i in _hg.size():
		var cr: ColorRect = _hg[i]
		if i >= live.size():
			cr.visible = false
			continue
		var v = live[i]
		var age: float = float(v.max) - float(v.life)
		var fr: float = float(v.get("fr", 1.0))
		var tr: float = float(v.get("tr", 1.0))
		var k := 88.0 * sc(tr) / 220.0 # px sân / px demo (theo cỡ ảnh đồng đội)
		var c := Vector2(ux(float(v.to)), gy(tr) - 44.0 * sc(tr))
		var g := Vector2(ux(float(v.from)), gy(fr) - 44.0 * sc(fr))
		var gp := (g - c) / k
		var lo := Vector2(minf(-240.0, gp.x - 70.0), minf(-192.0, gp.y - 70.0))
		var hi := Vector2(maxf(240.0, gp.x + 70.0), maxf(192.0, gp.y + 70.0))
		cr.visible = age >= 0.0 and age < HG_DUR
		cr.position = c + lo * k
		cr.size = (hi - lo) * k
		var mt: ShaderMaterial = cr.material
		mt.set_shader_parameter("age", age)
		mt.set_shader_parameter("extent", hi - lo)
		mt.set_shader_parameter("anchor", -lo)
		mt.set_shader_parameter("gpos", gp)


## Lôi Kiếp (thần thông Lôi tu, output/loi-kiep-demo-v1, shader loi_kiep_cloud / loi_kiep_bolt): mỗi yêu trúng một vfx "loi_kiep"
## (ent = yêu, seed, sống 1,42 s) → mây giông phủ cả sân (một lớp theo vfx mới nhất, SubViewport nửa độ phân giải, vẽ ở lớp sàn —
## _lk_floor) + cột sét từ mép trên sân giáng xuống chân yêu trong LK_BOLT s (_lk_update). Demo: Lôi tu rộng 202 px, khung sét
## 252 px ngang. Chữ "Lôi Kiếp!" dùng add_fx của trận; pha tụ mây trước đòn và yêu loé tím của gói không port.
const LK_BOLT := 0.76
const LK_CLOUD := "res://assets/fx/shader/loi_kiep_cloud.gdshader"
const LK_SHADER := "res://assets/fx/shader/loi_kiep_bolt.gdshader"


func _lk_live() -> Array:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "loi_kiep" and not v.get("hid", false):
				live.append(v)
	return live


func _lk_floor() -> void:
	var age := INF
	for v in _lk_live():
		age = minf(age, float(v.max) - float(v.life))
	if age == INF or age >= 1.42:
		return
	if _lk_vp == null:
		if not ResourceLoader.exists(LK_CLOUD):
			return
		var sh := Shader.new() # nền trong suốt: tắt blend để màu không bị nhân alpha hai lần
		sh.code = (load(LK_CLOUD) as Shader).code.replace("render_mode unshaded;", "render_mode unshaded,blend_disabled;")
		_lk_vp = SubViewport.new()
		_lk_vp.transparent_bg = true
		_lk_vp.disable_3d = true
		_lk_vp.size = Vector2i(480, 240)
		_lk_cloud = ColorRect.new()
		_lk_cloud.size = Vector2(480, 240)
		var m := ShaderMaterial.new()
		m.shader = sh
		_lk_cloud.material = m
		_lk_vp.add_child(_lk_cloud)
		add_child(_lk_vp)
	(_lk_cloud.material as ShaderMaterial).set_shader_parameter("age", maxf(age, 0.0))
	_lk_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_xf(Vector2.ZERO)
	draw_texture_rect(_lk_vp.get_texture(), Rect2(0, 0, W, W * 0.5), false)


func _lk_update() -> void:
	var live: Array = []
	for v in _lk_live():
		if float(v.max) - float(v.life) < LK_BOLT:
			live.append(v)
	while _lk_bolt.size() < live.size():
		if not ResourceLoader.exists(LK_SHADER):
			return
		_lk_bolt.append(_kv_rect(LK_SHADER))
	for n in _lk_bolt.size():
		var cr: ColorRect = _lk_bolt[n]
		if n >= live.size():
			cr.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var e = v.get("ent")
		var row: float = float(e.row) if e != null else float(v.get("tr", 1.0))
		var k := 88.0 * sc(row) / 202.0
		var ft := Vector2(ex(float(e.pos) if e != null else float(v.to)), gy(row))
		var foot: float = maxf(ft.y, 40.0) / k # chân yêu tính từ mép trên sân, px demo
		var ext := Vector2(252.0, foot + 40.0)
		cr.visible = t >= 0.0
		cr.size = ext * k
		cr.position = Vector2(ft.x - 126.0 * k, 0.0)
		var mt: ShaderMaterial = cr.material
		mt.set_shader_parameter("age", t)
		mt.set_shader_parameter("seed", float(v.get("seed", 3.0)))
		mt.set_shader_parameter("foot", foot)
		mt.set_shader_parameter("extent", ext)


## Vạn Linh Đan Hải (thần thông Đan sư, output/van-linh-dan-hai-demo-v1, shader van_linh_sea / van_linh_heal): vfx "van_linh"
## (ent = Đan sư, sống 2,1 s) → ba sóng ngọc lan khắp sân từ chân Đan sư + hoa sen ở tâm (khung = cả sân, k theo ảnh rộng
## 194 px demo); mỗi đồng đội được hồi một vfx "van_linh_heal" (ent = người đó, sống 1,75 s) → vòng ngọc dưới chân + đốm sáng
## bay lên (ảnh rộng 178). Chữ "Vạn Linh!" và số hồi dùng add_fx/add_num của trận; vệt vàng trên thanh máu của gói không port.
func _vl_update() -> void:
	var seas: Array = []
	var heals: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "van_linh" and not v.get("hid", false):
				seas.append(v)
			elif v.kind == "van_linh_heal" and not v.get("hid", false):
				heals.append(v)
	var sea_sh := "res://assets/fx/shader/van_linh_sea.gdshader"
	var heal_sh := "res://assets/fx/shader/van_linh_heal.gdshader"
	if not ResourceLoader.exists(sea_sh) or not ResourceLoader.exists(heal_sh):
		return
	while _vl.size() < seas.size():
		_vl.append(_kv_rect(sea_sh))
	while _vl_heal.size() < heals.size():
		_vl_heal.append(_kv_rect(heal_sh))
	for n in _vl.size():
		var cr: ColorRect = _vl[n]
		cr.visible = n < seas.size()
		if not cr.visible:
			continue
		var v = seas[n]
		var u = v.get("ent")
		var row: float = float(u.row) if u != null else float(v.get("fr", 1.0))
		var k := 88.0 * sc(row) / 194.0
		var ft := Vector2(ux(float(u.pos) if u != null else float(v.from)), gy(row))
		cr.position = Vector2.ZERO
		cr.size = Vector2(W, H)
		var mt: ShaderMaterial = cr.material
		mt.set_shader_parameter("age", float(v.max) - float(v.life))
		mt.set_shader_parameter("origin", ft / k)
		mt.set_shader_parameter("extent", Vector2(W, H) / k)
	for n in _vl_heal.size():
		var cr: ColorRect = _vl_heal[n]
		cr.visible = n < heals.size()
		if not cr.visible:
			continue
		var v = heals[n]
		var o = v.get("ent")
		var row: float = float(o.row) if o != null else float(v.get("tr", 1.0))
		var k := 88.0 * sc(row) / 178.0
		var ft := Vector2(ux(float(o.pos) if o != null else float(v.to)), gy(row))
		cr.size = Vector2(218, 252) * k
		cr.position = ft - Vector2(109, 203) * k
		(cr.material as ShaderMaterial).set_shader_parameter("age", float(v.max) - float(v.life))


## Dịch Cân Kinh (bị động Thể tu, output/dich-can-kinh-demo-v1, shader van_linh_heal — trùng healing.gdshader của gói — và
## dich_can_armor): vfx "dich_can" (ent = Thể tu, amt = giáp nhận, sống 1,75 s) → vòng hồi ngọc dưới chân (×1,51) + giáp vàng bao
## người, giữ tới khi u.shield về 0 (rồi vỡ văng DC_BREAK s). Trúng đòn = giáp giảm so với khung trước → loé. Sáng theo giáp
## còn lại / giáp lúc nhận. Thời gian theo battle.t. Demo: ảnh Thể tu rộng 242 px, giáp 442×420 quanh tâm khung ảnh. Chữ "+N máu"
## dùng add_num của trận; nhãn "Giáp N" và thanh giáp của gói không port.
const DC_BREAK := 0.68


func _dc_update() -> void:
	if battle != _dc_b:
		for key in _dc:
			(_dc[key].cr as ColorRect).queue_free()
		_dc.clear()
		_dc_b = battle
	var heal_sh := "res://assets/fx/shader/van_linh_heal.gdshader"
	var arm_sh := "res://assets/fx/shader/dich_can_armor.gdshader"
	if not ResourceLoader.exists(heal_sh) or not ResourceLoader.exists(arm_sh):
		return
	var rings: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind != "dich_can" or v.get("ent") == null or v.get("hid", false):
				continue
			var age: float = float(v.max) - float(v.life)
			rings.append(v)
			var key = _rkey(v.ent)
			if not _dc.has(key) or float(_dc[key].t0) < float(battle.t) - age - 1e-4: # lần nhận giáp mới
				var st: Dictionary = _dc.get(key, {})
				if st.is_empty():
					st.cr = _kv_rect(arm_sh)
				st.t0 = float(battle.t) - age
				st.hit = -10.0
				st.broken = -1.0
				st.full = maxf(float(v.get("amt", 1.0)), float(v.ent.get("shield", 0.0)))
				st.last = float(v.ent.get("shield", 0.0))
				st.u = v.ent
				_dc[key] = st
	while _dc_ring.size() < rings.size():
		_dc_ring.append(_kv_rect(heal_sh))
	for n in _dc_ring.size():
		var cr: ColorRect = _dc_ring[n]
		cr.visible = n < rings.size()
		if not cr.visible:
			continue
		var u = rings[n].ent
		var row: float = float(u.row)
		var k := 88.0 * sc(row) / 242.0 * 1.51
		cr.size = Vector2(218, 252) * k
		cr.position = Vector2(ux(float(u.pos)), gy(row)) - Vector2(109, 203) * k
		(cr.material as ShaderMaterial).set_shader_parameter("age", float(rings[n].max) - float(rings[n].life))
	var now: float = float(battle.t) if battle != null else 0.0
	for key in _dc:
		var st: Dictionary = _dc[key]
		var cr: ColorRect = st.cr
		var u = st.u
		var sh: float = float(u.get("shield", 0.0)) if u.alive else 0.0
		if float(st.broken) < 0.0:
			if sh < float(st.last) - 1e-4:
				st.hit = now
			if sh <= 1e-4:
				st.broken = now
		st.last = sh
		var gone: bool = float(st.broken) >= 0.0 and now - float(st.broken) >= DC_BREAK
		cr.visible = not gone and u.alive
		if not cr.visible:
			continue
		var row: float = float(u.row)
		var size := 88.0 * sc(row)
		var k := size / 242.0
		cr.size = Vector2(442, 420) * k
		cr.position = Vector2(ux(float(u.pos)), gy(row) - size * 0.5) - cr.size * 0.5
		var mt: ShaderMaterial = cr.material
		mt.set_shader_parameter("age", now - float(st.t0))
		mt.set_shader_parameter("hit", now - float(st.hit))
		mt.set_shader_parameter("strength", clampf(sh / maxf(float(st.full), 1e-4), 0.0, 1.0))
		mt.set_shader_parameter("fracture", now - float(st.broken) if float(st.broken) >= 0.0 else -1.0)


## Nhất Kiếm Đoạn Hồn (thần thông Kiếm tu, output/nhat-kiem-doan-hon-demo-v1, shader doan_hon): vfx "doan_hon" (ent = yêu bị chém,
## sống DH_DUR) → nhát chém cong ở tâm thân yêu, bám theo yêu. Demo: Kiếm tu rộng 222 px, khung 742×480 quanh tâm thân yêu.
## Chữ "Đoạn Hồn!" dùng add_fx của trận; yêu loé đỏ do phản ứng nhận đòn sẵn có; nhún người Kiếm tu của gói không port.
const DH_DUR := 0.76
const DH_SHADER := "res://assets/fx/shader/doan_hon.gdshader"


func _dh_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "doan_hon" and not v.get("hid", false):
				live.append(v)
	while _dh.size() < live.size():
		if not ResourceLoader.exists(DH_SHADER):
			return
		_dh.append(_kv_rect(DH_SHADER))
	for n in _dh.size():
		var cr: ColorRect = _dh[n]
		if n >= live.size():
			cr.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var e = v.get("ent")
		var tr: float = float(e.row) if e != null else float(v.get("tr", 1.0))
		var k := 88.0 * sc(tr) / 222.0
		var c := Vector2(ex(float(e.pos) if e != null else float(v.to)), ey(tr))
		cr.visible = t >= 0.0 and t < DH_DUR
		cr.size = Vector2(742, 480) * k
		cr.position = c - Vector2(371, 240) * k
		var mt: ShaderMaterial = cr.material
		mt.set_shader_parameter("age", t)
		mt.set_shader_parameter("height", 240.0)


const BT_FAULT := "res://assets/fx/shader/ban_thach_fault.gdshader"
const BT_DUST := "res://assets/fx/shader/ban_thach_dust.gdshader"


func _bt_live() -> Array:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind in ["ban_thach", "khoi_no"] and not v.get("hid", false): # khoi_no: Bạo Liệt Khôi nổ
				live.append(v)
	return live


## Chỗ dậm (chân Thể tu) và hệ số demo px → px sân.
func _bt_at(v) -> Array:
	var u = v.get("ent")
	var row: float = float(u.row) if u != null else float(v.fr)
	var p := Vector2(ux(float(u.pos) if u != null else float(v.from)), gy(row))
	return [p, float(v.get("r", 1.2)) * 76.0 / 300.0]


func _bt_floor() -> void:
	var live := _bt_live()
	while _bt_vp.size() < live.size():
		if not ResourceLoader.exists(BT_FAULT):
			return
		var sh := Shader.new() # nền trong suốt: tắt blend để màu không bị nhân alpha hai lần
		sh.code = (load(BT_FAULT) as Shader).code.replace("render_mode unshaded;", "render_mode unshaded,blend_disabled;")
		var vp := SubViewport.new()
		vp.transparent_bg = true
		vp.disable_3d = true
		var cr := ColorRect.new()
		var m := ShaderMaterial.new()
		m.shader = sh
		cr.material = m
		vp.add_child(cr)
		add_child(vp)
		_bt_vp.append([vp, cr])
	_xf(Vector2.ZERO)
	for n in live.size():
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var at := _bt_at(v)
		var k: float = at[1]
		var vp: SubViewport = _bt_vp[n][0]
		var cr: ColorRect = _bt_vp[n][1]
		var sz := Vector2i(clampi(ceili(720.0 * k), 32, 1024), clampi(ceili(312.0 * k), 16, 448))
		vp.size = sz
		cr.size = Vector2(sz)
		(cr.material as ShaderMaterial).set_shader_parameter("age", t)
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		draw_texture_rect(vp.get_texture(), Rect2(at[0] - Vector2(360, 156) * k, Vector2(720, 312) * k), false)


func _bt_update() -> void:
	var live := _bt_live()
	while _bt_dust.size() < live.size():
		if not ResourceLoader.exists(BT_DUST):
			return
		_bt_dust.append(_kv_rect(BT_DUST))
	for n in _bt_dust.size():
		var cr: ColorRect = _bt_dust[n]
		if n >= live.size():
			cr.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var at := _bt_at(v)
		var k: float = at[1]
		cr.visible = t < 1.27
		cr.size = Vector2(772, 354) * k
		cr.position = at[0] - Vector2(386, 209) * k
		(cr.material as ShaderMaterial).set_shader_parameter("age", t)


func _bt_rocks() -> void:
	_xf(Vector2.ZERO)
	for v in _bt_live():
		var t: float = float(v.max) - float(v.life)
		if t > 1.0:
			continue
		var at := _bt_at(v)
		var o: Vector2 = at[0]
		var k: float = at[1]
		for i in 52:
			var a := i * 2.4
			var sd := fposmod(i * 0.618, 1.0)
			var w := (t - 0.18 * sd) / (0.32 + 0.48 * fposmod(i * 0.37, 1.0))
			if w < 0.0 or w > 1.0:
				continue
			var pt := o + (Vector2(cos(a), sin(a) * 0.39) * (40.0 + sd * 119.0 + w * 156.0) - Vector2(0, 4.0 * w * (1.0 - w) * (31.0 + sd * 101.0))) * k
			var rock := PackedVector2Array()
			for j in 5:
				rock.append(pt + Vector2.from_angle(j * TAU / 5.0 + i + w * 6.0) * (3.0 + sd * 7.0) * k * Vector2(1.0, 0.7))
			draw_colored_polygon(rock, Color("633d29"))
			draw_polyline(PackedVector2Array([rock[0], rock[1], rock[2]]), Color("ffc070"), maxf(1.0, 1.6 * k * 2.0), true)


## Nhuyễn Cân Thực Cốt (Hoá Nhuyễn Cân, output/nhuyen-can-thuc-cot-demo-v1, shader nhuyen_can_mark): vfx "nhuyen_can_mark" (ent = yêu
## bị đánh dấu, sống = thời hạn khuếch đại) → dấu dễ vỡ bám theo yêu; tắt khi yêu gục / hết khuếch đại; mỗi yêu chỉ vẽ dấu mới
## nhất. Demo: yêu rộng 199 px, khung 326×374, tâm thân (163,210), chân thấp hơn tâm 0,32 × rộng.
func _ncm_update() -> void:
	var live: Array = []
	if battle != null:
		var seen := {}
		for i in range(battle.vfx.size() - 1, -1, -1):
			var v = battle.vfx[i]
			if v.kind != "nhuyen_can_mark" and v.kind != "an_hon_mark":
				continue
			var e = v.get("ent")
			if e == null or not e.alive or seen.has(e.ord):
				continue
			if (Actives.mark_amp(e) if v.kind == "an_hon_mark" else Actives.amp(e)) <= 0.0:
				continue
			seen[e.ord] = true
			live.append(v)
	while _ncm.size() < live.size():
		var sh := "res://assets/fx/shader/nhuyen_can_mark.gdshader"
		if not ResourceLoader.exists(sh):
			return
		_ncm.append(_kv_rect(sh))
	for n in _ncm.size():
		var cr: ColorRect = _ncm[n]
		if n >= live.size():
			cr.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var e = v.ent
		var tr: float = float(e.row)
		var sz: float = float(VK.ENEMY[e.type].size) * sc(tr) if VK.ENEMY.has(String(e.type)) else 88.0 * sc(tr)
		var k := sz / 199.0
		var amber: bool = v.kind == "an_hon_mark"
		cr.visible = t >= 0.0 and not (amber and _tk_pending(e, "thu.an_hon"))
		cr.size = Vector2(326, 374) * k
		cr.position = Vector2(ex(float(e.pos)), gy(tr) - 0.32 * sz) - Vector2(163, 210) * k
		var mt: ShaderMaterial = cr.material
		mt.set_shader_parameter("age", t)
		mt.set_shader_parameter("life", float(v.max))
		mt.set_shader_parameter("gem_dy", 48.0 if amber and e.boss else 0.0)
		mt.set_shader_parameter("main_col", Vector3(1.0, 0.56, 0.08) if amber else Vector3(0.65, 0.13, 1.0))
		mt.set_shader_parameter("hot_col", Vector3(1.0, 0.8, 0.36) if amber else Vector3(1.0, 0.42, 0.84))
		mt.set_shader_parameter("dark_col", Vector3(0.3, 0.13, 0.02) if amber else Vector3(0.18, 0.025, 0.32))


## Cảnh ra chiêu skill đang diễn mà chưa tới lúc trúng yêu e: hình thường trực trên e phải chờ.
func _tk_pending(e, skill: String) -> bool:
	for s in _tk_scenes():
		if s.id == skill and s.t < float(s.rel.get(_rkey(e), -1.0)):
			return true
	return _tk_queued(e, skill)


## Thiên Ti Khiên Hồn: tơ ngọc nối các yêu cùng nhóm (e.kh_*) theo ord; loé khi san sát thương (e.kh_hit), mờ dần 0,3 s cuối.
## Đang diễn cảnh ra chiêu thì tơ chờ tới lúc trúng (_tk_pending).
func _kh_draw() -> void:
	if battle == null:
		return
	var groups := {}
	for e in battle.enemies:
		if e.alive and float(e.get("kh_t", 0.0)) > 0.0 and not Actives.link_group(battle, e).is_empty():
			if not groups.has(e.kh_id):
				groups[e.kh_id] = []
			groups[e.kh_id].append(e)
	var jade := Color("56efe5")
	for id in groups:
		var g: Array = groups[id]
		g.sort_custom(func(x, y): return x.ord < y.ord)
		for i in g.size() - 1:
			var x = g[i]
			var y = g[i + 1]
			if _tk_pending(x, "khoi.khien_hon") or _tk_pending(y, "khoi.khien_hon"):
				continue
			var left := minf(float(x.kh_t), float(y.kh_t))
			var alpha := clampf((float(x.kh_dur) - left) / 0.2, 0.0, 1.0) * clampf(left / 0.3, 0.0, 1.0)
			var hit := maxf(float(x.kh_hit), float(y.kh_hit))
			var flash := clampf(1.0 - (float(battle.t) - hit) / 0.25, 0.0, 1.0) if hit >= 0.0 else 0.0
			var p0 := Vector2(ex(float(x.pos)), gy(x.row) - 34.0 * sc(x.row))
			var p1 := Vector2(ex(float(y.pos)), gy(y.row) - 34.0 * sc(y.row))
			var side := (p1 - p0).orthogonal().normalized()
			var pts := PackedVector2Array()
			for j in 13:
				var k := j / 12.0
				pts.append(p0.lerp(p1, k) + side * sin(k * PI) * sin(clock * 5.0 + k * 7.0) * 4.0)
			draw_polyline(pts, Color(jade, alpha * (0.22 + 0.3 * flash)), 5.0 + 3.0 * flash, true)
			draw_polyline(pts, Color(jade.lightened(0.45), alpha * (0.7 + 0.3 * flash)), 1.4 + flash, true)


## Thế Mệnh Khôi: giáp rối màu đồng, lõi ngọc (shader dich_can_armor) quanh người có u.tm_t; loé khi mất máu, mờ dần 0,4 s
## cuối nếu không dùng tới, vỡ văng khi cứu mạng (u.tm_broke).
func _tm_update() -> void:
	if battle != _tm_b:
		for key in _tm:
			(_tm[key].cr as ColorRect).queue_free()
		_tm.clear()
		_tm_b = battle
	if battle == null:
		return
	var now: float = float(battle.t) + acc
	for u in battle.units:
		var key := _rkey(u)
		if not _tm.has(key):
			if float(u.get("tm_t", 0.0)) <= 0.0 or _tk_pending(u, "khoi.the_menh"):
				continue
			var cr := _kv_rect("res://assets/fx/shader/dich_can_armor.gdshader")
			var m0: ShaderMaterial = cr.material
			m0.set_shader_parameter("main_col", Vector3(0.92, 0.33, 0.12))
			m0.set_shader_parameter("hot_col", Vector3(0.38, 0.94, 0.88))
			m0.set_shader_parameter("strength", 0.35)
			_tm[key] = {"cr": cr, "t0": now, "hit": -10.0, "hp": float(u.hp)}
		var st: Dictionary = _tm[key]
		var since: float = now - float(u.get("tm_broke", -99.0))
		var broken: bool = since < DC_BREAK and float(u.tm_t) <= 0.0
		if not u.alive or (float(u.tm_t) <= 0.0 and not broken):
			(st.cr as ColorRect).queue_free()
			_tm.erase(key)
			continue
		if float(u.hp) < float(st.hp) - 0.01:
			st.hit = now
		st.hp = float(u.hp)
		var size := 88.0 * sc(float(u.row))
		var k := size / 242.0
		st.cr.size = Vector2(442, 420) * k
		st.cr.position = Vector2(ux(float(u.pos)), gy(float(u.row)) - size * 0.5) - st.cr.size * 0.5
		st.cr.modulate.a = 1.0 if broken else clampf(float(u.tm_t) / 0.4, 0.0, 1.0)
		var mt: ShaderMaterial = st.cr.material
		mt.set_shader_parameter("age", now - float(st.t0))
		mt.set_shader_parameter("hit", now - float(st.hit))
		mt.set_shader_parameter("fracture", since if broken else -1.0)


## Rối nhỏ lơ lửng bên vai người đang được Thế Mệnh Khôi bảo hộ.
func _tm_draw() -> void:
	if battle == null:
		return
	var tex: Texture2D = VK.tex("res://assets/characters/moc_ngau.png")
	if tex == null:
		return
	_xf(Vector2.ZERO)
	for u in battle.units:
		if not u.alive or float(u.get("tm_t", 0.0)) <= 0.0 or _tk_pending(u, "khoi.the_menh"):
			continue
		var s := sc(float(u.row))
		var p := Vector2(ux(float(u.pos)) - 33.0 * s, gy(float(u.row)) - (62.0 + 3.0 * sin(clock * 3.0 + float(u.ord))) * s)
		draw_texture_rect(tex, Rect2(p - Vector2(14, 14) * s, Vector2(28, 28) * s), false, Color(1, 1, 1, clampf(float(u.tm_t) / 0.4, 0.0, 1.0)))


## Nhân Thú Hợp Nhất: bóng linh hồ lớn sau lưng chủ nhân tới hết u.hn_t (vẽ dưới lớp nhân vật).
func _hn_draw() -> void:
	if battle == null:
		return
	var tex: Texture2D = VK.tex("res://assets/characters/linh_ho.png")
	if tex == null:
		return
	for u in battle.units:
		var left := float(u.get("hn_t", 0.0))
		if not u.alive or left <= 0.0 or _tk_pending(u, "thu.hop_nhat"):
			continue
		var s := sc(float(u.row))
		var size := (132.0 + 4.0 * sin(clock * 4.0)) * s
		var p := Vector2(ux(float(u.pos)) - 10.0 * s, gy(float(u.row)) - 50.0 * s)
		var a := clampf(left / 0.4, 0.0, 1.0) * (0.5 + 0.1 * sin(clock * 6.0))
		draw_texture_rect(tex, Rect2(p - Vector2(size, size) * 0.5, Vector2(size, size)), false, Color(0.35, 1.0, 0.78, a))


## Vệt móng ngọc: đòn thường khi hợp thể (vfx "thu" có claw) và cú vồ của Thú Hồn Xuất Khiếu (vfx "thu_cao").
func _tc_update() -> void:
	var live: Array = []
	if battle != null:
		live = battle.vfx.filter(func(v): return v.kind == "thu_cao" or v.get("claw", false))
	while _tc.size() < live.size():
		_tc.append(_kv_rect("res://assets/fx/shader/yeu_claw.gdshader"))
		(_tc.back().material as ShaderMaterial).set_shader_parameter("jade", 1.0)
	for n in _tc.size():
		var cr: ColorRect = _tc[n]
		cr.visible = n < live.size()
		if not cr.visible:
			continue
		var v = live[n]
		var k := (0.34 if v.kind == "thu_cao" else 0.2) * sc(float(v.tr))
		cr.size = Vector2(520, 460) * k
		cr.position = Vector2(ex(float(v.to)), ey(float(v.tr))) - cr.size * 0.5
		(cr.material as ShaderMaterial).set_shader_parameter("age", float(v.max) - float(v.life) - 0.06)


## Bạo Liệt Khôi: quả cầu lửa + tia văng 0,4 s đầu của vụ nổ (đất nứt, bụi, đá ở _bt_*).
func _kn_draw() -> void:
	_xf(Vector2.ZERO)
	for v in _bt_live():
		var t: float = float(v.max) - float(v.life)
		if v.kind != "khoi_no" or t > 0.45:
			continue
		var row: float = float(v.ent.row)
		var r := float(v.r) * 62.0 * sc(row)
		var o := Vector2(ux(float(v.ent.pos)), gy(row) - r * 0.35)
		var k := 1.0 - pow(1.0 - clampf(t / 0.3, 0.0, 1.0), 3.0)
		var a := 1.0 - smoothstep(0.12, 0.45, t)
		for i in 7:
			var f := 1.0 - i / 7.0
			draw_circle(o, r * (0.35 + 0.65 * k) * f, Color(1.0, 0.36 + 0.5 * (1.0 - f), 0.08 + 0.6 * (1.0 - f) * (1.0 - f), a * 0.24))
		for i in 14:
			var dir := Vector2.from_angle(i * TAU / 14.0 + 0.3 * sin(i * 5.0))
			var far := r * (0.5 + 0.8 * k) * (0.8 + 0.3 * sin(i * 7.3))
			draw_line(o + dir * far * 0.72, o + dir * far, Color(1.0, 0.8, 0.42, a), 2.2 * a + 0.4, true)


## Phệ Linh: chữ "Phệ ×N" trên thanh máu của Ngự Thú sư đã có tầng.
func _pl_stacks() -> void:
	if battle == null:
		return
	_xf(Vector2.ZERO)
	for u in battle.units:
		var n := int(u.get("pl_n", 0)) - (1 if _tk_pending(u, "thu.phe_linh") else 0)
		if not u.alive or n <= 0:
			continue
		var s := sc(float(u.row))
		var bar_y: float = gy(float(u.row)) - 98.0 * s * float(REALM_SCALE[clampi(int(u.u.realm), 0, 2)])
		var fs := maxi(12, roundi(15.0 * s))
		var txt := Txt.t("fx.devour_stacks", {"n": n})
		var tw := CT_FONT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var tp := Vector2(ux(float(u.pos)) - tw * 0.5, bar_y - 4.0)
		draw_string_outline(CT_FONT, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(3, roundi(fs * 0.26)), Color("0d2a22"))
		draw_string(CT_FONT, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("a8ffdc"))


## Tụ Linh Phản Sát (Hoá Tụ Linh, output/tu-linh-phan-sat-demo-v1, shader tu_linh_drain): vfx "tu_linh_drain" (ent = yêu bị hút,
## sống TLD_DUR) → hoa máu xoáy vào tâm thân yêu. Demo: yêu rộng 220 px, khung 360×356 quanh tâm. Trận đồ vẫn do cảnh
## tuyệt kĩ Tụ Linh vẽ (lotus.gdshader của gói không dùng).
const TLD_DUR := 0.77
const TLD_SHADER := "res://assets/fx/shader/tu_linh_drain.gdshader"


func _tld_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "tu_linh_drain":
				live.append(v)
	while _tld.size() < live.size():
		if not ResourceLoader.exists(TLD_SHADER):
			return
		_tld.append(_kv_rect(TLD_SHADER))
	for n in _tld.size():
		var cr: ColorRect = _tld[n]
		if n >= live.size():
			cr.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var e = v.get("ent")
		var tr: float = float(e.row) if e != null else float(v.get("tr", 1.0))
		var sz: float = float(VK.ENEMY[e.type].size) * sc(tr) if e != null and VK.ENEMY.has(String(e.type)) else 88.0 * sc(tr)
		var k := sz / 220.0
		cr.visible = t >= 0.0 and t < TLD_DUR and not (e != null and _tk_pending(e, "thu.phe_linh"))
		cr.size = Vector2(360, 356) * k
		cr.position = Vector2(ex(float(e.pos) if e != null else float(v.to)), gy(tr) - sz * 0.45) - cr.size * 0.5
		(cr.material as ShaderMaterial).set_shader_parameter("age", t)


## Lôi Trận Hấp Dẫn (Hoá Lôi Trận, output/loi-tran-hap-dan-demo-v1, shader loi_tran_pull): vfx "loi_tran_pull" (ent = Lôi tu,
## tgt = yêu bị kéo, sống LTP_DUR) → tia sét từ tay Lôi tu tới tâm thân yêu, bám hai đầu. Demo: Lôi tu rộng 211 px, tay ở
## (58,−49) so với tâm khung ảnh; khung tia (reach+120)×148, gốc (60,74). Trận đồ vẫn do cảnh tuyệt kĩ Lôi Trận vẽ
## (field.gdshader của gói không dùng).
const LTP_DUR := 0.43
const LTP_SHADER := "res://assets/fx/shader/loi_tran_pull.gdshader"


func _ltp_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "loi_tran_pull":
				live.append(v)
	while _ltp.size() < live.size():
		if not ResourceLoader.exists(LTP_SHADER):
			return
		_ltp.append(_kv_rect(LTP_SHADER))
	for n in _ltp.size():
		var cr: ColorRect = _ltp[n]
		if n >= live.size():
			cr.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var u = v.get("ent")
		var o = v.get("tgt")
		var fr: float = float(u.row) if u != null else float(v.get("fr", 1.0))
		var tr: float = float(o.row) if o != null else float(v.get("tr", 1.0))
		var size := 88.0 * sc(fr)
		var k := size / 211.0
		var a := Vector2(ux(float(u.pos) if u != null else float(v.from)), gy(fr) - size * 0.5) + Vector2(58, -49) * k
		var b := Vector2(ex(float(o.pos) if o != null else float(v.to)), ey(tr))
		var reach := maxf(20.0, a.distance_to(b) / k)
		cr.visible = t >= 0.0 and t < LTP_DUR
		cr.size = Vector2(reach + 120.0, 148.0) * k
		cr.pivot_offset = Vector2(60, 74) * k # gốc tia
		cr.position = a - cr.pivot_offset
		cr.rotation = a.angle_to_point(b)
		var mt: ShaderMaterial = cr.material
		mt.set_shader_parameter("age", t)
		mt.set_shader_parameter("reach", reach)
		mt.set_shader_parameter("seed", float(n) * 17.0)


## Lục Mạch Quy Nhất (Hoá Lục Mạch, output/luc-mach-quy-nhat-demo-v1, shader luc_mach_crit): vfx "luc_mach_crit" (to/tr = đích đạo
## cuối, ent = yêu đó để lấy cỡ, sống LMC_DUR) → nổ chí mạng ở tâm thân yêu. Demo: yêu rộng 236 px, khung 460×420 quanh tâm.
## Tia kiếm vẫn do cảnh tuyệt kĩ vẽ (tk_scene._s_luc_mach); beam.gdshader của gói không dùng.
const LMC_DUR := 0.8
const LMC_SHADER := "res://assets/fx/shader/luc_mach_crit.gdshader"


func _lmc_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "luc_mach_crit":
				live.append(v)
	while _lmc.size() < live.size():
		if not ResourceLoader.exists(LMC_SHADER):
			return
		_lmc.append(_kv_rect(LMC_SHADER))
	for n in _lmc.size():
		var cr: ColorRect = _lmc[n]
		if n >= live.size():
			cr.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var tr: float = float(v.get("tr", 1.0))
		var e = v.get("ent")
		var sz: float = float(VK.ENEMY[e.type].size) * sc(tr) if e != null and VK.ENEMY.has(String(e.type)) else 88.0 * sc(tr)
		var k := sz / 236.0
		cr.visible = t >= 0.0 and t < LMC_DUR
		cr.size = Vector2(460, 420) * k
		cr.position = Vector2(ex(float(v.to)), gy(tr) - sz * 0.45) - cr.size * 0.5
		(cr.material as ShaderMaterial).set_shader_parameter("age", t)


## Chưởng Tâm Lôi (output/chuong-tam-loi-demo-v1, shader chuong_tam_loi): vfx "chuong_tam_loi" (ent = Lôi tu, n = số lôi ấn dồn,
## sống CT_DUR) → chữ "Lôi ấn ×N" bật lên trên đầu, hai bên cánh sét tím + tia vàng. Demo: ảnh cao 224 px, chữ cỡ 36 ở
## 140 px trên tâm ảnh rồi bay thêm 62 px; khung sét 456×122 quanh tâm chữ, khoảng hở = nửa rộng chữ + lề.
const CT_DUR := 1.4
const CT_SHADER := "res://assets/fx/shader/chuong_tam_loi.gdshader"
const CT_FONT := preload("res://assets/fonts/AlegreyaSans-Bold.ttf")
const CT_SIZE := 18 # cỡ chữ trên sân (demo 36 ở người cao 224 — thu theo người thì quá nhỏ)


func _ct_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "chuong_tam_loi" and not v.get("hid", false):
				live.append(v)
	while _ct.size() < live.size():
		if not ResourceLoader.exists(CT_SHADER):
			return
		var lb := Label.new()
		lb.add_theme_font_override("font", CT_FONT)
		lb.add_theme_font_size_override("font_size", CT_SIZE)
		lb.add_theme_color_override("font_color", Color("ffdf74"))
		lb.add_theme_color_override("font_outline_color", Color("2a1241"))
		lb.add_theme_constant_override("outline_size", 5)
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fl := _kv_rect(CT_SHADER)
		_atk_sh.add_child(lb) # sau cánh sét: chữ nằm trên
		_ct.append([fl, lb])
	for n in _ct.size():
		var fl: ColorRect = _ct[n][0]
		var lb: Label = _ct[n][1]
		if n >= live.size():
			fl.visible = false
			lb.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var u = v.get("ent")
		var pos: float = float(u.pos) if u != null else float(v.from)
		var row: float = float(u.row) if u != null else float(v.get("fr", 1.0))
		var size := 88.0 * sc(row)
		var k := size / 224.0
		var kf := float(CT_SIZE) / 36.0 # cánh sét theo cỡ chữ
		var anchor := Vector2(ux(pos), gy(row) - size * 0.5) - Vector2(0, (140.0 + 20.0 * smoothstep(0.0, 0.15, t)) * k + 42.0 * kf * smoothstep(0.13, 1.37, t))
		lb.text = Txt.t("fx.thunder_stacks", {"n": int(v.get("n", 0))})
		var tw: float = CT_FONT.get_string_size(lb.text, HORIZONTAL_ALIGNMENT_LEFT, -1, CT_SIZE).x
		lb.size = Vector2(tw + 40.0, CT_SIZE * 2.0)
		lb.pivot_offset = lb.size * 0.5
		lb.position = anchor - lb.pivot_offset
		lb.scale = Vector2.ONE * (0.74 + 0.36 * smoothstep(0.0, 0.1, t) - 0.10 * smoothstep(0.1, 0.24, t))
		lb.modulate.a = smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(0.94, 1.4, t))
		lb.visible = t >= 0.0 and t < CT_DUR
		fl.visible = t >= 0.0 and t < 1.25
		fl.size = Vector2(456, 122) * kf
		fl.position = anchor - fl.size * 0.5
		var mt: ShaderMaterial = fl.material
		mt.set_shader_parameter("age", t)
		mt.set_shader_parameter("gap", tw * 0.5 / kf + 9.0)


## Tru Tiên Kiếm Ý (output/tru-tien-demo-v1, shader tru_tien): vfx "tru_tien" (ent = Kiếm tu được hoàn hồi chiêu, sống TT_DUR)
## → vòng kiếm khí lam xoay ngược + ấn kiếm vàng bay lên. Demo: ảnh cao 224 px, khung 540×480, tâm khung ảnh ở (270,282).
## v2 (output/tru-tien-demo-v2): vòng hoàn hồi chiêu làm lại; thêm vfx "tru_tien_cut" (ent = yêu bị kết liễu, sống 1 s) → kiếm đỏ cắm
## xuống tâm thân yêu (khung 492×480, tâm (246,272), yêu rộng 249). Chữ "Tru!" dùng add_fx của trận.
const TT_DUR := 0.8
const TT_SHADER := "res://assets/fx/shader/tru_tien.gdshader"
const TT_CUT := "res://assets/fx/shader/tru_tien_cut.gdshader"
var _hong_chan: Array[ColorRect] = []
var _phan_chan: Array[ColorRect] = []


## Sóng phản chấn và mảnh chuông dùng chung tâm chân Thể tu của demo V1.
func _phan_chan_update() -> void:
	var n := 0
	if battle != null:
		for v in battle.vfx:
			if v.kind != "tk_minh_vuong_phan_chan" or v.get("hid", false):
				continue
			if n == _phan_chan.size():
				_phan_chan.append(_kv_rect("res://assets/fx/shader/minh_vuong_phan_chan.gdshader"))
			var cr := _phan_chan[n]
			n += 1
			var row := float(v.fr)
			var k := 88.0 * sc(row) / (256.0 * 0.88)
			var age := float(v.max) - float(v.life)
			var feet := Vector2(ux(v.from), gy(row))
			cr.visible = age >= 0.0 and age < 0.74
			cr.size = Vector2(1120, 480) * k
			cr.position = feet + _shake_off - Vector2(560, 240) * k # vòng nằm trên mặt sân, tâm ở chân
			cr.material.set_shader_parameter("age", age)
			if age >= 0.0:
				_bell_shards(feet, k, age)
	for i in range(n, _phan_chan.size()):
		_phan_chan[i].visible = false


## Chỉ phát khi nhịp phụ trúng yêu. Neo tại vị trí gầm, không chạy lại cảnh Sư Tử Hống.
func _hong_chan_update() -> void:
	var n := 0
	if battle != null:
		for v in battle.vfx:
			if v.kind != "tk_hong_chan" or v.get("hid", false):
				continue
			if n == _hong_chan.size():
				_hong_chan.append(_kv_rect("res://assets/fx/shader/hong_chan.gdshader"))
			var cr := _hong_chan[n]
			n += 1
			var row := float(v.fr)
			var k := 88.0 * sc(row) / (256.0 * 0.96)
			cr.visible = true
			cr.size = Vector2(760, 580) * k
			cr.position = Vector2(ux(v.from), gy(row)) - Vector2(310, 450) * k
			cr.material.set_shader_parameter("age", float(v.max) - float(v.life))
	for i in range(n, _hong_chan.size()):
		_hong_chan[i].visible = false


func _tt_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "tru_tien" and not v.get("hid", false):
				live.append(v)
	while _tt.size() < live.size():
		if not ResourceLoader.exists(TT_SHADER):
			return
		_tt.append(_kv_rect(TT_SHADER))
	for n in _tt.size():
		var cr: ColorRect = _tt[n]
		if n >= live.size():
			cr.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var u = v.get("ent")
		var pos: float = float(u.pos) if u != null else float(v.from)
		var row: float = float(u.row) if u != null else float(v.get("fr", 1.0))
		var size := 88.0 * sc(row)
		var k := size / 224.0
		cr.visible = t >= 0.0 and t < TT_DUR
		cr.size = Vector2(540, 480) * k
		cr.position = Vector2(ux(pos), gy(row) - size * 0.5) - Vector2(270, 282) * k
		(cr.material as ShaderMaterial).set_shader_parameter("age", t)
	var cuts: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "tru_tien_cut" and not v.get("hid", false):
				cuts.append(v)
	while _tt_cut.size() < cuts.size():
		if not ResourceLoader.exists(TT_CUT):
			return
		_tt_cut.append(_kv_rect(TT_CUT))
	for n in _tt_cut.size():
		var cr: ColorRect = _tt_cut[n]
		cr.visible = n < cuts.size()
		if not cr.visible:
			continue
		var v = cuts[n]
		var e = v.get("ent")
		var tr: float = float(e.row) if e != null else float(v.get("tr", 1.0))
		var sz: float = float(VK.ENEMY[e.type].size) * sc(tr) if e != null and VK.ENEMY.has(String(e.type)) else 88.0 * sc(tr)
		var k := sz / 249.0
		cr.size = Vector2(492, 480) * k
		cr.position = Vector2(ex(float(e.pos) if e != null else float(v.to)), gy(tr) - sz * 0.45) - Vector2(246, 272) * k
		(cr.material as ShaderMaterial).set_shader_parameter("age", float(v.max) - float(v.life))


## Lăng Ba Vi Bộ (output/lang-ba-demo-v1, shader lang_ba / lang_ba_echo): vfx "lang_ba" (ent = Kiếm tu, sống LV_DUR) → sóng nước lam
## dưới chân + luồng xoáy + hạt, và 4 bóng mờ lam (khung idle chậm 1..4 khung) lướt sang hai bên. Demo: ảnh cao 224 px, khung
## 600×384 quanh tâm khung ảnh (300,201); bóng i lệch ±(97 − 10i) px demo, sống 0,84 s, trễ 0,065 s mỗi bóng.
## v2 (output/lang-ba-demo-v2): bóng mờ thường trực khi đứng một mình (luật như PassiveFx.is_alone với r của alone_bonus,
## tính lúc vẽ; hiện dần 0,2 s): bóng 0–1 lắc ±(39 + 7·sin) px, mờ ~0,27; mỗi vfx "lang_ba" (nhịp 4 s / né) bóng lướt thêm
## (89 − 9i) px khi né (v.dodge), (29 − 3i) px khi chỉ là nhịp; sóng nước lang_ba.gdshader v2.
const LV_DUR := 1.52
const LV_SHADER := "res://assets/fx/shader/lang_ba.gdshader"
const LV_ECHO := "res://assets/fx/shader/lang_ba_echo.gdshader"
## Vạn Hoa Kiếm Trận (output/van-hoa-kiem-tran-demo-v1, shader van_hoa): thường trực — Kiếm tu có kin_bond (bạo kích) và có
## đồng môn trong r (PassiveFx.kin_count, tính lúc vẽ) thì ấn hoa + kiếm nổi trên thanh máu của nó và của tối đa "max" đồng môn
## gần nhất. Không vẽ dây nối. Khung 184×122 demo; demo người rộng ~200 → k = 88·sc/200; đặt trên thanh máu để khỏi che.
const VH_SHADER := "res://assets/fx/shader/van_hoa.gdshader"
const VH_MAX := 6 # tối đa số ấn hiện cùng lúc (chống rối hình)


func _vh_update() -> void:
	var spots: Array = [] # [đệ tử, pha]
	if battle != null and PASSIVE_FX:
		var seen := {}
		for u in battle.units:
			if not u.alive:
				continue
			for e in u.get("fxt", {}).get("kin_bond", []):
				if not e.has("crit") or _PFX.kin_count(battle, u, e) <= 0:
					continue
				if not seen.has(u.ord):
					seen[u.ord] = true
					spots.append(u)
				var kin: Array = battle.units.filter(func(o): return o != u and o.alive and o.sect == u.sect and battle.dist(o, u) <= float(e.r) + 1e-6)
				kin.sort_custom(func(x, y): return battle.dist(x, u) < battle.dist(y, u))
				for o in kin.slice(0, int(e.max)):
					if not seen.has(o.ord):
						seen[o.ord] = true
						spots.append(o)
				break
	spots = spots.slice(0, VH_MAX)
	while _vh.size() < spots.size():
		if not ResourceLoader.exists(VH_SHADER):
			return
		_vh.append(_kv_rect(VH_SHADER))
	for n in _vh.size():
		var cr: ColorRect = _vh[n]
		cr.visible = n < spots.size()
		if not cr.visible:
			continue
		var u = spots[n]
		var row: float = float(u.row)
		var s := sc(row)
		var k := 88.0 * s / 200.0
		var bar_y: float = gy(row) - 98.0 * s * float(REALM_SCALE[clampi(int(u.u.realm), 0, 2)])
		cr.size = Vector2(184, 122) * k
		cr.position = Vector2(ux(float(u.pos)), bar_y - 26.0 * s) - Vector2(92, 61) * k
		(cr.material as ShaderMaterial).set_shader_parameter("age", clock + float(u.ord) * 0.7)


## Cửu Thiên Lôi Ngục (output/cuu-thien-loi-nguc-demo-v1, shader loi_nguc): vfx "loi_nguc" (ent/ent2 = hai Lôi phù sư, hits = yêu
## bị sét nối đánh, sống 0,68 s) → ấn sét + vòng sét ở hai đầu (victim=false) và sét giáng dọc thân từng yêu (victim=true).
## Không vẽ tia nối giữa hai người. Khung 204×274 demo quanh tâm hình; người rộng 186, sói rộng 151.
const LN_SHADER := "res://assets/fx/shader/loi_nguc.gdshader"


func _ln_update() -> void:
	var items: Array = [] # [tâm, k, victim, seed, age]
	if battle != null:
		for v in battle.vfx:
			if v.kind != "loi_nguc" or v.get("hid", false):
				continue
			var t: float = float(v.max) - float(v.life)
			var i := 0
			for u in [v.get("ent"), v.get("ent2")]:
				if u == null:
					continue
				var size := 88.0 * sc(float(u.row))
				items.append([Vector2(ux(float(u.pos)), gy(float(u.row)) - size * 0.5), size / 186.0, false, i * 17.0, t])
				i += 1
			for e in v.get("hits", []):
				var er: float = float(e.row)
				var esz: float = float(VK.ENEMY[e.type].size) * sc(er) if VK.ENEMY.has(String(e.type)) else 88.0 * sc(er)
				items.append([Vector2(ex(float(e.pos)), gy(er) - esz * 0.4), esz / 151.0, true, i * 17.0, t])
				i += 1
	while _ln.size() < items.size():
		if not ResourceLoader.exists(LN_SHADER):
			return
		_ln.append(_kv_rect(LN_SHADER))
	for n in _ln.size():
		var cr: ColorRect = _ln[n]
		cr.visible = n < items.size()
		if not cr.visible:
			continue
		var it: Array = items[n]
		var k: float = it[1]
		cr.size = Vector2(204, 274) * k
		cr.position = it[0] - Vector2(102, 137) * k
		var mt := cr.material as ShaderMaterial
		mt.set_shader_parameter("age", it[4])
		mt.set_shader_parameter("victim", it[2])
		mt.set_shader_parameter("seed", it[3])


## Bạo Khí Đan Hương (output/bao-khi-dan-huong-demo-v1, shader bao_khi): vfx "bao_khi" (ent = Đan sư, sống 2,82 s, chỉ khi có
## đồng đội được giảm hồi chiêu) → hương đan lục/vàng toả quanh chân. Khung 960×480 demo, chân ở (480,313) trong khung
## (uniform center), Đan sư rộng 201. Chữ "−N giây hồi chiêu" trên từng đồng đội dùng add_fx của trận.
const BK_SHADER := "res://assets/fx/shader/bao_khi.gdshader"


func _bk_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "bao_khi" and not v.get("hid", false):
				live.append(v)
	while _bk.size() < live.size():
		if not ResourceLoader.exists(BK_SHADER):
			return
		var cr := _kv_rect(BK_SHADER)
		(cr.material as ShaderMaterial).set_shader_parameter("center", Vector2(480, 313))
		_bk.append(cr)
	for n in _bk.size():
		var cr: ColorRect = _bk[n]
		cr.visible = n < live.size()
		if not cr.visible:
			continue
		var v = live[n]
		var u = v.get("ent")
		var row: float = float(u.row) if u != null else float(v.get("fr", 1.0))
		var k := 88.0 * sc(row) / 201.0
		cr.size = Vector2(960, 480) * k
		cr.position = Vector2(ux(float(u.pos) if u != null else float(v.from)), gy(row)) - Vector2(480, 313) * k
		(cr.material as ShaderMaterial).set_shader_parameter("age", float(v.max) - float(v.life))


## Hộ Pháp Kim Thân (công pháp Trúc Cơ Thể tu, output/ho-phap-kim-than-demo-v1, shader ho_phap): vfx "ho_phap" (ent = Thể tu,
## sống 0,8 s) mỗi lần mất đủ 10% máu → giảm hồi chiêu. Hai ColorRect cùng shader: (1) vệt sáng chạy dọc thanh hồi chiêu
## tới đầu thanh (tip = phần đã đầy sau khi giảm, _tk_fill) + tia toé ở đầu; (2) vòng vàng loang + đốm bốc lên ở chân.
## Demo: Thể tu rộng 242 px, khung 400×340; thanh bắt đầu x 94, y 57.5; tâm vòng chân (200, 298) cao hơn chân 8 px.
## Thanh trong trận hẹp hơn demo (52·s so với 212 px) nên tip đổi theo bề rộng thanh thật; số "−N" và chớp đỏ là phản ứng nhận đòn sẵn có.
const HPK_SHADER := "res://assets/fx/shader/ho_phap.gdshader"


func _hpk_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "ho_phap" and v.get("ent") != null and not v.get("hid", false) and v.ent.alive:
				live.append(v)
	while _hpk.size() < live.size():
		if not ResourceLoader.exists(HPK_SHADER):
			return
		var bar_r := _kv_rect(HPK_SHADER)
		(bar_r.material as ShaderMaterial).set_shader_parameter("foot_on", 0.0)
		var foot_r := _kv_rect(HPK_SHADER)
		(foot_r.material as ShaderMaterial).set_shader_parameter("bar_on", 0.0)
		_hpk.append([bar_r, foot_r])
	for n in _hpk.size():
		var on := n < live.size()
		for cr in _hpk[n]:
			(cr as ColorRect).visible = on
		if not on:
			continue
		var v = live[n]
		var u = v.ent
		var row: float = float(u.row)
		var s := sc(row)
		var k := 88.0 * s / 242.0
		var age: float = float(v.max) - float(v.life)
		var x := ux(float(u.pos))
		var bar_y: float = gy(row) - 98.0 * s * float(REALM_SCALE[clampi(int(u.u.realm), 0, 2)]) + 6.0 + 1.5
		var bar_w: float = 52.0 * s / k # bề rộng thanh thật, đổi sang px demo
		var fill := maxf(_tk_fill(u), 0.0)
		var bar_r: ColorRect = _hpk[n][0]
		bar_r.size = Vector2(400, 340) * k
		bar_r.position = Vector2(x - 26.0 * s, bar_y) - Vector2(94, 57.5) * k
		var mb: ShaderMaterial = bar_r.material
		mb.set_shader_parameter("age", age)
		mb.set_shader_parameter("tip", 94.0 + bar_w * fill)
		var foot_r: ColorRect = _hpk[n][1]
		foot_r.size = Vector2(400, 340) * k
		foot_r.position = Vector2(x, gy(row) - 8.0 * k) - Vector2(200, 298) * k
		(foot_r.material as ShaderMaterial).set_shader_parameter("age", age)


## Chưởng Tâm Lôi v3 (output/chuong-tam-loi-demo-v3): thường trực — Lôi tu có tk_charge_stacks đang nạp lôi ấn (u.lt_st > 0)
## thì chữ "Lôi ấn ×N" tím nhạt nằm ngay trên thanh máu (demo: cỡ 20, tâm 23 px trên tâm thanh, người rộng 225).
func _ct_stacks() -> void:
	if battle == null:
		return
	_xf(Vector2.ZERO)
	for u in battle.units:
		var n := int(u.get("lt_st", 0))
		if not u.alive or n <= 0 or u.get("fxt", {}).get("tk_charge_stacks", []).is_empty():
			continue
		var row: float = float(u.row)
		var s := sc(row)
		var bar_y: float = gy(row) - 98.0 * s * float(REALM_SCALE[clampi(int(u.u.realm), 0, 2)])
		var fs := maxi(12, roundi(15.0 * s))
		var txt := Txt.t("fx.thunder_stacks", {"n": n})
		var tw := CT_FONT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var tp := Vector2(ux(float(u.pos)) - tw * 0.5, bar_y - 4.0)
		draw_string_outline(CT_FONT, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(3, roundi(fs * 0.26)), Color("20122f"))
		draw_string(CT_FONT, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("ead4ff"))


func _lv_update() -> void:
	var live: Array = [] # [đệ tử, giây từ nhịp gần nhất, giây từ lần né gần nhất, độ hiện]
	var now: float = float(battle.t) if battle != null else 0.0
	if battle != null and PASSIVE_FX:
		var seen := {}
		for u in battle.units:
			if not u.alive:
				continue
			var es: Array = u.get("fxt", {}).get("alone_bonus", [])
			if es.is_empty():
				continue
			var alone := true
			for o in battle.units:
				if o != u and o.alive and battle.dist(o, u) <= float(es[0].r) + 1e-6:
					alone = false
					break
			var key = _rkey(u)
			if not alone:
				continue
			if not _lv_in.has(key):
				_lv_in[key] = now
			seen[key] = true
			var t := 99.0
			var dt := 99.0
			for v in battle.vfx:
				if v.kind == "lang_ba" and v.get("ent") == u:
					var age: float = float(v.max) - float(v.life)
					t = minf(t, age)
					if v.get("dodge", false):
						dt = minf(dt, age)
			live.append([u, t, dt, smoothstep(0.0, 0.2, now - float(_lv_in[key]))])
		for key in _lv_in.keys():
			if not seen.has(key):
				_lv_in.erase(key)
	else:
		_lv_in.clear()
	while _lv.size() < live.size():
		if not ResourceLoader.exists(LV_SHADER) or not ResourceLoader.exists(LV_ECHO):
			return
		var set_: Array = [_kv_rect(LV_SHADER)]
		var esh: Shader = load(LV_ECHO)
		for i in 4:
			var sp := Sprite2D.new()
			sp.region_enabled = true
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			var mt := ShaderMaterial.new()
			mt.shader = esh
			sp.material = mt
			_atk_sh.add_child(sp)
			set_.append(sp)
		_lv.append(set_)
	for n in _lv.size():
		var set_: Array = _lv[n]
		if n >= live.size():
			for c in set_:
				c.visible = false
			continue
		var u = live[n][0]
		var t: float = live[n][1]
		var dt: float = live[n][2]
		var strength: float = live[n][3]
		var row: float = float(u.row)
		var size := 88.0 * sc(row)
		var k := size / 224.0
		var c := Vector2(ux(float(u.pos)), gy(row) - size * 0.5)
		var aura: ColorRect = set_[0]
		aura.visible = t < LV_DUR
		aura.size = Vector2(600, 384) * k
		aura.position = c - Vector2(300, 201) * k
		(aura.material as ShaderMaterial).set_shader_parameter("age", t)
		var an: Dictionary = VK.anim(unit_sprite(u), "idle")
		var evade := dt < LV_DUR
		var ph: float = clock + float(u.u.id if u.has("u") else u.get("id", 0)) * 0.37
		for i in 4:
			var sp: Sprite2D = set_[i + 1]
			var f := clampf((t - 0.048 * i) / 0.81, 0.0, 1.0)
			var side := -1.0 if i % 2 == 0 else 1.0
			var base := (39.0 + 7.0 * sin(clock * 4.0 + i)) if i < 2 else 0.0
			var sweep := sin(PI * pow(f, 0.64))
			var travel := (89.0 - 9.0 * i) if evade else (29.0 - 3.0 * i)
			var op := (0.27 + 0.045 * sin(clock * 5.0 + i)) if i < 2 else 0.0
			var a := strength * (op + (0.23 if evade else 0.12) * sweep)
			sp.visible = not an.is_empty() and a > 0.001
			if not sp.visible:
				continue
			var fr: int = posmod(int(floor(ph * an.fps)) - 2 - 2 * i, an.n)
			sp.texture = an.tex
			sp.region_rect = Rect2((fr % an.cols) * an.w, (fr / an.cols) * an.h, an.w, an.h)
			sp.scale = Vector2.ONE * size / float(an.h)
			sp.position = c + Vector2(side * (base * strength + travel * sweep), -6.0 * sin(clock * 3.0 + i) - 13.0 * sweep) * k
			sp.modulate = Color(1, 1, 1, a)


## Kim Cang Phục Ma Công (output/phuc-ma-demo-v1, shader phuc_ma): vfx "phuc_ma" (ent = Thể tu, r = bán kính đồng môn, sống PM_DUR)
## → dòng khí vàng từ tối đa 3 đồng môn (cùng môn, còn sống, trong r — tính lúc vẽ) chảy về, vòng vàng dưới chân, cột sáng + đốm.
## Demo: ảnh Thể tu cao 224 px, khung 600×384 quanh tâm khung ảnh (300,201); khung nới để chứa đồng môn ở xa.
## v2 (output/phuc-ma-demo-v2): vòng bùng khung cố định (bỏ dòng khí). Dây liên kết đồng môn (bond.gdshader) của gói không dùng
## theo yêu cầu.
const PM_DUR := 1.62
const PM_SHADER := "res://assets/fx/shader/phuc_ma.gdshader"


func _pm_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "phuc_ma" and not v.get("hid", false):
				live.append(v)
	while _pm.size() < live.size():
		if not ResourceLoader.exists(PM_SHADER):
			return
		_pm.append(_kv_rect(PM_SHADER))
	for n in _pm.size():
		var cr: ColorRect = _pm[n]
		if n >= live.size():
			cr.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var u = v.get("ent")
		var pos: float = float(u.pos) if u != null else float(v.from)
		var row: float = float(u.row) if u != null else float(v.get("fr", 1.0))
		var size := 88.0 * sc(row)
		var k := size / 224.0
		var c := Vector2(ux(pos), gy(row) - size * 0.5)
		cr.visible = t >= 0.0 and t < PM_DUR
		cr.size = Vector2(600, 384) * k
		cr.position = c - Vector2(300, 201) * k
		(cr.material as ShaderMaterial).set_shader_parameter("age", t)


const LT_SHADER := "res://assets/fx/shader/long_tuong.gdshader"


## Người che và mã công pháp có mức giảm cao nhất, như PassiveFx.guard_dr.
func _lt_guard(tgt):
	var best = null
	var g := 0.0
	for s in battle.units:
		if s == tgt or not s.alive or float(s.pos) <= float(tgt.pos) + 1e-6:
			continue
		for e in s.get("fxt", {}).get("guard_behind", []):
			if absf(float(s.row) - float(tgt.row)) <= float(e.depth) + 1e-6 and battle.dist(s, tgt) <= float(e.r) + 1e-6 \
					and float(e.pct) > g:
				g = float(e.pct)
				best = [s, e.get("src", "")]
	return best


func _lt_update() -> void:
	var live: Array = [] # [người được che, người che, giây từ lần đỡ đòn gần nhất]
	if battle != null and PASSIVE_FX:
		for u in battle.units:
			if not u.alive:
				continue
			var guard = _lt_guard(u)
			if guard == null:
				continue
			var s = guard[0]
			var age := 99.0
			for v in battle.vfx:
				if v.kind == "long_tuong" and v.get("ent") == u:
					age = minf(age, float(v.max) - float(v.life))
			if guard[1] == "tran.tran_nhan":
				_arrays.guard(s, u, age)
			else:
				live.append([u, s, age])
	while _lt.size() < live.size():
		if not ResourceLoader.exists(LT_SHADER):
			return
		_lt.append(_kv_rect(LT_SHADER))
	for n in _lt.size():
		var cr: ColorRect = _lt[n]
		cr.visible = n < live.size()
		if not cr.visible:
			continue
		var u = live[n][0]
		var s = live[n][1]
		var row: float = float(u.row)
		var size := 88.0 * sc(row)
		var k := size / 220.0
		var c := Vector2(ux(float(u.pos)), gy(row) - size * 0.5)
		var sc_ := Vector2(ux(float(s.pos)), gy(float(s.row)) - 44.0 * sc(float(s.row)))
		cr.size = Vector2(672, 420) * k
		cr.position = c - Vector2(240, 210) * k
		var mt: ShaderMaterial = cr.material
		mt.set_shader_parameter("age", live[n][2])
		mt.set_shader_parameter("phase", clock)
		mt.set_shader_parameter("source", (sc_ - c) / k)


## Độc Kinh (output/doc-kinh-demo-v1, shader doc_kinh): vfx "doc_kinh" (from/fr = chỗ yêu gục, r = bán kính hồi, sống DK_DUR)
## → vòng hồi ngọc trên sàn đúng bán kính + khói độc tím bốc lên. Demo: 1 ô sân = 180 px demo, khung 720×444, chân ở (360,326).
## v2 (output/doc-kinh-demo-v2): shader lúc gục làm lại (khói cuộn + hoa độc); thêm chữ "Độc ×N" + DK_PIPS giọt độc trên thanh
## máu yêu đang có Độc Kinh (N = số lớp e.dk + 1 nếu đang trúng độc thường — độc thường chiếm một chỗ), _dk_stacks.
const DK_DUR := 1.92
const DK_PIPS := 3 # dự phòng; số giọt lấy theo VK.ULTS.doc_kinh.layers
const DK_SHADER := "res://assets/fx/shader/doc_kinh.gdshader"


func _dk_stacks() -> void:
	if battle == null:
		return
	_xf(Vector2.ZERO)
	for e in battle.enemies:
		if not e.alive or e.get("dk", []).is_empty():
			continue
		var n: int = e.dk.size() + (1 if float(e.get("psn_t", 0.0)) > 0.0 else 0)
		var row: float = float(e.row)
		var s := 0.75 * sc(row)
		var sz: float = float(VK.ENEMY[e.type].size) * sc(row) if VK.ENEMY.has(String(e.type)) else 88.0 * sc(row)
		var base := Vector2(ex(float(e.pos)), float(_ebar_y.get(_rkey(e), gy(row) - sz)) - 11.0 * s - 3.0)
		for i in int(VK.ULTS.doc_kinh.get("layers", DK_PIPS)):
			var c := base + Vector2((i - 1) * 27.0 * s, 0.0)
			var pts := PackedVector2Array()
			for j in 32:
				var a := j * TAU / 32.0
				pts.append(c + Vector2(9.0 * cos(a) * (1.0 + 0.46 * sin(a)), 13.0 * sin(a)) * s)
			var lit := i < n
			draw_colored_polygon(pts, Color("c34aff") if lit else Color("261d32"))
			pts.append(pts[0])
			draw_polyline(pts, Color("ffc7ff") if lit else Color("84688d"), maxf(1.0, 2.0 * s), true)
			if lit:
				draw_circle(c + Vector2(-3, 3) * s, 2.6 * s, Color.WHITE)
		var fs := maxi(12, roundi(27.0 * s))
		var txt := Txt.t("fx.poison_stacks", {"n": n})
		var tw := CT_FONT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var tp := base + Vector2(-tw * 0.5, -16.0 * s - 4.0)
		draw_string_outline(CT_FONT, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(3, roundi(fs * 0.26)), Color("281636"))
		draw_string(CT_FONT, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("f6c5ff"))


func _dk_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "doc_kinh" and not v.get("hid", false):
				live.append(v)
	while _dk.size() < live.size():
		if not ResourceLoader.exists(DK_SHADER):
			return
		_dk.append(_kv_rect(DK_SHADER))
	for n in _dk.size():
		var cr: ColorRect = _dk[n]
		if n >= live.size():
			cr.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var k := 76.0 / 180.0 # px sân / px demo (một ô sân)
		cr.visible = t >= 0.0 and t < DK_DUR
		cr.size = Vector2(720, 444) * k
		cr.position = Vector2(ex(float(v.from)), gy(float(v.get("fr", 1.0)))) - Vector2(360, 326) * k
		var mt: ShaderMaterial = cr.material
		mt.set_shader_parameter("age", t)
		mt.set_shader_parameter("radius", float(v.get("r", 1.5)) * 180.0)


const LB_SPLASH := 0.46
const LB_AURA := "res://assets/fx/shader/loi_bao_aura.gdshader"
const LB_BLAST := "res://assets/fx/shader/loi_bao_splash.gdshader"


func _lb_aura() -> void:
	var gs: Array = []
	if battle != null:
		for u in battle.units:
			if not u.alive or String(u.get("ult", "")) != "loi_bao":
				continue
			var age := 99.0
			for v in battle.vfx:
				if v.kind == "loi_bao" and v.get("ent") == u:
					age = minf(age, float(v.max) - float(v.life))
			gs.append([u, age])
	while _lb_au.size() < gs.size():
		if not ResourceLoader.exists(LB_AURA):
			return
		_lb_au.append(_kv_rect(LB_AURA))
	for n in _lb_au.size():
		var cr: ColorRect = _lb_au[n]
		cr.visible = n < gs.size()
		if not cr.visible:
			continue
		var u = gs[n][0]
		var row: float = float(u.row)
		var size := 88.0 * sc(row)
		cr.size = Vector2(460, 460) * size / 206.0
		cr.position = Vector2(ux(float(u.pos)), gy(row) - size * 0.5) - cr.size * 0.5
		var mt: ShaderMaterial = cr.material
		mt.set_shader_parameter("phase", clock + float(u.ord) * 1.7)
		mt.set_shader_parameter("age", gs[n][1])


func _lb_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "loi_bao_hit" and not v.get("hid", false):
				live.append(v)
	while _lb.size() < live.size():
		if not ResourceLoader.exists(LB_BLAST):
			return
		_lb.append(_kv_rect(LB_BLAST))
	for n in _lb.size():
		var blast: ColorRect = _lb[n]
		if n >= live.size():
			blast.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var r: float = float(v.get("r", 1.6))
		var tr: float = float(v.get("tr", 1.0))
		var kb := 76.0 / 146.0 # px sân / px demo (1 đơn vị sân = 146 px demo)
		var ext := Vector2(146.0, 61.3) * r * 2.0 + Vector2(80, 80)
		blast.visible = t >= 0.0 and t < LB_SPLASH
		blast.size = ext * kb
		blast.position = Vector2(ex(float(v.to)), gy(tr)) - blast.size * 0.5
		var mt: ShaderMaterial = blast.material
		mt.set_shader_parameter("age", t)
		mt.set_shader_parameter("radius", r)
		mt.set_shader_parameter("extent", ext)


## Kiếm Vực (output/kiem-vuc-demo-v1, shader kiem_vuc_aura / kiem_vuc_blade): vfx "kiem_vuc" (ent = Kiếm tu, sống KV_DUR)
## → vòng trận ngọc trên sàn đúng tầm + 8 thanh kiếm ngọc xoay quanh người. Demo: ảnh nhân vật rộng 207 px, chân ở tâm,
## vòng bán kính 268,8 px demo = tầm 1,6. Lớp _atk_sh nằm trên nhân vật: kiếm đang ở phía sau người thì làm mờ (KV_BACK).
## v2 (output/kiem-vuc-demo-v2): kiếm xoay gần hơn (bán kính 164), nhỏ hơn (0,73 + 0,08·sâu), độ sáng ×0,65 (KV_BLADE_K);
## thêm ranh giới vực thường trực (kiem_vuc_domain) quanh mỗi Kiếm tu còn sống có thần thông, và dấu kiếm chéo + "+20%"
## (kiem_vuc_mark) trên thanh máu mỗi yêu có e.kv > 0 (_kv_domain).
const KV_DUR := 1.62
const KV_BACK := 0.45
const KV_BLADE_K := 0.65
const KV_DOMAIN := "res://assets/fx/shader/kiem_vuc_domain.gdshader"
const KV_MARK := "res://assets/fx/shader/kiem_vuc_mark.gdshader"
const KV_AURA := "res://assets/fx/shader/kiem_vuc_aura.gdshader"
const KV_BLADE := "res://assets/fx/shader/kiem_vuc_blade.gdshader"


func _kv_rect(path: String) -> ColorRect:
	var cr := ColorRect.new()
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mt := ShaderMaterial.new()
	mt.shader = load(path)
	cr.material = mt
	_atk_sh.add_child(cr)
	return cr


func _kv_domain() -> void:
	var gs: Array = []
	var es: Array = []
	if battle != null:
		for u in battle.units:
			if u.alive and String(u.get("ult", "")) == "kiem_vuc":
				gs.append(u)
		for e in battle.enemies:
			if e.alive and float(e.get("kv", 0.0)) > 0.0:
				es.append(e)
	while _kv_dom.size() < gs.size():
		if not ResourceLoader.exists(KV_DOMAIN):
			return
		_kv_dom.append(_kv_rect(KV_DOMAIN))
	for n in _kv_dom.size():
		var cr: ColorRect = _kv_dom[n]
		cr.visible = n < gs.size()
		if not cr.visible:
			continue
		var u = gs[n]
		var kr := float(u.range) * 76.0 / 268.8
		cr.size = Vector2(600, 220) * kr
		cr.position = Vector2(ux(float(u.pos)), gy(float(u.row))) - cr.size * 0.5
		(cr.material as ShaderMaterial).set_shader_parameter("phase", clock)
	while _kv_mk.size() < es.size():
		if not ResourceLoader.exists(KV_MARK):
			return
		var cr := _kv_rect(KV_MARK)
		var lb := Label.new()
		lb.add_theme_font_override("font", CT_FONT)
		lb.add_theme_color_override("font_color", Color("ffdc78"))
		lb.add_theme_color_override("font_outline_color", Color("112932"))
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cr.add_child(lb)
		_kv_mk.append(cr)
	var txt := "+%d%%" % roundi(float(VK.ULTS.kiem_vuc.amp) * 100.0)
	for n in _kv_mk.size():
		var cr: ColorRect = _kv_mk[n]
		cr.visible = n < es.size()
		if not cr.visible:
			continue
		var e = es[n]
		var row: float = float(e.row)
		var km := 0.42 * sc(row)
		var sz: float = float(VK.ENEMY[e.type].size) * sc(row) if VK.ENEMY.has(String(e.type)) else 88.0 * sc(row)
		var bar_y: float = float(_ebar_y.get(_rkey(e), gy(row) - sz))
		cr.size = Vector2(148, 110) * km
		cr.position = Vector2(ex(float(e.pos)), bar_y - 3.0 + 3.0 * sin(clock * 4.0 + float(e.ord))) - Vector2(74, 66) * km
		(cr.material as ShaderMaterial).set_shader_parameter("phase", clock)
		var lb: Label = cr.get_child(0)
		var fs := maxi(10, roundi(22.0 * km * 1.4))
		lb.text = txt
		lb.add_theme_font_size_override("font_size", fs)
		lb.add_theme_constant_override("outline_size", maxi(3, roundi(fs * 0.27)))
		lb.size = Vector2(148.0 * km + 40.0, fs * 1.6)
		lb.position = Vector2(-20.0, -fs * 1.6 - 2.0 + 10.0 * km) # chữ ngay trên hai kiếm
		lb.material = null


func _kv_update() -> void:
	var live: Array = []
	if battle != null:
		for v in battle.vfx:
			if v.kind == "kiem_vuc" and not v.get("hid", false):
				live.append(v)
	while _kv.size() < live.size():
		if not ResourceLoader.exists(KV_AURA) or not ResourceLoader.exists(KV_BLADE):
			return
		var set_: Array = [_kv_rect(KV_AURA)]
		for i in 8:
			set_.append(_kv_rect(KV_BLADE))
		_kv.append(set_)
	for n in _kv.size():
		var set_: Array = _kv[n]
		if n >= live.size():
			for cr in set_:
				cr.visible = false
			continue
		var v = live[n]
		var t: float = float(v.max) - float(v.life)
		var u = v.get("ent")
		var pos: float = float(u.pos) if u != null else float(v.from)
		var row: float = float(u.row) if u != null else float(v.get("fr", 1.0))
		var rng: float = float(u.range) if u != null and u.has("range") else 1.6
		var ft := Vector2(ux(pos), gy(row))
		var kr := rng * 76.0 / 268.8 # vòng: px sân / px demo theo tầm thật
		var kb := 88.0 * sc(row) / 207.0 # kiếm: theo cỡ người
		var ring: ColorRect = set_[0]
		ring.visible = t >= 0.0 and t < KV_DUR
		ring.size = Vector2(660, 276) * kr
		ring.position = ft - ring.size * 0.5
		(ring.material as ShaderMaterial).set_shader_parameter("age", t)
		for i in 8:
			var bl: ColorRect = set_[i + 1]
			var a := TAU * i / 8.0 + t * 0.86 + 0.46 * smoothstep(0.0, 0.45, t)
			var depth := sin(a)
			var age := t - 0.032 * (i % 4)
			bl.visible = age >= 0.0 and age < 1.48
			if not bl.visible:
				continue
			var r := 164.0 - 78.0 * (1.0 - smoothstep(0.0, 0.29, age)) + 31.0 * smoothstep(1.0, 1.48, age)
			var c := ft + Vector2(r * cos(a), r * 0.32 * depth - 95.0 + 6.0 * sin(5.0 * t + i)) * kb
			bl.size = Vector2(100, 240) * kb
			bl.pivot_offset = bl.size * 0.5
			bl.position = c - bl.pivot_offset
			bl.rotation = 0.22 * cos(a)
			bl.scale = Vector2.ONE * (0.73 + 0.08 * depth)
			var mt: ShaderMaterial = bl.material
			mt.set_shader_parameter("age", age)
			mt.set_shader_parameter("dim", KV_BLADE_K * (1.0 if depth > 0.0 else lerpf(1.0, KV_BACK, smoothstep(0.0, 0.35, -depth))))


# ---------------- HÀM KHAI BÁO TRƯỚC (battle_view.gd ghi đè) ----------------
func gy(_d) -> float:
	return 0.0


func sc(_d) -> float:
	return 1.0


func ey(_d) -> float:
	return 0.0


func ux(_pos: float) -> float:
	return 0.0


func ex(_pos: float) -> float:
	return 0.0


func _xf(_pos: Vector2, _rot := 0.0, _scl := Vector2.ONE) -> void:
	pass


func _rkey(_f) -> String:
	return ""


func _tk_scenes() -> Array:
	return []


func _tk_queued(_e, _skill: String) -> bool:
	return false


func font() -> Font:
	return null


func foot(_c: Vector2, _w: float, _col: Color) -> void:
	pass


func _bell_shards(_feet: Vector2, _k: float, _age: float) -> void:
	pass


func unit_sprite(_u) -> String:
	return ""


func _tk_fill(_u) -> float:
	return -1.0


func _fx_hide_all() -> void:
	pass


func _hl_reset() -> void:
	pass
