// Bàn Thạch Trấn Địa (thần thông Thể tu, output/ban-thach-tran-dia-demo-v1/ban-thach.zip, fault.gdshader): đất nứt nóng đỏ + sóng chấn
// dưới chân. Khung 720×312 px demo quanh chỗ dậm (bán kính 1,2 = 300 px, dẹt 2,55). age 0..2,6 s. Vẽ qua SubViewport ở lớp sàn.
shader_type canvas_item;
render_mode unshaded;
global uniform float vk_fx_k; // độ sáng chung hiệu ứng bị động/thần thông (battle_view._fx_dim, project.godot)
uniform float age;
vec2 rnd(vec2 p){
 vec3 v=fract(p.xyx*vec3(.1031,.1030,.0973));
 v+=dot(v,v.yzx+33.33);
 return fract((v.xx+v.yz)*v.zy);
}
float noise(vec2 p){
 vec2 i=floor(p),f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(rnd(i).x,rnd(i+vec2(1,0)).x,f.x),mix(rnd(i+vec2(0,1)).x,rnd(i+1.).x,f.x),f.y);
}
void fragment(){
 vec2 p=(UV-vec2(.5))*vec2(720.,312.);
 float x=-p.x;
 float dist=length(p*vec2(1.,2.55));
 float t=age-dist*.00088;
 vec2 q=p*vec2(.019,.048);
 float grain=noise(q*2.7)*.7+noise(q*7.)*.3;
 q+=vec2(grain-.5,noise(q*3.)-.5)*.34;
 vec2 a=floor(q),b=fract(q);
 float first=9.,second=9.,shade=0.;
 for(int i=-1;i<=1;i++){
  for(int j=-1;j<=1;j++){
   vec2 id=vec2(float(i),float(j));
   vec2 seed=rnd(id+a);
   vec2 v=id+.06+.88*seed-b;
   float d=dot(v,v);
   if(d<first){second=first;first=d;shade=seed.y;}
   else{second=min(d,second);}
  }
 }
 float edge=sqrt(second)-sqrt(first);
 float rim=1.-smoothstep(.016,.054,edge);
 float body=1.-smoothstep(.044,.22,edge);
 float mask=1.-smoothstep(270.,300.,dist+grain*22.);
 float start=smoothstep(-.024,.045,t);
 float heat=(exp(-max(t,0.)*2.)+.38*exp(-abs(t-.47)*9.))*(.55+grain);
 float fade=1.-smoothstep(.85,2.22,age+.34*grain);
 vec3 col=mix(vec3(.032,.021,.039),vec3(.235,.156,.135),shade*.75+grain*.22);
 col*=1.-body*.8;
 col+=vec3(.72,.23,.06)*exp(-abs(edge-.085)*46.)*heat;
 col+=vec3(1.,.28,.022)*heat*body+vec3(1.,.76,.24)*rim*heat*1.5;
 col+=vec3(.94,.39,.084)*exp(-abs(t-.05)*19.)*grain;
 float alpha=mask*start*fade*(1.-smoothstep(131.,166.,abs(p.y)));
 float charge=exp(-dist*.024)*step(0.,age)*(1.-smoothstep(0.,.34,age));
  float wave=dist-300.*(1.-pow(1.-clamp(age/.31,0.,1.),2.));
 float shock=(exp(-abs(wave)*.24)+.63*exp(-abs(wave)*.049)+.54*exp(-abs(wave+25.)*.19))*(1.-smoothstep(.23,.57,age))*step(0.,age);
 float opacity=clamp(alpha*(.28+.69*body)+charge+shock,0.,1.);
 COLOR=vec4(col+vec3(1.,.49,.087)*charge+vec3(1.65,.85,.25)*shock,opacity);
	COLOR.a *= vk_fx_k; // hoà thường: giảm độ đậm
}



