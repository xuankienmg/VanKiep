// Kiếm tu — phi kiếm khí / tia kiếm (beam) trên ColorRect dài × rộng, xoay quanh pivot (port output/Kiem-Tu-Godot-v1 qi.gdshader).
shader_type canvas_item;
render_mode unshaded;
uniform vec3 hue : source_color;
uniform float time;
uniform float energy;
uniform float speed;
uniform bool beam;
float g(float d,float w){return exp(-abs(d)/max(.001,w));}
float inside(float d){return 1.-smoothstep(-.004,.004,d);}
void fragment(){
 float u=UV.x;
 float y=(UV.y-.5)*.48;
 float v=abs(y);
 float z=1.-u;
 float phase=time*10.-u*14.;
 vec3 white=mix(hue,vec3(1.),.84);
 vec3 c=vec3(0.);
 float alpha=0.;
 if(beam){
  float b=sin(PI*u);
  float d=y+.012*b*sin(u*13.-time*22.);
  c+=hue*(g(d,.065)*.46+g(d,.019)*.78)+white*g(d,.0065)*1.3;
  for(int i=0;i<3;i++){
   float f=float(i);
   float path=d+.06*sin(6.*u+time*19.+f*2.1)*b;
   c+=hue*g(path,.004)*.72;
  }
  c*=smoothstep(.0,.018,u)*(1.-smoothstep(.86,1.,u));
  alpha=clamp(max(max(c.r,c.g),c.b)*1.5,0.,1.);
 }else{
  float loose=1.-smoothstep(.09,.74,energy);
  float mask=smoothstep(.04,.23,u)*(1.-smoothstep(.82,.99,u));
  c=hue*.3*g(v,.092)*mask;
  for(int i=0;i<4;i++){
   float f=float(i);
   float d=y+(.042+.12*loose)*sin(phase+f*2.3+u*f)*z;
   c+=hue*(.2+.14*sin(phase+f))*g(d,.007)*mask;
  }
  alpha=clamp(max(max(c.r,c.g),c.b)*1.4,0.,.68);
  float w=min(.045-.013*u+.013*g(u-.34,.042),(.96-u)*.246);
  float edge=max(v-w,max(.269-u,u-.96));
  float fill=inside(edge);
  vec3 shade=mix(hue*.24,hue*.82,step(0.,y));
  shade=mix(shade,white,.81*smoothstep(.72,.99,v/max(w,.001)));
  shade+=white*(.84*g(y,.0037)+.16*g(y-.016,.004));
  shade+=hue*.13*sin(phase*1.6);
  c=mix(c,shade,fill);
  alpha=max(alpha,fill);
  float hilt=max(abs(u-.183)-.092,v-.014);
  float guard=max(abs(u-.27-.083*pow(v/.124,1.6))-(.026-.154*v),v-.124);
  float gem=abs(u-.268)+v*.86-.055;
  float end=abs(u-.082)+v*.91-.031;
  float shape=min(min(guard,hilt),min(gem,end));
  float body=inside(shape);
  vec3 h=mix(hue*.38,white,.97*g(shape,.009));
  h+=hue*.63*g(v,.005);
  h=mix(h,white,inside(gem+.029));
  h+=hue*.23*sin(phase)*g(gem,.02);
  c=mix(c,h,body);
  alpha=max(alpha,body);
  float shine=g(edge,.009)*.46+g(shape,.014)*.43;
  c+=shine*hue;
  alpha=max(alpha,shine);
  c+=white*g(u-fract(time*.98)*1.18,.027)*fill*.38;
  float reveal=smoothstep(-.15,.04,energy*1.21-z);
  c*=reveal;
  alpha*=reveal;
 }
 COLOR=vec4(c/max(alpha,.001),energy*alpha*(1.-smoothstep(.17,.24,v)));
}
