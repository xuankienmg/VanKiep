// Tru Tiên Kiếm Ý v2 (output/tru-tien-demo-v2/tru-tien-v2.zip, sk_aura.gdshader): hoàn hồi chiêu → vòng kiếm khí lam xoay
// ngược + hai mũi tên vàng, tia sáng xoáy về, ấn kiếm vàng bay lên, vòng chân. Khung 540×480 px demo, tâm khung ảnh Kiếm tu ở
// (270,282) (ảnh cao 224). age 0..0,8 s.
shader_type canvas_item;
render_mode unshaded, blend_add;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float age;
float glow(float d,float w){return exp(-abs(d)/w);}
void fragment(){
	vec2 p=UV*vec2(540.,480.)-vec2(270.,282.);
	float t=age;
	float r=length(p);
	float a=atan(p.y,p.x);
	vec3 blue=vec3(.08,.55,1.);
	vec3 gold=vec3(1.,.63,.13);
	vec3 white=vec3(.75,.96,1.);
	float fade=1.-smoothstep(.46,.8,t);
	float f=1.-pow(1.-clamp(t/.64,0.,1.),3.);
	float radius=119.+59.*(1.-f);
	float d=r-radius;
	float spin=4.95*f;
	float ticks=pow(abs(cos(24.*(a+spin*.19))),30.);
	vec3 col=blue*(.36*glow(d,14.)+ticks*glow(d+11.,6.))*smoothstep(0.,.09,t);
	// Reverse sweep, with two swept-back arrowheads.
	for(int i=0;i<2;i++){
		float h=spin+3.141593*float(i)+.17;
		float b=mod(a+h,6.283185);
		float tail=1.-smoothstep(.12,2.79,b);
		col+=tail*(blue*glow(d,9.)+white*glow(d,1.55)+gold*glow(d-6.,1.15));
		float x=radius*(mod(b+3.141593,6.283185)-3.141593);
		float arrow=max(abs(d)-.52*(x+18.),x-7.+abs(d)*.43);
		col+=gold*glow(max(arrow,0.),2.)+white*glow(arrow,1.);
	}
	// Thin blades of light spiral back into the aura.
	for(int i=0;i<14;i++){
		float k=float(i);
		float u=clamp((t-.14*fract(k*.618))/.48,0.,1.);
		float theta=k*2.39996-u*.79;
		vec2 dir=vec2(cos(theta),sin(theta));
		float x=dot(p,dir)-mix(215.-55.*max(dir.y,0.),70.,u*u);
		float y=dot(p,vec2(-dir.y,dir.x));
		float spear=abs(y)+abs(x)*.102;
		col+=(1.-smoothstep(153.,194.,p.y))*sin(u*3.14159)*mix(blue,gold,mod(k,2.))*(glow(spear,2.3)+glow(y,1.3)*glow(x,23.));
	}
	// Sword seal rises above the caster.
	vec2 q=p+vec2(0.,143.+39.*smoothstep(.03,.65,t));
	float x=abs(q.x);
	float y=q.y;
	float blade=max(x-min(5.,(y+54.)*.24),y-12.);
	float guard=abs(y-14.+x*.33)+x*.16-3.4;
	float grip=max(x-1.8,abs(y-23.)-10.);
	float gem=x+abs(y-36.)-5.;
	float seal=min(min(blade,guard),min(grip,gem));
	float flash=glow(t-.32,.092);
	col+=smoothstep(.01,.17,t)*(gold*(glow(seal,6.)+.61*glow(max(0.,seal),1.))+white*glow(seal,1.35));
	col+=flash*(gold*glow(length(q),24.)+white*glow(y-12.,1.6)*glow(x,46.));
	float foot=length((p-vec2(0.,87.))*vec2(1.,4.))-102.;
	col+=blue*glow(foot,4.)*sin(3.14159*t/.8);
	COLOR=vec4(col*fade,1.);
	COLOR.rgb *= vk_fx_k; // hoà cộng: giảm sáng
}

