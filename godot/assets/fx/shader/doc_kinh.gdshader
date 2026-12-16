// Độc Kinh v2 (output/doc-kinh-demo-v2/doc-kinh-v2.zip, sk_bloom.gdshader): yêu còn Độc Kinh gục → vòng hồi ngọc (radius px
// demo, nén dọc 1/3) + khói độc tím cuộn lên + tia, đốm + hoa độc. Khung 720×444 px demo, chân yêu ở (360,326); 1 ô sân =
// 180 px demo. age 0..1,92 s.
shader_type canvas_item;
render_mode unshaded, blend_add;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float age;
uniform float radius = 270.;
float glow(float d,float w){return exp(-abs(d)/w);}
float hash(vec2 p){return fract(sin(dot(p,vec2(41.3,289.1)))*43758.545);}
float noise(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
	vec2 p=UV*vec2(720.,444.)-vec2(360.,326.);
	float t=age;
	vec3 jade=vec3(.19,1.,.57);
	vec3 violet=vec3(.63,.17,1.);
	float rise=smoothstep(0.,.36,t);
	vec2 ground=p*vec2(1.,3.);
	float r=length(ground);
	float a=atan(ground.y,ground.x);
	float d=r-radius*(.12+.88*rise);
	float wave=sin(a*4.+t*9.)*5.+sin(a*9.-t*12.)*2.;
	float ring=glow(d,3.)+.38*glow(d,13.)+.6*glow(d+14.+wave,2.);
	vec3 col=jade*ring*(1.-smoothstep(.33,.96,t))*(.7+.3*cos(5.*a-8.*t));
	col+=jade*glow(r-180.*rise,42.)*.23*(1.-smoothstep(.3,.87,t));
	// Curl the poison plume upward from the fallen enemy.
	vec2 q=p+vec2(0.,48.+84.*t);
	float w=42.+84.*rise;
	vec2 uv=q/vec2(w,56.+47.*rise);
	uv.x+=.15*sin(uv.y*4.+t*6.);
	vec2 z=p*.018+vec2(0.,2.1*t);
	float n=noise(z+noise(z*2.+t)*1.5)*.7+.3*noise(z*3.7);
	float edge=length(uv)+.92*(n-.5);
	float fog=(1.-smoothstep(.44,1.36,edge))*(1.-smoothstep(.43,1.65,t));
	col+=.52*violet*fog*(.24+.96*n+.8*glow(edge-.79,.08));
	col+=vec3(.95,.72,1.)*glow(length(q),39.)*exp(-t*7.);
	for(int i=0;i<7;i++){
		float k=float(i);
		float f=clamp((t-.025*k)*1.7,0.,1.);
		float h=(k-3.)*.404;
		vec2 axis=vec2(sin(h),-cos(h));
		vec2 v=p+vec2(0.,29.);
		float x=dot(v,axis);
		float y=dot(v,vec2(-axis.y,axis.x));
		float tip=(145.+55.*sin(k*8.))*sqrt(f);
		float bend=y-19.*sin(x*.033+t*5.+k)*smoothstep(0.,97.,x);
		float streak=glow(bend,2.+4.*f)*smoothstep(0.,45.,x)*(1.-smoothstep(tip,tip+15.,x));
		col+=mix(violet,jade,mod(k,2.))*streak*(1.-f)*1.5;
	}
	for(int i=0;i<26;i++){
		float k=float(i);
		float seed=fract(k*.618);
		float f=clamp((t-.3*fract(k*.31))/(.75+.78*seed),0.,1.);
		vec2 b=p-vec2(sin(k*7.)*(24.+175.*sqrt(f))+13.*sin(t*6.+k),-24.-f*(82.+182.*fract(k*.2718)));
		float size=2.+7.*fract(k*.37);
		float rim=glow(length(b)-size,1.25)+glow(length(b+size*.38),2.);
		col+=mix(jade,violet,step(.55,seed))*rim*sin(f*3.14159);
	}
		vec2 flower=p+vec2(0.,63.);
	float angle=atan(flower.y,flower.x);
	float size=smoothstep(0.,.34,t);
	float fade=size*(1.-smoothstep(.54,1.23,t));
	for(int j=0;j<2;j++){
		float k=float(j);
		float b=mod(angle+.3927+k*.3927+t*.16, .785398)-.392699;
		float len=length(flower);
		vec2 petal=vec2(len*cos(b)-(61.-k*19.)*size,abs(len*sin(b))+(54.-k*16.)*size);
		float d=length(petal)-(77.-k*22.)*size;
		col+=fade*(vec3(.86,.22,1.)*(glow(d,6.)+.17*step(d,0.))+vec3(1.,.68,.91)*glow(d,1.22));
	}
	COLOR=vec4(col*(1.-smoothstep(1.58,1.92,t)),1.);
	COLOR.rgb *= vk_fx_k; // hoà cộng: giảm sáng
}


