// Sư Tử Hống — vòng tụ lực, 3 vòng sóng âm trên đất, sóng thổi từ miệng sư tử, chớp gầm, quầng hổ phách
// (port output/Su-Tu-Hong-Godot-v2 waves.gdshader + quầng sáng dusk.gdshader). Phủ ColorRect cỡ sân (size, px sân).
// Đo theo px demo: d_demo = d_sân / m. ring = bán kính chiêu (px demo), asp = rx/ry của vòng trên đất.
shader_type canvas_item;
render_mode unshaded,blend_add;
uniform float t;
uniform vec2 size = vec2(900.,380.);
uniform vec2 feet;
uniform vec2 mouth;
uniform vec2 glow_at;
uniform float m = .36;
uniform float ring = 359.;
uniform float asp = 2.75;
uniform float gain = 1.;
float glow(float x,float w){return exp(-abs(x)/w);}
void fragment(){
 vec2 pos=UV*size;
 vec2 g=(pos-feet)/m*vec2(1.,asp);
 float r=length(g);
 float a=atan(g.y,g.x+.01);
 vec3 amber=vec3(1.,.39,.048),light=vec3(1.,.84,.38);
 float charge=smoothstep(.14,1.07,t)*(1.-smoothstep(1.12,1.38,t));
 vec3 c=amber*charge*glow(r-ring,2.)*.62;
 c+=amber*charge*.25*glow(r-ring,29.);
 vec2 d=(pos-mouth)/m;
 float x=length(d*vec2(1.,1.24));
 float ang=atan(d.y,d.x+.001);
 float side=smoothstep(.62,.97,cos(ang)); // luồng gầm hẹp trước miệng, không khép thành vòng dựng đứng
 for(int i=0;i<3;i++){
  float j=float(i);
  float u=clamp((t-1.10-j*.09)/.55,0.,1.);
  float radius=29.+(ring+1.)*(1.-pow(1.-u,2.5));
  float k=sin(PI*pow(u,.72));
  float delta=r-radius+2.5*sin(a*15.+t*22.);
  c+=k*(light*glow(delta,2.7)+amber*(.5*glow(delta,16.)+.22*glow(delta+18.,4.)));
  float v=clamp((t-1.14-j*.108)/.49,0.,1.);
  float dist=x-15.-445.*v+sin(ang*8.+v*9.)*3.;
  float f=smoothstep(.0,.16,v)*(1.-smoothstep(.59,1.,v));
  c+=side*f*(light*glow(dist,3.)+amber*(.58*glow(dist,19.)+.47*glow(dist+18.,2.)));
 }
 float hit=smoothstep(1.11,1.21,t)*(1.-smoothstep(1.26,1.72,t));
 c+=hit*(light*glow(x,32.)+amber*.34*glow(x,140.));
 c+=hit*side*pow(max(0.,sin(ang*51.+sin(ang*16.)*3.)),12.)*.38*glow(x,204.)*amber;
 float dg=length(pos-glow_at)/m;
 float dusk=smoothstep(.12,1.16,t)*(1.-smoothstep(1.24,1.9,t));
 c+=vec3(.4,.142,.024)*dusk*exp(-dg*.006);
 COLOR=vec4(c*gain,1.);
}
