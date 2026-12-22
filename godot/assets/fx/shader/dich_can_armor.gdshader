// Dịch Cân Kinh (bị động Thể tu, output/dich-can-kinh-demo-v1/dich-can-kinh.zip, armor.gdshader): giáp vàng 12 mảnh bao
// người khi ra tuyệt kĩ — dựng từ dưới lên (age), loé + gợn + tia khi trúng đòn (hit = giây từ lần trúng), sáng theo lượng giáp
// (strength 0..1), vỡ văng khi giáp hết (fracture = giây từ lúc vỡ, -1 = chưa vỡ). Khung 442×420 px demo quanh tâm khung ảnh
// (ảnh rộng 242).
shader_type canvas_item;
render_mode unshaded,blend_add;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float age;
uniform float hit;
uniform float strength;
uniform float fracture;
uniform vec3 main_col = vec3(1.,.45,.046); // Thế Mệnh Khôi dùng lại giáp này với màu đồng, lõi ngọc
uniform vec3 hot_col = vec3(1.,.86,.42);
float g(float d,float w){return exp(-abs(d)/w);}
float hash(float v){return fract(sin(v*71.23)*43758.5);}
void fragment(){
	vec2 p=(UV-.5)*vec2(442.,420.);
	p.y*=1.05;
	float r=length(p);
	float a=atan(p.y,p.x);
	float sector=floor((a+3.14159)*1.909859);
	float h=(sector+.5)*.523599-3.14159;
	float seed=hash(sector+13.);
	float f=clamp(fracture/.59,0.,1.);
	vec2 dir=vec2(cos(h),sin(h));
	vec2 q=p-dir*(46.+seed*28.)*f-vec2(0.,60.*f*f);
	float x=dot(q,dir);
	float y=dot(q,vec2(-dir.y,dir.x));
	float build=smoothstep(0.,.39,age);
	float reveal=smoothstep(-.08,.14,build-(125.-p.y)/307.);
	float width=32.-abs(y);
	float d=x-124.-.32*width;
	float edge=max(abs(d)-12.,-width);
	float facet=step(edge,0.)*(.12+.24*strength)*(.8+.2*cos(y*.16-age*5.));
	float flash=exp(-hit*8.);
	vec3 gold=main_col;
	vec3 sun=hot_col;
	float power=.36+.52*strength+flash;
	vec3 col=gold*(facet+g(edge,2.)*.86+g(edge,10.)*.32);
	col+=sun*(g(edge,1.)*.83+g(abs(y)+abs(d)-6.,1.4));
	col+=gold*(g(r-114.,2.)+.25*g(r-118.,19.))*(1.-f);
	col*=reveal*power*(1.-smoothstep(.05,.84,f));
	float ripple=length(p-vec2(140.,0.));
	col+=flash*(sun*g(ripple,21.)+gold*g(ripple-hit*463.,3.));
	for(int i=0;i<24;i++){
		float n=float(i);
		float b=n*2.4;
		float v=clamp(hit/(.29+.38*hash(n+6.)),0.,1.);
		vec2 z=p-vec2(cos(b),sin(b))*(125.+v*(29.+hash(n)*43.))-vec2(0.,52.*v*v);
		col+=sun*g(z.x,1.6)*g(z.y,5.)*sin(v*3.14159);
	}
	COLOR=vec4(col*(1.-smoothstep(185.,210.,r)),1.);
	COLOR.rgb *= vk_fx_k; // hoà cộng: giảm sáng
}
