extends "res://scripts/thien_tran/heaven.gd"

var center := Vector2.ZERO
var top := 0.0
var radius := 0.0
var remaining := 0.0
var aimed := Vector2.ZERO
var strikes: Array = []
var count := 0

const MINT := Color("a0ffed")

func light(_p:Vector2,_w:float,_h:float,_alpha:float):
	pass

func slot(i:int) -> Vector2:
	var side := -1 if i%2==0 else 1
	var a := float(4-i/2)/4.0
	return Vector2(center.x+side*radius*(0.23+a*0.9),top+25+36*(1-a)+3*sin(t*6+i))

func _draw():
	var rise := smoothstep(0,0.09,t)
	var h := center.y-top
	for i in range(count,10):
		var start := slot(i)
		var travel := 0.0
		if i==count:
			travel = pow(clampf(1-remaining/0.20,0,1),2)
		var tip := start+Vector2.DOWN*h*0.32
		var p := start.lerp(aimed-Vector2.DOWN*h*0.32,travel)
		if travel>0:
			var tail := tip.lerp(aimed,travel)
			draw_line(start,tail,Color(MINT,0.35),5,true)
			draw_line(start,tail,Color.WHITE,1.5,true)
		sword(p,0,h*0.32/560*rise)
	var drop := smoothstep(2.45,2.7,t)
	sword(Vector2(center.x,top+30+(h*0.48-30)*drop),0,h*0.52/560*rise,true)
	for hit in strikes:
		var age: float = hit.age
		var pos: Vector2 = hit.pos
		var u := clampf(age/0.36,0,1)
		var alpha := 1-u
		if u<0.45:
			sword(pos-Vector2.DOWN*(1-u*2)*h*0.32,0,(1-u*2)*h*0.32/560)
		draw_set_transform(pos,0,Vector2(1,0.32))
		draw_arc(Vector2.ZERO,5+52*(1-alpha*alpha),0,TAU,48,Color(MINT,alpha),3*alpha,true)
		draw_set_transform(Vector2.ZERO)
		for j in 16:
			var d := Vector2.from_angle(j*2.4)
			var q := pos+d*Vector2(46,13)*u-Vector2.DOWN*(u*alpha*(100+j%5*23))
			draw_line(q,q+Vector2(d.x*5,-8)*alpha,Color(MINT if j%2 else Color.WHITE,alpha),2,true)
			draw_circle(pos+d*Vector2(40,9)*u-Vector2.DOWN*(12*u),2+6*u,Color(0.72,0.63,0.48,alpha*0.45))
		if u<0.35:
			draw_line(pos-Vector2.UP*2,pos+Vector2.UP*60,Color(0.85,1,1,1-u/0.35),5,true)

