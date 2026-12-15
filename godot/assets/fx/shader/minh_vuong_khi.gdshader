// Bất Động Minh Vương — vòng kim quang trên đất (bán kính chiêu), 3 vòng ngân lan + sóng vòm theo nhịp chuông, cột
// sáng lúc chuông thành, quầng hổ phách (port output/minh-vuong-godot-v1 aura.gdshader + dusk.gdshader).
// Phủ ColorRect cỡ sân; px demo = px sân / m. ring = bán kính chiêu (px demo), asp = rx/ry vòng trên đất.
shader_type canvas_item;
render_mode unshaded,blend_add;
uniform float t;
uniform vec2 size = vec2(900.,380.);
uniform vec2 feet;
uniform float m = .39;
uniform float ring = 218.;
uniform float asp = 4.3;
uniform float gain = 1.;
float g(float x,float s){return exp(-abs(x)/s);}
void fragment(){
 vec2 p=(UV*size-feet)/m;
 float r=length(p*vec2(1.,asp));
 float a=atan(p.y*asp,p.x+.001);
 float f=smoothstep(.24,.95,t)*(1.-smoothstep(4.45,4.95,t));
 vec3 c=vec3(0.);
 vec3 gold=vec3(1.,.54,.11);
 c+=gold*f*(.65*g(r-ring,3.)+.21*g(r-ring,29.)+.19*g(r-ring-13.,1.8));
 c+=vec3(1.,.85,.38)*f*g(r-ring-6.,3.)*pow(.5+.5*cos(12.*a+t*3.),4.);
 for(int i=0;i<3;i++){
  float start=i==0?.95:(i==1?2.14:3.36);
  float u=clamp((t-start)/.64,0.,1.);
  float d=r-ring+8.-245.*(1.-pow(1.-u,3.));
  c+=gold*sin(PI*sqrt(u))*(g(d,4.)+.24*g(d,29.));
  float v=clamp((t-start)/.55,0.,1.);
  float w=length((p-vec2(0.,-207.))*vec2(1.,.84));
  c+=gold*sin(PI*sqrt(v))*.4*g(w-283.*v,12.)*g(w,202.);
 }
 c+=.49*gold*g(t-.95,.115)*g(p.x,56.)*smoothstep(0.,150.,125.-p.y);
 c+=gold*.24*f*g(length((p+vec2(0.,210.))*vec2(1.,.8)),171.);
 float dusk=smoothstep(.12,1.16,t)*(1.-smoothstep(1.24,1.83,t));
 c+=vec3(.4,.142,.024)*dusk*exp(-length(p-vec2(0.,-184.))*.006);
 COLOR=vec4(c*gain,1.);
}
