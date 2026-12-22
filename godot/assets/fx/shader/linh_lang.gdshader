// Linh lang chạy nước đại. Chân xa, chân gần lệch pha, lưng nhún và đuôi vút theo sải.
shader_type canvas_item;
render_mode unshaded, blend_mix;
uniform float clock_s;
uniform float opacity;
uniform float charge;
uniform int mode;

float bone(vec2 p, vec2 a, vec2 b, float wa, float wb) {
	vec2 ab = b-a;
	float u=clamp(dot(p-a,ab)/max(.0001,dot(ab,ab)),0.,1.);
	return length(p-a-ab*u)-mix(wa,wb,u);
}

float limb(vec2 p, float phase, float side) {
	vec2 hip=vec2(.29*side,-.04);
	vec2 knee=hip+vec2(.135*cos(phase)-side*.075,.265-.07*sin(phase));
	vec2 foot=knee+vec2(.23*cos(phase-.64)+side*.07,.23-.12*sin(phase));
	return min(min(bone(p,hip,knee,.102,.045),bone(p,knee,foot,.052,.026)),
		bone(p,foot,foot+vec2(.083,.012),.039,.022));
}

void fragment() {
	float t=clock_s*13.+float(mode)*1.8;
	vec2 p=(UV-.5)*vec2(2.32,1.64);
	p.y+=.073*cos(t*2.);
	float far_d=min(limb(p,t+1.1,1.),limb(p,t+3.8,-1.));
	float d=min(limb(p,t,1.),limb(p,t+2.7,-1.));
	d=min(d,bone(p,vec2(-.28,-.065),vec2(.26,-.11),.135,.182));
	d=min(d,bone(p,vec2(.31,-.09),vec2(.49,-.327),.18,.137));
	d=min(d,bone(p,vec2(.48,-.34),vec2(.76,-.28),.14,.042));
	d=min(d,bone(p,vec2(.45,-.39),vec2(.334,-.596),.08,.002));
	d=min(d,bone(p,vec2(.56,-.405),vec2(.506,-.57),.06,.002));
	float wind=sin(p.x*8.-t)*.084;
	vec2 q=p;
	q.y+=wind*smoothstep(.27,.8,-p.x);
	d=min(d,bone(q,vec2(-.3,-.08),vec2(-.68,-.235),.092,.116));
	d=min(d,bone(q,vec2(-.68,-.235),vec2(-1.06,-.13),.116,.002));
	for(int i=0;i<3;i++) {
		float h=float(i)*.09;
		d=min(d,bone(p,vec2(.38,-.25+h),vec2(-.045-h,-.45+h+wind*.56),.09,.002));
	}
	float eye=bone(p,vec2(.535,-.36),vec2(.618,-.345),.024,.009);
	float fringe=exp(-40.*abs(d));
	float streak=pow(.5+.5*sin(p.x*17.+p.y*24.-t*2.+wind*6.),3.);
	float fill=1.-smoothstep(-.012,.012,d);
	float mist=exp(-8.*abs(d));
	float far_leg=1.-smoothstep(-.015,.015,far_d);
	vec3 hue=mode>=4 ? vec3(.14,.95,.89) : vec3(1.,.55,.105);
	vec3 col=mix(hue*.25,hue,clamp(fringe*1.7+fill*streak*.54+mist*.3,0.,1.));
	col+=fringe*.49+vec3(1.,1.,.84)*exp(-56.*max(0.,eye));
	float a=fill*.74+fringe*.76+mist*.23+far_leg*.44;
	a*=1.-smoothstep(charge*2.5-1.25,charge*2.5-.86,p.x+.13*streak);
	COLOR=vec4(col,min(1.,a)*opacity);
}
