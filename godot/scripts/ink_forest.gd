extends RefCounted
## Toạ độ theo bản demo Trúc Lâm 720×297. Dùng chung một texture cho các lớp.
const VK = preload("res://scripts/data.gd")
const SIZE := Vector2(742, 305)
var leaf_points := PackedVector2Array([Vector2.ZERO, Vector2(.27,-.077), Vector2(.52,-.068),
	Vector2(.76,.02), Vector2(1,.17), Vector2(.55,.078), Vector2(.24,.03)])
const INKS := [Color("313923ef"), Color("494c2ae0"), Color("222f22de")]
var painting: Texture2D
var light: GradientTexture2D
## Thác nước: vùng thác trong tranh gốc 2244×926 (px); shader thac_nuoc render vào SubViewport để xen được giữa núi và mây.
const FALL := Rect2(890, 215, 110, 135)
const PAINT_SIZE := Vector2(2244, 926)
var _fall_vp: SubViewport
var _fall_mat: ShaderMaterial


func _prepare(source: Texture2D) -> void:
	# Che hạc tĩnh bằng mảng trời liền kề, chỉ xử lý một lần trên bản sao.
	var image := source.get_image()
	var scale := image.get_width() / 720.0
	var radius := ceili(12 * scale)
	for point in [Vector2(405,41), Vector2(425,32), Vector2(448,24), Vector2(474,14)]:
		var center := Vector2i(point * scale)
		for y in range(-radius, radius + 1):
			for x in range(-radius, radius + 1):
				var weight := 1.0 - smoothstep(7, 12, Vector2(x,y).length() / scale)
				if weight > 0:
					var at := center + Vector2i(x,y)
					var sky := image.get_pixelv(at - Vector2i(roundi(17 * scale),0))
					image.set_pixelv(at, image.get_pixelv(at).lerp(sky, weight))
	if image.has_mipmaps():
		image.generate_mipmaps()
	painting = ImageTexture.create_from_image(image)
	light = GradientTexture2D.new()
	light.gradient = Gradient.new()
	light.gradient.colors = PackedColorArray([Color("ffdf9070"), Color("ffe3a000")])
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(.5,0)
	light.fill_to = Vector2(1,0)


func _fall_tex(c: CanvasItem, t: float) -> Texture2D:
	if _fall_vp == null:
		_fall_vp = SubViewport.new()
		_fall_vp.transparent_bg = true
		_fall_vp.disable_3d = true
		_fall_vp.size = Vector2i(FALL.size)
		_fall_mat = ShaderMaterial.new()
		_fall_mat.shader = preload("res://assets/fx/shader/thac_nuoc.gdshader")
		var lo := FALL.position / PAINT_SIZE
		var sz := FALL.size / PAINT_SIZE
		_fall_mat.set_shader_parameter("painting", painting)
		_fall_mat.set_shader_parameter("region", Vector4(lo.x, lo.y, sz.x, sz.y))
		var cr := ColorRect.new()
		cr.size = FALL.size
		cr.material = _fall_mat
		_fall_vp.add_child(cr)
		c.add_child(_fall_vp)
	_fall_mat.set_shader_parameter("t", t)
	_fall_vp.render_target_update_mode = SubViewport.UPDATE_ONCE # sân không vẽ thì không tốn
	return _fall_vp.get_texture()


# Độ đục ở bốn đỉnh tạo vùng chuyển mềm giữa các lớp có độ dịch khác nhau.
func _strip(c: CanvasItem, origin: Vector2, lo: Vector2, hi: Vector2, alpha: Vector4) -> void:
	var uv := PackedVector2Array([lo, Vector2(hi.x,lo.y), hi, Vector2(lo.x,hi.y)])
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for i in 4:
		points.append(origin + uv[i] * SIZE)
		colors.append(Color(1,1,1,alpha[i]))
	c.draw_primitive(points, colors, uv, painting)


func draw(c: CanvasItem, source: Texture2D, frame: Transform2D, t: float, par: Vector2) -> void:
	if painting == null:
		_prepare(source)
	c.draw_set_transform_matrix(frame)
	var d := par.x
	var h := .7 * par.y + .3 * sin(t * .49)
	var origin := Vector2(-11,-4)
	c.draw_texture_rect(painting, Rect2(origin - Vector2(d,h), SIZE), false)
	var mist := VK.tex(VK.BG_FOREST_MIST)
	if mist:
		for j in 3:
			var x := fposmod(j * 390 + t * 6, 1170) - 350
			c.draw_texture_rect(mist, Rect2(x,19 + 8*j,355,47), false, Color(1,1,1,.45))
	var hills := origin - Vector2(d*3,h*1.6)
	_strip(c,hills,Vector2(0,.13),Vector2(1,.23),Vector4(0,0,1,1))
	_strip(c,hills,Vector2(0,.23),Vector2.ONE,Vector4.ONE)
	c.draw_texture_rect(_fall_tex(c,t), Rect2(hills + FALL.position / PAINT_SIZE * SIZE, FALL.size / PAINT_SIZE * SIZE), false)
	var birds := VK.tex(VK.BG_FOREST_CRANES)
	if birds:
		for i in 4:
			var u := fposmod(t*26 + 487,900) - 40 - i*21
			var v := 32 + i*6 + 10*sin(u*.009) + 2*sin(t*2+i)
			var f := int(t*5.5 + i*1.37) % 4
			c.draw_texture_rect_region(birds, Rect2(u-d*4,v-h,21-i*1.7,16-i*1.3),
				Rect2(128*f,0,128,96), Color(1,1,1,.81-i*.085))
	if mist:
		for i in 5:
			var x := 720 - fposmod(i*241+t*(10+i),1180) - d*4
			c.draw_texture_rect(mist, Rect2(x,70+i*9+3*sin(t*.6+i),455,52), false, Color(1,1,1,.35+.12*sin(t*.62+i)))
	var ground := origin - Vector2(d*5,h*2)
	_strip(c,ground,Vector2(0,.42),Vector2(1,.55),Vector4(0,0,1,1))
	_strip(c,ground,Vector2(0,.55),Vector2.ONE,Vector4.ONE)
	c.draw_texture_rect(light,Rect2(-142,0,580,580),false)
	var edge := origin - Vector2(d*8+sin(t*1.4),h*3)
	_strip(c,edge,Vector2.ZERO,Vector2(.083,1),Vector4.ONE)
	_strip(c,edge,Vector2(.083,0),Vector2(.19,1),Vector4(1,0,0,1))
	_strip(c,edge,Vector2(.82,0),Vector2(.926,1),Vector4(0,1,1,0))
	_strip(c,edge,Vector2(.926,0),Vector2.ONE,Vector4.ONE)
	for i in 52:
		var a := fposmod(i*137+9*t,770)-25
		var b := fposmod(i*79+260-t*5,310)
		c.draw_circle(Vector2(a+7*sin(t+i)-d*9,b),.45+i%3*.24,Color(1,.97,.76,.42+.38*sin(t*2+i)))
	for i in 16:
		var z := i%4+1
		var p := fposmod(t*(.042+.009*z)+i*.618,1)
		var pos := Vector2(i*241%840-110+160*p+22*sin(p*11+i)-d*z*4,p*333-20+5*sin(t+i))
		_leaf(c,frame,pos,t*1.5+i,3+z*2.6,Color("96612ac4") if i%2 else Color("555b2ebd"),1.6*cos(t*2+i))
	for side in [-1,1]:
		var k := 1 if side == -1 else 4
		var top := Vector2((-32 if side == -1 else 745)-d*19,(-5 if side == -1 else 5)-h*7)
		var branch := frame * Transform2D(0,Vector2(-side,1),0,top).rotated_local(.035*sin(t*1.4+k))
		c.draw_set_transform_matrix(branch)
		c.draw_polyline(PackedVector2Array([Vector2(-8,0),Vector2(20,-1),Vector2(46,3),Vector2(69,12),Vector2(90,23)]),Color("333b28"),1.2,true)
		for j in 4:
			for i in 5:
				var angle := -.72+i*.52+.16*sin(j*8+i)+.09*sin(2*t+j+k+i*.4)
				_leaf(c,branch,Vector2(15+j*23,j*j*2),angle,26+13*sin(i*7+j*34),INKS[i%3])
		var foot := Vector2((-12 if side == -1 else 732)-d*17,286-h*6)
		var grass := frame * Transform2D(0,Vector2(-side,1),0,foot)
		for j in 19:
			var angle := -1.66+.084*j+.18*sin(j*3)+.07*sin(t*1.8+j*.3)
			_leaf(c,grass,Vector2(j*3,0),angle,65-j*2+14*sin(j*4),Color("303b29dd") if j%2 else Color("555734cb"))


func _leaf(c: CanvasItem, frame: Transform2D, pos: Vector2, angle: float, width: float, color: Color, tilt := 1.0) -> void:
	c.draw_set_transform_matrix(frame * Transform2D(angle,Vector2(width,width*tilt),0,pos))
	c.draw_colored_polygon(leaf_points,color)

