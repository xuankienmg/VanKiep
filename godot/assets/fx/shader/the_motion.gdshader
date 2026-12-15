// Chuyển động 2D Thể tu (port Trio-Godot the-tu-motion-v1, nguyên công thức): chỉ lay tóc/vạt áo/tay áo + khí thở theo relief,
// không đổi ánh sáng (thay the_25d). Dùng cho tư thế tuyệt kĩ (tk_scene._d25) và thế đứng yên (battle_view.D25_IDLE).
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D relief : filter_linear,repeat_disable;
uniform float t;
uniform float charge;
uniform float impact;

uniform float wind;


void fragment(){
 vec2 uv=UV;
 vec2 px=uv*256.;
 float back=1.-smoothstep(77.,114.,px.x);
 float strip=back*smoothstep(146.,161.,px.y)*(1.-smoothstep(171.,187.,px.y));
 float skirt=smoothstep(155.,194.,px.y)*(1.-smoothstep(204.,220.,px.y))*(1.-smoothstep(12.,25.,abs(px.x-125.)));
 float phase=t*3.14159+px.x*.065;
 float gust=wind*(1.+charge*.6+impact*1.1);
 uv.y+=gust*strip*2.4*sin(phase)/256.;
 uv.x+=gust*(strip*cos(phase)+skirt*1.14*sin(phase+t*1.0472))/256.; vec3 data=texture(relief,uv).rgb;
 vec2 grad=data.rg*2.-1.;
 
 uv+=grad*.0019*sin(t*2.0944)*wind*back;
 COLOR=texture(TEXTURE,uv);
}
