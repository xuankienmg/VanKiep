// Lăng Ba Vi Bộ (output/lang-ba-demo-v1, echo.gdshader): bóng mờ Kiếm tu tô lam theo độ sáng, hoà cộng (alpha = modulate).
shader_type canvas_item;
render_mode blend_add, unshaded;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
void fragment(){
	float v=dot(COLOR.rgb,vec3(.3,.6,.1));
	COLOR.rgb=mix(vec3(.02,.43,.86),vec3(.63,1.,1.),v);
	COLOR.rgb *= vk_fx_k; // hoà cộng: giảm sáng
}
