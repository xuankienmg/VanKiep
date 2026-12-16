// Cửu Thiên Lôi Ngục (output/cuu-thien-loi-nguc-demo-v1, effect.gdshader): mỗi nhịp sét nối — victim=false: ấn sét trên
// đầu Lôi phù sư + vòng sét quanh người; victim=true: sét giáng dọc thân yêu bị đánh + vòng sàn. Khung 204×274 px demo
// quanh tâm hình (người rộng 186, sói rộng 151). age 0..0,68 s.
shader_type canvas_item;
render_mode unshaded,blend_add;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float age;
float g(float x,float w){return exp(-abs(x)/w);}
uniform bool victim;
uniform float seed;
float hash(float x){return fract(sin(x*63.8)*5163.74);}
float noise(float x){return mix(hash(floor(x)),hash(floor(x)+1.),fract(x))-.5;}
float arc(float x,float k){return noise(x*.022+k)*35.+noise(x*.066+k)*17.+noise(x*.21+k)*7.;}
vec3 bolt(float d){return vec3(.41,.15,1.)*g(d,14.)+vec3(.31,.62,1.)*g(d,4.)+vec3(.93,.96,1.)*g(d,1.6);}
void fragment(){
	vec2 p=(UV-.5)*vec2(204.,274.);
	float t=age;
	float k=seed+floor(t*22.)*7.;
	float fade=1.-smoothstep(.12,.62,t);
	vec3 c=vec3(0.);
	if(victim){
		float y=p.y+129.;
		float gate=smoothstep(0.,26.,y)*(1.-smoothstep(160.,203.,y));
		float d=p.x-arc(y,k)*1.24;
		c=gate*(bolt(d)+.51*bolt((p.x-arc(y,k+21.)-.26*p.y)*1.6));
		float r=length((p-vec2(0.,46.))*vec2(1.,3.));
		c+=vec3(.65,.44,1.)*g(r-77.*smoothstep(0.,.26,t),4.);
		c+=vec3(.72,.62,1.)*g(length(p),26.)*exp(-t*9.);
	}else{
		vec2 q=p+vec2(0,98);
		float r=length(q);
		float a=atan(q.y,q.x);
		float seal=r-26.-2.*sin(a*9.+k);
		c=bolt(seal*1.7)*.83;
		float rune=max(abs(q.x+.46*q.y+sign(q.y)*4.)-2.,abs(q.y)-18.);
		c+=vec3(1.,.86,.4)*g(max(rune,0.),1.4);
		c+=vec3(.42,.19,1.)*g(length(p*vec2(1.,.77))-75.-6.*sin(13.*atan(p.y,p.x)+k),3.)*.78;
	}
	COLOR=vec4(c*fade*(1.-smoothstep(125.,137.,abs(p.y))),1.);
	COLOR.rgb *= vk_fx_k; // hoà cộng: giảm sáng
}
