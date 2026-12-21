extends RefCounted
## Trận pháp V2. Một viewport trong suốt cho tất cả mặt trận dưới chân.
## Phản ứng trên người dùng chung lớp shader chiến đấu, không vẽ dây nối.
const FLOOR := preload("res://assets/fx/shader/tran_phap.gdshader")
const RESPONSE := preload("res://assets/fx/shader/tran_dap.gdshader")
const MODES := {"tran.phong_an":0, "tran.cam_lo":2, "tran.huyen_mon":4,
	"thien_can":6, "dia_phuc":7, "sinh_mon":8, "tran.ho_phu":9, "tran.dinh_an":10,
	"tran.lien_hoan":11, "tran.sinh_khi":12, "tran.tran_nhan":13, "tran.phuc_hy":14, "kiem.dai_canh":15}
const TINT := ["ff913b","bb7aff","3ef4ad","43f7da","809aff","ff6766","ffca54","ff9848","72ff9a",
	"ffcd62","e491ff","69caff","51edd6","68beff","ff963d","ffb334","ffce54"]
## Mặt đất (2026-12-19): khung mặt trận rộng gấp EXT lần vòng để ánh lan ra cát (shader tran_phap: rãnh khắc, nứt, ánh tràn).
const EXT := 1.45
## Trận tắt để lại vết khắc cháy trên đất, mờ hết sau SCAR_T giây.
const SCAR_T := 3.0
## Người / yêu đứng trong trận nhuộm màu trận: modulate × (1 + LIT × màu × độ gần tâm), xem light_at.
const LIT := 0.28
## Chế độ có cột ấn dựng đứng ở vành (_detail) / có phi kiếm lơ lửng quanh vành (cảnh Đại Canh, tk_scene).
const PILLAR_MODES := [0, 1, 4, 5, 7]
const SWORD_MODES := [15, 16]
var vp: SubViewport
var seals: Array[ColorRect] = []
var lights: Array[ColorRect] = []
var guards := []
var ornaments := []
var marks := []
var pools := [] # [tâm, nửa trục, độ sáng, màu] của mỗi mặt trận trên đất khung này (light_at)
var scars := [] # [mode, tâm, bán kính, giây tắt, màu] trận vừa tắt (vết cháy)
var live := {} # mã vfx → [mode, tâm, bán kính] khung trước, để biết trận nào vừa tắt
var _b = null
var _next_id := 0
var count := 0
var lit := 0

func begin() -> void:
	guards.clear()
	ornaments.clear()
	marks.clear()
	pools.clear()
	count = 0
	lit = 0


## Ánh trận ở điểm p (toạ độ sân) khung này: Color cộng thêm (đã nhân LIT), đen = ngoài mọi trận.
func light_at(p: Vector2) -> Color:
	var acc := Color(0, 0, 0, 0)
	for pl in pools:
		var s: Vector2 = pl[1]
		if s.x <= 0.0 or s.y <= 0.0:
			continue
		var c: Vector2 = pl[0]
		var d := ((p - c) / s).length()
		var k: float = float(pl[2]) * (1.0 - smoothstep(0.55, 1.15, d))
		if k > 0.0:
			acc += Color(pl[3]) * k * LIT
	return acc

func guard(src, target, age: float) -> void:
	guards.append([src, target, age])

func _rect(pool: Array[ColorRect], index: int, parent: Node, shader: Shader) -> ColorRect:
	if index == pool.size():
		var cr := ColorRect.new()
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = shader
		cr.material = mat
		parent.add_child(cr)
		pool.append(cr)
	pool[index].visible = true
	return pool[index]

func _feet(view, e) -> Vector2:
	var al: float = view._alpha
	var pos := lerpf(float(e.prev_pos),float(e.pos),al)
	var row := lerpf(float(e.prev_row),float(e.row),al)
	var at: Vector2 = view._tk_place(e, Vector2(pos,row))
	return Vector2(view.xp(at.x),view.gy(at.y))

func _seal(view, mode: int, center: Vector2, radius: float, age: float, power: float, overhead := false, scar := 0.0) -> void:
	if radius <= 0.0 or power <= 0.001 or count >= 12:
		return
	if vp == null:
		vp = SubViewport.new()
		vp.transparent_bg = true
		vp.disable_3d = true
		vp.size = Vector2i(view.W,view.H)
		view.add_child(vp)
	var rect := _rect(seals,count,vp,FLOOR)
	count += 1
	var span := Vector2(76,32)*radius
	if not overhead:
		# Chiếu vòng nằm trên đất theo phối cảnh nền. 54 px là bước hàng
		# của mô phỏng, dùng trực tiếp sẽ khiến mặt trận dựng đứng.
		var wrap = view.get_parent()
		var bottom: float = view.H
		if wrap is Control and wrap.clip_contents and wrap.size.y > 0.0:
			var edge: float = (wrap.size.y-view.position.y)/view.scale.y
			bottom = minf(bottom,(edge-view._cam.origin.y)/view._cam.y.y)
		var near_y := bottom-6.0
		var far_y: float = view.HORIZON_Y+4.0
		# Giữ bề ngang, thu chiều sâu trước khi dịch nhẹ tâm vào trong sân.
		var room := minf(center.y-far_y,near_y-center.y)
		var half_h := minf(span.y/0.88,maxf(room,span.x*0.30))
		half_h = minf(half_h,maxf(0.0,(near_y-far_y)*0.5))
		span.y = half_h*0.88
		center.y = clampf(center.y,far_y+half_h,near_y-half_h)
	var ext := 1.0 if overhead else EXT
	rect.size = span*(2.0/0.88)*ext
	rect.position = center-rect.size*0.5
	var color := Color(TINT[mode])
	var mat: ShaderMaterial = rect.material
	mat.set_shader_parameter("mode",mode)
	mat.set_shader_parameter("age",age)
	mat.set_shader_parameter("tint",color)
	mat.set_shader_parameter("ext",ext)
	mat.set_shader_parameter("ground",0.0 if overhead else 1.0)
	mat.set_shader_parameter("scar",scar)
	# Chỉ ấn Trận Nhãn thường trực cần giảm độ đậm.
	mat.set_shader_parameter("strength",power*(0.30 if mode == MODES["tran.tran_nhan"] else 0.62))
	if not overhead and scar <= 0.0:
		ornaments.append([mode,center,span,age,power,color])
		pools.append([center,span,power*(0.4 if mode == MODES["tran.tran_nhan"] else 1.0),color])

func _response(view, mode: int, e, age: float, power: float) -> void:
	if not e.alive or power <= 0.001 or lit >= 32:
		return
	var p := _feet(view,e)
	var k: float = view.sc(e.row)*0.59
	var hue := Color(TINT[mode])
	var family := 2
	if mode in [6,9,13]:
		family = 0
	elif mode in [2,3,8,12]:
		family = 1
		power *= 0.61+0.36*exp(-fposmod(age,0.5)*7.0)
		if mode == 3 and not e.is_unit:
			hue = Color("ff5375")
			family = 3
			age = fposmod(age,0.5)
			power *= 0.55*(1.0-age*2.0)
	elif mode in [11,14]:
		family = 3
		power *= 0.69*(1.0-smoothstep(0.15,0.68,age))
	elif mode == 7 and e.boss and age >= 0.4:
		return
	elif mode in [0,1,4,5]:
		power *= 0.46
	var cr := _rect(lights,lit,view._atk_sh,RESPONSE)
	lit += 1
	cr.size = Vector2(200 if family==3 else 168,180)*k
	cr.position = p+view._shake_off-Vector2(0,54)*k-cr.size*0.5
	var mat: ShaderMaterial = cr.material
	mat.set_shader_parameter("age",age)
	mat.set_shader_parameter("family",family)
	mat.set_shader_parameter("tint",hue)
	mat.set_shader_parameter("strength",power)
	if mode in [4,5,8,10,12]:
		marks.append([mode,p,k,hue,power,age])

func floor_pass(view) -> void:
	var b = view.battle
	var dim: float = view._fx_k
	if b != _b: # trận mới: bỏ vết cháy của trận trước
		_b = b
		scars.clear()
		live.clear()
	var now := {}
	for v in b.vfx:
		if not v.has("array_id") or v.get("hid",false):
			continue
		var mode: int = MODES[v.array_id] + int(v.get("upgraded",false))
		var age := float(v.max)-float(v.life)-float(v.get("delay_fx",0.0))
		if age < -0.0001:
			continue
		var t := float(v.get("rt",age))
		var power := dim*smoothstep(0.0,minf(0.32,v.max*0.4),v.life)
		var center := Vector2(view.xp(v.to),view.gy(v.tr))
		if mode in [9,10,11,12] and v.anchor.alive:
			center = _feet(view,v.anchor)
		var radius := float(v.floor_r)
		var opening := smoothstep(0.0,0.14 if v.has("rt") else 0.15,t)
		# Ấn đơn mục tiêu: tầng trên nằm trong khoảng trời, tầng dưới bám chân.
		# Đây là cỡ hình, không thay đổi phạm vi tác động của công pháp.
		if mode in [9,10,11]:
			opening = smoothstep(0.0,0.08,t)
			radius = [1.06,0.96,0.84][mode-9]
			var crown := Vector2(center.x,maxf(view.sky_y()+9.0,center.y-152.0))
			var glow := power*opening
			if mode == MODES["tran.lien_hoan"]:
				# Mỗi đích kế tiếp cách 0,28 giây. Giữ dư âm ở chân khi ấn trên cao tắt.
				glow *= 1.0-smoothstep(0.20,0.28,t)
			if glow > 0.001:
				_seal(view,mode,crown,radius*(0.6+0.4*opening),t,glow,true)
				ornaments.append([mode,crown,center-crown,t,glow,Color(TINT[mode])])
		_seal(view,mode,center,radius*(0.33+0.67*opening),t,power*opening)
		if not v.has("_tf_id"): # mã chỉ để vẽ (nhận ra trận vừa tắt)
			_next_id += 1
			v._tf_id = _next_id
		now[v._tf_id] = [mode,center,radius]
		if mode>=15:
			continue
		if mode<4 or mode==12:
			var pool: Array = b.enemies if mode<2 else b.units
			var origin: Dictionary = v.anchor if mode==12 else {"pos":v.to,"row":v.tr}
			for e in pool:
				if mode==12 and e.sect!=v.anchor.sect:
					continue
				if e.alive and b.dist(e,origin) <= radius+0.000001:
					_response(view,mode,e,t,power*opening)
			if mode==3:
				for e in b.enemies:
					if e.alive and Vector2(e.pos-v.to,e.row-v.tr).length() <= radius+0.000001:
						_response(view,mode,e,t,power*opening)
		else:
			for e in v.targets:
				_response(view,mode,e,t,power*opening)
	var seen := {}
	for g in guards:
		var src = g[0]
		var flash := exp(-float(g[2])*5.0)
		if not seen.has(src.ord):
			_seal(view,13,_feet(view,src),0.7,b.t,dim)
			seen[src.ord] = true
		_response(view,13,g[1],b.t,dim*(0.27+flash*0.73))
	# Trận vừa tắt (khung trước còn, khung này không) để lại vết khắc cháy, mờ dần SCAR_T giây.
	for id in live:
		if not now.has(id):
			var o: Array = live[id]
			scars.append([o[0],o[1],o[2],float(view.clock),Color(TINT[o[0]])])
	live = now
	var keep := []
	for sc in scars:
		var f := 1.0-(float(view.clock)-float(sc[3]))/SCAR_T
		if f <= 0.0:
			continue
		keep.append(sc)
		_seal(view,sc[0],sc[1],sc[2],SCAR_T,dim,false,f*f*(3.0-2.0*f))
	scars = keep
	for i in range(lit,lights.size()):
		lights[i].visible = false
	for i in range(count,seals.size()):
		seals[i].visible = false
	if count > 0:
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		view._xf(Vector2.ZERO)
		view.draw_texture(vp.get_texture(),Vector2.ZERO)
	_ground_contact(view)


## Chỗ vật dựng chạm đất (lớp sàn, dưới nhân vật): bóng + quầng ánh ở chân 8 cột ấn; vũng sáng dưới 8 phi kiếm Đại Canh.
func _ground_contact(view) -> void:
	for o in ornaments:
		var mode: int = o[0]
		var center: Vector2 = o[1]
		var span: Vector2 = o[2]
		var t: float = o[3]
		var power: float = o[4]
		var col: Color = o[5]
		if mode in PILLAR_MODES:
			var big := mode in [4,5]
			for i in 8:
				var a := i*PI/4+.3927
				var foot := center+Vector2(cos(a),sin(a))*span*.94
				view.foot(foot+Vector2(0,1),36.0 if big else 24.0,Color(col.lightened(0.2),0.42*power))
				view.foot(foot,20.0 if big else 12.0,Color(0.06,0.04,0.02,0.75*power))
		elif mode in SWORD_MODES:
			# góc kiếm như tk_scene._s_dai_canh (rt = 0 lúc giây 0,48 của cảnh, kiếm xoay từ giây 0,95)
			var k := power*smoothstep(0.45,0.85,t)
			if k <= 0.01:
				continue
			for i in 8:
				var an := i*TAU/8.0+(t-0.47)*2.2
				var p := center+Vector2(span.x*0.87*cos(an),span.y*0.84*sin(an))
				view.foot(p,46.0,Color(col.lightened(0.3),0.38*k))
				view.foot(p,16.0,Color(Color("fff3c0"),0.45*k))
	view._xf(Vector2.ZERO)

func top_pass(view) -> void:
	for args in ornaments:
		_detail(view,args[0],args[1],args[2],args[3],args[4],args[5])
	for mark in marks:
		var p: Vector2 = mark[1]
		var hue: Color = mark[3]
		var k: float = mark[2]
		var power: float = mark[4]
		if mark[0] in [8,12]:
			var f := fposmod(float(mark[5])*1.1,1.0)
			view._xf(p+Vector2(44,-52-52*f)*k,0.,Vector2.ONE*k)
			var c := Color(hue.lightened(.28),power*sin(PI*f))
			if mark[0]==12:
				for j in 2:
					var pt=Vector2(0,j*8)
					view.draw_polyline(PackedVector2Array([pt+Vector2(-7,4),pt-Vector2(0,2),pt+Vector2(7,4)]),c,2.,true)
			else:
				view.draw_line(Vector2(-7,0),Vector2(7,0),c,3.)
				view.draw_line(Vector2(0,-7),Vector2(0,7),c,3.)
		else:
			view._xf(p+Vector2(48,-90)*k,PI*.25,Vector2.ONE*k)
			view.draw_rect(Rect2(-10,-10,20,20),Color(hue.darkened(.68),power))
			view.draw_rect(Rect2(-10,-10,20,20),Color(hue,power),false,2.,true)
			view.draw_circle(Vector2.ZERO,4.,Color(Color.WHEAT,power))
	view._xf(Vector2.ZERO)

func _detail(o,mode:int,center:Vector2,span:Vector2,t:float,power:float,col:Color) -> void:
	if mode in [9,10,11]:
		for j in 14:
			var f := fposmod(t*1.65+j*0.618,1.0)
			var x := sin(j*2.4+t)*43.0
			var pt := center+Vector2(x,18.0+f*maxf(12.0,span.y-68.0))
			o.draw_line(pt,pt+Vector2(0,8),Color(col.lightened(0.45),power*sin(PI*f)),1.4,true)
		return
	if t < 0.9:
		# Trận mở: cát ở vành bị hất lên rồi rơi xuống, bụi loang ra ngoài.
		o._xf(Vector2.ZERO)
		var sand := Color("c9ab78")
		for j in 36:
			var a := j*2.399+0.3
			var f := clampf((t-0.025*fposmod(j*0.37,1.0)*4.0)/0.75,0.0,1.0)
			if f <= 0.0 or f >= 1.0:
				continue
			var dir := Vector2(cos(a),sin(a))
			var p0 := center+dir*span*0.9
			var h := (30.0+22.0*fposmod(j*0.61,1.0))*(4.0*f*(1.0-f))
			var p := p0+dir*span*0.22*f-Vector2(0,h)
			var s := 1.6+1.4*fposmod(j*0.83,1.0)
			o.draw_circle(p,s,Color(sand.darkened(0.25*fposmod(j*0.29,1.0)),power*(1.0-f)))
		for j in 10:
			var a := j*TAU/10.0+0.2
			var f := clampf(t/0.9,0.0,1.0)
			var p := center+Vector2(cos(a),sin(a))*span*(0.95+0.25*f)
			o._xf(p,0.0,Vector2(1.0,0.45))
			o.draw_circle(Vector2.ZERO,10.0+16.0*f,Color(sand,0.22*power*(1.0-f)))
		o._xf(Vector2.ZERO)
	if mode in [0,1,4,5,7]:
		for i in 8:
			var a=i*PI/4+.3927
			var foot=center+Vector2(cos(a),sin(a))*span*.94
			var rise=.63*power*((96.+6.*sin(t*2.+i)) if mode in [4,5] else 50.+9.*sin(t*3.+i))
			var top=foot-Vector2(0,rise)
			var gold=Color(Color("ffe3a1"),power)
			var tint=Color(col,power*.88)
			var dark=Color(col.darkened(.79),power*.73)
			var w := 8.0
			if mode in [4,5]:
				o.draw_colored_polygon(PackedVector2Array([top+Vector2(-w,0),top+Vector2(w,0),foot+Vector2(w,0),foot+Vector2(-w,0)]),dark)
				for j in [-1,1]:
					o.draw_line(foot+Vector2(w*j,0),top+Vector2(w*j,0),tint,2.,true)
					o.draw_line(foot+Vector2((w-4)*j,-5),top+Vector2((w-4)*j,0),Color(col,power*.53),1.,true)
					var base=foot+Vector2(0,-6)
					o.draw_line(base,base+Vector2((w+4)*j,0),gold,1.7,true)
					o.draw_polyline(PackedVector2Array([top+Vector2(0,-10),top+Vector2(w*j,-2),top+Vector2((w+9)*j,-5),top+Vector2((w+3)*j,2),top+Vector2(0,2)]),gold,1.4,true)
				o.draw_line(top+Vector2(0,4),foot-Vector2(0,5),Color(col,power*.6),1.,true)
				for j in 3:
					o.draw_line(top+Vector2(-5,44+j*6),top+Vector2(5,40+j*6),gold,1.,true)
			o._xf(top+Vector2(0,12),0.,Vector2.ONE*.63)
			var outline=PackedVector2Array([Vector2(0,-16),Vector2(w,0),Vector2(0,16),Vector2(-w,0),Vector2(0,-16)])
			o.draw_colored_polygon(outline.slice(0,4),dark)
			o.draw_polyline(outline,gold,1.2,true)
			o.draw_polyline(outline*Transform2D(0.,Vector2(1.65,1.45),0.,Vector2.ZERO),tint,1.6,true)
			o.draw_circle(Vector2.ZERO,2.7,gold)
			o._xf(Vector2.ZERO)
	if mode in [0,1,2,3,6,8,12,14]:
		for j in 48:
			var a=j*2.4
			var f=fposmod(t*(.92 if mode in [2,3] else .65)+j*.618,1.)
			var p=center+Vector2(cos(a),sin(a))*span*(.25+.7*fposmod(j*.37,1.))
			var v=Vector2(0,-90.)
			if mode==1: v=center-p
			if mode in [2,3]: v=Vector2(-14,110); p.y-=110
			if mode==14: v=(p-center)*.64
			p+=v*f
			o.draw_line(p,p+v*.052,Color(col.lightened(.45),sin(PI*f)*power),2.,true)
