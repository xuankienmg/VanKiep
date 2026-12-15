// Lôi tu — trận ấn sét (field = Lôi Trận: tam giác, phù văn sét) (port output/Loi-Tu-Godot-v1 circle.gdshader).
shader_type canvas_item;
render_mode unshaded,blend_add;
uniform float t;
uniform float intensity;
uniform float pulse;
uniform vec3 hue : source_color;
uniform bool field;
float g(float x,float s){return exp(-abs(x)/s);}
void fragment(){
 vec2 p=(UV-.5)*2.;
 float r=length(p);
 float a=atan(p.y,p.x+.0001);
 float w=a+t*.65;
 float f=1.-smoothstep(.90,.98,r);
 float rim=g(r-.86,.007)+.32*g(r-.88,.022)+.43*g(r-.714,.005);
 float bars=step(.75,r)*step(r,.824)*pow(.5+.5*cos(72.*w),9.);
 float sparks=pow(.5+.5*sin(6.*a-t*4.),8.);
 float glyph=0.;
 if(field){
  float tri=r*cos(mod(w,2.094395)-1.047197);
  float tri2=r*cos(mod(w+1.047197,2.094395)-1.047197);
  glyph=.73*(g(tri-.351,.006)+g(tri2-.351,.006))*step(r,.71);
  glyph+=g(r-.33,.006)+.62*g(r-.28,.004);
  float sector=mod(a-t*.46+.392699,.785398)-.392699;
  vec2 rune=vec2(sector,r-.575);
  float bolt=abs(rune.x+4.*rune.y+.14*sign(-rune.y));
  glyph+=g(bolt,.026)*step(abs(rune.y),.07);
 }
 float shock=g(r-pulse*.9,.02)*(1.-pulse);
 float wave=g(r-.81+.02*sin(13.*a+t*14.)+.013*cos(29.*a-t*17.),.012);
 vec3 c=hue*(rim+bars*.76+glyph+.34*g(r-.65,.32)+wave+shock*1.65);
 c+=mix(hue,vec3(1.),.74)*sparks*g(r-.86,.024);
 COLOR=vec4(c,intensity*f);
}

