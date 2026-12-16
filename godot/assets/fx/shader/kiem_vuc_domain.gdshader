// Kiếm Vực v2 (output/kiem-vuc-demo-v2/kiem-vuc-v2.zip, domain.gdshader): ranh giới vực ngọc thường trực quanh Kiếm tu có
// thần thông Kiếm Vực. Khung 600×220 px demo, chân ở tâm, vòng bán kính 268,8 = tầm 1,6 (dẹt 3,125).
shader_type canvas_item;
render_mode unshaded, blend_add;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float phase;
float g(float d,float w){return exp(-abs(d)/w);}
void fragment(){
	vec2 p=(UV-.5)*vec2(600.,220.);
	p.y*=3.125;
	float a=atan(p.y,p.x);
	float d=length(p)-268.8;
	float ring=g(d,2.3)+.4*g(d,11.)+.52*g(d+15.,1.4);
	float ticks=g(d+8.,5.)*pow(abs(cos(a*48.+phase)),16.);
	float current=g(d+34.+7.*sin(5.*a-phase*2.),2.)*(.5+.5*sin(4.*a-phase*3.));
	vec3 c=vec3(.06,.85,.71)*(ring+ticks+current*.55+.13*g(d+86.,89.));
	c+=vec3(.67,1.,.87)*g(d,1.6)*pow(abs(cos(4.*a+phase)),8.);
	COLOR=vec4(c,1.);
	COLOR.rgb *= vk_fx_k; // hoà cộng: giảm sáng
}
