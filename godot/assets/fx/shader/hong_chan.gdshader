shader_type canvas_item;
render_mode unshaded, blend_add;
global uniform float vk_fx_k;
uniform float age;
float glow(float x,float w){return exp(-abs(x)/w);}
void fragment(){
 vec2 pos=UV*vec2(760.,580.)-vec2(310.,450.);
 float r=length(pos*vec2(1.,2.75));
 float echo=age;
 vec2 src=pos-vec2(67.,-171.);
 float ang2=atan(src.y,src.x+.001);
 float front=smoothstep(-.012,.024,echo)*(1.-smoothstep(.22,.7,echo));
 vec3 jade=vec3(.09,.76,1.);
 vec3 ice=vec3(.72,1.,1.);
 float cone=smoothstep(.62,.97,cos(ang2));
 vec3 reply=jade*glow(length(src),44.)*exp(-abs(echo)*9.);
 for(int i=0;i<3;i++){
  float v=clamp((echo-.065*float(i))/.54,0.,1.);
  float dd=length(src*vec2(1.,1.24))-319.*(1.-pow(1.-v,2.));
  reply+=cone*(ice*glow(dd,2.6)+jade*(glow(dd,16.)+.38*glow(dd+13.,2.)))*sin(PI*sqrt(v));
  reply+=jade*glow(r-265.*sqrt(v),5.)*sin(PI*v);
 }
 COLOR=vec4(reply*front*vk_fx_k,1.);
}
