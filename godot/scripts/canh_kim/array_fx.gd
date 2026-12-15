extends Node2D

@export var looping := false
var t := 0.0
const GOLD := Color("ffbf51")
const HOT := Color("fff6bc")
const INK := Color("102823")
const JADE := Color("57966c")
const PATINA := Color("184533")
const EDGE := Color("fffba2")

func _process(dt: float):
	t += dt
	if t >= 3:
		if not looping:
			queue_free()
			return
		t -= 3
	queue_redraw()

func glow(a: Vector2,b: Vector2,w: float,c: Color):
	for k in [12,6,3]:
		draw_line(a,b,Color(GOLD,c.a*0.48/k),w*k,true)
	draw_line(a,b,c,w,true)

func metal(points: PackedVector2Array, colors: PackedColorArray):
	draw_polygon(points,colors)

func blade(phase: float):
	var shine := 0.5+0.5*cos(phase)
	var steel := Color("2c684e").lerp(Color("83c989"),shine)
	var shadow := INK.lerp(JADE,1-shine)
	glow(Vector2(0,-256),Vector2.ZERO,8,Color(JADE,0.65))
	for side in [-1,1]:
		var s := float(side)
		var base := Vector2(14*s,-258)
		var neck := Vector2(10*s,-46)
		var face := steel if side<0 else shadow
		metal([Vector2.ZERO,neck,base,Vector2(0,-258)],[EDGE,face,face.lightened(0.35),face.darkened(0.35)])
		metal([Vector2.ZERO,neck,base,Vector2(18*s,-258),Vector2(13*s,-46)],[Color("dbffaf"),Color("dbffaf"),steel,Color("dbffaf"),EDGE])
		draw_line(Vector2(4*s,-244),Vector2(2*s,-87),Color("10282366"),1.6,true)
		draw_line(Vector2(17*s,-258),Vector2(12*s,-46),EDGE,1.3,true)
	draw_line(Vector2.ZERO,Vector2(0,-256),Color("dbffaf"),1.5,true)
	for i in 4:
		var y := -230+i*17
		draw_polyline([Vector2(-4,y),Vector2(0,y+6),Vector2(4,y),Vector2(0,y-6),Vector2(-4,y)],PATINA,1.5,true)
	draw_rect(Rect2(-9,-352,18,87),INK)
	for i in 10:
		var y := -344+i*8
		draw_polyline([Vector2(-8,y-4),Vector2(1,y+1),Vector2(8,y-4)],Color("68815a"),3,true)
		draw_line(Vector2(-6,y-4),Vector2(0,y),JADE,1,true)
	for y in [-353,-346,-281,-273,-253]:
		metal([Vector2(-12,y),Vector2(12,y),Vector2(12,y+6),Vector2(-12,y+6)],[EDGE,JADE,PATINA,JADE])
	for s in [-1,1]:
		var guard := PackedVector2Array([Vector2(0,-281),Vector2(31*s,-270),Vector2(59*s,-286),Vector2(51*s,-264),Vector2(26*s,-255),Vector2(0,-242)])
		metal(guard,[PATINA,JADE,EDGE,PATINA,JADE,PATINA])
		draw_polyline(guard,EDGE,1.6,true)
		draw_polyline([Vector2(9*s,-260),Vector2(30*s,-264),Vector2(49*s,-273)],INK,3,true)
	for y in [-361,-264]:
		var r := 14 if y==-361 else 19
		draw_circle(Vector2(0,y),r,PATINA)
		draw_arc(Vector2(0,y),r,0,TAU,32,EDGE,2,true)
		draw_circle(Vector2(0,y),r*0.7,INK)
		draw_circle(Vector2(0,y),r*0.5,Color("83c989"))
		draw_circle(Vector2(-3,y-3),3,EDGE)

func _draw():
	var f := smoothstep(0,0.32,t)*(1-smoothstep(2.66,3,t))
	if f<0.001: return
	var u := fmod(t,0.3)/0.3
	var hit := pow(1-u,4)
	var flat := Vector2(1,0.49)
	draw_set_transform(Vector2.ZERO,0,flat)
	for r in [104,112,199,206,264,273,310]:
		draw_arc(Vector2.ZERO,r*f,0,TAU,160,Color(GOLD,f*0.76),2,true)
	draw_arc(Vector2.ZERO,110+230*u,0,TAU,128,Color(HOT,f*(1-u)),4,true)
	for i in 100:
		var a := TAU*i/100+t*0.54
		var v := Vector2.from_angle(a)
		draw_line(v*214*f,v*(252 if i%5==0 else 229)*f,Color(GOLD,f),3)
		if i%10==0:
			draw_line(v*199*f,Vector2.from_angle(a+TAU*0.3)*199*f,Color(GOLD,f*0.65),2,true)
			draw_arc(Vector2.ZERO,296*f,a,a+0.48,30,Color(HOT,f),5,true)
	draw_set_transform(Vector2.ZERO)
	for i in 85:
		var p := Vector2(sin(i*77.1)*350,-fmod(i*61+t*132,550)+130)
		draw_line(p,p+Vector2.UP*(3+i%8),Color(GOLD,f*(0.4+0.34*sin(i+t*6))),2)
	for layer in 2:
		for i in 10:
			var a := TAU*i/10+t*0.54
			var v := Vector2.from_angle(a)
			if (v.y>0)!=(layer==1): continue
			var p := v*flat*275*f
			p.y -= 36+12*sin(i+t*5)+410*(1-f)
			var size := (0.55+0.1*v.y)*f
			draw_set_transform(p,v.x*0.62,Vector2(size*1.28,size))
			blade(t*6+i)
		draw_set_transform(Vector2.ZERO)
		if layer==0:
			glow(Vector2.ZERO,Vector2.UP*680,23,Color(GOLD,f*(0.46+hit*0.4)))
			draw_set_transform(Vector2.UP*(620*(1-smoothstep(0.12,0.6,t))+15*sin(t*4)),0,Vector2.ONE*1.31*f)
			blade(t*5)
			draw_set_transform(Vector2.ZERO)
	var direction := Vector2.from_angle(floor(t/0.3)*2.4+0.4)
	var cut := direction*310
	var mid := Vector2.UP*42
	glow(mid-cut,mid+cut,4,Color(HOT,f*hit))
	for i in 32:
		var v := Vector2.from_angle(2.4*i)
		var p := v*(22+u*(90+i%8*24))
		glow(p,p+v*26,2,Color(HOT,f*(1-u)))


