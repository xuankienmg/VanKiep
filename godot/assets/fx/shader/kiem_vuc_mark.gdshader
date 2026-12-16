// Kiếm Vực v2 (output/kiem-vuc-demo-v2/kiem-vuc-v2.zip, mark.gdshader): dấu hai kiếm chéo + mũi chỉ xuống trên đầu yêu đang trong
// vực (chữ "+20%" là Label con do battle_view thêm). Khung 148×110 px demo, tâm kiếm ở (74,34), mũi chỉ ở y≈62.
shader_type canvas_item;
render_mode unshaded;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float phase;
void fragment(){
	vec2 p=UV*vec2(148.,110.)-vec2(74.,34.);
	float x=abs(p.x);
	float d=100.;
	for(int i=0;i<2;i++){
		float s=i==0?1.:-1.;
		vec2 q=vec2(p.x*.72-s*p.y*.694,p.y*.72+s*p.x*.694);
		float w=abs(q.x);
		float blade=max(w-min(3.1,(q.y+30.)*.42),q.y-10.);
		float hilt=max(w-9.,abs(q.y-10.)-1.6);
		float handle=max(w-1.8,abs(q.y-16.)-6.);
		d=min(d,min(blade,min(hilt,handle)));
	}
	float glow=exp(-abs(d)/5.);
	vec3 c=mix(vec3(.015,.14,.18),vec3(.38,1.,.87),1.-smoothstep(-1.,.45,d));
	c+=vec3(.5,.46,.15)*exp(-length(p)*.17)*(.8+.2*sin(5.*phase));
	float caret=abs(p.y-62.+x*.44);
	float arrow=(1.-smoothstep(1.,2.6,caret))*(1.-smoothstep(9.,13.,x));
	COLOR=vec4(mix(c,vec3(.42,1.,.88),arrow),max(arrow,max(1.-smoothstep(1.,2.,d),glow)));
	COLOR.a *= vk_fx_k; // hoà thường: giảm độ đậm
}
