// Kiếm Vực (output/kiem-vuc-demo-v1, blade.gdshader): một thanh kiếm ngọc bay quanh Kiếm tu (khung 100×240 px demo).
// dim: độ sáng (thanh ở phía sau người — battle_view vẽ chồng lên nên làm mờ).
shader_type canvas_item;
render_mode unshaded, blend_add;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float age;
uniform float dim = 1.;
float glow(float d,float w){return exp(-abs(d)/w);}
void fragment(){
	vec2 p=(UV-.5)*vec2(100.,240.);
	float t=age;
	float x=abs(p.x);
	float y=p.y;
	float w=min(7.+.018*y,(y+97.)*.29);
	float steel=max(x-w,y-34.);
	float crossguard=abs(y-33.+x*.37)+.17*x-4.7;
	float grip=max(x-2.4,abs(y-51.)-16.);
	float gem=abs(y-71.)+x*1.35-8.;
	float d=min(min(steel,crossguard),min(grip,gem));
	float wave=sin(.14*y+12.*t+.4*p.x);
	float reveal=smoothstep(-9.,12.,y-95.+t*690.);
	float dissolve=smoothstep(.92,1.48,t+.001*y+.05*wave);
	float edge=glow(d,1.4)+.55*glow(d,8.);
	float core=glow(x,1.2)+.32+.21*wave;
	vec3 jade=vec3(.035,1.,.77);
	vec3 col=jade*(edge+core*step(d,0.))+vec3(.8,1.,1.)*glow(d,.86);
	col+=vec3(.95,.83,.42)*glow(min(crossguard,gem),2.);
	col*=reveal*(1.-dissolve);
	for(int i=0;i<9;i++){
		float n=float(i);
		float f=fract(t*.76+n*.618);
		vec2 q=p-vec2(sin(n*31.+t*3.)*(8.+19.*f),89.-201.*f);
		col+=jade*glow(q.x,1.35)*glow(q.y,5.)*sin(3.14159*f)*smoothstep(0.,.13,t)*(1.-smoothstep(1.18,1.48,t));
	}
	COLOR=vec4(col*dim,1.);
	COLOR.rgb *= vk_fx_k; // hoà cộng: giảm sáng
}
