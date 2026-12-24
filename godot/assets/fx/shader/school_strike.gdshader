shader_type canvas_item;
render_mode unshaded;
uniform int kind;
uniform float progress;
uniform float distance_px;
float line_d(vec2 p,vec2 a,vec2 b){
 vec2 v=b-a;
 return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));
}
void fragment(){
 float t=min(1.,progress/.72);
 float h=max(0.,(progress-.72)/.28);
 float x=distance_px*t;
 vec2 p=(UV-.5)*vec2(distance_px+120.,100.)+vec2(distance_px*.5-x,0.);
 float a=smoothstep(0.,.15,progress)*(1.-smoothstep(.1,1.,h));
 vec3 hue=kind==0?vec3(.03,.88,.51):(kind==1?vec3(.11,.74,1.):vec3(1.,.46,.06));
 float stroke=0.;
 float aura=0.;
 float core=0.;
 float behind=-p.x;
 float tail=clamp(1.-behind/54.,0.,1.)*smoothstep(0.,7.,behind)*(1.-smoothstep(x,x+6.,behind));
 for(int j=0;j<2;j++){
  float f=float(j)*2.-1.;
  float y=p.y-f*(2.+sin(behind*.11-progress*10.+f)*2.)*tail;
  aura+=tail*exp(-abs(y)*.28)*.58;
  core+=tail*exp(-abs(y)*1.2)*.63;
 }
 if(kind==0){
  float v=p.y/(21.+h*9.);
  float cut=clamp(1.-v*v,0.,1.);
  float d=p.x+19.*v*v-5.+v*(6.-10.*t);
  stroke=exp(-abs(d)*.65)*cut*1.9;
  core+=exp(-abs(d+3.*cut)*.32)*cut;
  aura+=exp(-abs(d)*.15)*cut+exp(-abs(d+8.)*.85)*cut*.73;
 }else if(kind==1){
  float r=length(p);
  float k=12.+h*10.;
  float theta=atan(p.y,p.x)+progress*3.;
  float oct=abs(fract(theta*1.27324)-.5);
  float ring=min(abs(r-k),abs(r-k*.48));
  float runes=max(abs(r-k*.74)-.45,(oct-.27)*8.);
  stroke=exp(-abs(ring)*1.65)+exp(-max(runes,0.)*1.6);
  core+=exp(-abs(r-k*.3)*.76)*.86;
  aura+=exp(-ring*.28)*.92;
  if(r<k) aura+=.24;
 }else{
  vec2 q=vec2(p.x,abs(p.y));
  float shaft=line_d(q,vec2(-27.,0.),vec2(6.,0.));
  float bevel=line_d(q,vec2(7.,0.),vec2(-7.,5.));
  float fin=line_d(q,vec2(-19.,0.),vec2(-28.,4.));
  float d=min(shaft,min(bevel,fin));
  stroke=exp(-d*1.14)*1.45;
  core+=exp(-d*.39)*.68;
  aura+=exp(-d*.21);
 }
 for(int i=0;i<5;i++){
  float f=float(i)*2.4;
  vec2 dir=vec2(cos(f),sin(f));
  float spark=line_d(p,dir*(2.+h*16.),dir*(8.+h*14.));
  stroke+=exp(-spark*1.4)*smoothstep(.0,.28,h);
 }
 vec3 col=hue*(.69+.4*core)+vec3(.87,.94,.85)*stroke;
 COLOR=vec4(col,a*clamp(stroke+core*.72+aura*.58,0.,1.));
}
