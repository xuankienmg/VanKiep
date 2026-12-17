// Hộ Pháp Kim Thân — loé nạp hồi chiêu (port output/ho-phap-kim-than-demo-v1, charge.gdshader).
// Khung 400×340 px demo. Phần thanh: vệt sáng dọc thanh hồi chiêu (từ x0 tới tip, y 57.5) + tia toé ở đầu thanh.
// Phần chân: vòng vàng loang + đốm bốc lên quanh tâm (200,207). battle_view dùng hai ColorRect: bar_on / foot_on.
shader_type canvas_item;
render_mode unshaded, blend_add;
global uniform float vk_fx_k;
uniform float age;
uniform float tip = 306.0;
uniform float x0 = 94.0;
uniform float bar_on = 1.0;
uniform float foot_on = 1.0;
void fragment(){
	vec2 p=UV*vec2(400.,340.);
	float t=age;
	vec3 gold=vec3(1.,.52,.055);
	vec3 ivory=vec3(1.,.93,.61);
	vec3 c=vec3(0.);
	if(bar_on>0.5){
		vec2 q=p-vec2(tip,57.5);
		float flash=exp(-abs(t-.14)*8.);
		float bar=abs(p.y-57.5);
		float gate=smoothstep(x0-5.,x0+1.,p.x)*(1.-smoothstep(tip,tip+3.,p.x));
		c+=gate*flash*(gold*exp(-bar/6.)+ivory*exp(-bar/1.9));
		vec2 a=abs(q);
		c+=flash*(gold*exp(-length(a)/14.)+ivory*(exp(-a.x/1.4-a.y/10.)+exp(-a.y/1.5-a.x/23.)));
		for(int i=0;i<13;i++){
			float j=float(i);
			float u=clamp((t-.075*fract(j*.618))/.48,0.,1.);
			vec2 d=q-vec2((j-6.)*8.*u,-u*(14.+26.*fract(j*.39)));
			c+=mix(gold,ivory,fract(j*.83))*sin(3.14159*u)*exp(-length(d*vec2(1.,.5))*.94);
		}
	}
	if(foot_on>0.5){
		vec2 b=p-vec2(200.,207.);
		float bloom=exp(-t*5.);
		float rim=length(b*vec2(1.,3.)-vec2(0.,274.))-95.-t*40.;
		c+=gold*bloom*(exp(-abs(rim)/3.)+.38*exp(-abs(rim)/14.));
		for(int i=0;i<12;i++){
			float j=float(i);
			float u=clamp(t*1.8-.26*fract(j*.73),0.,1.);
			vec2 d=b-vec2(95.*sin(j*2.4),70.-u*(100.+88.*fract(j*.72)));
			c+=gold*sin(u*3.14159)*exp(-length(d*vec2(1.,.14))*.95);
		}
	}
	COLOR=vec4(c*(1.-smoothstep(.56,.79,t)),1.);
	COLOR.rgb *= vk_fx_k;
}
