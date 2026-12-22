// Nhuyễn Cân Thực Cốt (Hoá Nhuyễn Cân, output/nhuyen-can-thuc-cot-demo-v1/nhuyen-can.zip, sk_exec_spark.gdshader): dấu "dễ vỡ"
// trên yêu nhận thêm sát thương — nổ tia hồng tím lúc đánh dấu, rồi viên kim cương tím nứt trên đầu + vòng chân tím.
// Khung 326×374 px demo, tâm thân yêu ở (163,210) (yêu rộng 199). life = thời hạn dấu (demo 5 s): mờ ở 0,28 s cuối.
shader_type canvas_item;
render_mode unshaded;
uniform float age;
uniform float life = 5.;
uniform float gem_dy = 0.; // hạ viên ấn xuống (px demo), để không che thanh máu boss
uniform vec3 main_col = vec3(.65,.13,1.);
uniform vec3 hot_col = vec3(1.,.42,.84);
uniform vec3 dark_col = vec3(.18,.025,.32);
float glow(float d,float w){return exp(-abs(d)/w);}
float seg(vec2 p,vec2 a,vec2 b){
	vec2 v=b-a;
	return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));
}
void fragment(){
	float t=age;
	vec2 p=UV*vec2(326.,374.)-vec2(163.,210.);
	float r=length(p);
	float a=atan(p.y,p.x);
	float f=1.-pow(1.-min(1.,t/.64),3.);
	vec3 violet=main_col;
	vec3 pink=hot_col;
	vec3 white=vec3(1.,.92,.78);
	float ring=glow(r-25.-95.*f+3.*sin(a*9.+t*12.),2.);
	vec3 spark=violet*(ring*.74+.38*glow(r-58.,21.))+pink*.65*glow(r,29.)*exp(-t*8.);
	for(int i=0;i<19;i++){
		float n=float(i);
		float h=n*2.4;
		vec2 dir=vec2(cos(h),sin(h));
		float u=clamp(t/(.29+.48*fract(n*.37)),0.,1.);
		float x=dot(p,dir)-(49.+77.*fract(n*.73))*(1.-pow(1.-u,3.));
		float y=dot(p,vec2(-dir.y,dir.x));
		spark+=(pink+white*.68)*glow(abs(y)+abs(x)*.13,1.6)*sin(3.14159*sqrt(u));
	}
	spark*=1.-smoothstep(.21,.8,t);
	vec2 foot=(p-vec2(0.,70.))*vec2(1.,3.9);
	float pulse=.7+.22*sin(t*5.);
	spark+=violet*pulse*glow(length(foot)-79.+5.*sin(atan(foot.y,foot.x)*5.+t*3.),4.);
	float size=.74+.52*exp(-t*3.);
	vec2 q=(p+vec2(0.,97.-gem_dy+3.*sin(4.*t)))/size;
	float gap=3.+5.*glow(t-.23,.12);
	float cut=min(seg(q,vec2(7,-36),vec2(-5,2)),seg(q,vec2(-5,2),vec2(5,-2)));
	cut=min(cut,seg(q,vec2(5,-2),vec2(-7,36)));
	float diamond=abs(q.x)+.8*abs(q.y)-24.;
	float shape=max(diamond,gap-cut);
	float body=1.-smoothstep(-.7,.7,shape);
	vec3 gem=mix(dark_col,violet,.65+.3*sin(q.y*.1+t*4.));
	vec3 col=spark+gem*body+pink*glow(shape,2.1)+white*glow(shape,.86);
	float chevron=abs(q.y-45.+abs(q.x)*.57);
	col+=pink*glow(chevron,1.8)*(1.-smoothstep(10.,22.,abs(q.x)));
	float alpha=max(body,max(col.r,max(col.g,col.b)));
	COLOR=vec4(col/max(.001,alpha),min(1.,alpha)*(1.-smoothstep(life-.28,life,t)));
}

