// Lục Mạch Quy Nhất (output/luc-mach-quy-nhat-demo-v1/luc-mach.zip, sk_crit_hit.gdshader): đạo cuối dồn đủ 6 đạo vào một yêu
// → vòng nổ lam-vàng, sáu tia nhọn hội tụ, mảnh văng. Khung 460×420 px demo quanh tâm thân yêu (yêu rộng 236). age 0..0,8 s.
shader_type canvas_item;
render_mode blend_add, unshaded;
uniform float age;
float glow(float d,float w){return exp(-abs(d)/w);}
void fragment(){
	vec2 p=(UV-.5)*vec2(460.,420.);
	float t=age;
	float r=length(p);
	float a=atan(p.y,p.x);
	float f=1.-pow(1.-min(1.,t/.52),3.);
	vec3 gold=vec3(1.,.49,.095);
	vec3 ice=vec3(.11,.72,1.);
	vec3 light=vec3(.94,.96,1.);
	float d=r-24.-127.*f;
	float ring=glow(d,2.)+.4*glow(d,10.)+.45*glow(d+12.,1.2);
	vec3 col=(ice+gold*pow(abs(cos(3.*a)),8.))*ring*(1.-smoothstep(.05,.45,t));
	col+=light*glow(r,27.)*exp(-t*10.);
	// Six tapered rays meet on the hit point.
	for(int i=0;i<6;i++){
		float h=float(i)*1.0472-.24;
		vec2 dir=vec2(cos(h),sin(h));
		float x=dot(p,dir);
		float y=dot(p,vec2(-dir.y,dir.x));
		float u=clamp(t/.47,0.,1.);
		float len=120.+61.*sin(3.14159*u);
		float tail=(1.-smoothstep(0.,len,x))*smoothstep(-1.,6.,x);
		float cut=tail*(1.-u);
		col+=cut*(gold*glow(y,12.)+light*glow(y,2.5));
		float shard=abs(y)+abs(x-48.-108.*f)*.115;
		col+=(gold+light*.4)*glow(shard,2.4)*(1.-smoothstep(.17,.57,t));
	}
	for(int j=0;j<28;j++){
		float n=float(j);
		float h=n*2.4;
		vec2 dir=vec2(cos(h),sin(h));
		float u=clamp(t/(.33+.45*fract(n*.61)),0.,1.);
		vec2 q=p-vec2(0.,39.*u*u);
		float x=dot(q,dir)-(76.+108.*fract(n*.37))*(1.-pow(1.-u,3.));
		float y=dot(q,vec2(-dir.y,dir.x));
		col+=mix(ice,gold,mod(n,2.))*glow(x,11.-9.*u)*glow(y,1.35)*sin(3.14159*sqrt(u));
	}
	COLOR=vec4(col*(1.-smoothstep(185.,207.,r)),1.);
}
