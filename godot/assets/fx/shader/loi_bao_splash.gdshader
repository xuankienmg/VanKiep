// Lôi Bạo Thể v2 (output/loi-bao-the-demo-v2/loi-bao-the-v2.zip, splash.gdshader): vòng nổ lan tím ở mục tiêu mỗi đòn nổ
// lan. Đơn vị sân = 146 px demo ngang (61,3 dọc: dẹt theo mặt sân); radius = bán kính nổ lan (đơn vị sân); extent = khung px demo
// (= (146,61.3)·radius·2 + 80). age 0..0,46 s.
shader_type canvas_item;
render_mode unshaded,blend_add;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float age;
uniform float radius;
uniform vec2 extent;
float g(float x,float w){return exp(-abs(x)/w);}
float hash(float x){return fract(sin(x*77.12)*23814.72);}
float noise(float x){return mix(hash(floor(x)),hash(floor(x)+1.),fract(x))-.5;}
void fragment(){
	vec2 p=(UV-.5)*extent;
	p.y*=146./61.3;
	float r=length(p);
	float a=atan(p.y,p.x);
	float t=age;
	float tick=floor(t*22.);
	float limit=radius*146.;
	float front=limit*(1.-pow(1.-min(1.,t/.19),3.));
	float d=r-front;
	float z=d+sin(13.*a+tick)*6.+sin(31.*a+tick*3.)*3.+sin(73.*a)*2.;
	vec3 violet=vec3(.49,.14,1.);
	vec3 ice=vec3(.69,.84,1.);
	float fade=1.-smoothstep(.15,.46,t);
	vec3 col=violet*(g(z,12.)+.6*g(d+18.,3.))+ice*(g(z,1.65)+.56*g(d,1.3));
	float sector=floor((a+3.14159)*2.54648);
	float h=(sector+.5)*.392699-3.14159;
	vec2 dir=vec2(cos(h),sin(h));
	float x=dot(p,dir);
	float y=dot(p,vec2(-dir.y,dir.x));
	float k=tick*17.+sector*29.;
	float jag=y-22.*noise(x*.053+k)-10.*noise(x*.158+k);
	float mask=smoothstep(4.,35.,x)*(1.-smoothstep(front-20.,front+2.,r));
	col+=(violet*g(jag,7.)+ice*g(jag,1.4))*mask*(1.-smoothstep(.08,.25,t))*(.45+.55*hash(k));
	col+=ice*g(r,25.)*exp(-t*17.);
	COLOR=vec4(col*fade,1.);
	COLOR.rgb *= vk_fx_k; // hoà cộng: giảm sáng
}

