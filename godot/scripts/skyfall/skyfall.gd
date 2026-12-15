extends Node2D

signal impact
const HIT := 0.72
const END := 2.1
const JADE := Color("33f7cf")
const GOLD := Color("ffbf55")
const LIGHT := Color("ffffdd")
const DARK := Color("09364b")
@export var looping := false
var time := 0.0

func _process(delta: float) -> void:
	var previous := time
	time += delta
	if previous < HIT and time >= HIT:
		impact.emit()
	if time >= END:
		if looping:
			time = fmod(time, END)
		else:
			queue_free()
	queue_redraw()

func beam(a: Vector2, b: Vector2, width: float, color: Color) -> void:
	for k in [5, 3, 2]:
		draw_line(a,b,Color(color,color.a*0.17/k),width*k,true)
	draw_line(a,b,color,width,true)

func gem(p: Vector2, w: float, h: float, color: Color) -> void:
	if w < 0.1 or h < 0.1: return
	draw_colored_polygon([p+Vector2.UP*h,p+Vector2.RIGHT*w,p+Vector2.DOWN*h,p+Vector2.LEFT*w],color)

func ring(radius: float, color: Color, width: float) -> void:
	draw_arc(Vector2.ZERO,radius,0,TAU,128,color,width,true)

func sword() -> void:
	beam(Vector2.ZERO,Vector2(0,-355),36,Color(JADE,0.46))
	draw_rect(Rect2(-7,-420,14,94),DARK)
	for s in [-1,1]:
		beam(Vector2(6*s,-411),Vector2(6*s,-334),2,GOLD)
		var edge := Vector2(23*s,-298)
		var tip := Vector2(17*s,-63)
		draw_colored_polygon([Vector2.ZERO,tip,edge,Vector2(0,-332)],Color("117d91") if s<0 else Color("7dffde"))
		beam(Vector2.ZERO,tip,3,LIGHT)
		beam(tip,edge,3,LIGHT)
		var wing := PackedVector2Array([Vector2(0,-312),Vector2(41*s,-324),Vector2(90*s,-370),Vector2(69*s,-321),Vector2(22*s,-294),Vector2(0,-249),Vector2(0,-312)])
		draw_colored_polygon(wing,DARK)
		draw_polyline(wing,GOLD,3,true)
		beam(Vector2(19*s,-309),Vector2(60*s,-334),3,LIGHT)
	for i in 7:
		draw_line(Vector2(-6,-401+i*10),Vector2(6,-394+i*10),GOLD,3)
	gem(Vector2(0,-420),13,27,GOLD)
	gem(Vector2(0,-420),7,17,DARK)
	gem(Vector2(0,-167),7,132,DARK)
	for i in 6:
		gem(Vector2(0,-225+i*24),3,9,LIGHT)
	gem(Vector2(0,-317),25,54,GOLD)
	gem(Vector2(0,-317),20,45,DARK)
	gem(Vector2(0,-317),11,28,JADE)
	gem(Vector2(0,-317),5,20,LIGHT)

func _draw() -> void:
	var t := time-HIT
	var charge := smoothstep(0,0.42,time)
	var fade := 1.0-smoothstep(0.35,1.32,t)
	var burst := exp(-maxf(0,t)*5)
	var fall := pow(clampf(1+t/0.29,0,1),3)
	var floor_scale := Vector2(1,0.38)
	draw_set_transform(Vector2.ZERO,0,floor_scale)
	var r := 154*charge+40*fall
	if r<1: return
	draw_circle(Vector2.ZERO,r,Color(DARK,0.55*fade))
	for offset in [0,6,34,86]:
		ring(r+offset*charge,Color(JADE,fade*charge*0.8),2)
	for i in 48:
		var a := TAU*i/48+time*0.36
		var v := Vector2.from_angle(a)
		draw_line(v*(r+10),v*(r+(29 if i%3==0 else 18)),Color(GOLD,fade*charge),3)
		if i%6==0:
			draw_line(v*r,Vector2.from_angle(a+TAU*3/8)*r,Color(JADE,fade*charge*0.6),2)
			draw_arc(Vector2.ZERO,r+76*charge,a,a+0.58,24,Color(GOLD,fade*charge),4,true)
	if t>=0:
		for i in 3:
			var wave := t-i*0.085
			if wave>0:
				ring(35+410*(1-exp(-wave*4)),Color(GOLD if i==1 else JADE,exp(-wave*4)),9-i*3)
	draw_set_transform(Vector2.ZERO)
	for i in 34:
		var x := sin(i*71.4)*180
		var y := fmod(time*260+i*77,470)
		var p := Vector2(x,-y+cos(i*71.4)*58)
		draw_line(p,p+Vector2.UP*(10+i%6*9),Color(JADE,charge*fade*(1-y/470)*0.78),1+i%2)
	var power := smoothstep(-0.32,-0.02,t)*burst
	beam(Vector2.ZERO,Vector2.UP*760,94,Color(JADE,power*0.45))
	beam(Vector2.ZERO,Vector2.UP*760,15,Color(LIGHT,power))
	draw_set_transform(Vector2(0, -670*(1-fall)+14*fall),0,Vector2(1-smoothstep(0.69,1.26,t)*0.999,1))
	if t<1.26: sword()
	draw_set_transform(Vector2.ZERO)
	if t<0: return
	for i in 92:
		var v := Vector2.from_angle(i*2.4)
		var speed := 120+(i*179)%550
		var flight := 0.38+(i%11)*0.083
		var u := t/flight
		if u>=0.98: continue
		var p := v*floor_scale*speed*t+Vector2.UP*speed*t*(1-u)
		var c := Color(GOLD if i%3 else JADE,1-u*u)
		if i%4==0:
			gem(p,6*(1-u),11*(1-u),c)
		else:
			beam(p,p-(v*floor_scale+Vector2.UP*(1-2*u))*speed*0.08*(1-u),2,c)
	gem(Vector2.ZERO,460*burst,9*burst,Color(LIGHT,burst))
	gem(Vector2.ZERO,16*burst,295*burst,Color(LIGHT,burst))
	for i in 16:
		draw_circle(Vector2.ZERO,(18+i*10)*burst,Color(LIGHT,burst*0.16))
