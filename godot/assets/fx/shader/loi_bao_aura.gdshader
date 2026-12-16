// Lôi Bạo Thể v2 (output/loi-bao-the-demo-v2/loi-bao-the-v2.zip, sk_aura.gdshader): hào quang sét tím thường trực quanh Lôi tu
// có thần thông Lôi Bạo Thể. Khung 460×460 px demo quanh tâm khung ảnh (ảnh rộng 206). phase = đồng hồ chạy liên tục;
// age = giây từ lần bùng gần nhất (nhịp 4 s): 0..1,32 sáng mạnh + tia toả, sau đó còn nền ~0,4.
shader_type canvas_item;
render_mode unshaded, blend_add;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float age;
uniform float phase;
float hash(float n){return fract(sin(n*78.233)*4375.54);}
float noise(float x){
	float i=floor(x);
	return mix(hash(i),hash(i+1.),fract(x))-.5;
}
float arc(float x,float seed){
	return 28.*noise(x*.045+seed)+13.*noise(x*.107+seed)+5.*noise(x*.27+seed);
}
float glow(float x,float w){return exp(-abs(x)/w);}
vec3 charge(float d){
	return vec3(.31,.095,1.)*glow(d,12.)+vec3(.37,.48,1.)*glow(d,3.1)+vec3(1.,.95,1.)*glow(d,1.06);
}
void fragment(){
	float t=phase;
	vec2 p=(UV-.5)*460.;
	float r=length(p);
	float a=atan(p.y,p.x);
	float tick=floor(t*18.);
	float open=smoothstep(0.,.14,t);
	float fade=.40+.09*sin(t*7.)+.48*(1.-smoothstep(.38,1.32,age));
	float radius=81.+30.*open+8.*sin(15.*t);
	vec3 col=vec3(.26,.045,.76)*glow(r-radius,24.)*(.5+.3*cos(5.*a-13.*t));
	// Interrupted arcs wrap the silhouette, with independent travelling crests.
	for(int i=0;i<3;i++){
		float k=float(i);
		float b=mod(a+3.14+2.094*k+t*(1.9+k*.43),6.28318)-3.14;
		float x=b*radius;
		float y=r-radius-13.*sin(b*3.+k*5.+t*7.);
		float seed=71.*k+tick*11.;
		float d=y-arc(x,seed);
		float gate=(1.-smoothstep(.45,1.32,abs(b)))*(.72+.28*hash(seed));
		col+=charge(d)*gate;
		float fork=y-arc(0.,seed)-x*.46-arc(x,seed+4.)*.64;
		col+=charge(fork)*smoothstep(-4.,5.,x)*(1.-smoothstep(31.,105.,x))*.65;
	}
	// Radial forks and sparks separate as the aura breaks.
	float sector=floor((a+3.14159)*2.54648);
	float angle=(sector+.5)*.392699-3.14159;
	vec2 dir=vec2(cos(angle),sin(angle));
	float x=dot(p,dir);
	float y=dot(p,vec2(-dir.y,dir.x));
	float seed=hash(sector+7.);
	float reach=120.+(38.+seed*49.)*open;
	float mask=smoothstep(85.,120.,x)*(1.-smoothstep(reach-24.,reach,x));
	col+=charge(y-.75*arc(x,sector+tick*8.))*mask*(1.-smoothstep(.12,.59,age))*(.5+seed*.5);
	float f=fract(t*1.64+seed);
	col+=vec3(.68,.51,1.)*glow(y-8.*sin(sector),1.2)*glow(x-106.-98.*f,8.)*sin(f*3.14159);
	col+=vec3(.52,.35,1.)*glow(r-92.-age*320.,2.4)*(1.-smoothstep(.06,.37,age));
	COLOR=vec4(col*fade*(1.-smoothstep(203.,226.,r)),1.);
	COLOR.rgb *= vk_fx_k; // hoà cộng: giảm sáng
}

