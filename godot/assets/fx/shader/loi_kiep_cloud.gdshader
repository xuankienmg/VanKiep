// Lôi Kiếp (thần thông Lôi tu, output/loi-kiep-demo-v1/loi-kiep.zip, cloud.gdshader): mây giông tím phủ trời, chớp khi sét
// giáng. Khung 960×480 px demo = cả sân. age 0..1,42 s (gói có pha tụ mây trước 1,15 s — trận ra hiệu ứng lúc đánh nên bỏ).
// battle_view render qua SubViewport (blend_disabled), vẽ ở lớp sàn dưới nhân vật.
shader_type canvas_item;
render_mode unshaded;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float age;
float hash(vec2 p){return fract(sin(dot(p,vec2(51.7,97.3)))*42712.59);}
float noise(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
	float t=age;
	float gate=smoothstep(-1.15,-.15,t)*(1.-smoothstep(.42,1.42,t));
	vec2 p=UV*vec2(960.,480.);
	vec2 q=p*vec2(.008,.015)+vec2(t*.46,t*.2);
	float n=.53*noise(q)+.28*noise(q*2.17-t*.5)+.14*noise(q*4.6)+.05*noise(q*11.);
	float h=p.y-60.-(n-.32)*168.;
	float cloud=1.-smoothstep(-23.,24.,h);
	float lightning=exp(-abs(t)*10.)+.35*exp(-abs(t-.18)*24.);
	float light=exp(-abs(h+8.)*.033)*(.35+.65*noise(q*3.));
	vec3 c=vec3(.033,.022,.092)+vec3(.18,.17,.31)*n*n+vec3(.36,.22,.77)*light*(.8+lightning);
	c+=vec3(.42,.38,.85)*lightning*n;
	COLOR=vec4(mix(vec3(.045,.03,.13),c,cloud),gate*(.32+.68*cloud));
	COLOR.a *= vk_fx_k; // hoà thường: giảm độ đậm
}
