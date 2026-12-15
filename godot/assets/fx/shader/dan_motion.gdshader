// Chuyển động 2D Đan sư (port Dan-Motion-Godot motion, nguyên công thức): chỉ lay tóc/vạt áo/tay áo + khí thở theo relief,
// không đổi ánh sáng. Relief characters_pose/relief/dan_su.png (đứng yên), dan_ket_an.png (tư thế kết ấn — mọi chiêu Đan sư).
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
 float back=1.-smoothstep(52.,109.,px.x);
 float hair=back*smoothstep(42.,81.,px.y)*(1.-smoothstep(118.,146.,px.y));
 float fabric=back*smoothstep(96.,143.,px.y)*(1.-smoothstep(192.,227.,px.y));
 float cuff=smoothstep(181.,201.,px.x)*(1.-smoothstep(220.,236.,px.x))*smoothstep(115.,136.,px.y)*(1.-smoothstep(169.,201.,px.y));
 float move=t*3.141593+px.x*.039+px.y*.014;
 float gust=wind*(1.+.47*charge+1.42*impact);
 uv.y+=gust*(hair*3.3*sin(move)+fabric*2.45*sin(move-.98)+cuff*1.8*cos(move))*.00390625;
 uv.x+=gust*((hair+fabric)*(1.46*cos(move)+1.6*impact)-cuff*1.3*sin(move))*.00390625;
 vec3 data=texture(relief,uv).rgb;
 vec2 grad=data.rg*2.-1.;
 vec3 n=normalize(vec3(grad,sqrt(max(.005,1.-dot(grad,grad)))));
 uv+=grad*.0019*sin(t*2.094395)*wind*back;
 COLOR=texture(TEXTURE,uv);
}
