// Kiếm Vực (output/kiem-vuc-demo-v1, sk_aura.gdshader): vòng trận ngọc trên sàn quanh Kiếm tu, bán kính 268,8 px demo
// (= tầm 1,6), nén dọc 0,32. Khung 660×276 px demo, tâm khung ở chân. age 0..1,62 s.
shader_type canvas_item;
render_mode unshaded, blend_add;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float age;
float glow(float d,float w){return exp(-abs(d)/w);}
void fragment(){
	vec2 p=(UV-.5)*vec2(660.,276.);
	p.y*=3.125;
	float r=length(p);
	float a=atan(p.y,p.x);
	float t=age;
	float extent=268.8*smoothstep(-.08,.34,t);
	float fade=smoothstep(0.,.13,t)*(1.-smoothstep(.94,1.62,t));
	float d=r-extent;
	float curl=sin(a*3.-7.*t+.035*r);
	float rings=glow(d,2.3)+.6*glow(d+13.,1.5)+.55*glow(d,18.);
	float marks=glow(d+27.,8.)*pow(abs(cos(48.*(a+.42*t))),24.);
	float wisps=glow(d+48.+curl*16.,3.)*(.5+.5*sin(a*4.-6.*t));
	float inner=glow(d+69.+11.*sin(5.*a+4.*t),2.)*(.5+.5*cos(a*3.+5.*t));
	float pulse=glow(r-315.*t,6.)*(1.-smoothstep(.65,.96,t));
	vec3 light=vec3(.1,1.,.85)*(rings+marks+wisps+inner+pulse);
	light+=vec3(.74,.96,1.)*glow(d,1.4)*(.55+.45*cos(8.*(a-t)));
	COLOR=vec4(light*fade,1.);
	COLOR.rgb *= vk_fx_k; // hoà cộng: giảm sáng
}
