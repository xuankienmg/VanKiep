// Lăng Ba Vi Bộ v2 (output/lang-ba-demo-v2/lang-ba-v2.zip, sk_dodge.gdshader): sóng nước lam dưới chân + ba luồng xoáy elip
// nghiêng + hạt bắn hai bên. Khung 600×384 px demo quanh tâm khung ảnh Kiếm tu (300,201) (ảnh cao 224). age 0..1,52 s.
shader_type canvas_item;
render_mode blend_add, unshaded;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float age;
float glow(float x,float w){return exp(-abs(x)/w);}
void fragment(){
	vec2 p=UV*vec2(600.,384.)-vec2(300.,201.);
	float t=age;
	vec3 cyan=vec3(.04,.78,1.);
	vec3 white=vec3(.63,1.,.95);
	vec3 col=vec3(0.);
	for(int i=0;i<3;i++){
		float k=float(i);
		float f=clamp((t-.145*k)/1.14,0.,1.);
		vec2 q=(p-vec2(0.,91.))*vec2(1.,3.8);
		float r=length(q);
		float d=r-191.*sqrt(f)+3.*sin(8.*atan(q.y,q.x)-t*8.);
		col+=(cyan*glow(d,9.)*.53+white*glow(d,2.3))*smoothstep(0.,.06,f)*(1.-f);
		// A narrow moving crest follows each inclined elliptical current.
		float u=clamp((t-.09*k)/1.04,0.,1.);
		vec2 v=p-vec2(0.,69.-u*138.+9.*k);
		v.y=(v.y+v.x*.19)*3.65;
		float a=atan(v.y,v.x);
		float tail=mod(12.*u+2.094*k-a,6.283185);
		float w=smoothstep(0.,.19,tail)*(1.-smoothstep(.24,3.62,tail));
		float edge=length(v)-(136.+k*18.+15.*sin(2.*a+u*6.));
		col+=smoothstep(21.,52.,length(p-vec2(23.,-51.)))*sin(3.14159*u)*w*(cyan*glow(edge,11.)+.94*white*glow(edge,3.)+cyan*.6*glow(edge+13.,2.));
	}
	for(int i=0;i<28;i++){
		float k=float(i);
		float f=clamp((t-.36*fract(k*.37))/.92,0.,1.);
		float side=mod(k,2.)*2.-1.;
		vec2 z=p-vec2(side*(55.+fract(k*.731)*143.)*sqrt(f),90.-(72.+180.*fract(k*.43))*sin(f*2.15));
		col+=white*glow(z.x+z.y*side*.42,1.2)*glow(z.y,4.)*sin(f*3.14159);
	}
	COLOR=vec4(col,1.);
	COLOR.rgb *= vk_fx_k; // hoà cộng: giảm sáng
}

