// Vạn Hoa Kiếm Trận (output/van-hoa-kiem-tran-demo-v1, effect.gdshader): ấn hoa sáu cánh hồng + kiếm lục lam trên đầu Kiếm tu
// khi có đồng môn trong tầm (bạo kích theo số đồng môn). Khung 184×122 px demo, tâm ở giữa. age = đồng hồ chạy liên tục.
shader_type canvas_item;
render_mode unshaded,blend_add;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float age;
float g(float x,float w){return exp(-abs(x)/w);}
void fragment(){
	vec2 p=(UV-.5)*vec2(184.,122.);
	float r=length(p);
	float a=atan(p.y,p.x);
	float petal=r-13.-(22.+3.*sin(4.*age))*pow(abs(cos(3.*a+.8*age)),.65);
	vec3 c=vec3(1.,.29,.63)*(g(petal,3.)+.26*g(r,31.))+vec3(.68,.75,1.)*g(petal,.96);
	float x=abs(p.x);
	float blade=max(x-min(3.,(p.y+41.)*.24),p.y-10.);
	float guard=max(x-12.,abs(p.y-12.+.32*x)-1.75);
	float hilt=max(x-1.65,abs(p.y-21.)-10.);
	float d=min(blade,min(guard,hilt));
	c+=vec3(.09,1.,.79)*g(d,4.)+vec3(.8,1.,.9)*g(d,1.);
	c+=vec3(.23,.84,.72)*g(r-42.,1.6)*pow(abs(cos(a*3.+age)),6.);
	COLOR=vec4(c,1.);
	COLOR.rgb *= vk_fx_k; // hoà cộng: giảm sáng
}
