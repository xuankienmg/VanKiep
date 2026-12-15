// Khí bao quanh người Đan sư (port Dan-Su-Godot-v1 breath): xoắn đan khí theo kind, seed lệch pha từng người.
shader_type canvas_item;
render_mode unshaded,blend_add;
uniform float t;
uniform float age;
uniform int kind;
uniform float gain;
uniform float seed;
float g(float v,float w){return exp(-abs(v)/max(w,.0001));}
void fragment(){
 vec2 p=UV*2.-1.;
 float y=1.-UV.y;
 float q=t+seed;
 float h=smoothstep(.0,.18,y)*(1.-smoothstep(.52,1.,y));
 float edge=1.-smoothstep(.74,.99,abs(p.x));
 vec3 c=vec3(0.);
 if(kind==0){
  vec3 gold=vec3(1.,.43,.045);
  for(int i=0;i<3;i++){
   float a=4.4*t+2.094*float(i)-y*7.2+seed;
   float x=p.x-.58*cos(a)*(1.-y*.41);
   float k=.5+.5*sin(a);
   c+=gold*h*(.09+.91*k)*(.69*g(x,.014)+.21*g(x,.086));
  }
  float w=fract(y*2.-q*.92);
  c+=gold*h*g(p.x,.56)*(.11+.22*g(w-.5,.14));
 }else if(kind==1){
  float beat=fract(max(age,0.)*2.);
  float drift=sin(p.x*19.+seed+sin(y*4.+q*2.)+t*3.);
  c=vec3(.08,.98,.53)*h*(.14+.33*pow(.5+.5*drift,7.))*g(p.x,.61)*(.53+.47*(1.-beat));
  c+=vec3(.48,1.,.74)*g(y-.18-.63*beat,.057)*g(p.x,.59)*h*(1.-beat);
 }else{
  for(int i=0;i<3;i++){
   float a=float(i)*2.09+t*1.87+y*7.+seed;
   float x=p.x-.54*sin(a)*(.94-.39*y);
   c+=vec3(.78,.22,.96)*(.48+.48*cos(a))*h*(.53*g(x,.019)+.25*g(x,.13));
  }
 }
 float k=clamp(age/.52,0.,1.);
 float radius=length(p*vec2(1.,1.46));
 c+=(kind==0?vec3(1.,.76,.27):kind==1?vec3(.36,1.,.61):vec3(1.,.35,.84))*g(radius-.8*k,.048)*(1.-k);
 COLOR=vec4(c,edge*gain*smoothstep(0.,.11,y)*smoothstep(0.,.09,UV.y));
}

