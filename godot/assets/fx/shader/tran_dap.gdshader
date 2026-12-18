shader_type canvas_item;
render_mode unshaded,blend_add;
uniform vec4 tint : source_color;
uniform float strength;
uniform float age;
uniform int family;
float ray(float d,float w){return exp(-abs(d)/w);}
void fragment(){
 vec2 p=UV*2.-1.;
 float r=length(p), a=atan(p.y,p.x+.001);
 float t=age, v=fract(2.*age);
 float g=0.;
 if(family==0){
  float edge=r-.78-.015*cos(a*6.+t*4.);
  g=ray(edge,.016)+.28*ray(edge,.088)+.55*ray(edge+.076,.008);
  g+=pow(.5+.5*cos(6.*a-3.*t),8.)*ray(edge,.05);
  g+=.32*ray(p.y-.7+1.5*fract(.8*t),.11)*step(r,.77);
 }else if(family==1){
  for(int i=0;i<12;i++){
   float j=float(i), f=fract(j*.618+t*.74);
   vec2 q=p-vec2(.68*sin(j*4.+f),.68-1.48*f);
   g+=ray(q.x,.021)*ray(q.y,.17)*sin(PI*f);
  }
  g+=ray(length((p-vec2(0.,.57))*vec2(1.,3.))-.58,.04)*(.65+.35*cos(12.*t));
 }else if(family==2){
  float w=.55+.18*(1.-smoothstep(0.,.32,t));
  for(int j=-1;j<=1;j++){
   vec2 q=p-vec2(0.,.39+float(j)*.19);
   float d=length(q*vec2(1.,3.2))-w;
   g+=(ray(d,.023)+.24*ray(d,.11))*(.63+.37*cos(a*4.+t*5.));
  }
 }else{
  float phase=clamp(age/.64,0.,1.);
  g=ray(r-.83*phase,.025)+.42*ray(r-.63*phase,.04);
  g+=pow(.5+.5*sin(17.*a+4.*sin(5.*a)),9.)*ray(r-.52*phase,.17);
  g+=ray(r,.25)+ray(p.y,.027)*ray(p.x,.38);
 }
 COLOR=vec4((tint.rgb*g+vec3(.48,.38,.24)*pow(g,3.))*strength*(1.-smoothstep(.88,1.,r)),1.);
}
