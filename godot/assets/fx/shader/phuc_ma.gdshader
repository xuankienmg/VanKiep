// Kim Cang Phục Ma Công v2 (output/phuc-ma-demo-v2/phuc-ma-v2.zip, sk_aura.gdshader): đòn có cộng hưởng đồng môn → vòng vàng
// dưới chân, hào quang tia, ba luồng sáng chéo + đốm bốc lên. Khung 600×384 px demo, tâm khung ảnh Thể tu ở (300,201) (ảnh
// cao 224). age 0..1,62 s. (Dòng khí từ đồng môn của v1 nay là dây liên kết thường trực phuc_ma_bond.)
shader_type canvas_item;
render_mode unshaded, blend_add;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float age;
float glow(float x,float w){return exp(-abs(x)/w);}
void fragment(){
	vec2 p=UV*vec2(600.,384.)-vec2(300.,201.);
	float t=age;
	float x=abs(p.x);
	
	vec3 gold=vec3(1.,.46,.055);
	vec3 sun=vec3(1.,.88,.42);
	vec3 col=vec3(0.);
	float rise=smoothstep(.12,.42,t);
	float fade=1.-smoothstep(.78,1.58,t);
	vec2 q=(p-vec2(0,87))*vec2(1.,3.65);
	float d=length(q)-138.*rise;
	float a=atan(q.y,q.x);
	float ring=glow(d,2.6)+.44*glow(d,12.)+glow(d+13.,1.6);
	col+=rise*fade*(gold*ring+sun*glow(d+22.,6.)*pow(abs(cos(a*24.-t*6.)),16.));
	float r=length(p);
	float b=atan(p.y,p.x);
	float edge=r-123.+7.*sin(6.*b-5.*t);
	float rays=pow(abs(cos(18.*b+2.*t)),10.);
	col+=rise*fade*gold*(.29*glow(edge,22.)+.65*rays*glow(edge,15.))*(1.-smoothstep(80.,115.,p.y));
	for(int i=0;i<3;i++){
		float n=float(i);
		float f=clamp((t-.19-.105*n)*1.14,0.,1.);
		float v=p.y-81.+f*193.-.74*abs(x-79.);
		float w=1.-smoothstep(6.,23.,abs(x-79.));
		col+=.52*w*sin(f*3.14159)*(gold*glow(v,9.)+sun*glow(v,2.7));
	}
	for(int i=0;i<17;i++){
		float n=float(i);
		float f=clamp((t-.13-.32*fract(n*.618))/(.62+.54*fract(n*.37)),0.,1.);
		vec2 z=vec2(x-45.-88.*fract(n*.72)-13.*sin(n+f*5.),p.y-91.+f*(154.+89.*fract(n*.27)));
		col+=sun*glow(z.x,1.3)*glow(z.y,7.)*sin(f*3.14159);
	}
	COLOR=vec4(col*fade,1.);
	COLOR.rgb *= vk_fx_k; // hoà cộng: giảm sáng
}


