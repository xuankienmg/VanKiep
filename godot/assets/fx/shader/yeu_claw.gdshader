// Huyết Trảo — ba vệt móng xé (port output/Huyet-Trao-v3.zip claw.gdshader, nguyên công thức). Quad 520×460 px demo quanh đích, age = giây so lúc trúng.
shader_type canvas_item;
render_mode unshaded;
uniform float age;
uniform float jade = 0.0;
float rnd(vec2 v){
 vec3 a=fract(v.xyx*.1031);
 a+=dot(a,a.yzx+33.33);
 return fract((a.x+a.y)*a.z);
}
float noise(vec2 v){
 vec2 i=floor(v),f=fract(v);
 f=f*f*(3.-2.*f);
 return mix(mix(rnd(i),rnd(i+vec2(1,0)),f.x),mix(rnd(i+vec2(0,1)),rnd(i+1.),f.x),f.y);
}
float glow(float d,float k){return exp(-abs(d)/k);}
void fragment(){
 vec2 p=(UV-.5)*vec2(520.,460.);
 vec2 q=vec2(.8*p.x+.6*p.y,-.6*p.x+.8*p.y);
 vec3 rgb=vec3(0.);
 float alpha=0.;
 for(int i=0;i<3;i++){
  float j=float(i)-1.;
  float t=age-j*.014;
  float y=q.y+11.*j;
  float v=clamp((y+145.-19.*abs(j))/(218.-40.*abs(j)),0.,1.);
  float f=clamp((t+.115)/.205,0.,1.);
  float front=f*f*(3.-2.*f);
  float d=q.x-j*(36.-v*10.)-(53.+9.*j)*pow(2.*v-1.,2.)+21.-17.*(1.-v);
  float grain=noise(vec2(d*.16,v*9.-t*5.));
  float rip=noise(vec2(d*.39,v*26.-t*12.));
  float mask=smoothstep(.0,.029,v)*(1.-smoothstep(.975,1.,v))*smoothstep(-.013,.014,front-v)*smoothstep(.0,.055,f);
  float life=1.-smoothstep(.17,.83,t+.39*(1.-v)+grain*.17);
  float power=mask*life*(1.-smoothstep(67.,82.,p.y));
  float w=(14.-3.*abs(j))*pow(max(sin(v*3.14159),0.),.72)*(.65+.47*grain)*(.35+.65*life);
  float edge=abs(d)-w;
  float tooth=(grain-.5)*6.+(rip-.5)*2.5;
  float inside=1.-smoothstep(-.9,.9,edge+tooth*smoothstep(-.5,4.,d));
  float ridge=glow(d+w*.52,1.8+.14*w);
  float heat=glow(d+w*.85,7.);
  float hot=glow(v-front,.095)*glow(d,14.);
  float haze=glow(d,19.);
  vec3 red=vec3(1.,.018,.074);
  vec3 pale=vec3(1.,.81,.47);
  vec3 ink=mix(vec3(.18,.003,.035),red,clamp(grain+.31-d*.048,0.,1.));
  vec3 color=ink*inside+red*(.67*haze+heat)+pale*(ridge*1.53+hot*1.27);
  color+=red*glow(edge-6.+tooth,1.2)*.79;
  float a=power*max(inside,max(.67*haze,hot));
  rgb+=color*a;
  alpha=max(alpha,a);
 }
 COLOR=vec4(rgb/max(.001,alpha),alpha);
 COLOR.rgb=mix(COLOR.rgb,COLOR.grb*vec3(.55,1.,.8)+COLOR.rrr*vec3(.05,.35,.25),jade); // linh hồ (Ngự Thú): móng ngọc
}
