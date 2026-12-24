shader_type canvas_item;
render_mode unshaded;
uniform sampler2D sheet : source_color, filter_linear;
uniform vec3 hue;
uniform float clock_s;
uniform float charge;
uniform float opacity;
uniform float phase;
float bone(vec2 p,vec2 a,vec2 b,float r,float s){
 vec2 v=b-a;
 float t=clamp(dot(p-a,v)/dot(v,v),0.,1.);
 return length(p-a-v*t)-mix(r,s,t);
}
float leg(vec2 p,float cycle,float side){
 float swing=cos(cycle);
 float lift=max(0.,-sin(cycle));
 vec2 hip=vec2(.484+side*.18,.74);
 vec2 knee=hip+vec2(.098*cos(cycle+.47)+side*.054,.102-.07*lift);
 vec2 foot=hip+vec2(.212*swing,.245-.13*lift-.05*abs(swing));
 vec2 joint=mix(knee,foot,.56)+vec2(.049,.0);
 float d=min(bone(p,hip,knee,.083,.036),bone(p,knee,joint,.04,.026));
 return min(d,min(bone(p,joint,foot,.026,.019),bone(p,foot,foot-vec2(.045,0),.023,.016)));
}
vec4 body(vec2 uv){
 vec4 s=texture(sheet,clamp(uv,vec2(.001),vec2(.999)));
 s.a*=1.-smoothstep(.792,.85,uv.y);
 s.a*=1.-smoothstep(.98,1.,uv.x);
 return s;
}
void fragment(){
 vec2 p=vec2((1.-UV.x)*2.34-.18,UV.y*1.35-.17);
 float t=phase;
 float sway=smoothstep(.43,1.,p.x);
 vec2 q=p;
 q.y+=sway*(.057*sin(q.x*7.-t)+.041*cos(2.*t))+.034*(q.x-.45)*cos(t);
 q.x+=.028*sin(t)*sway;
 vec4 src=body(q);
 float lum=dot(src.rgb,vec3(.3,.59,.11));
 float rim=0.;
 for(int i=0;i<8;i++){
  float f=float(i)*.785398;
  rim+=body(q+.014*vec2(cos(f),sin(f))).a*.125;
 }
 float near_d=min(leg(p,t,-1.),leg(p,t+2.85,1.));
 float far_d=min(leg(p,t+1.12,-1.),leg(p,t+4.,1.));
 float legs=1.-smoothstep(-.006,.006,near_d);
 float edge=abs(src.a-rim)*1.8+exp(-125.*abs(near_d))*(1.-src.a);
 float lines=0.;
 float mist=0.;
 for(int i=0;i<4;i++){
  float f=float(i);
  float x=p.x-.54;
  float w=x/(1.49-.12*f);
  float y=p.y-.28-.132*f-.068*sin(x*(5.+f)-clock_s*(9.+f)+f*2.)-.12*w;
  float cut=smoothstep(.0,.28,w)*(1.-smoothstep(.38,1.,w));
  lines+=cut*exp(-abs(y)*(69.+64.*w));
  mist+=cut*exp(-abs(y)*14.);
 }
 float flow=.5+.5*sin(q.y*41.+sin(q.x*9.-t)*2.+q.x*10.-clock_s*17.);
 float inside=max(src.a,legs);
 float far_leg=.45*(1.-smoothstep(-.005,.005,far_d));
 float ink=pow(1.-lum,2.)*src.a;
 vec3 base=mix(hue*.27,hue*1.18,lum)+hue*flow*.17;
 vec3 col=mix(hue,base,inside)+edge*vec3(1.2,1.15,.91)+lines*.84+pow(lum,5.)*.43*src.a;
 float alpha=inside*(.45+flow*.13)+ink*.62+edge+far_leg+lines*.88+mist*.27+rim*.09;
 COLOR=vec4(col,clamp(alpha,0.,1.)*opacity);
}
