// Hộ Giáo Pháp Tướng v2 (output/ho-giao-demo-v2/ho-giao-v2.zip, sanctuary.gdshader): vòng trận vàng thường trực quanh người Hộ
// Giáo (bán kính che 1,5 = 321 px demo, dẹt 4,2) + quầng sau pháp tướng. Khung 700×456 px demo, chân ở (350,362).
// hoff = tâm quầng so với chân (demo 36,222 — ở đây battle_view chỉnh theo chỗ pháp tướng). pulse loé khi vừa che đòn.
shader_type canvas_item;
render_mode unshaded, blend_add;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float phase;
uniform float pulse;
uniform vec2 hoff = vec2(36.,222.);
float g(float d,float w){return exp(-abs(d)/w);}
void fragment(){
	vec2 p=UV*vec2(700.,456.)-vec2(350.,362.);
	vec2 q=p*vec2(1.,4.2);
	float r=length(q);
	float a=atan(q.y,q.x);
	float d=r-321.;
	vec3 gold=vec3(1.,.49,.06);
	vec3 sun=vec3(1.,.9,.45);
	float ring=g(d,3.)+.48*g(d,12.)+.62*g(d+21.,2.);
	float marks=g(d+11.,6.)*pow(abs(cos(a*64.+phase*2.)),14.);
	vec3 col=gold*(ring+marks+.14*g(r-201.,85.))*(.73+.24*sin(a*4.-phase*2.)+pulse*.42);
	col+=sun*g(d,1.8)*pow(abs(cos(6.*a-phase)),8.);
	vec2 h=p+hoff;
	float b=atan(h.y,h.x);
	float dist=length(h);
	float halo=g(dist-118.,1.4)+.6*g(dist-112.,1.)+.3*g(dist-111.,16.);
	float petals=g(dist-86.-23.*pow(abs(cos(9.*b+phase*.34)),.52),1.);
	col+=gold*(halo+petals*.66+.22*g(dist,66.))*(.6+pulse*.34)*(1.-smoothstep(26.,123.,h.y));
	for(int i=0;i<22;i++){
		float n=float(i);
		float u=fract(phase*(.22+.16*fract(n*.427))+n*.618);
		vec2 z=p-vec2(393.*(fract(n*.718)-.5)+11.*sin(phase+n),-u*272.);
		col+=sun*g(z.x,1.15)*g(z.y,4.)*sin(3.14159*u);
	}
	COLOR=vec4(col,1.);
	COLOR.rgb *= vk_fx_k; // hoà cộng: giảm sáng
}
