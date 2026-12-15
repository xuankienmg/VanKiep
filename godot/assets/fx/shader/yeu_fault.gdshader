// Địa Chấn — đất nứt nham thạch toả từ chỗ dậm (port output/Dia-Chan-v3.zip fault.gdshader, nguyên công thức). Quad 960×340 px demo, chỗ dậm ở UV (0,75; 0,5).
shader_type canvas_item;
render_mode unshaded;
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
 vec2 p=(UV-vec2(.75,.5))*vec2(960.,340.);
 float x=-p.x;
 float dist=length(p*vec2(1.,3.1));
 float t=age-dist*.00069;
 vec2 q=p*vec2(.013,.043);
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
 float mask=(1.-smoothstep(490.,681.,dist+grain*65.))*smoothstep(-91.,-20.,x)*(1.-smoothstep(23.,115.,abs(p.y)+58.*grain-x*.089));
 float start=smoothstep(-.024,.045,t);
 float heat=(exp(-max(t,0.)*2.)+.38*exp(-abs(t-.47)*9.))*(.55+grain);
 float fade=1.-smoothstep(1.12,2.58,age+.34*grain);
 vec3 col=mix(vec3(.032,.021,.039),vec3(.235,.156,.135),shade*.75+grain*.22);
 col*=1.-body*.8;
 col+=vec3(.72,.23,.06)*exp(-abs(edge-.085)*46.)*heat;
 col+=vec3(1.,.28,.022)*heat*body+vec3(1.,.76,.24)*rim*heat*1.5;
 col+=vec3(.94,.39,.084)*exp(-abs(t-.05)*19.)*grain;
 float alpha=mask*start*fade*(1.-smoothstep(131.,166.,abs(p.y)));
 float charge=exp(-dist*.012)*smoothstep(-.7,0.,age)*(1.-smoothstep(0.,.45,age));
 COLOR=vec4(col+vec3(1.,.49,.087)*charge,clamp(alpha+charge,0.,1.));
}

