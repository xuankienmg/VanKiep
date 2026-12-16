// Tru Tiên Kiếm Ý v2 (output/tru-tien-demo-v2/tru-tien-v2.zip, execute.gdshader): kết liễu yêu dưới ngưỡng máu → thanh kiếm đỏ
// cắm xuống, vòng ấn đỏ, loé, sóng chân, tia văng. Khung 492×480 px demo, tâm thân yêu ở (246,272) (yêu rộng 249). age 0..1 s.
shader_type canvas_item;
render_mode unshaded;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float age;
float g(float d,float w){return exp(-abs(d)/w);}
void fragment(){
	vec2 p=UV*vec2(492.,480.)-vec2(246.,272.);
	float t=age;
	float r=length(p);
	float f=1.-pow(1.-min(t/.14,1.),3.);
	float y=p.y-100.*f+.045*p.x;
	float x=abs(p.x+.045*p.y);
	float edge=max(x-min(16.,-y*.32),-y-211.);
	float wing=max(abs(y+214.+.47*x)+.13*x-12.,x-83.);
	float grip=max(x-4.,abs(y+251.)-33.);
	float pommel=x+abs(y+292.)*.69-13.;
	float d=min(min(edge,wing),min(grip,pommel));
	float fade=1.-smoothstep(.21,.59,t);
	float mark=abs(length(p*vec2(1.,1.1))-112.);
	float a=atan(p.y,p.x);
	vec3 red=vec3(1.,.036,.065);
	vec3 gold=vec3(1.,.52,.08);
	vec3 light=vec3(1.,.93,.65);
	vec3 c=red*(g(d,14.)+.43*g(x,27.)*step(y,0.))+gold*g(d,3.3)+light*g(d,1.25);
	c+=step(d,0.)*(vec3(.22,.004,.018)+gold*g(x,2.1));
	c+=gold*g(abs(y+212.)*.72+x-15.,1.8);
	c+=red*(g(mark,2.)+g(mark-9.,3.)*pow(abs(cos(a*18.)),9.))*(.5+.5*sin(4.*a+7.*t));
	c*=fade;
	c+=light*(g(r,33.)+g(p.y+.17*p.x,2.)*g(p.x,80.))*exp(-t*7.);
	float ground=length(vec2(p.x,(p.y-80.)*3.8));
	c+=red*g(ground-158.*sqrt(f),5.)*fade;
	for(int i=0;i<32;i++){
		float k=float(i);
		float u=clamp((t-.062)/(.43+.49*fract(k*.618)),0.,1.);
		float angle=k*2.4;
		vec2 dir=vec2(cos(angle),sin(angle));
		vec2 q=p-vec2(0.,54.-123.*u*u);
		float along=dot(q,dir)-(38.+138.*fract(k*.72))*(1.-pow(1.-u,3.));
		float across=dot(q,vec2(-dir.y,dir.x));
		c+=mix(red,light,fract(k*.38))*g(abs(across)+.13*abs(along),1.6)*sin(3.14159*sqrt(u));
	}
	float alpha=max(max(c.r,c.g),max(c.b,step(d,0.)*fade));
	COLOR=vec4(c/max(.001,min(1.,alpha)),min(1.,alpha)*smoothstep(0.,24.,UV.y*480.));
	COLOR.a *= vk_fx_k; // hoà thường: giảm độ đậm
}
