// Tụ Linh Phản Sát (Hoá Tụ Linh, output/tu-linh-phan-sat-demo-v1/tu-linh.zip, sk_bloom.gdshader): trận hút máu yêu đứng trong trận
// → hai lớp cánh hoa đỏ xoáy vào, chớp đỏ, hạt máu. Khung 360×356 px demo quanh tâm thân yêu (yêu rộng 220). age 0..0,77 s.
shader_type canvas_item;
render_mode blend_add, unshaded;
uniform float age;
float glow(float d,float w){return exp(-abs(d)/w);}
void fragment(){
	vec2 p=(UV-.5)*vec2(360.,356.);
	float r=length(p);
	float t=age;
	float a=atan(p.y,p.x);
	float f=smoothstep(.04,.54,t);
	float gate=smoothstep(0.,.05,t)*(1.-smoothstep(.37,.6,t));
	vec3 red=vec3(1.,.035,.095);
	vec3 coral=vec3(1.,.45,.23);
	vec3 col=red*glow(r-98.+78.*f,19.)*.64;
	// Two inward-turning whorls. Each pointed petal folds into the target.
	for(int i=0;i<2;i++){
		float k=float(i);
		float phase=a+.69*f+k*.3927+.13*sin(r*.036+t*8.);
		float b=mod(phase+.392699,.785398)-.392699;
		float x=r*cos(b)-(87.-62.*f)*(1.-.26*k);
		float y=r*sin(b);
		float w=1.-.61*f-.21*k;
		float d=length(vec2(x,abs(y)+34.*w))-54.*w;
		float edge=glow(d,1.65)+.44*glow(d,6.);
		col+=(red*(edge+.22*step(d,0.))+coral*glow(d,.86))*(1.-.43*k);
	}
	col*=gate;
	float burst=glow(t-.42,.087);
	col+=burst*(coral*glow(r,22.)+red*glow(p.y,2.3)*glow(p.x,84.));
	for(int i=0;i<21;i++){
		float n=float(i);
		float u=clamp((t-.15*fract(n*.79))/.59,0.,1.);
		float h=n*2.4+u*.75;
		vec2 q=p-vec2(cos(h),sin(h))*(130.-103.*u)+vec2(0.,97.*u*u);
		float d=length(q*vec2(1.,.62));
		col+=(red*glow(d,5.)+coral*glow(d,1.9))*sin(u*3.14159);
	}
	COLOR=vec4(col,1.);
}
