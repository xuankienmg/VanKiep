// Long Trảo (the.khang_long) — khí tụ ở chưởng, 5 vệt khí chạy theo đường lướt, sóng chấn ở điểm trúng, quầng hổ phách
// (port output/khang-long-godot-v1 aura.gdshader + dusk.gdshader). Phủ ColorRect cỡ sân; px demo = px sân / m.
// Vệt khí: trục x demo co giãn để chỗ đứng đầu (xs) = 210 và đích (xt) = 833 như demo.
shader_type canvas_item;
render_mode unshaded,blend_add;
uniform float t;
uniform vec2 size = vec2(900.,380.);
uniform float m = .39;
uniform vec2 palm;
uniform vec2 hit_at;
uniform bool long_hanh = false;
uniform vec2 claw_at;
uniform float xs;
uniform float xt;
uniform float run_y;
uniform vec2 glow_at;
uniform float gain = 1.;
float g(float x,float s){return exp(-abs(x)/s);}
void fragment(){
 vec2 pos=UV*size;
 vec2 v=(pos-palm)/m;
 float r=length(v);
 float a=atan(v.y,v.x+.001);
 float charge=smoothstep(.16,.93,t)*(1.-smoothstep(.96,1.18,t));
 vec3 gold=vec3(1.,.52,.06);
 vec3 white=vec3(1.,.9,.48);
 vec3 c=gold*charge*(g(r,48.)+g(r-54.-7.*sin(3.*a+t*12.),2.5));
 c+=white*charge*pow(.5+.5*cos(3.*a+r*.093+t*17.),8.)*g(r,64.);
 float run=smoothstep(.82,1.07,t)*(1.-smoothstep(1.12,1.45,t));
 float xd=210.+(pos.x-xs)/max(1.,xt-xs)*623.;
 for(int i=0;i<5;i++){
  float j=float(i);
  float y=(pos.y-run_y)/m+(j-2.)*25.+sin(xd*.014+j+t*12.)*24.;
  c+=gold*run*.73*(g(y,2.)+.28*g(y,12.))*smoothstep(0.,246.,xd)*(1.-smoothstep(565.,886.,xd));
 }
 vec2 h=(pos-hit_at)/m;
 float age=t-1.12;
 float u=clamp(age/.55,0.,1.);
 float shock=smoothstep(-.024,0.,age)*(1.-smoothstep(.06,.55,age));
 float d=length(h);
 float theta=atan(h.y,h.x+.001);
 float ripple=d-216.*(1.-pow(1.-u,3.))+sin(theta*12.+age*12.)*6.;
 c+=(long_hanh ? .55 : 1.)*shock*(white*(g(d,41.)+g(h.y,3.)*g(h.x,189.))+gold*(g(ripple,4.)+.35*g(ripple,19.)+pow(.5+.5*sin(theta*34.+sin(theta*7.)),16.)*g(d,108.)*.64));
 c+=(long_hanh ? .22 : 1.)*gold*smoothstep(1.11,1.27,t)*(1.-smoothstep(1.29,1.56,t))*g(h.x-170.,88.)*g(h.y,18.);
 // Long Hành V1: ba móng ngọc bám mục tiêu, giảm ánh vàng ở điểm va chạm.
 if(long_hanh && age >= 0.){
  vec2 z=(pos-claw_at)/m;
  float strike=1.-smoothstep(.25,.69,age);
  float head=-165.+428.*smoothstep(-.072,.165,age);
  float tail=smoothstep(-55.,38.,head-z.y)*(1.-smoothstep(110.,214.,abs(z.y)));
  for(int i=-1;i<=1;i++){
   float cur=z.x+.44*z.y+float(i)*(37.+.085*z.y)+.0016*z.y*z.y;
   float w=max(.8,7.-abs(z.y)*.042);
   c+=strike*tail*(vec3(.03,.86,.67)*g(cur,20.)+vec3(.74,1.,.84)*g(cur,w)+gold*g(cur+11.,2.));
  }
  float d2=length(z*vec2(1.,1.38))-158.*smoothstep(0.,.32,age);
  c+=strike*vec3(.08,1.,.8)*(g(d2,4.)+.37*g(d2,17.));
 }
 float dg=length(pos-glow_at)/m;
 float dusk=smoothstep(.12,1.16,t)*(1.-smoothstep(1.24,1.83,t));
 c+=vec3(.4,.142,.024)*dusk*exp(-dg*.006);
 COLOR=vec4(c*gain,1.);
}
