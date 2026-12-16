// Lôi Kiếp (output/loi-kiep-demo-v1/loi-kiep.zip, tribulation.gdshader): cột sét tím từ trời giáng xuống chân yêu, nhánh
// rẽ, vòng sóng + đá văng ở chân. Khung extent px demo (gói 252×480), chân yêu ở (126, foot). age 0..0,76 s.
shader_type canvas_item;
render_mode unshaded,blend_add;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float age;
uniform float seed;
uniform float foot;
uniform vec2 extent = vec2(252.,480.);
float hash(float x){return fract(sin(x*41.33)*7163.47);}
float noise(float x){return mix(hash(floor(x)),hash(floor(x)+1.),fract(x))-.5;}
float arc(float y,float k){return noise(y*.024+k)*51.+noise(y*.063+k)*21.+noise(y*.175+k)*8.;}
float g(float x,float w){return exp(-abs(x)/w);}
vec3 bolt(float d){return vec3(.4,.11,1.)*g(d,17.)+vec3(.28,.56,1.)*g(d,5.)+vec3(1.,.96,1.)*g(d,1.86);}
void fragment(){
	vec2 p=UV*extent-vec2(126.,foot);
	float t=age;
	float k=seed+floor(t*22.)*7.;
	float y=-p.y;
	float shaft=smoothstep(-4.,4.,y)*(1.-smoothstep(foot-88.,foot-28.,y));
	float flicker=(1.-smoothstep(.08,.37,t))*(.74+.26*cos(t*49.));
	float x=p.x-arc(y,k)*smoothstep(0.,76.,y);
	vec3 col=bolt(x)*shaft*flicker;
	for(int i=0;i<5;i++){
		float n=float(i);
		float start=(foot-84.)*(.38+.14*n);
		float h=start-y;
		float side=mod(n,2.)*2.-1.;
		float spread=arc(start,k)+h*side*.68+arc(h,k+13.+n)*smoothstep(0.,35.,h)*.62;
		col+=bolt((p.x-spread)*1.7)*step(0.,h)*(1.-smoothstep(23.,111.,h))*shaft*flicker*.76;
	}
	col+=vec3(.29,.23,1.)*g(x,41.)*shaft*exp(-t*12.);
	col+=vec3(.52,.36,1.)*g(length(vec2(p.x,y-foot+77.)),31.)*flicker;
	float r=length(p*vec2(1.,3.));
	float u=clamp(t/.53,0.,1.);
	col+=vec3(.55,.39,1.)*(g(r-91.*sqrt(u),4.)+g(r,62.))*(1.-u);
	col+=vec3(1.,.83,.56)*g(length(p),22.)*exp(-t*9.);
	for(int j=0;j<14;j++){
		float n=float(j)+seed;
		float f=clamp(t/(.28+.45*hash(n)),0.,1.);
		vec2 z=p-vec2((hash(n+3.)-.5)*170.*sqrt(f),-4.*f*(1.-f)*(26.+77.*hash(n+8.)));
		col+=vec3(.74,.68,1.)*g(z.x,1.35)*g(z.y,5.)*sin(3.14159*sqrt(f));
	}
	COLOR=vec4(col*(1.-smoothstep(105.,126.,abs(p.x))),1.);
	COLOR.rgb *= vk_fx_k; // hoà cộng: giảm sáng
}
