// Nhất Kiếm Đoạn Hồn (thần thông Kiếm tu, output/nhat-kiem-doan-hon-demo-v1/doan-hon.zip, doan_hon.gdshader): một nhát chém
// cong đỏ-hổ phách xé ngang yêu nhiều máu nhất, loé, vết thương sáng, tia văng. Khung 742×480 px demo; tâm thân yêu ở
// (371, height) — battle_view đặt height = 240 (giữa khung). age 0..0,76 s.
shader_type canvas_item;
render_mode unshaded;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float age;
uniform float height;
float glow(float d,float w){return exp(-abs(d)/w);}
void fragment(){
	vec2 p=UV*vec2(742.,480.)-vec2(371.,height);
	float t=age;
	float r=length(p);
	vec2 dir=vec2(.83666,-.54772);
	float x=dot(p,dir);
	float y=dot(p,vec2(-dir.y,dir.x));
	// One arcing cut passing through the origin on impact.
	float head=37.+292.*(1.-pow(1.-min(t/.115,1.),3.));
	float span=clamp((x+315.)/635.,0.,1.);
	float taper=sin(span*3.14159);
	float d=y+x*x*.00073;
	float sweep=smoothstep(-5.,16.,head-x)*taper;
	float fade=1.-smoothstep(.085,.43,t+.09*span);
	float thick=(6.+24.*sin(3.14159*min(1.,t/.28)))*taper;
	float ink=smoothstep(-3.,2.,d+thick)*(1.-smoothstep(0.,3.,d))*sweep*fade;
	vec3 red=vec3(1.,.055,.032);
	vec3 amber=vec3(1.,.49,.08);
	vec3 light=vec3(1.,.94,.74);
	vec3 c=red*(glow(d,21.)+.69*glow(d+thick,6.))+amber*glow(d,7.)+light*glow(d,2.45);
	c*=sweep*fade;
	float flash=exp(-t*14.);
	c+=flash*(amber*glow(r,35.)+light*glow(x,2.)*glow(y,63.));
	float wound=glow(d,1.6)*glow(x,46.)*(1.-smoothstep(.28,.67,t));
	c+=amber*wound;
	for(int i=0;i<30;i++){
		float k=float(i);
		float f=clamp(t/(.23+.5*fract(k*.61)),0.,1.);
		float a=k*2.4;
		vec2 v=vec2(cos(a),sin(a));
		vec2 q=p-vec2(0.,65.*f*f);
		float u=dot(q,v)-(50.+142.*fract(k*.37))*(1.-pow(1.-f,3.));
		float z=dot(q,vec2(-v.y,v.x));
		c+=mix(red,light,fract(k*.83))*glow(abs(z)+abs(u)*.089,1.36)*sin(3.14159*sqrt(f));
	}
	float alpha=max(ink,max(c.r,max(c.g,c.b)));
	vec3 rgb=c/max(.001,min(1.,alpha))+vec3(.12,.012,.052)*ink;
	float border=smoothstep(0.,32.,min(UV.y,1.-UV.y)*480.);
	COLOR=vec4(rgb,min(1.,alpha)*border);
	COLOR.a *= vk_fx_k; // hoà thường: giảm độ đậm
}
