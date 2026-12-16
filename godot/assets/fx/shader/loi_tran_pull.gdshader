// Lôi Trận Hấp Dẫn (Hoá Lôi Trận, output/loi-tran-hap-dan-demo-v1/loi-tran.zip, sk_chain_bolt.gdshader): tia sét kéo từ tay Lôi tu
// tới yêu bị kéo về tâm trận. Khung (reach+120)×148 px demo, gốc tia ở (60,74), xoay theo hướng tia. age 0..0,43 s.
shader_type canvas_item;
render_mode unshaded, blend_add;
uniform float age;
uniform float reach;
uniform float seed;
float hash(float n){return fract(sin(n*63.65)*43758.545);}
float noise(float x){
	return mix(hash(floor(x)),hash(floor(x)+1.),fract(x))-.5;
}
float arc(float x,float s){
	return noise(x*.029+s)*28.+noise(x*.067+s)*15.+noise(x*.19+s)*6.;
}
float glow(float d,float w){return exp(-abs(d)/w);}
void fragment(){
	vec2 p=UV*vec2(reach+120.,148.)-vec2(60.,74.);
	float t=age;
	float k=seed+floor(t*23.)*7.;
	float u=clamp(p.x/reach,0.,1.);
	float gate=smoothstep(-2.,2.,p.x)*(1.-smoothstep(reach-2.,reach+2.,p.x));
	float amp=smoothstep(0.,.08,min(u,1.-u));
	float d=p.y-amp*arc(p.x,k);
	float fork=p.y-amp*(arc(p.x,k+42.)+sin(u*13.+k)*16.);
	vec3 cyan=vec3(.055,.66,1.);
	vec3 light=vec3(.76,.96,1.);
	vec3 col=cyan*(glow(d,9.)+.62*glow(fork,3.))+light*(glow(d,1.36)+.46*glow(fork,.87));
	col*=gate*(.64+.36*hash(k)+glow(u-t*4.,.08));
	float r=length(p-vec2(reach,0.));
	float a=atan(p.y,p.x-reach);
	float ring=r-39.+19.*smoothstep(0.,.35,t)+3.*sin(a*6.+k);
	col+=cyan*(glow(r,20.)+glow(ring,3.))+light*glow(ring,1.);
	col+=cyan*glow(length(p),11.);
	COLOR=vec4(col*(1.-smoothstep(.16,.43,t)),1.);
}
