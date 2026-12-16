// Bạo Khí Đan Hương (output/bao-khi-dan-huong-demo-v1, effect.gdshader): Đan sư dùng tuyệt kĩ → hương đan lục/vàng toả
// ra quanh chân, gợn khói, đốm vàng bay lên. Khung 960×480 px demo, center = chân Đan sư (Đan sư rộng 201). age 0..2,82 s.
shader_type canvas_item;
render_mode unshaded,blend_add;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float age;
float g(float x,float w){return exp(-abs(x)/w);}
uniform vec2 center;
float hash(vec2 p){return fract(sin(dot(p,vec2(41.7,73.91)))*25743.75);}
float noise(vec2 p){
	vec2 a=floor(p),b=fract(p);
	b=b*b*(3.-2.*b);
	return mix(mix(hash(a),hash(a+vec2(1,0)),b.x),mix(hash(a+vec2(0,1)),hash(a+1.),b.x),b.y);
}
void fragment(){
	vec2 p=UV*vec2(960.,480.)-center;
	float t=age;
	float front=310.*(1.-pow(1.-min(t/.78,1.),3.));
	float r=length(p*vec2(1.,2.7));
	float a=atan(p.y*2.7,p.x);
	vec2 q=p*.017+vec2(0.,t*1.15);
	float n=noise(q+noise(q*1.9+t)*1.8)*.65+noise(q*3.7)*.25+noise(q*8.)*.1;
	vec3 mint=vec3(.04,.96,.65);
	vec3 gold=vec3(1.,.59,.14);
	float mist=length(vec2(p.x,(p.y+44.*t+25.)*2.25));
	float haze=(1.-smoothstep(front*.54,front+32.,mist+98.*(n-.5)))*smoothstep(0.,.35,t);
	vec3 c=mix(mint,gold,n*n)*haze*(.12+.44*n+.09*g(n-.52,.055));
	c+=mint*.36*g(r-front+55.*(n-.5),34.)*(1.-smoothstep(.9,2.1,t));
	for(int i=0;i<3;i++){
		float k=float(i);
		float line=p.y+20.+k*23.+38.*sin(.034*p.x+t*2.7+k)+17.*t+84.*(n-.5);
		c+=mix(mint,gold,k*.42)*g(line,5.+k*2.)*haze*.23;
	}
	for(int i=0;i<24;i++){
		float k=float(i);
		float u=fract(k*.618+t*.52);
		vec2 z=p-vec2(sin(k*9.)*.93*front+9.*sin(t*5.+k),42.-u*198.);
		c+=gold*g(z.x,1.55)*g(z.y,3.)*sin(u*3.14159)*smoothstep(0.,.46,t);
	}
	COLOR=vec4(c*(1.-smoothstep(72.,106.,p.y))*(1.-smoothstep(1.26,2.8,t)),1.);
	COLOR.rgb *= vk_fx_k; // hoà cộng: giảm sáng
}


