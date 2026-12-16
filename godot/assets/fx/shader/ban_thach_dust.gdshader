// Bàn Thạch Trấn Địa (output/ban-thach-tran-dia-demo-v1/ban-thach.zip, dust.gdshader): vành bụi đất toả ra trên nhân vật.
// Khung 772×354 px demo, chỗ dậm ở (386,209). age 0..1,27 s.
shader_type canvas_item;
render_mode unshaded;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float age;
float hash(vec2 p){return fract(sin(dot(p,vec2(71.3,19.5)))*43758.5);}
float noise(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
	vec2 p=UV*vec2(772.,354.)-vec2(386.,209.);
	float u=clamp(age/1.27,0.,1.);
	float f=1.-pow(1.-min(1.,u*1.83),3.);
	vec2 q=p+vec2(0.,48.*u);
	float r=length(q*vec2(1.,2.55));
	vec2 z=q*.034+vec2(0.,u*4.);
	float grain=.6*noise(z)+.28*noise(z*2.7)+.12*noise(z*7.);
	float d=abs(r-269.*f+65.*(grain-.5));
	float dust=exp(-d/(23.+62.*u))*smoothstep(.19,.71,grain)*smoothstep(0.,.052,u)*(1.-smoothstep(.24,1.,u));
	float flash=exp(-r*.016-max(age,0.)*13.)*step(0.,age);
	vec3 col=mix(vec3(.51,.29,.13),vec3(1.,.83,.58),grain)+flash;
	COLOR=vec4(col,(dust*1.16+flash)*(1.-smoothstep(321.,377.,r)));
	COLOR.a *= vk_fx_k; // hoà thường: giảm độ đậm
}

