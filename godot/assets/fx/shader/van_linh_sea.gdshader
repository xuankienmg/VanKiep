// Vạn Linh Đan Hải (thần thông Đan sư, output/van-linh-dan-hai-demo-v1/van-linh.zip, dan_hai.gdshader): ba sóng ngọc lan khắp
// sân từ chân Đan sư + hoa sen nở ở tâm. Khung extent px demo (gói 960×480 = cả sân), origin = chân Đan sư (px demo).
// age 0..2,1 s.
shader_type canvas_item;
render_mode blend_add, unshaded;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float age;
uniform vec2 origin;
uniform vec2 extent = vec2(960.,480.);
float g(float d,float w){return exp(-abs(d)/w);}
void fragment(){
	vec2 p=UV*extent-origin;
	p.y*=3.35;
	float t=age;
	float r=length(p);
	float a=atan(p.y,p.x);
	vec3 jade=vec3(.025,.87,.61);
	vec3 pearl=vec3(.64,1.,.87);
	vec3 col=vec3(0.);
	for(int i=0;i<3;i++){
		float k=float(i);
		float u=clamp((t-.19*k)/1.34,0.,1.);
		float radius=903.*(1.-pow(1.-u,1.52));
		float d=r-radius;
		float curl=sin(9.*a+t*6.+k)+.42*sin(21.*a-9.*t);
		float crest=d+curl*(6.+13.*u);
		float wave=g(crest,4.)+.52*g(crest,27.)+.68*g(crest+23.+11.*sin(a*14.-5.*t),2.6);
		float shimmer=pow(.5+.5*cos(d*.081+curl*2.+t*4.),5.);
		col+=(jade*(wave+.32*shimmer*g(d+50.,78.))+pearl*g(crest,2.3))*(1.-.21*k)*smoothstep(0.,.085,u)*(1.-smoothstep(.49,1.,u));
	}
	float bloom=smoothstep(0.,.36,t)*(1.-smoothstep(.81,1.88,t));
	float petal=r-47.-119.*pow(abs(cos(6.*a+.62*t)),.64);
	col+=bloom*(jade*(g(petal,6.)+.43*g(r,185.))+vec3(1.,.76,.22)*g(petal,2.));
	COLOR=vec4(col*smoothstep(-415.,-154.,p.y),1.);
	COLOR.rgb *= vk_fx_k; // hoà cộng: giảm sáng
}
