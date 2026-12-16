// Vạn Linh Đan Hải (output/van-linh-dan-hai-demo-v1/van-linh.zip, healing.gdshader): vòng ngọc dưới chân + đốm sáng bay lên
// trên mỗi đồng đội được hồi. Khung 218×252 px demo, chân ở (109,203) (ảnh rộng 178). age 0..1,75 s.
shader_type canvas_item;
render_mode blend_add,unshaded;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float age;
float g(float d,float w){return exp(-abs(d)/w);}
void fragment(){
	vec2 p=UV*vec2(218.,252.)-vec2(109.,203.);
	float t=age;
	float r=length(p*vec2(1.,3.8));
	float f=smoothstep(0.,.19,t)*(1.-smoothstep(.67,1.55,t));
	vec3 mint=vec3(.12,1.,.58);
	vec3 col=mint*f*(g(r-82.,5.)+.34*g(r,69.));
	for(int i=0;i<16;i++){
		float k=float(i);
		float u=clamp((t-.44*fract(k*.618))/(.81+.37*fract(k*.39)),0.,1.);
		float a=k*2.4+u*2.2;
		vec2 q=p-vec2((70.+15.*sin(k))*cos(a),14.*sin(a)-174.*u);
		float d=length(q);
		float size=1.9+3.*fract(k*.43);
		vec3 gold=vec3(1.,.79,.24);
		vec3 light=mix(mint,gold,step(.64,fract(k*.73)));
		col+=light*(g(max(0.,d-size),1.4)+.47*g(d,9.)+.33*g(q.x,1.7)*g(q.y,16.))*sin(3.14159*u);
	}
	COLOR=vec4(col,1.);
	COLOR.rgb *= vk_fx_k; // hoà cộng: giảm sáng
}
