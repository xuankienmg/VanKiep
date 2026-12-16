// Chưởng Tâm Lôi (output/chuong-tam-loi-demo-v1/chuong-tam-loi.zip, seal_flash.gdshader): lôi ấn dồn vào tuyệt kĩ → cánh sét tím
// + tia sét vàng hai bên chữ "Lôi ấn ×N". Khung 456×122 px demo quanh tâm chữ; gap = nửa rộng chữ + lề (px demo). age 0..1,25 s.
shader_type canvas_item;
render_mode blend_add, unshaded;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float age;
uniform float gap;
float glow(float d,float w){return exp(-abs(d)/w);}
float hash(float x){return fract(sin(x*61.53)*1321.65);}
float noise(float x){return mix(hash(floor(x)),hash(floor(x)+1.),fract(x))-.5;}
void fragment(){
	vec2 p=(UV-.5)*vec2(456.,122.);
	float t=age;
	float x=abs(p.x)-gap;
	float k=floor(t*17.)+step(0.,p.x)*13.;
	float f=smoothstep(0.,.1,t)*(1.-smoothstep(.22,.82,t));
	vec3 violet=vec3(.51,.16,1.);
	vec3 gold=vec3(1.,.64,.17);
	vec3 col=violet*glow(p.y,19.)*(1.-smoothstep(gap-15.,gap+61.,abs(p.x)))*.58;
	float end=45.+53.*f;
	float gate=smoothstep(0.,13.,x)*(1.-smoothstep(end-24.,end,x));
	float d=p.y+17.*noise(x*.077+k)+7.*noise(x*.21+k);
	float fork=d-(x-25.)*.47+7.*noise(x*.11+k);
	col+=gate*f*(violet*(glow(d,8.)+glow(fork,3.))+vec3(.87,.82,1.)*(glow(d,1.2)+glow(fork,1.)*smoothstep(20.,34.,x)));
	float bolt=max(abs(p.y+x*1.43-18.)-5.,abs(p.y)-16.);
	bolt=min(bolt,max(abs(p.y+x*1.43-29.)-5.,abs(p.y-7.)-10.));
	col+=gold*(glow(bolt,3.)+glow(max(0.,bolt),1.));
	float u=clamp(t/.64,0.,1.);
	for(int i=0;i<8;i++){
		float n=float(i);
		vec2 q=vec2(x-14.-sqrt(u)*(40.+58.*hash(n)),p.y-87.*(hash(n+9.)-.5)*u);
		col+=gold*glow(q.x,5.)*glow(q.y,1.2)*sin(3.14159*u);
	}
	COLOR=vec4(col*smoothstep(0.,.055,t)*(1.-smoothstep(.8,1.25,t)),1.);
	COLOR.rgb *= vk_fx_k; // hoà cộng: giảm sáng
}
