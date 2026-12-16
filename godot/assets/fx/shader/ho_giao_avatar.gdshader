// Hộ Giáo Pháp Tướng v2 (output/ho-giao-demo-v2/ho-giao-v2.zip, avatar.gdshader): pháp tướng vàng — ảnh người Hộ Giáo
// tô vàng theo độ sáng, gợn sóng, mờ dần ở nửa dưới. grid = số cột/hàng của sheet (demo 6×6; ảnh tĩnh 1×1).
// battle_view render qua SubViewport (blend_disabled) rồi vẽ ở lớp sàn, sau lưng nhân vật.
shader_type canvas_item;
render_mode unshaded, blend_add;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float phase;
uniform float pulse;
uniform vec2 grid = vec2(6.,6.);
void fragment(){
	vec2 p=fract(UV*grid);
	float l=dot(COLOR.rgb,vec3(.3,.6,.1));
	float wave=sin(p.x*24.+sin(p.y*13.+phase*2.)+phase*4.);
	float intensity=.17+l*.89+.08*wave+.34*pulse;
	vec3 col=mix(vec3(1.,.35,.028),vec3(1.,.88,.38),l);
	COLOR=vec4(col*intensity,COLOR.a*(1.-smoothstep(.41,.84,p.y))*.87);
	COLOR.a *= vk_fx_k; // hoà thường: giảm độ đậm
}
