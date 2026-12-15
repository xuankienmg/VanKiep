extends Node2D
@export var looping := false
var in_battle := false
var t := 0.0
const SUN := Color("fffba2")
const INK := Color("102823")
const JADE := Color("57966c")
const C := Vector2(720,111)
var halo := GradientTexture2D.new()

func _ready():
	halo.gradient = Gradient.new()
	halo.gradient.offsets = PackedFloat32Array([0,0.24,0.6,1])
	halo.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,0.7,0.62),Color(1,1,0.44,0.14),Color(1,1,0.4,0)])
	halo.width = 256
	halo.height = 256
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2.ONE*0.5
	halo.fill_to = Vector2(1,0.5)

func _process(dt:float):
	t += dt
	if t>=3:
		if not looping:
			queue_free()
			return
		t -= 3
	if has_node("Sky"):
		$Sky.material.set_shader_parameter("age",t)
	queue_redraw()

func light(p:Vector2,w:float,h:float,alpha:float):
	var size := Vector2(w,h)
	draw_texture_rect(halo,Rect2(p-size/2,size),false,Color(1,1,0.79,alpha))

func sword(p:Vector2,angle:float,k:float,hero:=false):
	draw_set_transform(p,angle,Vector2.ONE*k)
	light(Vector2(0,338),240 if hero else 132,610,0.94 if hero else 0.45)
	var glint := 0.5+0.5*sin(t*4+p.x)
	var end := Color.WHITE if hero else SUN
	for s in [-1,1]:
		var edge := Color("83c989") if s<0 else Color("2c684e")
		var a := Vector2(s*23,34)
		var b := Vector2(s*28,399)
		var tip := Vector2(0,560)
		draw_polygon([Vector2(0,20),a,b,tip],[INK,edge,edge.lerp(end,0.87 if hero else 0.24),end])
		draw_polygon([a,b,tip,Vector2(s*22,396),Vector2(s*18,34)],[INK,SUN,end,SUN,JADE])
		draw_polyline([a,b,tip],Color(SUN,0.86) if s<0 or hero else INK,1.8,true)
		draw_polygon([Vector2(0,19),Vector2(s*9,-4),Vector2(s*21,18),Vector2(s*31,26),a,Vector2(0,46)],[JADE,INK,JADE,SUN,JADE,INK])
		draw_polyline([Vector2(0,41),Vector2(s*24,33),Vector2(s*31,26)],INK,2,true)
	draw_line(Vector2(0,44),Vector2(0,485),Color(SUN,0.37+glint*0.4),2,true)
	for j in 4:
		var y := 64+j*43
		draw_polyline([Vector2(0,y),Vector2(5,y+10),Vector2(0,y+29),Vector2(-5,y+10),Vector2(0,y)],SUN,1.7,true)
	draw_rect(Rect2(-9,-72,18,73),INK)
	for j in 8:
		draw_line(Vector2(-8,-66+j*8),Vector2(8,-60+j*8),Color("68815a"),3,true)
	for y in [-71,-61,-15]:
		draw_line(Vector2(-11,y),Vector2(11,y),Color("d1b668"),4,true)
	draw_circle(Vector2(0,-76),12,INK)
	draw_arc(Vector2(0,-76),12,PI,TAU,18,SUN,2,true)
	for s in [-1,1]:
		var wing := PackedVector2Array([Vector2(0,-17),Vector2(s*34,-10),Vector2(s*53,4),Vector2(s*48,15),Vector2(s*31,8),Vector2(0,12)])
		draw_polygon(wing,[JADE,JADE,SUN,INK,INK,INK])
		draw_polyline(wing,INK,3,true)
		draw_polyline([Vector2(0,-12),Vector2(s*31,-6),Vector2(s*46,4)],SUN,2,true)
	draw_circle(Vector2.ZERO,13,INK)
	draw_arc(Vector2.ZERO,11,0,TAU,24,SUN,2,true)
	draw_circle(Vector2(-2,-3),6,JADE)
	if hero:
		light(Vector2(0,360),111,415,1)
		draw_polygon([Vector2(-22,220),Vector2(22,220),Vector2(24,394),Vector2(0,552),Vector2(-24,394)],[Color(1,1,1,0),Color(1,1,1,0),Color.WHITE,SUN,Color.WHITE])
	draw_set_transform(Vector2.ZERO)

func _draw():
	var f := 0.05+0.95*smoothstep(0,0.36,t)
	var beat := pow(1-fmod(t,0.3)/0.3,4)
	light(C,1030*f,455*f,0.65)
	var tilt := 0.255 if in_battle else 0.388
	draw_set_transform(C,0,Vector2(1,tilt)*f)
	for r in [121,133,228,236,308,315,375,383]:
		draw_arc(Vector2.ZERO,r,0,TAU,160,Color(SUN,0.14),18,true)
		draw_arc(Vector2.ZERO,r,0,TAU,160,SUN,4,true)
	for i in 64:
		var a := i*TAU/64+t*0.28
		var v := Vector2.from_angle(a)
		var n := v.orthogonal()
		var p := v*345
		draw_polyline([p-16*v-9*n,p+14*v,p-11*v+10*n,p-3*v],SUN,3,true)
		if i%2==0:
			draw_line(p-16*n,p+14*n,SUN,3,true)
		if i%8==0:
			draw_line(v*308,Vector2.from_angle(a+PI*0.75)*308,SUN,3,true)
			for j in 3:
				draw_line(v*(253+j*19)-n*34,v*(253+j*19)+n*34,SUN,8,true)
	draw_set_transform(Vector2.ZERO)
	light(C,420,168,1)
	for i in 20:
		var a := i*TAU/20-t*0.42
		var v := Vector2.from_angle(a)*Vector2(1,tilt)
		sword(C+v*(169+25*(i%2))*f,v.angle()-PI/2,(0.24+0.12*(i%2))*v.length()*f)
	for i in (15 if in_battle else 46):
		var x := sin(i*132.76)*680
		var u := fmod(i*0.618+t*(0.43+0.11*(i%6)),1)
		var p := C+Vector2(x*(0.34+u),u*990-140)
		draw_line(p,p-Vector2(x*0.08,78),Color(SUN,0.25),1,true)
		sword(p,-x*0.0008,0.068+0.025*(i%5))
	for s in [-1,1]:
		for i in (4 if in_battle else 7):
			var a := i/3.0 if in_battle else i/6.0
			var x := (135+392*a) if in_battle else 94+590*a
			var y := 570-455*a+sin(t*3+i*17+s)*29
			if in_battle:
				y = 388-240*a+sin(t*3+i*17+s)*18
				sword(Vector2(720+s*x,y-340*(1-f)+265*smoothstep(2.36,2.91,t)),-s*(0.08+0.31*a),0.38+a*0.46)
				continue
			sword(Vector2(720+s*x,y-500*(1-f)+340*smoothstep(2.36,2.91,t)),-s*(0.05+0.52*a),0.29+a*0.62)
	var fall := smoothstep(0.08,0.81,t)
	var y := 175-742*(1-fall)+13*sin(4*t)+405*smoothstep(2.41,2.77,t)
	light(Vector2(720,453),405,910,0.63*fall+0.12*beat)
	sword(Vector2(720,y),0,1.035,true)
	for i in (35 if in_battle else 110):
		var p := Vector2(fmod(i*197.3,1440),fmod(76*i+t*259,810))
		light(p,7+i%9,17+i%17,0.74)
	if in_battle: return
	if t>2.52:
		light(Vector2(720,793),2600,1950,smoothstep(2.52,2.9,t))
	draw_rect(Rect2(0,0,1440,810),Color(Color("101321"),maxf(1-smoothstep(0,0.19,t),smoothstep(2.81,3,t))))

