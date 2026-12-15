// Vòng trận Đan sư (port Dan-Su-Godot-v1 garden): kind 0 Đại Hoàn (vàng), 1 Tụ Linh (ngọc, nhịp fract(2·age)), 2 Nhuyễn Cân (tím).
shader_type canvas_item;
render_mode unshaded,blend_add;
uniform float t;
uniform float age;
uniform int kind;
uniform float gain;
float g(float v,float w){return exp(-abs(v)/max(w,.0001));}
float wave(float x){return .5+.5*cos(x);}
void fragment(){
 vec2 p=UV*2.-1.;
 float r=length(p);
 float a=atan(p.y,p.x+.0001);
 float f=1.-smoothstep(.91,1.,r);
 vec3 c=vec3(0.);
 if(kind==0){
  vec3 gold=vec3(1.,.49,.045);
  vec3 sun=vec3(1.,.91,.43);
  float k=pow(wave(a*3.-t*4.1),5.);
  c=gold*(.22*g(r-.6,.17)+g(r-.77,.019)+.48*g(r-.67,.009));
  c+=sun*(k*.97*g(r-.75,.047)+g(r-.46-.125*cos(a*6.+t*3.),.009)*.73);
  c+=gold*g(r-.56,.07)*pow(wave(a*24.+t*4.),7.)*.69;
 }else if(kind==1){
  vec3 jade=vec3(.09,1.,.67);
  vec3 honey=vec3(.94,1.,.55);
  float u=a+.19*t;
  float v=a-.27*t;
  float beat=fract(2.*max(age,0.));
  float swell=1.-pow(1.-beat,2.);
  c=jade*(.19*g(r-.65,.34)+.71*g(r-.885,.009)+.42*g(r-.854,.004)+.54*g(r-.72,.006));
  float broad=.20+.53*pow(wave(8.*u),.45);
  float narrow=.21+.414*pow(wave(8.*u+PI),.53);
  c+=jade*(.86*g(r-broad,.011)+.22*g(r-broad,.071)+.67*g(r-narrow,.009));
  c+=honey*(.75*g(r-.76,.009)*pow(wave(12.*v),.6)+.62*g(r-.81,.039)*pow(wave(48.*v),9.));
  c+=mix(honey,jade,r)*(.72*g(r-.88*swell,.041)*(1.-beat)+g(r-.225,.011));
  c+=jade*pow(wave(8.*u),22.)*g(r-.49,.12)*.49;
 }else{
  vec3 rose=vec3(1.,.32,.66);
  vec3 iris=vec3(.53,.16,1.);
  float loops=r+.046*sin(5.*a+t*1.7)+.023*cos(8.*a-t*2.);
  c=iris*(.31*g(r-.47,.39)+g(loops-.8,.016)*.51);
  c+=rose*(g(loops-.72,.011)*wave(3.*a+t*2.)+.53*g(r-.45-.16*cos(a*5.-t),.025));
  c+=iris*.47*pow(wave(4.*a+19.*r+t*3.),3.)*g(r-.51,.21);
 }
 COLOR=vec4(c,gain*f*(kind==1?.87:1.));
}

