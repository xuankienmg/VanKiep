// Hộ Giáo Pháp Tướng (output/ho-giao-demo-v1, sk_guard.gdshader): khiên vàng trên đồng đội được che + luồng sáng
// chạy từ đồng đội về người Hộ Giáo, loé ở người Hộ Giáo. age 0..0,8 s.
// Khung động: p = UV*extent - anchor (tâm khung ảnh đồng đội ở gốc, px demo: ảnh nhân vật cao 220).
// gpos = tâm người Hộ Giáo so với đồng đội (demo: -354,0). Bản demo đặt cứng người Hộ Giáo bên trái cùng hàng.
shader_type canvas_item;
render_mode unshaded, blend_add;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float age;
uniform vec2 extent = vec2(768., 384.);
uniform vec2 anchor = vec2(528., 192.);
uniform vec2 gpos = vec2(-354., 0.);
uniform float link = 0.; // 1 = vẽ luồng nối đồng đội → người Hộ Giáo + loé ở người Hộ Giáo (đã tắt theo yêu cầu)
float glow(float d, float w){
	return exp(-abs(d)/w);
}
float line(vec2 p,vec2 a,vec2 b){
	vec2 v=b-a;
	return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));
}
void fragment(){
	float t=age;
	vec2 p=UV*extent-anchor;
	float rise=smoothstep(0.,.14,t);
	float end=smoothstep(.49,.80,t);
	vec2 q=vec2(abs(p.x),p.y)/(0.86+.14*rise);
	vec2 a=vec2(0.,-138.), b=vec2(111.,-95.), c=vec2(103.,29.), d=vec2(73.,83.), e=vec2(0.,132.);
	float dist=min(min(line(q,a,b),line(q,b,c)),min(line(q,c,d),line(q,d,e)));
	float theta=atan(q.y,q.x+.001);
	float reveal=smoothstep(-.1,.15,rise*1.3-(q.y+138.)/270.);
	float flow=sin(theta*9.-t*19.+length(q)*.12);
	float mask=reveal*(1.-smoothstep(.48,.78,t+.065*flow));
	float inner=length(q)-112.;
	float rim=glow(dist,1.6)+.45*glow(dist,10.);
	float scroll=glow(inner+4.*flow,1.3)*(.5+.5*cos(6.*theta+t*9.));
	float fill=glow(dist,22.)*(.24+.15*flow)*rise;
	vec3 gold=vec3(1.,.54,.095);
	vec3 light=vec3(1.,.91,.55);
	vec3 col=mask*(gold*(rim+fill+scroll)+light*glow(dist,.85));
	for(int i=0;i<3;i++){
		float h=float(i);
		vec2 z=q-vec2(0.,-135.+h*15.);
		col+=mask*light*glow(abs(z.x)+abs(z.y)*1.6-(18.-h*5.),1.7);
	}
	// Luồng chạy từ đồng đội về người Hộ Giáo (s = dọc đường nối, n = ngang, dương xuống dưới màn).
	float L=max(length(gpos),1.);
	vec2 dir=gpos/L;
	vec2 perp=vec2(-dir.y,dir.x);
	if(perp.y<0.) perp=-perp;
	float s=dot(p,dir);
	float n=dot(p,perp);
	float u=clamp((s-72.)/max(L-72.,40.),0.,1.);
	float head=(t-.09)*2.45;
	float tail=smoothstep(-.03,.03,head-u)*(1.-smoothstep(.08,.64,head-u));
	float arc=sin(u*3.14159);
	float y=n-3.+arc*(49.+14.*sin(u*6.-t*12.));
	float beam=tail*smoothstep(72.,88.,s)*(1.-smoothstep(L-6.,L+10.,s));
	col+=link*beam*(gold*(glow(y,10.)+.64*glow(y+arc*16.,2.))+light*glow(y,1.7));
	vec2 hit=p-gpos-vec2(0.,3.);
	col+=link*gold*glow(t-.5,.085)*(glow(length(hit),23.)+glow(length(hit)-max(0.,t-.49)*310.,2.));
	for(int i=0;i<24;i++){
		float m=float(i);
		float angle=m*2.4;
		vec2 dv=vec2(cos(angle),sin(angle));
		vec2 z=p-dv*(116.+(1.-rise)*42.+end*(22.+mod(m*23.,44.)));
		z.y+=end*34.;
		col+=light*glow(z.x,1.65)*glow(z.y,4.)*(.66+.32*sin(m+25.*t))*(1.-end);
	}
	COLOR=vec4(col*(1.-smoothstep(.76,.8,t)),1.);
	COLOR.rgb *= vk_fx_k; // hoà cộng: giảm sáng
}
