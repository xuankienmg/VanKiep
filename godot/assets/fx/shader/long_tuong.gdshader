// Long Tượng v2 (output/long-tuong-demo-v2/long-tuong-v2.zip, sk_guard.gdshader): đồng đội sau lưng Thể tu đứng trong tầm che
// → khiên cung hổ phách + ấn đầu voi thường trực (mờ, lấp lánh theo phase); khi đỡ đòn (age 0..0,8 s) khiên loé, luồng sáng
// từ Thể tu (source = tâm người che so với người được che, px demo) chạy tới khiên. Khung 672×420 px demo, tâm khung ảnh người
// được che ở (240,210) (ảnh cao 220).
shader_type canvas_item;
render_mode unshaded, blend_add;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float age;
uniform float phase;
uniform vec2 source;
uniform float link = 0.; // 1 = vẽ luồng từ người che tới khiên (đã tắt theo yêu cầu)
float glow(float d,float w){return exp(-abs(d)/w);}
float line(vec2 p,vec2 a,vec2 b){
	vec2 v=b-a;
	return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));
}
// Mirrored ears, brow, eyes, tusks and trunk.
float seal(vec2 p){
	p.x=abs(p.x);
	float d=line(p,vec2(0,-41),vec2(17,-29));
	d=min(d,line(p,vec2(17,-29),vec2(23,-10)));
	d=min(d,line(p,vec2(18,-23),vec2(42,-32)));
	d=min(d,line(p,vec2(42,-32),vec2(34,3)));
	d=min(d,line(p,vec2(34,3),vec2(25,10)));
	d=min(d,line(p,vec2(9,-9),vec2(17,-14))-.8);
	d=min(d,line(p,vec2(0,44),vec2(5,34)));
	d=min(d,line(p,vec2(5,34),vec2(8,-1)));
	d=min(d,abs(p.x+abs(p.y+24.)*.63-5.));
	float tusk=abs(length(p-vec2(36.,-4.))-24.);
	d=min(d,max(tusk-1.4,max(p.x-31.,-p.y)));
	return d;
}
void fragment(){
	float t=age;
	vec2 p=UV*vec2(672,420)-vec2(240,210);
	vec3 amber=vec3(1.,.39,.045);
	vec3 sun=vec3(1.,.84,.34);
	float open=1.;
	float fade=1.-smoothstep(.37,.79,t);
	vec2 q=p-vec2(-15.,-9.);
	float a=atan(q.y,q.x);
	float r=length(q);
	float rad=150.-6.*exp(-t*17.)+3.*sin(28.*t)*exp(-t*4.);
	float d=r-rad;
	float edge=1.-smoothstep(.24+1.12*open,.48+1.18*open,abs(a));
	float pulse=sin(13.*a-4.*phase);
	float rim=glow(d,1.8)+.34*glow(d,12.);
	float filigree=glow(d+11.+3.*pulse,1.1)*(.6+.4*cos(7.*a+3.*phase));
	float facet=glow(d+20.,6.)*pow(abs(cos(21.*a)),12.);
	vec3 col=edge*(amber*(rim+filigree+facet+.28*glow(d,30.))+sun*glow(d,1.1));
	float back=glow(length((p+vec2(0.,8.))*vec2(1.,.88))-119.,2.);
	col+=amber*back*.52*open*(.6+.4*cos(8.*a+t*9.));
	vec2 mark=(p-vec2(89.,-8.))/(.7+.3*open);
	float glyph=seal(mark);
	col+=open*(sun*glow(glyph,1.35)+amber*.65*glow(glyph,4.));
	vec2 hit=p-vec2(135.,-9.);
	col+=sun*(glow(length(hit),22.)+glow(hit.y,1.4)*glow(hit.x,38.))*exp(-t*9.);
		col*=fade;
	float shimmer=.33+.06*sin(phase*3.);
	col+=(1.-fade)*shimmer*(edge*(amber*(rim+filigree+.32*glow(d,29.))+sun*glow(d,1.2))+sun*glow(glyph,1.5));
	// The guardian sends a pulse to the shield only while mitigating a hit.
	vec2 start=source+vec2(-46.,7.);
	vec2 stop=vec2(135.,-9.);
	vec2 axis=stop-start;
	float u=clamp(dot(p-start,axis)/dot(axis,axis),0.,1.);
	vec2 v=p-mix(start,stop,u);
	float arch=sin(3.14159*u);
	float y=v.y+arch*(27.+6.*sin(9.*u-14.*t));
	float trail=1.22*t-u*.38;
	float gate=smoothstep(-.045,.02,trail)*(1.-smoothstep(.14,.5,trail));
	gate*=smoothstep(0.,.09,u)*(1.-smoothstep(.91,1.,u));
	col+=link*gate*(amber*(glow(y,9.)+.62*glow(y-arch*13.,2.))+sun*glow(y,1.5));
	col+=amber*glow(t-.32,.074)*glow(length(hit),24.);
	for(int i=0;i<17;i++){
		float n=float(i);
		float h=sin(n*42.)*1.49;
		float f=clamp(t/(.29+.35*fract(n*.618)),0.,1.);
		vec2 dir=vec2(cos(h),sin(h));
		vec2 z=hit-vec2(31.*f*f,77.*f*f);
		float x=dot(z,dir)-(1.-pow(1.-f,3.))*(42.+52.*fract(n*.73));
		float y=dot(z,vec2(-dir.y,dir.x));
		col+=sun*glow(x,8.-6.*f)*glow(y,1.1)*(1.-f);
	}
	COLOR=vec4(col,1.);
	COLOR.rgb *= vk_fx_k; // hoà cộng: giảm sáng
}

