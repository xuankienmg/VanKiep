// Ngự Lôi — mây giông xoáy (port output/Loi-Tu-Godot-v1 cloud.gdshader). Ảnh: tk_art/may_loi.png.
shader_type canvas_item;
render_mode unshaded;
uniform float t;
uniform float intensity;
uniform float pulse;
void fragment(){
 vec2 p=UV-.5;
 float r=length(p);
 float a=atan(p.y,p.x+.0001);
 float theta=t*.58+r*.62+.07*sin(6.*a+t*5.);
 vec2 uv=mat2(vec2(cos(theta),sin(theta)),vec2(-sin(theta),cos(theta)))*p+.5;
 vec4 tex=texture(TEXTURE,uv);
 float l=tex.r;
 float thread=pow(.5+.5*cos(6.*a+r*41.+t*4.+l*7.),6.);
 vec3 c=mix(vec3(.051,.025,.173),vec3(.49,.33,.92),l*l);
 c+=vec3(.43,.68,1.)*(thread*.47+exp(-r*13.)*2.+pulse*l);
 COLOR=vec4(c,tex.a*intensity*(1.-smoothstep(.39,.51,r)));
}
