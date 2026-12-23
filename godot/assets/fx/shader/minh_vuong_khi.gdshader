// Bất Động Minh Vương — sóng lan sát đất theo nhịp chuông, cột
// sáng lúc chuông thành, quầng hổ phách (port output/minh-vuong-godot-v1 aura.gdshader + dusk.gdshader).
// Phủ ColorRect cỡ sân; px demo = px sân / m.
shader_type canvas_item;
render_mode unshaded,blend_add;
uniform float t;
uniform vec2 size = vec2(900.,380.);
uniform vec2 feet;
uniform float m = .39;
uniform float gain = 1.;
float g(float x,float s){return exp(-abs(x)/s);}
void fragment(){
 vec2 p=(UV*size-feet)/m;
 float f=smoothstep(.24,.95,t)*(1.-smoothstep(4.45,4.95,t));
 vec3 c=vec3(0.);
 vec3 gold=vec3(1.,.54,.11);
 // Tâm ở chân, trục dọc thu ngắn theo phối cảnh sân, độc lập bán kính sát thương.
 float ground_r=length(p*vec2(1.,5.));
 for(int i=0;i<3;i++){
  float start=i==0?.95:(i==1?2.14:3.36);
  float u=clamp((t-start)/.64,0.,1.);
  float d=ground_r-mix(218.,535.,1.-pow(1.-u,3.));
  c+=gold*.82*sin(PI*u)*(g(d,6.)+.24*g(d,26.));
 }
 c+=.49*gold*g(t-.95,.115)*g(p.x,56.)*smoothstep(0.,150.,125.-p.y);
 c+=gold*.24*f*g(length((p+vec2(0.,210.))*vec2(1.,.8)),171.);
 float dusk=smoothstep(.12,1.16,t)*(1.-smoothstep(1.24,1.83,t));
 c+=vec3(.4,.142,.024)*dusk*exp(-length(p-vec2(0.,-184.))*.006);
 COLOR=vec4(c*gain,1.);
}
